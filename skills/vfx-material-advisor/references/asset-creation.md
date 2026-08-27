# Asset Creation: Blender for VFX

## blender — 이펙트용 메시/UV/버텍스컬러 제작

### VFX 메시 제작 원칙

**일반 게임 메시와 다른 점:**
- 렌더링 품질보다 **UV 레이아웃이 이펙트의 동작을 결정**
- 폴리곤은 최소한으로 — 셰이더가 디테일 담당
- 버텍스 컬러가 마스크/가중치 역할
- 양면 렌더링(Two-Sided) 전제로 법선 방향 덜 중요

### 메시 형태별 제작 가이드

**트레일 띠 (Plane 변형):**
```
1. Plane 생성 → X축 방향으로 Subdivide (10~20 분할)
2. Edit Mode → 곡선 형태로 버텍스 이동 (원호, S자 등)
3. UV 펼치기:
   - U축 = 진행 방향 (0→1, 시작→끝)
   - V축 = 폭 방향 (0→1, 상단→하단)
   - Project from View (Top) 또는 Follow Active Quads
4. UV 정규화: UV Editor에서 0~1 범위에 딱 맞게 스케일
```

**디스크 (Circle → Fill):**
```
1. Mesh > Circle (Vertices: 32~64)
2. Fill (F) → N-gon 또는 Grid Fill
3. UV: Project from View (Top) → 중심이 (0.5, 0.5)
4. 도넛: 2개 Circle → Bridge Edge Loops
   UV: U=각도(0→1=360°), V=반경(내→외)
```

**실린더/튜브 (빔용):**
```
1. Mesh > Cylinder (Vertices: 8~12, Depth: 1)
2. UV Unwrap: Cylinder Projection
   U = 길이 방향, V = 둘레 방향
3. Cap 제거 (빔은 끝이 열려있어도 됨, 머티리얼로 페이드)
4. 십자 Plane 대안: 2장 Plane을 90° 교차 배치 (더 가벼움)
```

**구체 (쉴드용):**
```
1. UV Sphere (Segments: 16~24, Rings: 8~12)
   또는 Ico Sphere (Subdivisions: 3)
2. UV: Sphere Projection → 극점 왜곡 주의
3. Ico Sphere가 극점 왜곡 없이 균일한 텍셀 밀도
```

### UV 레이아웃 핵심

**이펙트 UV의 황금률:**
- U축과 V축에 **의미를 부여**하라 (시간, 거리, 각도 등)
- UV가 0~1 범위를 정확히 채워야 머티리얼에서 예측 가능
- 타일링이 필요한 축은 이음새 없이 연결되도록 UV 배치
- UV 스트레칭 최소화 — Checker Map으로 확인

**자주 쓰는 UV 레이아웃:**
| 메시 | U축 의미 | V축 의미 |
|------|---------|---------|
| 트레일 띠 | 진행 방향 (0=시작) | 폭 (0=상단) |
| 실린더 | 길이 방향 | 둘레 방향 |
| 디스크 | X 위치 | Y 위치 (Planar) |
| 도넛 | 각도 (0→1=360°) | 반경 (내→외) |
| 구체 | 경도 | 위도 |

**Multi-UV 활용:**
- UV Map 0: 기본 텍스처 매핑
- UV Map 1: 특수 용도 (Flowmap 좌표, Radial 좌표 등)
- UE에서 TexCoord[0], TexCoord[1]로 접근

### 버텍스 컬러 페인팅

**용도별 채널 할당:**
```
R = 애니메이션 가중치 (흔들림, 변형 강도)
G = 그라디언트 마스크 (페이드, 블렌딩)
B = 커스텀 마스크 (영역 구분)
A = 추가 가중치
```

**Blender에서 버텍스 컬러 칠하기:**
```
1. Object Data Properties → Color Attributes → + 추가
2. Vertex Paint 모드 진입
3. 브러시 색상 설정 (R/G/B = 0~1 값)
4. Strength/Radius로 페인팅
5. 그라디언트: Mesh > Dirty Vertex Colors 또는 Weight Gradient 활용
```

**팁:**
- 그라디언트 자동 생성: Edit Mode에서 한쪽 끝 선택 → Weight Gradient
- 깔끔한 그라디언트: Vertex Group Weight → Color Attribute로 변환 (스크립트)
- UE에서 VertexColor 노드로 접근 — sRGB 변환 주의

### Flowmap 페인팅 (Blender)

```
1. "Flowmap Painter" 애드온 설치 (또는 유사 도구)
2. Texture Paint 모드에서 방향을 칠함
   - R = X방향 흐름 (0.5=정지, 0=-X, 1=+X)
   - G = Y방향 흐름 (0.5=정지, 0=-Y, 1=+Y)
   - B = 흐름 속도 (선택적)
3. 텍스처 익스포트: PNG/TGA, sRGB Off
```

**수동 Flowmap (애드온 없이):**
- Texture Paint에서 R/G 채널만 칠기
- 기본값 (128, 128, 0) = 정지 상태
- 칠한 방향이 곧 흐름 방향

### 익스포트 설정

**FBX 익스포트 (Blender → UE):**
```
File > Export > FBX:
  Scale: 1.0 (UE 단위 = cm, Blender = m → Apply Unit 체크)
  Forward: -Y Forward (또는 X Forward, UE 기준 맞추기)
  Up: Z Up
  Apply Modifiers: ✓
  Mesh:
    Smoothing: Face (또는 Normals Only)
    Colors: ✓ (버텍스 컬러 포함)
  Include:
    ✓ Mesh
    ✗ Armature (이펙트 메시는 본 불필요)
```

**UE 임포트 시:**
- Vertex Color: Import Vertex Colors ✓
- Build Settings: Remove Degenerates ✓
- Material: Import Material → ✗ (UE에서 별도 할당)

### Pitfalls
- Blender 기본 단위(m) vs UE 단위(cm) — 100배 스케일 차이 주의
- UV가 0~1 범위를 벗어나면 타일링되므로 의도적이 아니면 범위 내 유지
- 버텍스 컬러 sRGB: Blender는 Linear, UE도 Linear로 읽으므로 보통 문제 없음
- N-gon은 UE 임포트 시 자동 삼각화 — 의도치 않은 결과 가능, 수동 삼각화 권장


---

## substance — 옮겨감

Substance Designer 안에서 텍스처를 **어떻게 만드는가**는 `/game-art:procedural-texture-advisor` 로
옮겼다. 노이즈 선택, 채널 팩킹, 플립북, 플로우맵을 포함해 절차적 텍스처 제작 전반을 다룬다.

```
/game-art:procedural-texture-advisor noise
/game-art:procedural-texture-advisor channel-pack
/game-art:procedural-texture-advisor flipbook
/game-art:procedural-texture-advisor flowmap
```
