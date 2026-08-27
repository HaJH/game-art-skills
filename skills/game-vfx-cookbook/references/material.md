# Material Effects

## Dissolve (디졸브)
**용도**: 캐릭터 등장/퇴장, 사망, 텔레포트, 아이템 소멸
**핵심 기법**: 노이즈 텍스처 + 스칼라 Threshold 비교 → Opacity Mask

**구현:**
```
[Noise Texture] → R채널
  → Subtract [DissolveProgress 0~1]
    → Ceil (or Step)
      → Opacity Mask

엣지 이미시브:
  [Noise - DissolveProgress] → Abs → 1-x → Power(EdgeSharpness)
    → Multiply [EmissiveColor]
      → Emissive Color
```

**파라미터:**
- `DissolveProgress` (Scalar, 0~1): 0=완전 보임, 1=완전 사라짐
- `EdgeWidth` (Scalar): 디졸브 경계 두께
- `EdgeColor` (Vector): 경계 발광 색상
- `NoiseScale` (Scalar): 노이즈 UV 스케일

**구현 노트:**
- Blend Mode: **Masked** (Opaque보다 약간 비쌈, Translucent보다 훨씬 가벼움)
- 노이즈 텍스처 해상도 256x256이면 충분 (타일링)
- 방향성 디졸브: 노이즈 대신 World Position Z 사용 (아래→위 소멸)

**변형:**
- **방향성 디졸브**: WorldPosition.Z 기반으로 위/아래 방향
- **엣지 컬러 그라데이션**: 2-color Lerp로 경계에 그라데이션
- **재등장**: DissolveProgress를 1→0으로 역재생
- **파티클 연동**: 디졸브 경계에서 Niagara 파티클 스폰

---

## Fresnel (프레넬 / 림라이트)
**용도**: 캐릭터 선택 강조, 쉴드 가장자리, 마법 오라, 얼음/유리 반사
**핵심 기법**: Fresnel 노드 또는 Dot(CameraVector, VertexNormal)

**구현:**
```
간단한 방법:
  [Fresnel] (Exponent=3, BaseReflectFraction=0)
    → Multiply [Color]
      → Emissive Color

수동 방법 (더 저렴):
  [CameraVector] Dot [VertexNormalWS]
    → 1-x → Power(Exponent)
      → Multiply [Color]
        → Emissive Color
```

**파라미터:**
- `FresnelExponent` (Scalar, 1~10): 높을수록 가장자리만 빛남
- `FresnelColor` (Vector): 발광 색상
- `FresnelIntensity` (Scalar): 밝기 배율

**구현 노트:**
- Fresnel 노드 = ~10 인스트럭션, 수동 Dot = ~5 인스트럭션
- BaseReflectFraction > 0이면 정면에서도 약간 보임

**변형:**
- **펄스**: Sine(Time) * Fresnel로 깜빡이는 효과
- **2톤 프레넬**: 내부색 + 외부색 Lerp
- **방향성**: 특정 방향 벡터와 Dot (태양 쪽에서만 빛남)

---

## Hologram (홀로그램)
**용도**: 미래 UI, 고스트, 투영 디스플레이, 미리보기 오브젝트
**핵심 기법**: Fresnel + 스캔라인 + 글리치 + Translucent

**구현:**
```
기본 홀로그램:
  Base: Fresnel(Exponent=2) → Multiply [HoloColor(0.2, 0.8, 1.0)]

  스캔라인:
    WorldPosition.Z * ScanlineFrequency → Frac → Step(0.5)
      → Lerp(0.3, 1.0) // 밝은 줄무늬

  스크롤 라인:
    (WorldPosition.Z + Time * ScrollSpeed) → Fmod(Height)
      → 1-Abs → Power(10) // 밝은 수평선이 위로 이동

  결합:
    Base * ScanLines * ScrollLine → Emissive + Opacity
```

**구현 노트:**
- Blend Mode: **Translucent** 또는 **Additive**
- Two-Sided: On (홀로그램은 뒷면도 보여야 함)
- Depth Write: Off

**변형:**
- **글리치**: UV에 랜덤 오프셋 + 컬러 채널 분리(Chromatic Aberration)
- **와이어프레임**: 바리센트릭 좌표 활용 (커스텀 데이터 필요)
- **노이즈 왜곡**: 노이즈로 UV 디스토션 추가

---

## Shield (쉴드 / 포스필드)
**용도**: 방어막, 배리어, 보호 구체
**핵심 기법**: Fresnel + 히트 리플 + 헥사곤 패턴 + Depth Fade

