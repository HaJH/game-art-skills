# UV-Driven Mesh Effects

메시 형태와 UV 레이아웃을 설계하고, 머티리얼에서 UV를 조작하여 이펙트를 만드는 기법 모음.
핵심은 **메시 토폴로지가 이펙트의 형태를 결정하고, UV가 이펙트의 동작을 결정한다**는 점.

---

## Trail Mesh (트레일 메시)
**용도**: 검 궤적, 에너지 슬래시, 대시 잔상, 스킬 범위 표시
**핵심 기법**: 부채꼴/띠 메시 + UV.x = 시간축, UV.y = 폭 → UV 스크롤로 진행 표현

**메시 설계:**
```
트레일 띠 메시 (Plane 변형):
  - 가로(U축) = 궤적 진행 방향 (시작→끝)
  - 세로(V축) = 궤적 폭 (얇은 끝→두꺼운 끝)
  - 폴리곤 밀도를 U축 방향으로 높이면 곡선 표현 가능

UV 레이아웃:
  U: 0.0 (시작) → 1.0 (끝)
  V: 0.0 (상단) → 1.0 (하단)
```

**머티리얼:**
```
진행 표시 (TrailProgress 0→1):
  UV.x → Step(TrailProgress) → Opacity Mask
  → 진행도에 따라 트레일이 뒤에서 앞으로 나타남

텍스처 스크롤:
  UV.x += Time * ScrollSpeed
  → 에너지가 흐르는 느낌

엣지 글로우:
  UV.y → Abs(UV.y - 0.5) * 2 → 1-x → Power(N)
  → 양 가장자리가 밝게 발광

페이드아웃:
  UV.x → Gradient (0→1: 불투명→투명)
  → 꼬리가 자연스럽게 사라짐
```

**구현 노트:**
- 트레일 메시는 DCC에서 미리 모양 잡아 Static Mesh로 사용하거나, 런타임에 Procedural Mesh 생성
- AnimNotify에서 Progress 파라미터를 MID로 전달하면 애니메이션 타이밍과 동기화
- 검 궤적: 2-bone Ribbon Mesh (검 끝 + 손잡이) → UV.v가 검 길이

**변형:**
- **원호 트레일**: 부채꼴 메시, UV.x = 각도, 회전 공격용
- **나선 트레일**: 나선형 메시, UV 스크롤로 나선 에너지
- **다중 레이어**: 2-3장 겹친 메시, 각각 다른 속도/방향으로 스크롤

---

## Beam / Laser (빔 / 레이저)
**용도**: 레이저 빔, 마법 광선, 전기 아크, 연결선
**핵심 기법**: 실린더/튜브 메시 + UV.x = 길이 방향 스크롤 → 에너지 흐름

**메시 설계:**
```
빔 메시 (Cylinder 변형):
  - 길이 방향(U축): 빔 시작→끝
  - 둘레 방향(V축): 원통 감싸기
  - 단면 폴리곤 6~12각 (원형도 vs 성능)

  또는 간단하게:
  Plane 2장 십자 배치 → 빌보드 효과
```

**머티리얼:**
```
에너지 흐름:
  UV.x += Time * FlowSpeed
  [EnergyTexture] (타일링 패턴) → Sample at scrolled UV
    → Emissive * BeamColor

노이즈 왜곡:
  [NoiseTexture] UV panning(다른 방향)
    → UV.y += Noise * DistortionAmount
    → 빔이 불규칙하게 흔들리는 효과

강도 변화:
  Sine(UV.x * Freq + Time) → Multiply(PulseAmount)
    → 빔 길이 방향으로 밝기 변동

시작/끝 페이드:
  UV.x → Smoothstep(0, FadeIn) * (1 - Smoothstep(1-FadeOut, 1))
    → 양 끝이 부드럽게 사라짐
```

**구현 노트:**
- C++에서 빔 길이를 Scale X로 제어, 시작/끝점은 위치/회전으로 설정
- 두께 변화: Scale Y/Z를 MID 파라미터로 동적 조절
- 히트 포인트에서 임팩트 이펙트(Niagara)를 별도 스폰

