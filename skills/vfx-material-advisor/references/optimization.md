# Optimization: Instruction Count, Texture, Overdraw, GPU/CPU, LOD

## instruction — 인스트럭션 카운트 관리

### Core Concept
셰이더 인스트럭션 수는 GPU 연산 비용의 직접적 지표. 머티리얼이 복잡할수록 렌더링 시간이 증가한다.

### Budget Guidelines

| 용도 | Base Pass 인스트럭션 | 비고 |
|------|---------------------|------|
| 배경/환경 | 100~200 | 화면에 많이 차지 |
| 캐릭터 | 150~250 | 중간 빈도 |
| VFX/파티클 | 50~100 | 오버드로우 때문에 낮게 유지 |
| UI | 20~50 | 단순할수록 좋음 |
| 모바일 | 전체의 50% | PC 기준 절반 목표 |

**확인 방법:**
- Material Editor → Stats 창 (Base pass, Vertex shader 인스트럭션 수)
- `stat gpu` → MaterialShading 시간
- `r.ShaderComplexity` → 히트맵 시각화 (녹색=좋음, 빨강=나쁨)

### Cost Reduction Techniques

**비싼 노드 대체:**
| 비싼 것 | 저렴한 대안 | 절감 |
|---------|------------|------|
| `Noise` (수학) | 노이즈 텍스처 샘플링 | 20~50 inst. |
| `Power` | `CheapContrast` MF | 2~5 inst. |
| `Sine/Cosine` 다중 | 텍스처 LUT | 가변 |
| `Distance` | `DistanceSquared` (비교만) | 1 inst. |
| `Normalize` | 이미 정규화된 값 사용 | 3 inst. |
| 복잡한 Fresnel | `Dot(CameraVector, Normal)` | 5~10 inst. |

**최적화 패턴:**
```
// BAD: 수학으로 노이즈 생성 (50+ instructions)
Noise → Multiply → Add → Noise → ...

// GOOD: 텍스처에 미리 구워서 1회 샘플링 (1 texture sample)
TextureSample(NoiseTexture, UV) → Channel Mask
```

### Pitfalls
- Stats 창 수치는 근사치 — 실제 성능은 프로파일러로 측정
- Translucent 머티리얼은 Opaque 대비 인스트럭션 영향 2배+ (오버드로우)
- Static Switch로 비활성 경로는 인스트럭션에 포함되지 않음

---

## texture — 텍스처 최적화

### Channel Packing
하나의 텍스처 RGBA에 4개의 그레이스케일 데이터를 저장하여 샘플링 횟수를 줄인다.

**일반적인 팩킹 패턴:**
```
T_Character_ORM:
  R = Occlusion (AO)
  G = Roughness
  B = Metallic
  A = (unused or Opacity)

T_VFX_Pack:
  R = Noise 1
  G = Noise 2
  B = Dissolve Mask
  A = Gradient
```

### Compression Format Guide

| 포맷 | 용도 | 품질 | 크기 |
|------|------|------|------|
| **BC1 (DXT1)** | RGB, 알파 없음 | 중 | 1/6 |
| **BC3 (DXT5)** | RGBA, 부드러운 알파 | 중 | 1/4 |
| **BC4** | 그레이스케일 1채널 | 중 | 1/4 |
| **BC5** | 노멀맵 (RG) | 고 | 1/3 |
| **BC7** | 고품질 RGBA | 고 | 1/3 |
| **ASTC** | 모바일 범용 | 가변 | 가변 |

**선택 기준:**
```
노멀맵? → BC5 (기본 설정)
알파 필요? → BC3 or BC7
그레이스케일? → BC4
일반 컬러? → BC1 (품질 중요 시 BC7)
모바일? → ASTC
```

### Texture Atlas for VFX
- SubUV 파티클: 8x8 아틀라스 = 64프레임 애니메이션을 1텍스처로
- Flipbook과 동일 원리, Niagara SubUV Module로 구동
- Power-of-2 해상도 유지 (256, 512, 1024)

### Pitfalls
- sRGB 설정 주의: 컬러 텍스처 = sRGB On, 데이터 텍스처(노멀, 마스크) = sRGB Off
- 채널 팩킹 텍스처는 반드시 sRGB Off로 임포트
- 텍스처 스트리밍 풀 초과 시 머드 텍스처 발생 — LOD Bias 조정

---

## overdraw — 오버드로우 관리

### Core Concept
같은 픽셀을 여러 번 덮어 그리는 것. Translucent/Additive 파티클의 주요 성능 병목.

### Measurement
- `stat gpu` → Translucency 비용
- Shader Complexity 뷰 (`r.ShaderComplexity`)
- Quad Overdraw 뷰 (`r.VisualizeQuadOverdraw`)