**구현:**
```
기본 쉴드:
  [Fresnel(Exp=4)] → Multiply [ShieldColor]

  헥사곤 패턴 (텍스처 기반):
    [HexTexture] UV = SphericalUV(ObjectPosition)
      → Multiply(PatternIntensity)

  히트 리플 (충돌 지점):
    Distance(WorldPos, HitPoint) → 1-Saturate(Dist/Radius)
      → Sin(Dist * Freq - Time * Speed) * Decay

  Depth Fade (교차부 글로우):
    [DepthFade(FadeDistance=50)]
      → Multiply [IntersectionColor]

  결합:
    (Fresnel + HexPattern + HitRipple + DepthFade) → Emissive + Opacity
```

**파라미터:**
- `HitPoint` (Vector): 충돌 위치 (C++에서 MID로 전달)
- `HitRadius` (Scalar): 리플 범위
- `HitDecay` (Scalar): 리플 감쇠 속도

**구현 노트:**
- Blend Mode: **Additive** (가장 가벼움, 겹침 시 밝아짐)
- Depth Fade 필수 — 다른 오브젝트와 교차 시 날카로운 경계 방지
- 다중 히트 지원: FVector4 배열로 최근 N개 히트 포인트 전달

**변형:**
- **에너지 흐름**: UV 패닝으로 표면에 에너지 흐르는 느낌
- **크랙**: 데미지에 따라 균열 텍스처 블렌드 증가
- **디스토션**: Scene Color + UV 오프셋으로 굴절 효과

---

## Stylized Toon (셀 셰이딩)
**용도**: 카툰 스타일, 애니메이션 렌더링, 스타일라이즈드 게임
**핵심 기법**: NdotL 양자화 + 아웃라인

**구현:**
```
셀 셰이딩 (Unlit 방식):
  [Light Vector] Dot [Normal]
    → Floor(NdotL * Steps) / Steps  // 계단식 음영
      → Lerp(ShadowColor, LightColor)
        → Emissive Color

아웃라인 (Post Process 방식):
  Scene Depth → Sobel Edge Detection
    → Combine with Normal buffer edges
      → Black outline overlay
```

**구현 노트:**
- UE5에서는 Unlit + Custom Lighting이 가장 유연
- Lit 모드에서도 Post Process Material로 음영 양자화 가능
- Steps = 2이면 2톤, 3이면 3톤 셰이딩

**변형:**
- **하프톤**: 도트 패턴 텍스처로 그림자 표현
- **크로스해칭**: 방향성 해칭 텍스처 블렌드
- **림라이트 셀**: Fresnel도 양자화하여 선명한 경계

---

## Distortion (왜곡 / 굴절)
**용도**: 열기, 포탈, 물 표면, 충격파, 마법 효과
**핵심 기법**: Scene Color + UV Offset (Refraction 또는 Screen Position)

**구현:**
```
기본 왜곡 (Translucent):
  Material Domain: Surface
  Blend Mode: Translucent

  [Normal Map] 또는 [Noise panning]
    → Multiply(DistortionStrength)
      → Refraction 입력

대안 (Refraction 입력 사용):
  Refraction Method: Index of Refraction
  IoR = 1.0 (왜곡 없음) ~ 1.5 (강한 왜곡)
  Normal에 노이즈 연결로 불균일 굴절
```

**구현 노트:**
- Translucent + Refraction이 가장 간단
- 성능: Refraction은 별도 렌더 패스 → 남용 주의
- 열기 효과: 노이즈 UV 패닝 (위쪽으로)

**변형:**
- **충격파**: Sphere Mask * Radial Gradient로 원형 왜곡
- **포탈**: 원형 마스크 + 강한 왜곡 + 뒤쪽 텍스처
- **물결**: Sine 기반 UV 오프셋 (규칙적 파동)

---

## Emissive Pulse (발광 펄스)
**용도**: 아이템 강조, 스킬 차지, 경고 표시, 인터랙션 힌트
**핵심 기법**: Sine(Time) → Emissive 강도 변조

**구현:**
```
[Time] → Multiply(Speed) → Sine → Abs
  → Lerp(MinGlow, MaxGlow)
    → Multiply [EmissiveColor]
      → Emissive Color
```

**변형:**
- **하트비트**: 2회 빠른 펄스 + 긴 대기 (커스텀 커브)
- **충전 펄스**: 시간에 따라 속도/밝기 점진 증가
- **색상 변화**: Sine을 Hue 입력으로 → 무지개 효과
