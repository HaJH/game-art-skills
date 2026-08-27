# Camera Effects

## Camera Shake (스크린 셰이크)
**용도**: 폭발 충격, 피격, 착지 충격, 지진
**핵심 기법**: UCameraShakeBase 서브클래스 + PlayCameraShake

**구현 (UE5 - Perlin Noise Shake):**
```cpp
// 1. 카메라 셰이크 클래스 (블루프린트로도 생성 가능)
UCLASS()
class UCameraShake_Explosion : public UMatineeCameraShake
{
    UCameraShake_Explosion()
    {
        OscillationDuration = 0.5f;
        OscillationBlendInTime = 0.05f;
        OscillationBlendOutTime = 0.3f;

        RotOscillation.Pitch = {5.f, 10.f};  // Min/Max 진폭
        RotOscillation.Yaw   = {3.f, 6.f};
        LocOscillation.Z     = {5.f, 15.f};  // 수직 흔들림
    }
};

// 2. 실행
APlayerController* PC = GetWorld()->GetFirstPlayerController();
PC->ClientStartCameraShake(UCameraShake_Explosion::StaticClass(), Scale);

// 3. 월드 기반 (거리 감쇠)
UGameplayStatics::PlayWorldCameraShake(
    GetWorld(),
    UCameraShake_Explosion::StaticClass(),
    EpicenterLocation,
    InnerRadius,    // 이 안에서 최대 강도
    OuterRadius,    // 이 밖에서 0
    Falloff);       // 감쇠 커브
```

**UE5 Camera Shake 타입:**
| 타입 | 특성 | 용도 |
|------|------|------|
| Matinee (Legacy) | Oscillation 파라미터 기반 | 간단한 셰이크 |
| Perlin Noise | 자연스러운 노이즈 기반 | 지속적 진동 |
| Sequence | Anim Sequence 기반 | 정밀한 카메라 동작 |

**파라미터 가이드:**
| 상황 | Duration | Amplitude | Frequency |
|------|----------|-----------|-----------|
| 가벼운 피격 | 0.1~0.2s | 2~5 | 20~30 |
| 강한 피격 | 0.3~0.5s | 5~15 | 15~25 |
| 폭발 (근거리) | 0.5~1.0s | 10~30 | 10~20 |
| 지진 (지속) | 2.0~5.0s | 3~8 | 5~10 |
| 착지 | 0.1~0.2s | 5~10 (Z만) | 15~20 |

**구현 노트:**
- Scale 파라미터로 동일 셰이크를 강도만 바꿔 재사용
- PlayWorldCameraShake로 거리 기반 감쇠 적용
- 셰이크가 겹칠 수 있으므로 동시 강도 제한 고려

**변형:**
- **방향성 셰이크**: 피격 방향으로 초기 오프셋 후 진동
- **지속 셰이크**: Duration=0 + 수동 Stop으로 제어
- **줌 셰이크**: FOV 변동 추가 (충격감 증폭)

---

## Depth of Field (피사계 심도)
**용도**: 특정 대상 포커싱, 시네마틱, 메뉴 배경 블러
**핵심 기법**: Post Process Volume의 DOF 설정 또는 Cine Camera

**구현:**
```
Post Process Volume:
  Depth of Field:
    Method: Cinematic (최고 품질) / Gaussian (가벼움)
    Focal Distance: 초점 거리 (카메라에서 피사체까지)
    Depth Blur Radius: 블러 강도 (px)
    Depth Blur Amount: 0~1

Cinematic DOF (Cine Camera Actor 사용):
    Current Focal Length: 렌즈 초점 거리 (35mm, 50mm 등)
    Current Aperture (f-stop): 1.4 (얕은 DOF) ~ 16.0 (깊은 DOF)
    Focus Settings:
      Manual Focus Distance: 수동 초점 거리
      또는 Focus Tracking: 특정 Actor 추적
```

**구현 노트:**
- Cinematic DOF가 가장 사실적 (원형 보케)
- Gaussian DOF는 가볍지만 보케 모양 없음
- 런타임 초점 변경: `CameraComp->PostProcessSettings.DepthOfFieldFocalDistance`

