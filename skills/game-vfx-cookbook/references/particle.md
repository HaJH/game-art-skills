# Particle Effects

## Hit Spark (히트 스파크)
**용도**: 근접 무기 충돌, 총알 착탄, 금속 마찰
**핵심 기법**: 버스트 스폰 + 속도 콘 + 중력 + 짧은 수명

**구현 (Niagara):**
```
Emitter: CPU Sim, Burst
  Spawn: Spawn Burst Instantaneous (Count: 10~30)

  Particle Spawn:
    - Initialize: Lifetime = Random(0.1, 0.3)
    - Shape Location: Cone (Angle=45°, 충돌 노멀 방향)
    - Add Velocity: Random(500, 1500)
    - Set Size: Random(1, 3)
    - Set Color: Lerp(Orange, Yellow) * 5 (HDR)

  Particle Update:
    - Gravity Force: (0, 0, -980)
    - Drag: 2.0
    - Scale Color: Alpha fade over lifetime
    - Scale Size: Shrink to 0

  Renderer: Sprite
    - Material: Additive, 작은 원형 글로우 텍스처
    - Alignment: Velocity Aligned (스파크가 이동 방향으로 늘어남)
```

**구현 노트:**
- Velocity Aligned Sprite가 핵심 — 스파크 느낌의 핵심
- HDR Color (값 > 1)로 블룸 유발
- 짧은 수명(0.3초 이하)으로 순간적 인상

**변형:**
- **금속 스파크**: 밝은 흰색/노랑, 빠른 속도, 바운스 추가
- **마법 스파크**: 보라/파랑, 느린 속도, 곡선 경로
- **나무 파편**: 갈색 메시 파티클, 느린 속도, 긴 수명

---

## Trail (트레일 / 궤적)
**용도**: 검 궤적, 미사일 연기, 이동 잔상, 마법 투사체 꼬리
**핵심 기법**: Ribbon Renderer + 지속적 스폰 + 폭 감쇠

**구현 (Niagara):**
```
Emitter: CPU Sim, Continuous
  Spawn: Spawn Rate (Rate: 60~120)

  Particle Spawn:
    - Initialize: Lifetime = 0.3~0.5
    - Inherit Velocity: from Parent System
    - Set Ribbon Width: 20~50
    - Set Color: TrailColor * 3 (HDR)

  Particle Update:
    - Scale Color: Alpha 0→1→0 (페이드 인/아웃)
    - Scale Ribbon Width: 시작 넓게 → 끝 0

  Renderer: Ribbon
    - Material: Additive/Translucent, Gradient 텍스처
    - Facing: Camera
    - UV Mode: Distribution (텍스처가 리본 길이에 맞춰 늘어남)
```

**구현 노트:**
- Spawn Rate가 높을수록 부드러운 리본 (60 이상 권장)
- Ribbon Width를 수명에 따라 줄이면 자연스러운 꼬리
- UV Distribution으로 텍스처가 전체 리본에 매핑

**변형:**
- **검 궤적**: 2포인트 리본 (검 끝 + 검 손잡이) → 면 형태
- **연기 트레일**: 넓은 폭, 느린 페이드, 노이즈 디스토션
- **빛 트레일**: 얇은 폭, 강한 HDR, Additive

---

## Explosion (폭발)
**용도**: 수류탄, 마법 폭발, 차량 파괴, 임팩트
**핵심 기법**: 다중 Emitter (Flash + Fireball + Smoke + Debris + Shockwave)