**변형:**
- **전기 아크**: 강한 노이즈 왜곡 + 짧은 수명 + 빠른 깜빡임
- **치유 빔**: 부드러운 곡선(Spline Mesh), 초록/흰색, 느린 흐름
- **연결선**: 2점 사이 Spline, 느슨한 처짐(Catenary)

---

## Charge Disc (충전 디스크)
**용도**: 스킬 충전, 마법진 전개, 포탈, 회전 이펙트
**핵심 기법**: 원형 디스크 메시 + Polar UV 또는 Radial Gradient + UV 회전

**메시 설계:**
```
디스크 메시:
  - 원형 Plane, 중심에서 바깥으로
  - UV: 기본 Planar 매핑 (중심=0.5,0.5)

도넛 메시 (중앙 비어있음):
  - 내부 반경 ~ 외부 반경
  - UV.x = 각도 (0→1 = 360°)
  - UV.y = 반경 (0=안쪽, 1=바깥쪽)
```

**머티리얼:**
```
방사형 충전 (Radial Fill):
  Atan2(UV.y - 0.5, UV.x - 0.5) / (2*PI) + 0.5 → Angle (0~1)
  Angle → Step(ChargeProgress) → FillMask
  → 시계방향으로 차오르는 효과

회전 패턴:
  [PatternTexture] UV → CustomRotator(Time * RotateSpeed)
  → 패턴이 회전

동심원 파동:
  Distance(UV, Center) → Frac(Dist * RingCount - Time * Speed)
    → Smoothstep 링 → Emissive
  → 중심에서 바깥으로 퍼지는 동심원

나선:
  Angle + Distance * SpiralTwist → Frac → Pattern
  → 나선형 패턴 (UV 회전 + 반경 오프셋 결합)
```

**구현 노트:**
- Atan2 기반 Radial UV는 머티리얼에서 직접 계산 가능 (Custom UV 불필요)
- 충전 완료 시 Flash(밝은 Emissive 펄스) + Scale 약간 증가
- 다중 레이어: 2-3장 디스크를 서로 다른 속도/방향으로 회전

**변형:**
- **마법진 전개**: 크기 0→1 스케일 + 회전 + 패턴 페이드인
- **포탈**: 가장자리 Fresnel + 중앙 왜곡(Refraction) + 소용돌이 UV
- **원형 게이지**: 각도 기반 Fill로 UI적 사용

---

## Flowmap (플로우맵)
**용도**: 용암 흐름, 강물 방향, 에너지 흐름, 유체 표면
**핵심 기법**: Flowmap 텍스처 (RG = 방향 벡터) → UV 오프셋에 적용

**Flowmap 텍스처:**
```
R채널 = X방향 흐름 속도 (0.5 = 정지, 0 = -X, 1 = +X)
G채널 = Y방향 흐름 속도 (0.5 = 정지, 0 = -Y, 1 = +Y)

DCC에서 제작:
  - Flowmap Painter (Blender 애드온 등)
  - 방향을 칠하면 RG 값으로 인코딩
```

**머티리얼:**
```
Flowmap 기본 구현:
  [FlowmapTexture] → RG - 0.5 → FlowDirection (±0.5 범위)

  Phase 1:
    UV1 = BaseUV + FlowDirection * Frac(Time * Speed)
    [MainTexture] Sample at UV1 → Color1

  Phase 2:
    UV2 = BaseUV + FlowDirection * Frac(Time * Speed + 0.5)
    [MainTexture] Sample at UV2 → Color2

  블렌딩 (왜곡 축적 방지):
    BlendFactor = Abs(Frac(Time * Speed) * 2 - 1)
    Lerp(Color1, Color2, BlendFactor) → Final

→ 2-phase 크로스페이드로 왜곡이 누적되지 않게 주기적 리셋
```

**구현 노트:**
- **2-phase 크로스페이드가 핵심** — 단일 phase는 왜곡이 끝없이 누적
- Flowmap은 sRGB Off, 무압축(BC5) 임포트
- Time Scale로 흐름 속도 제어, FlowDirection에 곱하는 강도로 왜곡 세기 제어

