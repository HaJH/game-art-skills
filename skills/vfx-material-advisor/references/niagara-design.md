# Niagara Design: System, Module, Data Interface, Renderer, Simulation Stage

## system — System > Emitter > Module 계층

### Core Concept
Niagara는 3단계 계층으로 파티클 이펙트를 구성한다. System이 전체를 관리하고, Emitter가 파티클 그룹을 정의하며, Module이 개별 동작을 구현한다.

### Hierarchy

```
NiagaraSystem (NS_)
  ├─ SystemSpawnScript      — 시스템 초기화
  ├─ SystemUpdateScript     — 시스템 매 프레임 갱신
  ├─ Emitter 1 (이펙트 그룹)
  │   ├─ EmitterSpawnScript   — 이미터 초기화
  │   ├─ EmitterUpdateScript  — 이미터 프레임 갱신
  │   ├─ ParticleSpawnScript  — 파티클 생성 시
  │   ├─ ParticleUpdateScript — 파티클 프레임 갱신
  │   ├─ EventHandlerScript   — 이벤트 수신 시
  │   └─ Renderer             — 렌더링 방식
  └─ Emitter 2 ...
```

### Design Guidelines

**Emitter 분리 기준:**
- 렌더러가 다를 때 (Sprite + Ribbon → 2 Emitter)
- Sim Target이 다를 때 (GPU + CPU → 2 Emitter)
- 생명주기가 다를 때 (즉시 폭발 + 잔여 연기 → 2 Emitter)
- 재사용 가능성 (공통 불꽃 Emitter를 여러 System에서 공유)

**Emitter 공유:**
- Emitter Asset (별도 저장)으로 만들어 여러 NS에서 재사용
- Parent Emitter + Inheritance로 변형 생성
- Summary 뷰에서 노출할 파라미터만 선택

**System User Parameter:**
```
User.Color   (LinearColor) — 외부에서 제어할 색상
User.Scale   (float)       — 전체 크기 배율
User.Trigger (bool)        — 버스트 발동 조건
```
- C++/BP에서 `SetNiagaraVariableLinearColor()` 등으로 제어
- System 레벨 파라미터는 모든 Emitter에서 접근 가능

### Pitfalls
- System에 Emitter를 10개 이상 넣으면 관리/성능 모두 문제
- Emitter Inheritance 시 부모 수정이 모든 자식에 영향 — 의도 확인
- Fixed Bounds 미설정 시 매 프레임 바운드 재계산 (성능 저하)

---

## module — Scratch Pad Module, Custom Module

### Core Concept
Module은 Niagara의 최소 동작 단위. 엔진 기본 모듈 외에 Scratch Pad(인라인)이나 별도 Asset으로 커스텀 모듈을 만든다.

### Module Types

| 타입 | 위치 | 용도 |
|------|------|------|
| Engine Module | 엔진 기본 | Spawn Rate, Add Velocity, Scale Color 등 |
| Scratch Pad | Emitter 내부 | 해당 Emitter 전용 커스텀 로직 |
| Asset Module | 별도 파일 | 여러 Emitter/System에서 재사용 |

### Scratch Pad 작성 가이드

**Scratch Pad는 코드가 아니라 노드 그래프다.** 파라미터 맵(Parameter Map)이 왼쪽에서 오른쪽으로 흐르고, 그 위에서 읽고 쓴다.

```
Input(InputMap) ──> Map Get ──> [연산 노드들] ──> Map Set ──> (Output)
                      │                             │
              읽을 속성을 핀으로 추가        쓸 속성을 핀으로 추가
```

| 단계 | 노드 | 하는 일 |
|------|------|---------|
| 읽기 | **Map Get** | 핀 하나가 속성 하나. `Particles.NormalizedAge`, `Module.Sharpness` 등을 **핀으로 추가해야** 값이 나온다 |
| 연산 | **Op 노드** (`Numeric::Mul`, `Numeric::Lerp` …) 또는 **Custom HLSL** | Op는 노드 배선, Custom HLSL은 선언한 입출력 핀 이름을 그대로 쓰는 진짜 HLSL 본문 |
| 쓰기 | **Map Set** | 핀 하나가 쓸 속성 하나. 쓰지 않은 속성은 건드리지 않는다 |

