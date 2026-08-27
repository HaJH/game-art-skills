# Integration: Asset Management, Tag Material, Niagara Data, AnimNotify, Tween

프로젝트 무관한 UE C++ ↔ VFX 통합 패턴. 클래스 이름은 설명용이며 프로젝트의 것으로 바꿔 쓴다.
프로젝트 고유 래퍼(에셋 매니저, 인터페이스 헬퍼)가 있으면 그것을 경유한다 — 그 규칙은 프로젝트
문서가 정본이다.

## asset-mgmt — DeveloperSettings + TSoftObjectPtr 에셋 관리

### Core Concept
`UDeveloperSettings` 서브클래스에 `TSoftObjectPtr`로 에셋 참조를 선언하고, 비동기 로드 후 사용한다.
에셋 경로가 코드에 박히지 않고 `DefaultGame.ini`에서 바뀐다.

### Pattern

**Settings 클래스 정의:**
```cpp
UCLASS(config=Game, defaultconfig)
class MYGAME_API UEffectSettings : public UDeveloperSettings
{
    GENERATED_BODY()
public:
    static const UEffectSettings* Get()
    {
        return GetDefault<UEffectSettings>();
    }

    UPROPERTY(config, EditAnywhere, BlueprintReadOnly, Category = "Effect")
    TSoftObjectPtr<UNiagaraSystem> DamagePopSystem;
};
```

**비동기 로드 + 콜백:**
```cpp
// BeginPlay에서 로드 요청
UAssetManager::GetStreamableManager().RequestAsyncLoad(
    UEffectSettings::Get()->DamagePopSystem.ToSoftObjectPath(),
    FStreamableDelegate::CreateUObject(this, &AEffectManager::OnEffectLoaded));

// 콜백에서 포인터 획득
void AEffectManager::OnEffectLoaded()
{
    DamagePopSystem = UEffectSettings::Get()->DamagePopSystem.Get();
}
```

**GameplayTag 기반 에셋 룩업:** 에셋을 태그로 간접 참조하는 레지스트리가 있으면 하드코딩 경로 대신
그것을 쓴다. 형태는 「태그 → `TSoftObjectPtr`」 맵을 가진 `UDeveloperSettings` 또는
`UPrimaryDataAsset`이며, 사전 로드(`PreloadAsset(Tag)`)와 동기 접근(`GetAsset<T>(Tag)`)을 분리한다.

### Pitfalls
- `TSoftObjectPtr::Get()`은 로드 완료 전에는 nullptr — 반드시 비동기 로드 후 사용
- `GetDefault<T>()`는 CDO 반환 — 인스턴스별 상태 저장 금지
- config 프로퍼티 변경은 `DefaultGame.ini`에 저장됨
- 게임플레이 경로(Tick·Notify·어빌리티)에서 `LoadSynchronous()`를 정상 경로로 쓰지 않는다 — 히치

---

## tag-material — 태그 기반 머티리얼 교체

### Core Concept
ComponentTag로 대상 메시를 지정하고, 머티리얼을 간접 참조(태그·설정)로 받아 교체하는 패턴.

### Pattern (하이라이트 컴포넌트)

**구조:**
```
UHighlightComponent (Base)
  └─ UMaterialHighlightComponent
       - HighlightSlotName: FName = "Highlight"  // 대상 태그
       - bHiddenWhenNotHighlighted: bool          // 비하이라이트 시 숨김
```

**핵심 로직:**
```cpp
void UMaterialHighlightComponent::Highlight()
{
    // 1. 머티리얼 에셋 획득 (설정 또는 태그 레지스트리)
    UMaterialInterface* HighlightMaterial = UEffectSettings::Get()->HighlightMaterial.Get();

    // 2. ComponentTag로 대상 메시 필터링
    TArray<UMeshComponent*> MeshComponents;
    GetOwner()->GetComponents<UMeshComponent>(MeshComponents);
    for (UMeshComponent* MeshComp : MeshComponents)
    {
        if (MeshComp->ComponentHasTag(HighlightSlotName))
        {
            // 3. 머티리얼 교체 (통째 교체, MID 아님)
            OriginalMaterials.Add(MeshComp, MeshComp->GetMaterial(0));
            MeshComp->SetMaterial(0, HighlightMaterial);
        }
    }
}

void UMaterialHighlightComponent::Unhighlight()
{
    // 원래 머티리얼 복원
    for (auto& [MeshComp, OrigMat] : OriginalMaterials)
    {
        MeshComp->SetMaterial(0, OrigMat);
    }
}
```