### Budget Guidelines

| 상황 | 최대 파티클 수 | 최대 오버드로우 |
|------|--------------|----------------|
| 화면 가득 이펙트 | 50~100 | 4x |
| 일반 이펙트 | 200~500 | 8x |
| 배경 분위기 | 1000+ (작은 크기) | 2x |
| 모바일 | 위의 1/3 | 2x |

### Reduction Techniques

**파티클 크기 줄이기:**
- 큰 반투명 파티클 1개 < 작은 파티클 여러 개가 나을 수 있음
- 화면 비율 기반 자동 스케일 다운 고려

**머티리얼 최적화:**
- Unlit Translucent 사용 (라이팅 연산 제거)
- 알파 카드 끝까지 투명도 감소 → 투명 영역 연산 절약
- Depth Fade로 교차부 처리 (Near Clip보다 효율적)

**파티클 수 제어:**
```
Niagara:
  Emitter Scalability:
    - Spawn Rate Scale: 거리 기반 (근거리 1.0, 원거리 0.3)
    - Max Particle Count: 하드 리밋 설정

  Kill Particles Module:
    - 화면 밖 파티클 즉시 제거
    - 투명도 0 도달 시 제거
```

### Pitfalls
- 큰 Translucent 파티클이 서로 겹치면 오버드로우 기하급수 증가
- Additive는 오버드로우에 민감하지만 정렬 문제가 없어 Translucent보다 나음
- Particle Sort는 CPU 비용 — 꼭 필요할 때만

---

## gpu-cpu — Niagara GPU vs CPU Sim 선택

### Comparison

| 항목 | CPU Sim | GPU Sim |
|------|---------|---------|
| **파티클 수** | 수백~수천 | 수만~수백만 |
| **Data Interface** | 모든 DI 사용 가능 | 제한적 (Array, Texture, Grid 등) |
| **이벤트** | 지원 | 미지원 |
| **충돌** | Scene Depth만 | Depth Buffer 충돌 |
| **Attribute Reader** | 지원 | GPU끼리만 |
| **CPU 부담** | 높음 | 낮음 |
| **디버깅** | 용이 | 어려움 |

### Selection Guide
```
파티클 수 > 5000? → GPU
Skeletal Mesh DI 필요? → CPU
이벤트(Event Handler) 필요? → CPU
충돌 반응(Kill/Bounce) 필요? → CPU (기본) / GPU (Depth만)
단순 비주얼, 대량? → GPU
복잡한 로직, 소량? → CPU
```

### Mixed Strategy
- 하나의 System에 CPU Emitter + GPU Emitter 혼합 가능
- 예: CPU 이벤트 발생 → GPU Emitter가 대량 스폰
- Attribute Reader로 상호 참조 시 같은 Sim Target 권장

### Pitfalls
- GPU Sim 파티클은 CPU에서 위치 읽기 불가 (사운드 트리거 등에 제약)
- GPU Sim은 프레임 지연 있을 수 있음 (GPU readback)
- Compute Shader 호환성 확인 (구형 하드웨어)

---

## lod — LOD 전략

### Material LOD

**Quality Switch:**
```
QualitySwitch node:
  Epic:   Full noise + Normal map + Detail texture
  High:   Noise + Normal map
  Medium: Normal map only
  Low:    Flat shading
```
- Engine Scalability Settings에 연동
- `r.MaterialQualityLevel` 0(Low) ~ 3(Epic)

**Distance-Based Material Swap:**
- 원거리 오브젝트는 단순 머티리얼로 교체
- HLOD(Hierarchical LOD)에서 머티리얼 머지

### Niagara LOD (Scalability)

**Emitter Scalability 설정:**
```
Scalability:
  Spawn Rate Scale by Distance:
    0~1000:    1.0
    1000~3000: 0.5
    3000+:     0.1

  Max Particle Count:
    0~1000:    200
    1000~3000: 50
    3000+:     10
```

**System Completeness:**
- `Epic`: 모든 Emitter 활성
- `High`: 장식용 Emitter 비활성
- `Medium`: 핵심 Emitter만
- `Low`: 최소 Emitter

**Effect Type 설정:**
```
EffectType:
  - bAllowCullingByDistance: true
  - MaxDistance: 5000
  - bAllowCullingByPlayerFX: true (3인칭 시 자기 이펙트 간소화)
```

### Pitfalls
- LOD 전환이 눈에 띄면 Hysteresis(이력 범위) 추가로 부드럽게
- Scalability 테스트는 Low에서부터 — 최소 사양에서 문제 없어야 함
- Fixed Bounds를 LOD에 맞게 축소하면 컬링 효율 증가
