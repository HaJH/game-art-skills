# Environment Effects

## Fog (안개)
**용도**: 거리 안개, 지면 안개, 독안개, 분위기 연출
**핵심 기법**: Exponential Height Fog + Volumetric Fog

**구현:**
```
Exponential Height Fog:
  Fog Density: 0.02 (기본) ~ 0.2 (짙은 안개)
  Fog Height Falloff: 높을수록 지면에 집중
  Fog Max Opacity: 0.5~1.0
  Start Distance: 카메라에서 안개 시작 거리
  Fog Inscattering Color: 안개 색상
  Directional Inscattering: 태양 방향 밝아짐

Volumetric Fog (추가 옵션):
  Enabled: true
  Scattering Distribution: 0.2~0.8
  Albedo: 안개 색상
  Extinction Scale: 안개 두께
```

**구현 노트:**
- Height Fog만으로도 대부분의 안개 효과 충분
- Volumetric Fog는 라이트 빔, 그림자 안개 등 고급 효과에 필요
- 실내/실외 전환: PP Volume으로 안개 파라미터 블렌딩

**변형:**
- **지면 안개**: 낮은 FogHeight + 높은 Falloff → 발목 높이 안개
- **독안개**: 초록/보라 색상 + Niagara 파티클 추가
- **거리 안개**: 높은 Start Distance + 낮은 Density

---

## Rain (비)
**용도**: 날씨 시스템, 폭풍, 비오는 분위기
**핵심 기법**: Niagara 파티클(빗방울) + PP Material(화면 물방울) + 머티리얼(젖은 표면)

**구현:**
```
== Niagara: 빗방울 ==
Emitter: GPU Sim, Continuous
  Spawn Rate: 500~5000 (강우량에 비례)
  Shape Location: 카메라 위 넓은 박스
  Velocity: (0, 0, -2000~-3000)  // 빠른 하강
  Size: 얇고 긴 형태 (Velocity Aligned Sprite)
  Lifetime: 0.3~0.5s
  Color: 반투명 흰색/회색
  Renderer: Sprite, Velocity Aligned

== Niagara: 물튀김 (착지) ==
별도 Emitter 또는 Event Handler
  Collision → 작은 스플래시 파티클 버스트
  Decal: 바닥에 물방울 자국

== 머티리얼: 젖은 표면 ==
비가 올 때 전역 파라미터로 Wetness 제어:
  Roughness: Lerp(BaseRoughness, 0.1, Wetness)  // 젖으면 반짝
  BaseColor: Lerp(BaseColor, BaseColor * 0.5, Wetness)  // 젖으면 어두움
  Normal: 물방울 노멀 맵 블렌딩
```

**구현 노트:**
- 빗방울은 매우 빠르므로 Velocity Aligned가 필수
- 카메라 주변에만 스폰하여 파티클 수 관리
- 물 튀김은 CPU Sim (Collision 필요)이므로 별도 Emitter

**변형:**
- **가벼운 비**: 적은 파티클 + 느린 속도
- **폭풍우**: 많은 파티클 + 바람(X축 속도) + 번개(Flash)
- **눈**: 속도 매우 느림 + Curl Noise + 큰 사이즈

---

## Snow (눈)
**용도**: 겨울 날씨, 크리스마스, 눈보라
**핵심 기법**: Niagara GPU Sim + Curl Noise + 느린 하강

**구현:**
```
Emitter: GPU Sim, Continuous
  Spawn Rate: 100~1000
  Shape Location: 카메라 위 넓은 박스

  Particle Spawn:
    - Velocity: (0, 0, -50~-200)  // 느린 하강
    - Size: Random(2, 8)
    - Rotation: Random
    - Color: White, slight transparency

  Particle Update:
    - Curl Noise Force: (Strength=50, Frequency=0.5)  // 불규칙 떠다님
    - Wind Force: 바람 방향
    - Rotation Rate: 느린 회전
    - Camera Distance Culling

  Renderer: Sprite
    - Material: Translucent, soft circle texture
    - Facing: Camera
```

**구현 노트:**
- Curl Noise가 눈의 자연스러운 떠다님의 핵심
- 눈보라: Wind Force 강하게 + X축 속도 추가 + 더 많은 파티클
- 쌓이는 눈: 별도 시스템 (Landscape 머티리얼 + Height Blend 등)

**변형:**
- **벚꽃잎**: 큰 사이즈, 강한 Curl Noise, 핑크색, 느린 회전
- **나뭇잎**: 메시 렌더러, 갈색/노란색, 바람에 크게 흔들림
- **화산재**: 회색, 위로 상승, 약한 Emissive

---

## Water (물)
**용도**: 수면, 연못, 강, 폭포
**핵심 기법**: Planar Reflection/SSR + Normal Map 패닝 + Depth Fade

**구현:**
```
== 수면 머티리얼 ==
Material Domain: Surface
Blend Mode: Translucent (깊이 있는 물) 또는 Opaque (불투명 물)

Normal (파동):
  [WaterNormal1] UV panning (0.02, 0.01)
  [WaterNormal2] UV panning (-0.01, 0.03)  // 다른 방향/속도
    → BlendAngle → Normal 출력

Color (깊이 기반):
  [DepthFade(Distance=200)]
    → Lerp(ShallowColor(청록), DeepColor(남색))
      → Base Color

Opacity (수심 기반):
  DepthFade → Lerp(0.3, 0.9)

Refraction:
  Normal * RefractionStrength → Refraction 입력
```

**구현 노트:**
- 2장의 노멀맵을 다른 방향으로 패닝하면 자연스러운 수면
- Depth Fade로 얕은 곳은 투명, 깊은 곳은 불투명
- UE5 Water System: 엔진 내장 물 시스템도 고려

**변형:**
- **폭포**: 강한 아래쪽 UV 패닝 + 물보라 파티클
- **용암**: 빨간/주황 Emissive + 느린 패닝 + 열기 왜곡
- **산성 물**: 초록 Emissive + 기포 파티클

---

## Sky (하늘)
**용도**: 낮/밤 사이클, 구름, 일몰/일출
**핵심 기법**: BP_Sky_Sphere 또는 Ultra Dynamic Sky + Directional Light 회전

**구현:**
```
기본 하늘:
  - BP_Sky_Sphere (엔진 기본)
  - Directional Light를 연결하여 태양 위치 연동
  - Cloud Speed/Opacity 파라미터

시간 변화:
  Directional Light Rotation:
    Pitch = TimeOfDay * 360 / 24  // 0~360
    SunColor: 시간대별 LUT
    SunIntensity: 낮=높음, 밤=0
```

**구현 노트:**
- Ultra Dynamic Sky (마켓플레이스)가 기본 Sky_Sphere보다 훨씬 풍부
- Volumetric Cloud: UE5 기본 제공, 3D 구름 (성능 비용 있음)
- SkyAtmosphere: 물리 기반 대기 산란

**변형:**
- **외계 하늘**: 비정상적 색상, 2개 태양, 링
- **오로라**: Niagara Ribbon + 초록/보라 색상 + 느린 흔들림
- **별 하늘**: 스카이박스 텍스처 + 깜빡이는 별 파티클
