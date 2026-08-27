# Surface — PBR 파생 · 히스토그램 · 마모

모든 시그니처는 `io-index.txt` 에서 확인한 것이다. 여기 없는 노드를 쓸 때도 같은 방법으로
확인한다.

## pbr — height 에서 나머지를 만든다

### 파생 경로

| 만들 것 | 노드 | 입력 |
|---|---|---|
| normal | `normal` (atomic) | height (gray) |
| normal, 월드 단위 | `height_to_normal_world_units` | `input:gray` |
| AO | `ambient_occlusion` | `Source:gray` (height) |
| curvature | `curvature_smooth_v2` | `input:color` — **노멀맵이다** |
| 경사 마스크 | `bevel` | `input:gray` → `height`, `normal` 두 출력 |

**curvature 계열은 height 가 아니라 노멀을 받는다.** `curvature`, `curvature_sobel`,
`curvature_smooth`, `curvature_smooth_v2` 넷 다 입력이 color 다. height 밖에 없으면 노멀을
먼저 만들고 물린다. `curvature_smooth_v2` 는 `curvature` · `convexity` · `concavity` 를 따로
뱉으므로 볼록/오목을 나눠 쓸 때 이쪽이 편하다.

```
height ─→ normal ─→ curvature_smooth_v2 ─→ convexity ─→ 에지 마모 마스크
       └─→ ambient_occlusion ────────────→ 오목부 오염 마스크
```

### basecolor

- **마스크로 칠하고, 노이즈로 칠하지 않는다.** 재질이 다른 영역은 마스크로 나누고 각각
  `uniform_color` 에 가까운 값을 준 뒤 그 안에서 변화를 준다. 처음부터 노이즈를 컬러에 섞으면
  재질 구분이 사라진다.
- **`gradient_map` 으로 그레이스케일을 색으로 바꾼다.** height 나 마스크를 그라디언트에 통과시키면
  한 노드로 색 변화가 나온다.
- **albedo 범위를 지킨다.** `pbr_albedo_safe_color` 가 물리적으로 말이 되는 범위로 자른다.
  `pbr_basecolor_metallic_validate` 는 basecolor/metallic 조합을 검사한다.

### roughness

**러프니스가 재질을 말한다.** 컬러를 꺼도 젖은 곳과 마른 곳, 닳은 곳과 안 닳은 곳이 구분돼야
한다. 값이 한두 단계로만 나뉘어 있으면 플라스틱처럼 보인다.

- 마스크마다 다른 러프니스 값을 주고 `blend` 로 합친다
- 미세한 변화는 `grunge_map_001`~`015` 를 아주 약하게 섞는다
- `histogram_range` 로 전체 범위를 눌러 극단값을 없앤다

### metallic

**0 또는 1이다.** 중간값은 물리적으로 존재하지 않는다. 녹슨 금속은 metallic 0 인 녹과
metallic 1 인 금속이 마스크로 나뉘는 것이지 metallic 0.5 가 아니다. 경계를 부드럽게 하고
싶으면 `quantize` 로 다시 눌러준다.

### 합치기

| 노드 | 무엇 |
|---|---|
| `material_color_blend` | PBR 채널 전체(basecolor·normal·roughness·metallic·height·AO·opacity)를 한 번에 블렌드 |
| `height_blend` | `height_top:gray` + `height_bottom:gray` + `mask:gray` → 높이 기준으로 두 재질을 섞고 마스크도 뱉는다 |
| `normal_blend` | `NormalFG:color` + `NormalBG:color` + `Mask:gray` |
| `normal_combine` | 노멀 두 장을 겹친다. 베이스 노멀 + 디테일 노멀 |
| `ao_cancel` | `color:color` + `AO:gray` — basecolor 에 이미 구워진 AO 를 빼낸다 |

**높이가 있는 재질을 섞을 때는 `blend` 가 아니라 `height_blend` 다.** 이끼가 벽돌 줄눈에
고이는 것 같은 결과는 마스크가 아니라 높이가 만든다.

## histogram — 대비와 마스크 추출

그레이스케일에서 영역을 뽑는 도구다. 넷 다 `input:gray` → `output` 이다.

