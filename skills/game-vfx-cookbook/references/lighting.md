ㄱ# Lighting Effects

## Volumetric Light (볼류메트릭 라이트)
**용도**: 창문/구멍으로 들어오는 빛줄기, 안개 속 라이트, 신비로운 분위기
**핵심 기법**: Volumetric Fog + Directional/Spot Light

**구현:**
```
1. Exponential Height Fog:
   - Volumetric Fog: Enabled
   - Scattering Distribution: 0.2~0.8 (방향성)
   - Fog Density: 0.02~0.1
   - View Distance: 원하는 범위

2. Light 설정:
   - Volumetric Scattering Intensity: 1~10
   - Light Shaft Bloom / Occlusion (Directional만)
   - Cast Volumetric Shadow: true
```

**구현 노트:**
- Volumetric Fog는 GPU 비용 있음 — `r.VolumetricFog.GridPixelSize`로 해상도 조절
- Spot Light로 특정 방향 빛줄기 연출이 가장 제어하기 좋음
- 그림자를 드리우는 오브젝트가 있어야 빛줄기가 보임

**변형:**
- **갓레이**: Directional Light + 나뭇잎/창문으로 빛줄기
- **스포트라이트 빔**: Spot Light + 강한 Volumetric Intensity
- **마법 오라**: Point Light + 파티클 안개 조합

---

## God Ray (갓레이)
**용도**: 태양광 빛줄기, 극적인 조명, 종교적/신비로운 분위기
**핵심 기법**: Directional Light의 Light Shaft 또는 Volumetric Fog

**구현 방법 1 (Light Shaft — 가벼움):**
```
Directional Light:
  Light Shaft Bloom:
    Enabled: true
    Scale: 0.5~1.0
    Threshold: 0.5
  Light Shaft Occlusion:
    Enabled: true
    Scale: 0.1~0.5
```

**구현 방법 2 (Volumetric Fog — 사실적):**
```
위의 Volumetric Light 참조
+ Directional Light의 Volumetric Scattering Intensity 증가
```

**구현 노트:**
- Light Shaft는 스크린 스페이스 효과 — 가볍지만 카메라 방향 의존
- Volumetric Fog는 3D 공간 효과 — 카메라에 무관하게 일관적
- 두 방법 조합도 가능

---

## Rim Light (림라이트)
**용도**: 캐릭터/오브젝트 윤곽 강조, 역광 효과, 드라마틱 라이팅
**핵심 기법**: 뒤쪽에서 비추는 라이트 또는 머티리얼 Fresnel

**구현 방법 1 (라이트 기반):**
```
캐릭터 뒤쪽에 Spot/Point Light 배치
  - Intensity 높게, 좁은 각도
  - Specular만 영향 (Affect Diffuse=false, 선택적)
```

**구현 방법 2 (머티리얼 기반):**
```
머티리얼에 Fresnel 효과 추가 (/game-art:game-vfx-cookbook material 참조)
장점: 라이트 방향 무관, 항상 일관된 윤곽
단점: 실제 라이팅과 무관한 인위적 느낌
```

**구현 방법 3 (Post Process):**
```
Custom Depth/Stencil로 오브젝트 마스크
+ Normal buffer edge detection으로 윤곽
장점: 정확한 윤곽선, 겹침 없음
단점: PP 비용
```

**변형:**
- **동적 림**: 태양 위치에 따라 림라이트 방향/색상 변화
- **선택 림**: 선택된 오브젝트에만 림라이트 (하이라이트)
- **감정 림**: 캐릭터 상태에 따라 색상 변화 (빨강=분노, 파랑=평화)

---

## Emissive Light (이미시브 라이트)
**용도**: 자체 발광 오브젝트 주변 조명, 용암, 마법 크리스탈, 네온사인
**핵심 기법**: Emissive Material + Lumen GI 또는 별도 Point Light

**구현:**
```
머티리얼:
  EmissiveColor * Intensity → Emissive Color 출력
  Intensity는 HDR (10~100) → 블룸 유발 + Lumen 반사광

Lumen 환경:
  - Emissive 머티리얼이 자동으로 주변에 빛을 반사 (간접광)
  - 별도 라이트 불필요

Non-Lumen 환경:
  - Emissive만으로는 주변에 빛을 비추지 않음
  - 동일 위치에 Point Light를 추가하여 보완
```

**구현 노트:**
- Lumen이 활성화된 경우 Emissive가 간접광으로 작동 (매우 편리)
- Lumen 없이 Emissive만으로는 시각적 효과만 (주변 조명 없음)
- 매우 밝은 Emissive는 블룸으로 빛나는 느낌 연출

**변형:**
- **펄스 발광**: Sine(Time) * Emissive로 깜빡이는 발광체
- **용암 흐름**: UV Panning + Emissive로 흐르는 용암
- **네온사인**: 강한 단색 Emissive + 외곽 글로우

---

## Dynamic Shadow (동적 그림자)
**용도**: 실시간 캐릭터 그림자, 이동하는 라이트, 시간 변화
**핵심 기법**: Movable Light + Shadow Settings

**구현:**
```
Movable Point/Spot Light:
  Cast Shadows: true
  Shadow Resolution: 512~2048
  Shadow Bias: 0.5 (기본)
  Contact Shadow Length: 0.02 (가까운 디테일)

Directional Light (태양):
  Dynamic Shadow Distance (Movable Object): 거리
  Cascade Shadow Maps: 2~4 단계
  Far Shadow: 원거리 그림자 (선택적)
```

**성능 최적화:**
```
그림자 비용 줄이기:
  - Shadow Resolution 낮추기
  - 중요하지 않은 라이트: Cast Shadows = false
  - Shadow Distance 줄이기
  - 작은 오브젝트: bCastDynamicShadow = false
```

**변형:**
- **가짜 그림자**: Decal 기반 원형 그림자 (매우 가벼움)
- **컬러 그림자**: Light Function으로 그림자에 색상
- **소프트 그림자**: 광원 크기 증가 → 부드러운 그림자 경계