# Material Design: Master, Function, Instance, Parameter, Domain, Blend

## master — Master Material 구조

### Core Concept
Master Material은 셰이더 변형(permutation)의 루트. 모든 Material Instance가 공유하는 노드 그래프를 정의하며, Static Switch Parameter로 기능을 켜고 끈다.

### Structure Strategy

**계층 설계:**
```
M_Master_Character
  ├─ MI_Character_Base          (공통 파라미터 기본값)
  │   ├─ MI_Character_Hero      (히어로 전용 오버라이드)
  │   └─ MI_Character_Enemy     (적 전용 오버라이드)
  └─ MI_Character_Dissolve      (Static Switch: bUseDissolve = true)
```

**핵심 원칙:**
- **새 요구사항으로 기존 마스터를 늘리지 않는다** — 공통은 MF로 빼고 새 마스터가 그것을 호출한다
- Static Switch Parameter로 **한 마스터 안의** 기능 분기 (컴파일 타임, 런타임 비용 없음)
- 공통 연산은 Material Function으로 추출
- Quality Switch로 LOD별 복잡도 분리

**확장 대신 추출·구성**

새 사용처가 생겼다고 기존 마스터에 스위치와 파라미터를 더하는 것은, 클래스 하나를 요구사항마다
불려 쓰는 것과 같은 실수다. 공통 로직을 MF로 추출하고 새 사용처는 **자기 마스터**를 갖는다.

- 마스터가 갈라지는 기준은 **파라미터 집합**이다. 같은 룩을 값만 바꿔 쓰면 같은 마스터 + MI,
  파라미터 구성 자체가 다르면 다른 마스터.
- "마스터 수 최소화"는 목표가 아니다. 얇은 마스터 둘이 안 쓰는 조합까지 안고 가는 마스터 하나보다
  싸다.
- 증상: MI 편집기에서 이 인스턴스와 무관한 파라미터 그룹이 절반을 넘는다 / 스위치 하나를 켜면
  다른 스위치들이 의미를 잃는다 / 순열 수가 사용처 수보다 빠르게 는다.

**Master Material 분류 기준:**
| 카테고리 | Master | 용도 |
|----------|--------|------|
| Character | M_Master_Character | 캐릭터 스킨, 장비 |
| Environment | M_Master_Environment | 배경 오브젝트, 지형 |
| VFX | M_Master_VFX | 파티클, 이펙트 전용 |
| UI | M_Master_UI | HUD, 위젯 오버레이 |
| PostProcess | M_Master_PP | 포스트프로세스 볼륨 |

**Static Switch 사용 패턴:**
```
[StaticSwitchParameter: bUseEmissive]
  True  → EmissiveColor * EmissivePower → Emissive
  False → (0,0,0) → Emissive
```
- Static Switch는 런타임 분기가 아님 — 컴파일 시 불필요한 경로 제거
- Material Instance에서 체크박스로 토글

### Pitfalls
- Master Material에 모든 기능을 넣으면 셰이더 컴파일 조합 폭발
- 런타임 변경이 필요한 분기에 Static Switch 사용 불가 → Dynamic Branch 또는 Lerp
- Master Material 변경 시 모든 MI 리컴파일 필요

---

## function — Material Function

### Core Concept
Material Function(MF)은 재사용 가능한 노드 서브그래프. 여러 Material에서 공유하며, 수정 시 참조하는 모든 머티리얼에 반영된다.

### Design Guidelines

**명명 규칙:** `MF_<Category>_<Name>` (예: `MF_UV_Panner`, `MF_Effect_Fresnel`)

**적합한 용도:**
- UV 조작 (Panner, Rotator, Tiling, Distortion)
- 공통 수학 연산 (Fresnel, Remap, SmoothStep)
- 채널 팩킹/언팩킹
- 노이즈/패턴 생성기
- 둘 이상의 마스터가 공유하는 형태·마스크 계산

**경계 — 형태는 MF, 색은 마스터.** MF는 마스크와 좌표를 내보내고 색 합성은 마스터가 한다.
그래야 다른 마스터가 같은 형태를 쓰면서 다른 색 체계를 가진다.

**Material Layer (ML) vs Material Function:**
| 항목 | MF | ML |
|------|----|----|
| 용도 | 유틸리티 연산 | 전체 표면 정의 |
| 출력 | 단일/다중 값 | Material Attributes |
| 블렌딩 | 수동 | Material Layer Blend로 자동 |
| 복잡도 | 낮음 | 높음 |

### Pattern
```
MF_UV_FlipbookAnimation:
  Input: UV, Rows, Columns, Speed
  → Divide UV by (Rows, Columns)
  → Add Time * Speed offset
  → Output: Animated UV
```

### Pitfalls
- **MF 내부에 파라미터를 두지 않는다** — MF 안의 Scalar/Vector/StaticSwitch 파라미터는 이름으로
  공유되어, 같은 MF를 한 머티리얼에서 두 번 호출하면 두 호출의 값이 함께 움직인다.
  `FunctionInput`으로 받고 파라미터는 마스터에 둔다. 스위치도 `StaticBoolParameter`가 아니라
  StaticBool 타입 `FunctionInput`으로 받는다.
- MF 내부에 TextureSample 하드코딩 금지 → TextureObject를 Input으로 받기
- 깊은 MF 중첩은 디버깅 어려움 — 2단계 이하 권장
- MF를 수정하면 참조하는 모든 머티리얼 리컴파일 트리거

---

## instance — Material Instance 계층

### Core Concept
Material Instance(MI)는 부모 머티리얼의 파라미터만 오버라이드. 셰이더 리컴파일 없이 외관을 변경한다.

### Design Guidelines