⚠️ **`Particles.Age.Get(Age)` 같은 문법은 존재하지 않는다.** 속성 접근은 전부 Map Get / Map Set의 **핀**이다. Custom HLSL 노드 안에서도 `Age`는 그 노드에 선언한 입력 핀 이름일 뿐이고, 그 핀에 Map Get 출력을 연결해야 값이 들어온다.

**그래프를 설명해야 하면 `/unreal-graph:niagara-graph` 스킬을 쓸 것.** 스펙 몇 줄로 실제 노드 그래프 그림 + 스크래치패드에 Ctrl+V 되는 T3D가 나온다 — 어떤 핀을 추가해야 하는지 글로 설명할 필요가 사라진다.

**네임스페이스:**
| 네임스페이스 | 접근 | 용도 |
|--------------|------|------|
| `Particles` | 파티클당 | 위치, 속도, 색상, 수명 등 |
| `Emitter` | 이미터당 | SpawnRate, 공유 카운터 |
| `System` | 시스템당 | 글로벌 시간, 위치 |
| `User` | 외부 입력 | C++/BP에서 전달하는 파라미터 |
| `Engine` | 읽기 전용 | DeltaTime, Age, ExecutionCount |
| `Transient` | 임시 | 같은 스테이지 내 모듈 간 전달 |

### Pitfalls
- Scratch Pad는 해당 Emitter에 종속 — 재사용하려면 Asset으로 승격
- 커스텀 모듈에서 `Transient`로 쓴 값은 다음 스테이지에서 사라짐
- Attribute Reader로 다른 Emitter 읽을 때 실행 순서 주의

---

## data-interface — Data Interface

### Core Concept
Data Interface(DI)는 외부 데이터를 Niagara로 가져오는 통로. 배열, 메시, 텍스처, 오디오 등 다양한 소스를 연결한다.

### Common Data Interfaces

| DI | 용도 | 주요 함수 |
|----|------|-----------|
| **Array** | C++에서 배열 데이터 전달 | Get/SetNiagaraArrayFloat/Vector/Vector4 |
| **Static Mesh** | 메시 표면에 스폰 | RandomTriCoord, GetVertex |
| **Skeletal Mesh** | 본/소켓 위치 추적 | GetSkinnedBonePosition, GetSocketTransform |
| **Texture** | 텍스처 샘플링 | Sample, Load, GetDimensions |
| **Spline** | 스플라인 경로 추적 | FindClosestPoint, GetPointAtDistance |
| **Audio** | 오디오 스펙트럼 | GetSpectrum, GetAmplitude |
| **Object** | UObject 래핑 | 커스텀 데이터 노출 |
| **Grid 2D/3D** | 시뮬레이션 그리드 | Get/Set 셀 값, 유체/연기 |

### Array DI Pattern
```cpp
// C++ → Niagara: FVector4 배열 전달
TArray<FVector4> Data;
Data.Add(FVector4(X, Y, Z, Value));
UNiagaraDataInterfaceArrayFunctionLibrary::SetNiagaraArrayVector4(
    NiagaraComp, TEXT("DamageList"), Data);

// Niagara 측: ArrayName으로 바인딩하여 Module에서 Get
```

### N개 인스턴스를 배열로 렌더 (고정 풀 + 파티클별 인덱스)

C++가 N개 원소 배열을 push하고, 각 파티클이 **자기 인덱스로 배열을 한 슬롯씩** 읽어 메시 인스턴스 N개를 그리는 패턴 (바닥 AoE/공격범위 인디케이터 등):