**구현 (Niagara System, 5 Emitter):**
```
== Emitter 1: Flash (섬광) ==
  Burst 1개, Lifetime 0.05s
  Sprite: 큰 원형 글로우, Additive
  Size: 500 → 0 (즉시 축소)
  Color: White * 50 (극도로 밝게)

== Emitter 2: Fireball (화염구) ==
  Burst 5~10개, Lifetime 0.2~0.5s
  Sprite: Flipbook 화염 텍스처 (4x4 또는 8x8)
  Size: 50 → 200 (팽창)
  Color: White → Orange → DarkRed (수명에 따라)

== Emitter 3: Smoke (연기) ==
  Burst 10~20개, Lifetime 1.0~3.0s
  Sprite: 소프트 클라우드 텍스처, Translucent
  Size: 100 → 300 (천천히 팽창)
  Velocity: 느린 상승
  Color: DarkGray → LightGray, Alpha 페이드아웃

== Emitter 4: Debris (파편) ==
  Burst 10~30개, Lifetime 0.5~1.5s
  Mesh Renderer: 작은 돌/금속 조각
  Velocity: 방사형 Random(300, 800)
  Gravity: -980
  Rotation: Random spin

== Emitter 5: Shockwave (충격파) ==
  Burst 1개, Lifetime 0.3s
  Sprite: 링 텍스처, Additive
  Size: 0 → 500 (빠른 팽창)
  Alpha: 1 → 0 (빠른 페이드)
```

**구현 노트:**
- Flash가 첫 1~2프레임에서 블룸을 크게 유발해야 임팩트 있음
- Flipbook 화염은 SubUV 애니메이션으로 구동
- 파편은 Mesh Renderer + 중력 + 랜덤 회전

**변형:**
- **마법 폭발**: 파편 대신 마법 룬/심볼 파티클
- **얼음 폭발**: 파란색 + 결정 메시 파편 + 안개
- **소규모 임팩트**: Flash + Smoke만으로 간소화

---

## Ambient Particle (환경 파티클)
**용도**: 먼지, 반딧불, 꽃잎, 재, 눈, 안개 입자
**핵심 기법**: 넓은 범위 스폰 + 느린 속도 + 긴 수명

**구현 (Niagara):**
```
Emitter: GPU Sim (대량), Continuous
  Spawn: Spawn Rate (5~20/sec)

  Particle Spawn:
    - Shape Location: Box (플레이어 주변 큰 박스)
    - Initialize: Lifetime = 5~15s
    - Random Velocity: 느린 속도 (10~50)
    - Random Size: 1~5

  Particle Update:
    - Curl Noise Force: 유기적 움직임
    - Wind Force: 방향성 흐름
    - Camera Distance Culling: 원거리 제거
    - Particle Position: 카메라 따라가기 (선택적)

  Renderer: Sprite
    - Material: Translucent or Additive
    - Sort: 필요 없음 (작은 파티클)
```

**구현 노트:**
- GPU Sim으로 대량 파티클 효율적 처리
- Curl Noise Force가 유기적 떠다님의 핵심
- 카메라 중심 스폰 영역으로 무한 공간 느낌

**변형:**
- **먼지**: 매우 작은 크기, 느린 속도, 약한 커브
- **반딧불**: 발광(Emissive), 깜빡임(Sine * Alpha), 느린 커브
- **꽃잎**: 메시 렌더러, 회전, 중력 + 바람
- **재/여**: 위로 상승, 주황색 발광, 크기 감소

---

## Debris (잔해 / 파편)
**용도**: 파괴 효과, 충격 후 잔해, 환경 파괴
**핵심 기법**: Mesh Renderer + 중력 + 바운스 + 랜덤 회전

**구현 (Niagara):**
```
Emitter: CPU Sim (충돌 필요), Burst
  Spawn: Burst (10~50개)

  Particle Spawn:
    - Mesh: Static Mesh 랜덤 선택 (3~5종 파편 메시)
    - Velocity: 방사형 (300~1000)
    - Angular Velocity: Random Rotation Rate
    - Size: Random(0.5, 2.0)

  Particle Update:
    - Gravity: (0, 0, -980)
    - Collision: Scene Depth 기반
      - Restitution: 0.3 (탄성)
      - Friction: 0.5
    - Angular Velocity: 충돌 시 감속
    - Drag: 0.5

  Renderer: Mesh
    - LOD 지원
```

**구현 노트:**
- Collision은 CPU Sim에서만 정확 (GPU는 Depth Buffer만)
- 메시 파편은 미리 여러 종류 준비 (3~5종)
- 큰 파편은 Mesh, 작은 파편은 Sprite로 혼합

**변형:**
- **나무 파편**: 가벼운 중력, 긴 수명, 갈색 톤
- **금속 파편**: 빠른 속도, 스파크 동반, 높은 탄성
- **돌 파편**: 무거운 중력, 먼지 클라우드 동반
