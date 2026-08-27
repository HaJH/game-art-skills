# Post-Process Effects

## Bloom (블룸 / 글로우)
**용도**: 밝은 광원 확산, 마법 효과 강조, 드리미 분위기
**핵심 기법**: HDR Emissive (값 > 1) + Post Process Volume Bloom 설정

**구현:**
```
Post Process Volume 설정:
  Bloom:
    Intensity: 1.0~5.0 (기본 1.0)
    Threshold: 1.0 (이 밝기 이상만 블룸)
    Size Scale: 기본 크기 배율

머티리얼 측:
  EmissiveColor * Intensity (Intensity > 1 → 블룸 유발)
  예: (1.0, 0.5, 0.0) * 10.0 = 강한 오렌지 글로우
```

**구현 노트:**
- 블룸은 HDR 값에서 Threshold 이상인 픽셀에 적용
- Intensity를 높이면 번지는 범위 증가, Threshold를 낮추면 더 많은 영역에 적용
- Convolution Bloom: 더 사실적이지만 비싼 블룸 (렌즈 더트 등)

**변형:**
- **렌즈 더트**: Dirt Mask 텍스처로 렌즈 오염 효과
- **스타 블룸**: 십자/별 모양 글레어 (Post Process Material로)
- **색수차 블룸**: 채널별 블룸 오프셋 → 무지개 가장자리

---

## Vignette (비네팅)
**용도**: 화면 가장자리 어둡게, 집중 유도, 공포/긴장 분위기
**핵심 기법**: Post Process Volume의 Vignette Intensity

**구현:**
```
Post Process Volume:
  Vignette:
    Intensity: 0.0 (없음) ~ 1.0 (강함)

커스텀 비네팅 (Post Process Material):
  ScreenPosition → Distance from center
    → Smoothstep(InnerRadius, OuterRadius)
      → Lerp(SceneColor, VignetteColor)
```

**구현 노트:**
- 기본 비네팅은 원형 — 커스텀이 필요하면 PP Material
- 비네팅 색상을 검정 대신 빨강으로 바꾸면 피격 효과

**변형:**
- **피격 비네팅**: 빨간색, 체력에 비례하여 강도 증가
- **독/상태이상**: 초록/보라색 비네팅
- **스코프**: 원형 마스크 + 강한 비네팅 → 스나이퍼 스코프

---

## Damage Flash (피격 효과)
**용도**: 피격 순간의 시각 피드백, 화면 빨갛게 깜빡
**핵심 기법**: Post Process Material + 빨간 오버레이 + 시간 기반 감쇠

**구현 (Post Process Material):**
```
Material Domain: Post Process
Blendable Location: After Tonemapping

[SceneTexture: PostProcessInput0] // 현재 화면
[DamageIntensity] // Scalar Parameter, C++에서 제어 (0~1)

SceneColor → Lerp(SceneColor, Red, DamageIntensity * VignetteMask)
  → Emissive Color

비네팅 마스크:
  ScreenPosition → Distance from center → Smoothstep
```

**C++ 연동:**
```cpp
// 피격 시
DamagePostProcessMID->SetScalarParameterValue("DamageIntensity", 1.0f);

// 매 프레임 감쇠
float Current = ...;
Current = FMath::FInterpTo(Current, 0.0f, DeltaTime, DecaySpeed);
DamagePostProcessMID->SetScalarParameterValue("DamageIntensity", Current);
```

**변형:**
- **방향 표시**: 화면의 특정 방향만 빨갛게 (피격 방향)
- **크리티컬**: 더 강한 빨강 + 짧은 화이트 플래시
- **체력 낮을 때**: 지속적 약한 비네팅 + 심장박동 펄스

---

## Color Grading (컬러 그레이딩)
**용도**: 분위기 전환, 회상 장면, 상태이상, 시간대 표현
**핵심 기법**: Post Process Volume의 Color Grading 또는 LUT 텍스처

**구현:**
```
Post Process Volume - Color Grading:
  Global:
    - Saturation: 채도 (0=흑백, 1=원본, >1=과포화)
    - Contrast: 대비
    - Gamma: 감마 보정
    - Gain: 밝기 증폭

  Shadows/Midtones/Highlights:
    - 각 톤 영역별 색조 조정

LUT 방식:
  - 256x16 LUT 텍스처 생성 (Photoshop/DaVinci Resolve)
  - Color Grading LUT 슬롯에 할당
  - LUT Intensity: 0~1 블렌드
```

**구현 노트:**
- LUT 텍스처는 sRGB Off, 무압축(BC7 또는 No Compression)
- 상황별 LUT 전환: Post Process Volume 블렌딩으로 자연스럽게
- 런타임 LUT 교체: `PostProcessComp->Settings.ColorGradingLUT`

**변형:**
- **흑백**: Saturation = 0, Contrast 약간 증가
- **세피아**: 낮은 채도 + 갈색 Color Offset
- **독/상태이상**: 녹색 틴트 + 낮은 채도
- **회상**: 높은 Bloom + 낮은 채도 + 따뜻한 톤

---

## Outline (아웃라인)
**용도**: 오브젝트 강조, 선택 표시, 스타일라이즈드 렌더링
**핵심 기법**: Custom Depth/Stencil + Post Process Material Edge Detection

**구현 (Custom Stencil 방식 — HB 프로젝트 사용):**
```
오브젝트 측:
  PrimitiveComponent->SetRenderCustomDepth(true);
  PrimitiveComponent->SetCustomDepthStencilValue(StencilValue);

Post Process Material:
  [SceneTexture: CustomStencil] → Sample 주변 4~8픽셀
    → 현재 픽셀과 비교 → 차이 있으면 Edge
      → Edge에 OutlineColor 적용
```

**Stencil Value 활용 (HB 프로젝트):**
```
Normal = 0, Interactable = 1, ToDo = 2, Target = 3, Focus = 4
→ 값에 따라 다른 색상 아웃라인
```

**대안: Sobel Edge Detection:**
```
SceneTexture: SceneDepth → Sobel 필터 (상하좌우 깊이 차이)
SceneTexture: WorldNormal → Sobel 필터 (법선 차이)
  → Combine → Edge mask → Outline color
```

**변형:**
- **두께 제어**: 샘플링 오프셋 거리로 두께 조절
- **거리 기반**: 먼 오브젝트는 얇은 아웃라인
- **내부 라인**: Normal 기반 엣지로 내부 선도 표현

---

## Screen Distortion (화면 왜곡)
**용도**: 폭발 충격, 텔레포트, 시공간 왜곡, 수중
**핵심 기법**: Post Process Material + SceneTexture UV Offset

**구현:**
```
Material Domain: Post Process

[SceneTexture: PostProcessInput0]
  UV = ScreenPosition + DistortionOffset

DistortionOffset:
  [Noise Texture] panning over time
    → Multiply(DistortionStrength * Mask)

Mask (화면 중앙에서 효과):
  ScreenPosition → Radial gradient → 1 - Saturate
```

**변형:**
- **수중**: 느린 Sine 기반 UV 왜곡 + 파란 틴트
- **취함/어지러움**: 강한 왜곡 + 이중 이미지 (UV 오프셋 2회)
- **충격파**: 시간에 따라 반지름 증가하는 원형 왜곡