- **Spawn**: Spawn Burst Instantaneous, Count = MaxCount(고정 풀, 예: 64), Time 0. Local Space **Off**(월드), Fixed Bounds **On**.
- **Particle Update**(또는 Sim Stage, Iteration Source = **Particles**) — 아래는 **의사코드(로직 설명용)**이고, 실제 산출물은 Map Get → 연산/Custom HLSL → Map Set 노드 그래프다:
  ```
  Count = MyArray.Length()
  if (Index < Count): MyArray[Index] 읽어 Position/Scale 세팅
  else:               Scale = 0      // 풀 잉여 파티클 숨김
  ```
  이 그래프를 실제로 그려서 설명하거나 넘겨줄 때는 **`/unreal-graph:niagara-graph`** — 스펙에서 그림 + 붙여넣기 가능한 T3D가 나온다.
- C++는 add/remove/만료 시점에만 `SetNiagaraArray*`로 **전체 배열** 갱신. Push되는 배열 길이가 곧 활성 인스턴스 수.

**`Index`로 뭘 쓰느냐가 전부** (아래 Pitfalls 첫 항목 — 가장 잘 틀리고 증상이 헷갈림):

| 인덱스 | 스코프 | 적합성 |
|--------|--------|--------|
| `Engine.Emitter.ExecutionIndex` | **이미터** 순번 (시스템 내 몇 번째 이미터) | ❌ 단일 이미터면 **항상 0** → 전 파티클이 배열[0]만 읽음 |
| `Particles.ID.Index` | 파티클 **버퍼 슬롯** (0..MaxParticles-1, 죽어도 슬롯 유지) | ✅ 고정 풀 배열 인덱싱 정석 |
| `Particles.UniqueID` | 파티클 고유 카운터 | △ 1회 버스트면 0..N-1로 OK, 재스폰 시 증가해 배열(0..N-1)과 어긋남 |

> ⚠️ **Scratch Pad에서 파티클 속성은 자동으로 안 보인다.** `Particles.ID.Index` 등은 **Map Get 노드에 핀으로 추가**(또는 좌측 Parameters 패널에서 드래그)해야 읽힌다. `/unreal-graph:niagara-graph`로 그래프를 내보내면 핀이 이미 들어간 상태로 붙여넣어지므로 이 실수 자체가 발생하지 않는다.

### Skeletal Mesh DI Pattern
```
// Emitter: Set Skeletal Mesh DI source
// Module: Get Skinned Bone Position → Particle Position
// 결과: 캐릭터 본을 따라다니는 파티클
```

### Pitfalls
- **`Engine.Emitter.ExecutionIndex`는 파티클 인덱스가 아니라 "이미터" 인덱스** — 단일 이미터에선 모든 파티클에 대해 **0**. 이걸 Array DI 인덱스로 쓰면 **전 파티클이 배열[0]만 읽어 0번 원소 하나만 렌더**된다(증상: C++는 N개 push 중인데 화면엔 1개만 / "새 인디케이터 뜨면 기존 게 사라진다"처럼 보임). 파티클별 인덱스는 **`Particles.ID.Index`**(고정 풀 정석) 또는 `Particles.UniqueID`(1회 버스트)를 쓸 것. **C++ 브릿지가 N개를 push 중인지부터 로그로 확인**하면 코드/에셋 어느 쪽인지 바로 갈린다.
- Array DI는 매 프레임 전체 배열 전송 — 대량 데이터 시 CPU 부담
- User Param 이름 불일치(대소문자 포함) → 조용히 0개 또는 기본값. 시뮬이 읽는 게 `User.<이름>`인지(동명 로컬 변수가 가리지 않는지) 확인
- Skeletal Mesh DI는 GPU Sim에서 사용 불가 (CPU만)
- Static Mesh DI의 Random Seed 고정 안 하면 매 프레임 다른 위치

---

## renderer — Renderer 선택

### Renderer Types

