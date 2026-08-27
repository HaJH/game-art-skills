# Decal Effects

## Ground Crack (바닥 균열)
**용도**: 강력한 착지, 지면 공격, 지진, 보스 스킬
**핵심 기법**: Deferred Decal + 균열 텍스처 + Emissive + 시간 기반 확장

**구현:**
```
Material Domain: Deferred Decal
Blend Mode: Translucent
Decal Blend Mode: DBuffer Translucent Color, Normal, Roughness

노드 구조:
  [CrackTexture] (R=균열 마스크, G=깊이/AO)
    UV = WorldPosition.XY * Scale

  균열 확장 (시간 기반):
    Distance(WorldPos, ImpactPoint) → Step(CurrentRadius)
      → CrackMask * DistanceMask

  Emissive (열기/마법):
    CrackMask → Multiply(EdgeGlow * EmissiveColor)

출력:
  Base Color: DarkenedGroundColor * CrackMask
  Normal: CrackNormalMap * CrackMask
  Roughness: Lerp(GroundRoughness, 0.1, CrackMask)  // 균열 안은 매끈
  Emissive: EdgeGlow (선택적)
  Opacity: CrackMask
```

**C++ 스폰:**
```cpp
UDecalComponent* Decal = UGameplayStatics::SpawnDecalAtLocation(
    GetWorld(),
    CrackMaterial,
    FVector(200.f, 200.f, 200.f),  // Decal Size
    ImpactLocation,
    FRotator(-90.f, 0.f, RandomYaw));  // 바닥 투영

// MID로 파라미터 제어
auto* MID = Decal->CreateDynamicMaterialInstance();
MID->SetVectorParameterValue("ImpactPoint", ImpactLocation);
MID->SetScalarParameterValue("Radius", 0.f);  // 시작: 0

// 타이머로 반경 증가
// Radius를 0 → MaxRadius로 서서히 증가
```

**구현 노트:**
- Decal은 바닥 투영이므로 Rotation -90 (아래 방향)
- DBuffer Decal이 GBuffer Decal보다 라이팅 결과가 정확
- Random Yaw로 매번 다른 방향의 균열

**변형:**
- **용암 균열**: 강한 오렌지 Emissive + 노이즈 애니메이션
- **얼음 균열**: 파란 반투명 + 높은 Specular
- **마법 균열**: 룬 패턴 텍스처 + 보라 Emissive

---

## Blood/Impact Mark (혈흔/충격 자국)
**용도**: 전투 흔적, 총알 자국, 혈흔, 화학물질
**핵심 기법**: Deferred Decal + 랜덤 텍스처 선택 + 시간 기반 페이드

**구현:**
```
Material:
  [BloodTexture] (여러 변형 중 랜덤)
    → Opacity (시간에 따라 페이드아웃)

  Base Color: 어두운 빨강
  Roughness: 0.8 (젖은 느낌이면 0.2)
  Normal: 약간의 깊이감
```

**스폰 패턴:**
```cpp
// 히트 위치에 데칼 스폰
auto* Decal = UGameplayStatics::SpawnDecalAtLocation(
    GetWorld(), BloodMaterials[FMath::RandRange(0, NumVariants - 1)],
    FVector(Size), HitLocation, HitNormal.Rotation());

// 일정 시간 후 페이드아웃
Decal->SetFadeScreenSize(0.001f);
Decal->SetFadeOut(FadeDelay, FadeDuration);
```

**구현 노트:**
- 3~5개 변형 텍스처로 반복감 감소
- `SetFadeOut`으로 자동 페이드아웃 + 파괴
- 최대 동시 데칼 수 제한 (Pool 또는 오래된 것 제거)

**변형:**
- **총알 구멍**: 작은 원형 + 크랙 패턴, 표면 머티리얼에 따라 다른 텍스처
- **화학물질**: 초록/노랑, 천천히 확산 (UV 스케일 애니메이션)
- **물 웅덩이**: 높은 Specular + 반사 + 약간의 Normal

---