| 노드 | 하는 일 | 쓸 때 |
|---|---|---|
| `histogram_scan` | 임계값 하나를 기준으로 자른다. position + contrast | **가장 자주 쓴다.** height 나 distance 에서 마스크 뽑기 |
| `histogram_range` | 범위를 눌러 넣는다 | 값을 특정 대역으로 압축 |
| `histogram_select` | 특정 값 주변만 남긴다 | 중간 높이의 띠만 뽑기 |
| `histogram_shift` | 값을 순환 이동 | 그라디언트 시작점 옮기기 |
| `histogram_equalize` | 분포를 고르게 편다 | 대비가 죽은 스캔 데이터 |

### `levels` 와 무엇이 다른가

`levels` 는 atomic 이고 입력 타입을 따라간다. 손으로 조절하는 데는 `levels` 가 낫지만,
**파라미터로 노출해 애니메이션시킬 값이면 `histogram_scan`** 이다. position 하나로 마스크가
자라나고 줄어드는 게 노출하기 좋은 인터페이스다.

### 자주 쓰는 조합

```
distance ─→ histogram_scan          경계에서 안쪽으로 N 만큼 들어간 마스크
height ──→ histogram_select         특정 높이대만
noise ───→ histogram_scan           노이즈를 흑백 얼룩으로 (디졸브 마스크)
```

`auto_levels` (`Input:gray`) 는 입력 범위를 0~1 로 자동으로 편다. 노이즈 노드마다 실제 출력
범위가 달라서, 뒤에 `histogram_scan` 을 물리기 전에 끼우면 임계값이 예측 가능해진다.

## aging — 마모 · 오염

### 순서

**형태와 재질이 끝난 뒤에 올린다.** 마모는 형태 문제를 가리는 데 쓰이면 안 된다.

1. 어디가 닳는가 — 볼록한 곳 (`convexity`, `curvature`)
2. 어디가 더러워지는가 — 오목한 곳 (`ambient_occlusion`)
3. 어디로 흐르는가 — 중력 방향 (`mg_leaks`, `mg_dripping_rust`)

### 마스크 제너레이터 (`mg_` 계열)

`mg_` 계열은 **구운 메시 맵을 받도록 설계돼 있다.** 예를 들어 `mg_metal_edge_wear` 는
`ambient_occlusion:gray` · `curvature:gray` · `position:color` · `normalWS:color` 를 받는다.
절차적 그래프에서 쓰려면 그 맵들을 그래프 안에서 만들어 넣어야 한다 — `baking` 참조.

| 노드 | 무엇 |
|---|---|
| `mg_mask_builder` | 위 입력을 다 받아 마스크를 조합하는 범용 빌더 |
| `mg_edge_wear` | `curvature:gray` + `mask:gray` — 입력이 가장 가벼워서 절차적 그래프에 쓰기 좋다 |
| `mg_metal_edge_wear` | 금속 에지 마모 |
| `mg_dirt` · `mg_ground_dirt` · `mg_selective_dirt` | 먼지 |
| `mg_leaks` · `mg_dripping_rust` | 흘러내림 |
| `mg_sun_bleach` · `mg_paint_wear` | 변색·도장 벗겨짐 |

### 그런지 소스

- `grunge_map_001` ~ `grunge_map_015` — 범용 얼룩. 러프니스 변화에 약하게 섞기 좋다
- `dirt_1` ~ `dirt_6` — 먼지 패턴
- `scratches_generator` — **입력이 없는 순수 제너레이터.** 파라미터만으로 긁힘을 만든다
- `edge_wear` · `edge_dirt` — 에지 기반

**그런지를 곱하기로 얹지 않는다.** `blend` 의 multiply 로 전체를 어둡게 하면 재질이 탁해진다.
마스크로 쓰고, 그 마스크로 러프니스와 컬러를 따로 조절한다.

## 함정

- **curvature 에 height 를 물린다.** 입력이 color(노멀)다. 연결 자체가 안 된다.
- **metallic 에 중간값을 쓴다.** 0 아니면 1. 중간은 마스크 경계에서만 잠깐 나온다.
- **러프니스를 균일하게 둔다.** 컬러를 껐을 때 아무것도 안 보이면 러프니스가 일을 안 하는 것이다.
- **`blend` 로 두 재질을 섞는다.** 높이가 있으면 `height_blend`.
- **`mg_` 노드에 구운 맵 없이 접근한다.** 대부분 AO·curvature·position·normalWS 를 요구한다.
  가벼운 건 `mg_edge_wear` 쪽이다.
- **`grunge_map_001` 류를 컬러에 직접 곱한다.** 마스크로 쓴다.
