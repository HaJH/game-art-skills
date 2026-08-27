# UI Visual Effects

## Glitch (글리치)
**용도**: 사이버펑크 UI, 오류 표현, 해킹, 시스템 손상
**핵심 기법**: UV 오프셋 + 컬러 채널 분리 + 랜덤 블록 노이즈

**구현 (UMG Material):**
```
Material Domain: User Interface

채널 분리 (Chromatic Aberration):
  [Texture] Sample at UV + Offset(0.005, 0) → R채널
  [Texture] Sample at UV                    → G채널
  [Texture] Sample at UV - Offset(0.005, 0) → B채널

줄 글리치:
  Floor(UV.Y * LineCount) → Random(Time) → Step(GlitchThreshold)
    → UV.X += RandomOffset // 수평 줄 단위 UV 밀림

블록 글리치:
  Floor(UV * BlockSize) → Random(Time) → Step(BlockThreshold)
    → UV += RandomOffset // 사각형 블록 단위 UV 밀림
```

**구현 노트:**
- 글리치는 간헐적으로 발생해야 자연스러움 (매 프레임 X)
- Time에 Floor(Time * FlickerSpeed) 사용으로 불연속적 변화
- GlitchThreshold가 높을수록 덜 발생 (0.95 = 5% 확률)

**변형:**
- **스캔라인 글리치**: 수평선 단위 밀림만
- **디지털 글리치**: 블록 단위 + 색상 반전
- **VHS 효과**: 수직 흔들림 + 노이즈 + 채널 분리

---

## Screen Transition (화면 전환)
**용도**: 씬 전환, 페이드 인/아웃, 와이프, 디졸브 전환
**핵심 기법**: 전체 화면 위젯 + 머티리얼 애니메이션 또는 위젯 애니메이션

**구현 (UMG Widget Animation):**
```
전체화면 Image 위젯:
  - Black/White brush
  - Render Opacity: 0 → 1 (페이드 인)
  - Play Animation → Reverse (페이드 아웃)

머티리얼 기반 전환:
  Material Domain: User Interface

  원형 와이프:
    Distance(UV, Center) → Step(Progress)
      → Opacity (Progress 0→1: 열림, 1→0: 닫힘)

  노이즈 디졸브:
    [NoiseTexture] → Step(Progress) → Opacity
```

**구현 노트:**
- 위젯 애니메이션이 가장 간단 (UMG 에디터에서 키프레이밍)
- 머티리얼 기반은 더 화려한 전환 가능 (원형, 대각선, 노이즈 등)
- Level Streaming과 연동 시 로딩 화면으로 활용

**변형:**
- **원형 와이프**: 중앙에서 열림/닫힘 (레트로 스타일)
- **수평 와이프**: 좌→우 커튼식 전환
- **다이아몬드**: 마름모 형태 전환
- **디졸브**: 노이즈 기반 불규칙 전환

---

## Progress Bar Effects (프로그레스 바)
**용도**: 체력바, 경험치바, 로딩바, 스킬 쿨타임
**핵심 기법**: UMG Material + 진행도 파라미터 + 시각 효과

**구현 (머티리얼 기반 체력바):**
```
Material Domain: User Interface

기본 바:
  UV.X → Step(Progress) → FillMask

색상 변화:
  Progress → Lerp(Red, Green)  // 체력 낮으면 빨강

엣지 글로우:
  Abs(UV.X - Progress) < EdgeWidth → EdgeColor * Glow

데미지 표시 (딜레이 바):
  UV.X → Step(DelayedProgress) → DelayFillMask
  DelayedProgress는 실제 Progress보다 느리게 감소
  FillMask - DelayFillMask → DamagePortion (빨간색)
```

**구현 노트:**
- 딜레이 바(흰색/빨간색이 천천히 줄어드는 것)가 데미지 가시성에 중요
- C++에서 MID 파라미터로 Progress, DelayedProgress 제어
- 위젯 애니메이션으로 피격 시 바 흔들림 효과 추가

**변형:**
- **충전 바**: 안쪽에서 발광 패닝 효과
- **분할 바**: 일정 간격으로 구분선 (스태미나 셀)
- **원형 바**: Atan2(UV) 기반 원형 진행도 (쿨타임)

---

## Damage Number (데미지 숫자)
**용도**: RPG 데미지 표시, 경험치 획득, 스코어 표시
**핵심 기법**: Niagara Text Rendering 또는 UMG 위젯 + 3D→2D 투영

**구현 방법 1 (Niagara — HB 프로젝트 사용):**
```
ArenaEffectManager 패턴:
  - FVector4 배열로 (위치XYZ, 데미지값) 전달
  - W값 부호로 일반/크리티컬 구분
  - Niagara에서 숫자 렌더링 + 상승 + 페이드
  (/game-art:vfx-material-advisor niagara-data 참조)
```

**구현 방법 2 (UMG Widget):**
```cpp
// 위젯 생성 + 3D→2D 투영
auto* Widget = CreateWidget<UDamageNumberWidget>(PC);
Widget->SetDamageText(DamageAmount, bCritical);
Widget->AddToViewport();

// 월드 위치 → 스크린 위치 변환
FVector2D ScreenPos;
UGameplayStatics::ProjectWorldToScreen(PC, WorldLocation, ScreenPos);
Widget->SetPositionInViewport(ScreenPos);

// 위젯 애니메이션: 위로 상승 + 페이드아웃
```

**구현 노트:**
- Niagara 방식: GPU 효율적, 대량 처리, 하지만 텍스트 렌더링 복잡
- UMG 방식: 구현 쉬움, 폰트 자유, 하지만 많은 위젯은 CPU 부담
- HB 프로젝트는 Niagara Array DI 방식 사용 중

**변형:**
- **크리티컬**: 큰 크기 + 빨간색/금색 + 바운스 애니메이션
- **힐**: 초록색 + 위로 상승
- **상태이상**: 아이콘 + 텍스트 조합

---

## Button Feedback (버튼 피드백)
**용도**: 호버, 클릭, 비활성화, 선택 상태 시각적 반응
**핵심 기법**: UMG Widget Animation + Material Parameter

**구현:**
```
호버 효과:
  - Scale: 1.0 → 1.05 (약간 확대)
  - Color: Tint 밝게
  - Glow: 외곽 글로우 추가

클릭 효과:
  - Scale: 1.0 → 0.95 → 1.0 (눌림 + 복귀)
  - Flash: 짧은 밝은 플래시
  - Ripple: 클릭 지점에서 동심원 확산

비활성화:
  - Desaturation: 채도 낮추기
  - Opacity: 0.5
  - Tint: 회색
```

**구현 노트:**
- UMG Widget Animation으로 키프레이밍이 가장 간편
- Render Transform Scale/Translation으로 부드러운 전환
- C++ 이벤트(OnHovered, OnClicked 등)에 애니메이션 바인딩