## Magic Circle (마법진)
**용도**: 스킬 범위 표시, 소환진, 버프/디버프 영역, 텔레포트 지점
**핵심 기법**: Deferred Decal + 회전 + 다중 레이어 + Emissive

**구현:**
```
Material:
  레이어 1 - 외부 원:
    [CircleTexture] UV * OuterScale
      → Rotate(Time * RotateSpeed)
        → Emissive * OuterColor

  레이어 2 - 내부 룬:
    [RuneTexture] UV * InnerScale
      → Rotate(Time * -RotateSpeed * 0.5)  // 반대 방향, 다른 속도
        → Emissive * InnerColor

  레이어 3 - 기호:
    [SymbolTexture] (고정, 회전 없음)
      → Emissive * SymbolColor

  합성:
    Layer1 + Layer2 + Layer3 → Emissive Color
    Max(Layer1, Layer2, Layer3) → Opacity
```

**구현 노트:**
- 다중 레이어의 서로 다른 속도/방향 회전이 풍성한 느낌의 핵심
- Additive 합성으로 레이어가 겹치면 밝아지는 효과
- 스케일 애니메이션: 0 → 1 (등장), 1 → 0 (소멸)

**변형:**
- **충전 마법진**: 시간에 따라 내부 원이 차오르는 효과
- **소환진**: 파티클과 조합 (원 위에서 빛줄기 + 파티클 상승)
- **범위 표시**: 단순 원형, 반투명, 적/아군 색상 구분

---

## Footprint (발자국)
**용도**: 눈/모래/진흙 위 발자국, 캐릭터 이동 흔적
**핵심 기법**: AnimNotify + SpawnDecalAtLocation + 발 본 위치

**구현:**
```cpp
// AnimNotify에서 발 본 위치 획득
void UAnimNotify_Footprint::Notify(USkeletalMeshComponent* MeshComp, ...)
{
    FVector FootLocation = MeshComp->GetSocketLocation(FootBoneName);

    // 라인트레이스로 지면 확인
    FHitResult Hit;
    GetWorld()->LineTraceSingleByChannel(
        Hit, FootLocation, FootLocation + FVector(0, 0, -50),
        ECC_Visibility);

    if (Hit.bBlockingHit)
    {
        auto* Decal = UGameplayStatics::SpawnDecalAtLocation(
            GetWorld(), FootprintMaterial,
            FVector(20.f, 30.f, 20.f),
            Hit.Location, Hit.Normal.Rotation());

        Decal->SetFadeOut(5.f, 2.f);  // 5초 후 2초에 걸쳐 페이드
    }
}
```

**구현 노트:**
- 좌/우 발 구분: 각각 다른 AnimNotify 또는 미러 UV
- Physical Material에 따라 다른 발자국 텍스처 선택
- 눈 위 발자국: Normal 채널로 깊이감 표현

**변형:**
- **젖은 발자국**: 물에서 나온 후 점점 옅어지는 발자국
- **불 발자국**: Emissive + 시간에 따라 소멸
- **독 발자국**: 초록색 + 퍼지는 효과

---

## Area Indicator (영역 표시기)
**용도**: AoE 스킬 범위, 위험 지역, 인터랙션 영역
**핵심 기법**: Deferred Decal + 원형/사각형 마스크 + 애니메이션

**구현:**
```
Material:
  원형 범위:
    Distance(UV, 0.5) → Step(Radius)
      → Border: Abs(Distance - Radius) < BorderWidth

  충전 표시:
    Distance(UV, 0.5) → Step(FillProgress * Radius)
      → 내부: FillColor * FillAlpha
      → 테두리: BorderColor

  출력:
    Emissive: BorderColor * Border + FillColor * Fill
    Opacity: Border + Fill * 0.3 (내부는 반투명)
```

**구현 노트:**
- 데칼 크기로 범위 제어 (머티리얼 수정 없이)
- FillProgress (0~1)로 충전 진행도 표현
- 적/아군: 빨강/파랑 색상 구분

**변형:**
- **직선 범위**: 사각형 마스크, 방향 표시 화살표
- **콘 범위**: Atan2 기반 각도 마스크
- **도넛 범위**: 내부 원 제외 (최소/최대 반경)