| Renderer | 용도 | 장점 | 단점 |
|----------|------|------|------|
| **Sprite** | 빌보드 파티클 | 가장 가볍고 범용적 | 시점 변화 시 평면 노출 |
| **Mesh** | 3D 오브젝트 파티클 | 입체감, 라이팅 | Sprite 대비 무거움 |
| **Ribbon** | 트레일/궤적 | 연속 선분, 부드러운 커브 | 꼬임 주의 |
| **Light** | 동적 라이트 | 주변 조명 효과 | 매우 무거움, 소수만 |
| **Component** | UE 컴포넌트 | 기존 컴포넌트 재활용 | 오버헤드 큼, 소수만 |
| **Geometry Cache** | 알렘빅 메시 | 유체 시뮬 재생 | 메모리 집약적 |

### Selection Guide
```
2D 빌보드 충분? → Sprite
3D 형태 필요? → Mesh
연속 궤적? → Ribbon
주변 조명? → Light (5개 이하)
기존 컴포넌트? → Component (3개 이하)
유체 재생? → Geometry Cache
```

### Sprite Renderer Tips
- **SubUV Animation**: 텍스처 아틀라스에서 프레임별 UV 전환
- **Alignment**: Camera Facing (기본), Velocity Aligned, Custom
- **Sort Mode**: 반투명 정렬 — View Depth (기본), Distance, Custom
- **Facing Mode**: `FacingCameraDistanceBlend`로 근거리 시점 문제 완화

### Mesh Renderer Tips
- LOD 지원 — 거리 기반 메시 교체
- Material Override로 파티클별 다른 머티리얼
- 파티클 수 제한 (Sprite 대비 10배+ 무거움)

### Ribbon Renderer Tips
- **Tessellation**: 커브 부드러움 vs 성능 트레이드오프
- **Facing**: Camera, Screen, Custom — 궤적 방향에 맞게
- **Width**: 파티클 Attribute로 동적 제어
- 최소 2개 파티클이 있어야 Ribbon 생성

---

## sim-stage — Simulation Stage

### Stages

| Stage | 실행 시점 | 용도 |
|-------|-----------|------|
| **Emitter Spawn** | 이미터 생성 시 1회 | 이미터 초기화 (풀 크기, 초기값) |
| **Emitter Update** | 이미터 매 프레임 | SpawnRate 제어, 이미터 상태 관리 |
| **Particle Spawn** | 파티클 생성 시 1회 | 초기 위치, 속도, 색상 설정 |
| **Particle Update** | 파티클 매 프레임 | 이동, 색상 변화, 충돌, 사망 |
| **Event Handler** | 이벤트 수신 시 | 충돌 이벤트 → 2차 이펙트 |

### Module Execution Order
각 Stage 내에서 모듈은 **위에서 아래로** 순서대로 실행된다. 순서가 결과에 영향을 준다.

```
Particle Spawn:
  1. Initialize Particle     ← 기본값 설정
  2. Spawn Burst Instantaneous ← 한번에 N개 스폰
  3. Set Position             ← 위치 지정 (Initialize 후여야 함)
  4. Add Velocity             ← 초기 속도
  5. Set Color                ← 초기 색상

Particle Update:
  1. Apply Forces             ← 중력, 바람
  2. Solve Forces             ← 실제 이동 적용
  3. Scale Color              ← 수명 기반 페이드
  4. Kill Particles           ← 조건부 제거
```

### Event System
```
Emitter A: Generate Collision Event → EventHandler
Emitter B: Event Handler receives → Spawn secondary particles
```
- Location Event: 특정 위치에서 발생
- Death Event: 파티클 사망 시
- Collision Event: 충돌 감지 시

### Pitfalls
- Spawn Stage에서 설정한 값이 Update Stage 첫 프레임에서 즉시 덮어씌워지는 경우 주의
- Event Handler는 1프레임 지연 있음 (이전 프레임의 이벤트 처리)
- 모듈 순서 변경 시 의도치 않은 동작 변화 가능
- **Array DI를 파티클별로 인덱싱**할 때(Iteration Source = Particles) 인덱스로 `Engine.Emitter.ExecutionIndex`(이미터 스코프 = 항상 0)를 쓰면 0번만 렌더된다 → `Particles.ID.Index` 사용. 상세: 위 **data-interface** 섹션 "N개 인스턴스를 배열로 렌더"