**대안: 아웃라인 (Stencil 방식):**
```cpp
// Custom Depth + Stencil Value로 PostProcess 아웃라인
PrimitiveComp->SetRenderCustomDepth(true);
PrimitiveComp->SetCustomDepthStencilValue(static_cast<int32>(HighlightType));
// EHighlightType: Normal=0, Interactable=1, Target=2, Focus=3 ...
```

### Design Decisions
- **SetMaterial vs MID**: 교체 방식은 머티리얼 전체를 바꿈. 부분 파라미터 변경이 아닌 완전한 외관 전환에 적합.
- **ComponentTag 필터**: BP에서 메시 컴포넌트에 태그를 붙여 대상 지정. 코드 수정 없이 BP에서 대상 변경 가능.
- **간접 참조**: 하드코딩 에셋 경로 대신 설정·태그 룩업으로 에셋 교체 유연성 확보.

---

## niagara-data — Niagara 배열 데이터 전달

### Core Concept
Array Data Interface를 통해 C++에서 Niagara로 구조화된 데이터를 전달하는 패턴. 다수의 이벤트를 하나의
Niagara System으로 배치 처리한다.

### Pattern (데미지 팝)

**C++ 측 데이터 전달:**
```cpp
// 데미지 발생 시 FVector4로 인코딩하여 배열에 추가
// XYZ = WorldLocation, W = Damage (음수 = Critical)
void AEffectManager::ShowDamagePop(FVector Location, float Damage, bool bCritical)
{
    const float Encoded = bCritical ? -Damage : Damage;

    TArray<FVector4> DamageList =
        UNiagaraDataInterfaceArrayFunctionLibrary::GetNiagaraArrayVector4(
            DamagePopComponent, DamageArrayName);

    DamageList.Add(FVector4(Location.X, Location.Y, Location.Z, Encoded));

    UNiagaraDataInterfaceArrayFunctionLibrary::SetNiagaraArrayVector4(
        DamagePopComponent, DamageArrayName, DamageList);
}
```

**Niagara 컴포넌트 초기화:**
```cpp
// 런타임에 컴포넌트 생성 (단일 매니저 액터)
DamagePopComponent = NewObject<UNiagaraComponent>(this);
DamagePopComponent->SetAsset(DamagePopSystem);
DamagePopComponent->bAutoActivate = false;
DamagePopComponent->RegisterComponent();
```

**Niagara 측:**
- Array DI에서 매 프레임 배열 읽기
- 각 항목을 파티클로 변환 (위치, 데미지 값)
- W값 부호로 Critical 여부 판단하여 색상/크기 분기

### Design Benefits
- N개의 데미지 팝을 1개의 Niagara System으로 처리 (드로우콜 절약)
- C++에서 복잡한 데이터를 Niagara에 직접 전달 가능
- 단일 컴포넌트 업데이트로 배치 처리

### Pitfalls
- 매 프레임 전체 배열 Get/Set — 큰 배열 시 CPU 부담
- 배열 크기 증가 관리 필요 (Niagara에서 소비 후 클리어)
- Array DI 이름이 C++과 Niagara에서 정확히 일치해야 함
- 파티클별 인덱스는 `Particles.ID.Index` — `Engine.Emitter.ExecutionIndex`는 이미터 인덱스다
  (`niagara-design.md` 「Array DI Pattern」)

---

## anim-notify — AnimNotify 기반 이펙트

### Core Concept
AnimNotify/AnimNotifyState가 액터의 구체 타입 대신 **인터페이스**를 통해 시각 효과를 제어한다.
애니메이션 타이밍과 시각 효과 구현이 분리된다.

### Pattern (진행도 전달)

**인터페이스:**
```cpp
class IAnimationCosmeticProxy
{
public:
    virtual void SetProgress(float InProgress, FName Id = NAME_None) = 0;
    virtual float GetProgress(FName Id = NAME_None) const = 0;
    virtual void SetDisplayFlag(bool bInFlag, FName Id = NAME_None) = 0;
    virtual bool GetDisplayFlag(FName Id = NAME_None) const = 0;
};
```

**AnimNotifyState (Tick에서 진행도 계산):**
```cpp
void UAnimNotifyState_CosmeticProgress::NotifyTick(
    USkeletalMeshComponent* MeshComp, UAnimSequenceBase* Animation, float FrameDeltaTime,
    const FAnimNotifyEventReference& EventReference)
{
    Elapsed += FrameDeltaTime;
    // 프로젝트에 인터페이스 헬퍼(컴포넌트 구현 탐색)가 있으면 그것을 쓴다
    if (IAnimationCosmeticProxy* Proxy = Cast<IAnimationCosmeticProxy>(MeshComp->GetOwner()))
    {
        const float Progress = FMath::Clamp(Elapsed / Duration, 0.f, 1.f);
        Proxy->SetProgress(Progress, ProgressId);
    }
}

void UAnimNotifyState_CosmeticProgress::NotifyEnd(...)
{
    Proxy->SetProgress(bRestoreAfterEnd ? 0.f : 1.f, ProgressId);
}
```