**변형:**
- **킬 카메라**: 적 사망 시 배경 블러 + 슬로모션
- **메뉴 배경**: 강한 블러로 게임 화면을 배경화
- **미니어처**: 틸트 시프트 (화면 상하단만 블러)

---

## Slow Motion (슬로모션)
**용도**: 스킬 발동, 결정적 순간, 타격 강조, 시간 정지
**핵심 기법**: UGameplayStatics::SetGlobalTimeDilation

**구현:**
```cpp
// 글로벌 시간 감속
UGameplayStatics::SetGlobalTimeDilation(GetWorld(), 0.1f); // 10% 속도

// 복원 (타이머 또는 딜레이)
// 주의: 타이머도 감속됨 → 실제 시간 기준 필요
GetWorld()->GetTimerManager().SetTimer(
    SlowMoHandle,
    [this]() { UGameplayStatics::SetGlobalTimeDilation(GetWorld(), 1.0f); },
    Duration * TimeDilation,  // 감속된 시간 기준
    false);

// 특정 Actor만 감속
CustomTimeDilation = 0.1f; // AActor 프로퍼티
```

**구현 노트:**
- GlobalTimeDilation은 모든 것(물리, 애니메이션, 파티클, 사운드)에 영향
- UI/입력은 영향받지 않음 (별도 처리 필요 시 CustomTimeDilation)
- 사운드 피치도 변하므로 의도적 처리 필요

**슬로모션 강도 가이드:**
| 상황 | TimeDilation | 체감 |
|------|-------------|------|
| 약간 느림 | 0.5~0.7 | 드라마틱 |
| 중간 슬로모 | 0.2~0.3 | 액션 하이라이트 |
| 강한 슬로모 | 0.05~0.1 | 결정적 순간 |
| 시간 정지 | 0.001 | 거의 멈춤 (0은 문제 유발) |

**변형:**
- **히트 스톱**: 타격 시 0.01로 2~3프레임 정지 후 복귀
- **불릿 타임**: 캐릭터만 정상 속도, 나머지 감속
- **점진적 복귀**: Lerp로 TimeDilation 서서히 1.0으로 복원

---

## Motion Blur (모션 블러)
**용도**: 속도감, 빠른 이동 표현, 시네마틱
**핵심 기법**: Post Process Volume의 Motion Blur 설정

**구현:**
```
Post Process Volume:
  Motion Blur:
    Amount: 0.0 (없음) ~ 1.0 (최대)
    Max: 최대 블러 픽셀 수 (5~10 적당)
    Per Object Max: 오브젝트별 최대 블러
```

**구현 노트:**
- 게임 장르에 따라 호불호 갈림 — 옵션으로 제공 권장
- Per-Object Motion Blur: 빠르게 움직이는 특정 오브젝트만 블러
- Radial Blur (Post Process Material): 대시/스프린트 시 방사형 블러

**변형:**
- **대시 블러**: Radial blur from center → 가장자리만 블러
- **회전 블러**: 빠른 회전 시 원형 모션 블러
- **오브젝트 블러**: 검 휘두르기 등 특정 메시에만 강한 블러

---

## FOV (시야각) 변화
**용도**: 스프린트 속도감, 스코프 줌, 스킬 발동 연출
**핵심 기법**: Camera FOV 동적 변경

**구현:**
```cpp
// FOV 변경 (부드러운 전환)
float TargetFOV = bSprinting ? 100.f : 90.f;
float CurrentFOV = CameraComp->FieldOfView;
CameraComp->SetFieldOfView(
    FMath::FInterpTo(CurrentFOV, TargetFOV, DeltaTime, InterpSpeed));
```

**FOV 가이드:**
| 상황 | FOV | 효과 |
|------|-----|------|
| 기본 | 90 | 표준 |
| 스프린트 | 95~105 | 속도감 |
| 줌/스코프 | 30~60 | 집중/망원 |
| 광각 연출 | 110~120 | 왜곡, 과장 |
| 공포/압박 | 60~75 | 좁은 시야, 불안감 |

**변형:**
- **펀치 줌**: 빠르게 FOV 줄였다 복귀 (타격 강조)
- **돌리 줌**: FOV 변화 + 카메라 이동 → 버티고 효과
