# Mesh / Vertex Effects

## Vertex Offset Animation (버텍스 오프셋)
**용도**: 바람에 흔들리는 풀/나무, 깃발, 호흡 움직임, 물결
**핵심 기법**: World Position Offset 출력에 Sine/Noise 기반 오프셋

**구현:**
```
Material - World Position Offset:

바람 흔들림 (식물):
  [AbsoluteWorldPosition] → Mask(XY)
    → Add(Time * WindSpeed)
      → Sine
        → Multiply(Amplitude * VertexColor.R)  // R=흔들림 가중치
          → Append(XY offset, 0)
            → World Position Offset

VertexColor 활용:
  R = 흔들림 강도 (뿌리=0, 끝=1)
  G = Phase offset (인접 오브젝트와 다른 타이밍)
```

**구현 노트:**
- VertexColor를 마스크로 써서 뿌리는 고정, 끝만 흔들림
- SimpleGrassWind MF: 엔진 내장 풀 바람 함수 활용 가능
- `r.WPO.DisableForInstances` 로 인스턴스 메시에서 WPO 비활성화 가능

**변형:**
- **호흡**: Sine(Time * 0.5) * SmallAmount → Scale Y축
- **물결**: WorldPos.XY 기반 Sine으로 수면 파동
- **충격 반응**: 충격점과의 거리 기반 일시적 오프셋 (히트 리액션)

---

## Morph Target (모프 타겟 / Blend Shape)
**용도**: 표정 변화, 근육 변형, 데미지 변형, 풍선 팽창
**핵심 기법**: Skeletal Mesh의 Morph Target + SetMorphTarget

**구현:**
```cpp
// C++에서 모프 타겟 제어
SkeletalMeshComp->SetMorphTarget("Smile", BlendWeight);  // 0~1
SkeletalMeshComp->SetMorphTarget("Damage_Head", DamageAmount);

// 애니메이션에서 자동 구동:
// AnimSequence의 Curve로 모프 타겟 값을 키프레이밍
// Curve 이름 = Morph Target 이름이면 자동 연결
```

**구현 노트:**
- 모프 타겟은 DCC(Maya/Blender)에서 생성하여 FBX로 임포트
- 머티리얼에서 모프 타겟에 접근 불가 — C++/BP에서 MID 파라미터로 연동
- GPU Morph Target: 대량 버텍스 시 GPU 가속 (프로젝트 설정)

**변형:**
- **데미지 변형**: 체력에 비례하여 찌그러짐 모프
- **근육**: 애니메이션 커브 연동, 힘 쓸 때 근육 팽창
- **캐릭터 커스터마이즈**: 체형/얼굴 슬라이더

---

## Mesh Deformation (메시 변형)
**용도**: 충격 찌그러짐, 부풀어오름, 녹아내림, 흡수
**핵심 기법**: World Position Offset + Normal 방향 확장/수축

**구현:**
```
팽창/수축:
  [VertexNormalWS] → Multiply(DeformAmount)
    → World Position Offset

  DeformAmount 제어:
    시간 기반: Sine(Time) * Amplitude
    범위 기반: Distance(VertexPos, DeformCenter) → Mask → Amount
    텍스처 기반: DeformMap texture → Amount per vertex
```

**구현 노트:**
- Normal 방향 오프셋 = 오브젝트가 균일하게 팽창
- 한 방향만 오프셋 = 찌그러짐/늘어남
- 음수 오프셋 = 수축/함몰

**변형:**
- **펄스 팽창**: Sine으로 주기적 팽창/수축 (심장, 슬라임)
- **충격 변형**: 충격점 기반 노멀 방향 밀어냄 → 시간에 따라 복원
- **녹아내림**: WorldPosition.Z 기반으로 아래쪽 버텍스를 아래로 밀기

---

## Vertex Color Painting (버텍스 컬러 활용)
**용도**: 메시 영역별 머티리얼 블렌딩, 풍화 마스크, 눈 덮임, 이끼
**핵심 기법**: VertexColor 노드를 마스크로 사용

**구현:**
```
Material:
  [VertexColor] R채널 → 마스크

  텍스처 블렌딩:
    Lerp(Texture_Base, Texture_Snow, VertexColor.R)
      → Base Color

  Roughness 변화:
    Lerp(Roughness_Base, Roughness_Snow, VertexColor.R)
      → Roughness
```

**채널 활용 패턴:**
```
R = 블렌드 마스크 1 (눈, 이끼 등)
G = 블렌드 마스크 2 (풍화, 더러움)
B = AO / 깊이 마스크
A = 버텍스 애니메이션 가중치
```

**구현 노트:**
- 버텍스 컬러는 Mesh Paint 도구로 에디터에서 직접 칠 가능
- 메시 밀도(폴리곤)가 높을수록 정밀한 마스킹
- 인스턴스별 버텍스 컬러: ISM/HISM에서는 지원 안 됨

**변형:**
- **풍화 효과**: 가장자리에 녹/먼지 블렌딩
- **눈 덮임**: 위쪽 면에 VertexColor 칠 → 눈 텍스처 블렌딩
- **용암 균열**: 균열 부위에 Emissive * VertexColor