**사용 패턴:**
| NotifyState | 기능 | 전달 값 |
|-------------|------|---------|
| Progress | 0~1 진행도 | `SetProgress(float, Id)` |
| Display | Show/Hide 토글 | `SetDisplayFlag(bool, Id)` |
| Attachment | 본 장착 블렌드 | 가중치 (BlendIn/Out) |

**Id 활용:**
- 하나의 액터에서 다중 이펙트를 독립 제어
- `"Dissolve"`, `"Charge"`, `"Glow"` 등 ID로 구분
- 액터 측에서 ID에 따라 다른 시각 효과(머티리얼 파라미터·나이아가라 파라미터)에 매핑

### Design Principle
- AnimNotify는 인터페이스만 알면 됨 — 액터 구체 타입 무관
- 액터는 Proxy 구현에서 Progress/DisplayFlag를 머티리얼 파라미터, 나이아가라 등에 매핑
- 몽타주 중단 시 `NotifyEnd`가 오지 않을 수 있다 — 복원은 액터 측 안전장치도 둔다

---

## tween — Tween 컴포넌트 이징

### Core Concept
이징 함수로 Transform(위치/회전/스케일)을 부드럽게 보간하는 컴포넌트. 대상은 ComponentTag로 지정.

### Pattern

**컴포넌트 구조:**
```cpp
UCLASS()
class UTransformTweenComponent : public UActorComponent
{
    // 각 축별 독립 이징 설정
    EEasingFunc::Type LocationEasing = EEasingFunc::EaseOut;   // 또는 프로젝트 이징 enum
    EEasingFunc::Type ScaleEasing    = EEasingFunc::EaseOut;
    // ... Rotation도 동일 구조

    float EasingTime = 0.5f;
    FName TargetTag; // 대상 SceneComponent 태그
};
```

**대상 해석 (ComponentTag 기반):**
```cpp
USceneComponent* GetTarget() const
{
    const TArray<UActorComponent*> Components =
        GetOwner()->GetComponentsByTag(USceneComponent::StaticClass(), TargetTag);
    return (Components.Num() > 0)
        ? Cast<USceneComponent>(Components[0])
        : GetOwner()->GetRootComponent();
}
```

**이징 실행:**
```cpp
void SetDesiredLocation(FVector Location)
{
    PrevLocation = GetTarget()->GetComponentLocation();
    DesiredLocation = Location;
    Elapsed = 0.f;  // 리셋으로 새 트윈 시작
}

// TickComponent에서:
Elapsed += DeltaTime;
const float Alpha = FMath::Clamp(Elapsed / EasingTime, 0.f, 1.f);
const FVector Result = FMath::InterpEaseOut(PrevLocation, DesiredLocation, Alpha, 3.f);
GetTarget()->SetWorldLocation(Result);
```

`FMath::InterpEaseIn/Out/InOut`, `UKismetMathLibrary::Ease`(`EEasingFunc`)가 엔진 제공 이징이다.
Elastic·Bounce·Back이 필요하면 프로젝트 이징 라이브러리를 둔다.

### Easing Types Reference

| Category | EaseIn | EaseOut | EaseInOut |
|----------|--------|---------|-----------|
| **Linear** | 등속 | 등속 | 등속 |
| **Cubic** | 느린 시작 | 느린 도착 | 양쪽 느림 |
| **Elastic** | 탄성 시작 | 탄성 도착 | 양쪽 탄성 |
| **Bounce** | 바운스 시작 | 바운스 도착 | 양쪽 바운스 |
| **Back** | 뒤로 갔다 출발 | 지나갔다 복귀 | 양쪽 |

**일반적 용도:**
- 이동: `Cubic EaseOut` (자연스러운 감속)
- 스케일: `Elastic EaseOut` (탄성 있는 등장)
- 회전: `Cubic EaseInOut` (부드러운 전환)

### Global Speed Control
전체 트윈 속도는 설정(`UDeveloperSettings`)의 배율 하나로 조절한다 — 컴포넌트마다 시간을 고치지 않는다.

```cpp
const float FinalTime = EasingTime * UEffectSettings::Get()->GlobalTweenSpeedMultiplier;
```