**계층 깊이:** 최대 3단계 권장 (Master → Base → Variant)

**Material Instance Dynamic (MID):**
```cpp
// 런타임에 파라미터 변경이 필요할 때만 MID 생성
UMaterialInstanceDynamic* MID = UMaterialInstanceDynamic::Create(ParentMI, this);
MeshComp->SetMaterial(SlotIndex, MID);
MID->SetScalarParameterValue("Opacity", 0.5f);
```

**MI vs MID 선택:**
| 상황 | 선택 | 이유 |
|------|------|------|
| 에디터에서 고정 변형 | MI (에셋) | 리컴파일 없음, 에디터 프리뷰 |
| 런타임 파라미터 애니메이션 | MID | C++/BP에서 실시간 변경 |
| 다수 인스턴스 동일 외관 | MI (에셋) 공유 | 메모리/드로우콜 절약 |
| 인스턴스별 다른 외관 | MID per instance | 개별 파라미터 제어 |

### Pitfalls
- MID를 매 프레임 생성하지 않기 — BeginPlay에서 1회 생성, 캐싱
- MID는 GC 대상 — UPROPERTY로 참조 유지 필요
- MI 계층이 깊으면 어떤 단계에서 오버라이드했는지 추적 어려움

---

## parameter — 파라미터 설계

### Core Concept
파라미터는 Material Instance에서 오버라이드할 수 있는 값. 타입별 특성과 성능 영향이 다르다.

### Parameter Types

| 타입 | 런타임 변경 | 용도 |
|------|------------|------|
| Scalar | MID로 가능 | 강도, 속도, 진행도, 투명도 |
| Vector | MID로 가능 | 색상, UV 오프셋, 방향 |
| Texture | MID로 가능 | 텍스처 교체 |
| Static Switch | MI에서만 (컴파일 시) | 기능 토글 (디졸브, 이미시브 등) |
| Static Component Mask | MI에서만 | 채널 선택 (R/G/B/A) |

**파라미터 그룹화:**
```
Group: "Base"
  - BaseColor (Texture)
  - Tint (Vector, default: white)
  - Roughness (Scalar, 0-1)

Group: "Effect"
  - EmissiveColor (Vector)
  - EmissivePower (Scalar, 0-100)
  - DissolveProgress (Scalar, 0-1)

Group: "UV"
  - Tiling (Vector2, default: 1,1)
  - PanSpeed (Vector2)
```

### Naming Convention
- `PascalCase` 사용 (UE 에디터 표시명과 일치)
- 접두사로 타입 힌트: `bUseDissolve` (Switch), `Color_Emissive` (Vector)
- 범위가 명확한 이름: `DissolveProgress` (0~1), `EmissivePower` (강도)

### Pitfalls
- Texture 파라미터에 Default 텍스처 미설정 시 검은 화면
- Static Switch 변경 시 별도 셰이더 컴파일 → 런타임 토글 불가
- Vector 파라미터를 Color로 쓸 때 sRGB 감마 주의

---

## domain — Material Domain

### Domain Types

| Domain | 용도 | 출력 |
|--------|------|------|
| **Surface** | 일반 3D 오브젝트 | BaseColor, Metallic, Roughness, Normal, Emissive |
| **Deferred Decal** | 데칼 투영 | 위와 동일 (투영 기반) |
| **Light Function** | 라이트 쿠키/패턴 | 단일 밝기 값 |
| **Volume** | 볼류메트릭 안개/구름 | Albedo, Extinction |
| **Post Process** | 화면 후처리 | Emissive (= 최종 색상) |
| **User Interface** | UMG 위젯 | BaseColor + Opacity |

### Selection Guide
```
3D 오브젝트 표면? → Surface
바닥/벽에 투영? → Deferred Decal
라이트 패턴? → Light Function
안개/구름? → Volume
화면 전체 효과? → Post Process
UI 위젯? → User Interface
```

---

## blend — Blend Mode 선택

### Blend Mode Comparison

| Mode | 투명도 | 라이팅 | Depth Write | 정렬 비용 | 용도 |
|------|--------|--------|-------------|-----------|------|
| **Opaque** | 없음 | 전체 | O | 없음 | 일반 오브젝트 |
| **Masked** | 1-bit | 전체 | O | 없음 | 나뭇잎, 헤어, 그릴 |
| **Translucent** | 연속 | 제한적 | X | 높음 | 유리, 물, 이펙트 |
| **Additive** | 연속 | 없음 | X | 중간 | 불꽃, 글로우, 마법 |
| **Modulate** | 연속 | 없음 | X | 중간 | 그림자, 얼룩 |
| **AlphaComposite** | Pre-multiplied | 제한적 | X | 높음 | UI, 정확한 알파 |

### Selection Flowchart
```
투명도 필요?
  No  → Opaque
  Yes → 부분 투명(구멍)?
         Yes → Masked (Opacity Mask)
         No  → 빛나는 효과?
                Yes → Additive
                No  → 어두운 효과?
                       Yes → Modulate
                       No  → Translucent
```

### Performance Ranking (best → worst)
1. Opaque — GBuffer 1회 기록, 정렬 불필요
2. Masked — Opaque + 알파 테스트 (약간의 추가 비용)
3. Additive — 정렬 불필요 (순서 무관), 오버드로우 주의
4. Translucent — 정렬 필요, 라이팅 제한, 오버드로우 심각

### Pitfalls
- Translucent는 반투명 오브젝트 정렬 문제 발생 가능
- Masked의 Opacity Mask Clip Value 기본 0.333 — 필요시 조정
- Additive는 밝은 배경에서 보이지 않음 (검정 = 투명)
- Modulate는 어두운 배경에서 보이지 않음 (흰색 = 투명)