**변형:**
- **용암**: 느린 흐름 + 빨간 Emissive, 굳은 부위는 어두운 크러스트
- **강물**: 빠른 흐름 + Normal Map flowmap 적용 → 수면 파동 방향 제어
- **에너지 도관**: 파이프 메시 표면에 flowmap → 에너지 흐르는 시각 효과

---

## Radial UV Effects (방사형 UV)
**용도**: 충격파, 범위 확장, 원형 와이프, 회전 무기
**핵심 기법**: 원점에서의 거리/각도를 UV로 변환하여 다양한 패턴 생성

**기본 패턴:**
```
Distance = length(UV - 0.5) * 2  // 중심에서 거리 (0~1)
Angle = Atan2(UV.y - 0.5, UV.x - 0.5) / (2*PI) + 0.5  // 각도 (0~1)

충격파 링:
  Abs(Distance - ExpandProgress) < RingWidth
    → Emissive (ExpandProgress 증가 → 링 확장)

원형 와이프:
  Angle < WipeProgress → FillMask
    → 시계방향 채우기

회전 블레이드:
  Frac(Angle * BladeCount + Time * Speed) → Step(0.5)
    → 회전하는 N개 날

소용돌이:
  Angle + Distance * TwistAmount + Time * Speed → Frac
    → 소용돌이 패턴
```

**변형:**
- **충격파**: 링 + Additive + 빠른 확장 + 빠른 페이드
- **블레이드**: N개 날 회전 (팬, 바람개비, 회전 공격)
- **소용돌이 포탈**: 나선 + 왜곡 + 중심으로 빨려드는 느낌

---

## Scrolling Pattern (스크롤 패턴)
**용도**: 에너지 쉴드 표면, 마법 오라, 텍스처 애니메이션 전반
**핵심 기법**: UV 패닝 기본기 + 다중 레이어 + 디스토션

**기본 기법:**
```
단순 패닝:
  UV += Time * Direction * Speed
  [Texture] Sample at panned UV

다중 방향 패닝 (복합감):
  Layer1: UV + Time * (0.1, 0.05)  → Sample Noise1
  Layer2: UV + Time * (-0.07, 0.12) → Sample Noise2
  Layer1 * Layer2 → 유기적 움직임 (한 방향으로 흐르지 않음)

디스토션 패닝 (UV 왜곡):
  [DistortionNoise] UV panning → Offset
  [MainTexture] UV + Offset * Strength → Distorted sample
  → 메인 텍스처가 왜곡되며 움직이는 효과
```

**구현 노트:**
- 2개 이상 레이어를 다른 속도/방향으로 패닝하면 단순 반복감 제거
- Multiply 합성: 둘 다 밝은 곳만 밝아짐 (마스킹 효과)
- Add 합성: 밝아지는 효과 (Additive 이펙트와 궁합)
- 타일링 텍스처 필수 — 이음새가 보이면 안 됨

**변형:**
- **수직 에너지**: 위쪽으로 패닝 (불꽃, 에너지 상승)
- **수평 흐름**: 좌→우 패닝 (바람, 물 흐름)
- **원형 패닝**: Polar UV 변환 후 각도 방향 패닝 (회전)

---

## Mesh Shape Guide (이펙트용 메시 형태 선택)

| 효과 | 메시 형태 | UV 레이아웃 | 핵심 UV 조작 |
|------|-----------|-------------|--------------|
| 검 궤적 | 부채꼴/띠 | U=진행, V=폭 | U 스크롤, V 그라디언트 |
| 빔/레이저 | 실린더/십자 Plane | U=길이, V=둘레 | U 스크롤 |
| 충전/마법진 | 디스크 | Planar/Polar | 회전, Radial Fill |
| 쉴드 | 구체 | Spherical | 패닝, Fresnel |
| 포탈 | 도넛/디스크 | U=각도, V=반경 | 소용돌이 |
| 충격파 | 평면 원형 | Planar | Radial 확장 |
| 에너지 도관 | 파이프/튜브 | U=길이, V=둘레 | Flowmap, U 스크롤 |
| 바닥 범위 | 평면 원형 | Planar | Radial Fill, 회전 |
