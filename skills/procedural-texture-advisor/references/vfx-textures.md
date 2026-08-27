# VFX Textures — 노이즈 · 채널 팩 · 플립북 · 플로우맵

VFX 텍스처는 재질이 아니라 **데이터**다. 눈에 예쁠 필요가 없고, 셰이더가 읽을 값이 정확해야
한다. height 우선 원칙도 PBR 파생도 여기서는 해당 없다.

## noise — 노이즈 선택

### 제너레이터는 입력이 없다

`perlin_noise` · `cells_1` · `fractal_sum_base` · `gaussian_noise` · `bnw_spots_1` ·
`crystal_1` · `moisture_noise` · `white_noise_fast` · `blue_noise_fast` ·
`anisotropic_noise_v2` · `directional_noise_1`~`4` 는 전부 입력이 없다. 파라미터만으로 뱉는다.
따라서 **체인의 시작점**이고, 변형은 뒤에 붙이는 노드가 한다.

| 노드 | 결 | 쓸 데 |
|---|---|---|
| `perlin_noise` | 부드러운 유기적 | 디졸브, 연기, 구름 |
| `clouds_1` `clouds_2` `clouds_3` | 뭉게진 덩어리 | 연기, 김 |
| `fractal_sum_base` | 프랙탈 합 | 자연물 전반의 베이스 |
| `cells_1`~`cells_4` | 보로노이 셀 | 균열, 용암, 비늘 |
| `crystal_1` `crystal_2` | 각진 셀 | 결정, 얼음 |
| `gaussian_noise` | 완전 랜덤 | 입자, 그레인 |
| `white_noise_fast` | 픽셀 랜덤, 싸다 | 디더링, 시드 |
| `blue_noise_fast` | 고르게 흩어진 랜덤 | 디더링(밴딩 없음) |
| `bnw_spots_1`~`3` | 얼룩 | 오염, 반점 |
| `moisture_noise` | 물기 | 물방울, 결로 |
| `anisotropic_noise_v2` | 한 방향으로 늘어난 | 결, 브러시, 속도감 |
| `directional_noise_1`~`4` | 방향성 | 흐름, 바람 |
| `grunge_map_001`~`015` | 저작된 얼룩 | fBm 으로 흉내 안 나는 결 |

### 조합

| 노드 | 시그니처 | 무엇 |
|---|---|---|
| `noise_blend` | `input:gray` + `previous:gray` | 노이즈 두 장을 옥타브처럼 겹친다 |
| `noise_disorder` | `input:gray` | 노이즈를 흐트러뜨린다 |
| `auto_levels` | `Input:gray` | 출력 범위를 0~1 로 편다 |

**노이즈마다 실제 출력 범위가 다르다.** 뒤에 `histogram_scan` 을 물릴 거면 앞에 `auto_levels`
를 끼워 임계값이 예측 가능하게 만든다.

### 왜곡

| 노드 | 시그니처 |
|---|---|
| `warp` (atomic) | 입력 + 강도맵 |
| `directional_warp` (atomic) | 한 방향으로 |
| `multi_directional_warp_grayscale` | `input:gray` + `intensity_input:gray` |
| `non_uniform_directional_warp_grayscale` | `input:gray` + `intensity_input:gray` + `warp_angle_input:gray` |
| `vector_warp_grayscale` | `input:gray` + `vector_map:color` |

**맨이름은 없다.** `multi_directional_warp` 나 `non_uniform_directional_warp` 로는 아무것도
찾을 수 없다. `_color` / `_grayscale` 중 하나를 골라야 한다.

## channel-pack — RGBA 팩킹

### 노드

```
rgba_merge    R:gray  G:gray  B:gray  A:gray   →  RGBA_Merge
rgba_split    RGBA:color                       →  R, G, B, A
```

`channel_shuffle` (atomic `shuffle`) 는 채널을 재배치한다. 넣고 빼는 것이 아니라 섞는 것이다.

### 왜 팩킹하나

샘플러 하나로 마스크 네 장을 읽는다. VFX 머티리얼에서 텍스처 샘플 수는 그대로 비용이다.

### 지켜야 할 것

- **어느 채널에 무엇이 들었는지 이름이나 문서에 남긴다.** 팩 텍스처는 보기만 해서는 알 수 없고,
  6개월 뒤에 R 이 디졸브였는지 디스토션이었는지 아무도 모른다.
- **알파는 마지막에 넣는다.** 압축 포맷에 따라 알파가 별도 취급을 받아 품질이 달라진다.
- **데이터 텍스처는 sRGB 가 아니다.** 색이 아니라 값이다 — `export`.
- **채널마다 필요한 정밀도가 다르면 8bit 로 묶지 않는다.** 디졸브 마스크는 8bit 로 충분해도
  플로우맵은 밴딩이 보인다.

### 자주 쓰는 구성

| 용도 | R | G | B | A |
|---|---|---|---|---|
| 디졸브 팩 | 디졸브 마스크 | 에지 마스크 | 그라디언트 | 형태 마스크 |
| 플로우 팩 | flow X | flow Y | 노이즈 | 알파 마스크 |

## flipbook — 프레임 시트

**Designer 에 프레임 시퀀스 개념은 없다.** 그래프는 이미지 한 장을 뱉는다. 그러므로 플립북은
"애니메이션되는 그래프"가 아니라 **파라미터를 스텝시켜 여러 번 렌더한 것**이다.

### 방법

1. 그래프에 `0~1` 범위의 파라미터를 하나 노출한다 (이름은 `time` 이든 `phase` 든 상관없다)
2. 그 파라미터가 룩을 한 바퀴 돌리도록 배선한다 — 대개 `transformation_2d` 의 오프셋이나
   `histogram_shift`
3. `sbscooker` 로 `.sbsar` 를 굽는다
4. `sbsrender render` 를 프레임 수만큼 돌리며 `--set-value` 로 파라미터를 스텝시킨다

```bash
sbsrender render --input fx.sbsar --set-value time@0.0625 \
  --output-name frame_01 --output-path ./frames
```

`sbsrender render --help` 에 `--set-value` · `--output-name` · `--output-format` ·
`--output-bit-depth` · `--use-preset` 가 있다.

5. 프레임을 시트로 합치는 것은 Designer 밖의 일이다

### 주의

- **루프가 닫혀야 한다.** 마지막 프레임에서 첫 프레임으로 튀면 안 된다. 파라미터가 `1.0` 일 때
  `0.0` 과 같은 그림이 나오도록 배선한다
- **프레임 수는 2의 거듭제곱 격자에 맞춘다** — 4×4=16, 8×8=64
- `atlas_scatter` · `atlas_spliter` 는 플립북 노드가 아니다. PBR 채널을 다 받는 **머티리얼
  아틀라스**용이다

## flowmap — 방향 텍스처

### `flow_map` 이라는 노드는 없다

플로우맵은 노드 이름이 아니라 **RG 채널에 2D 방향 벡터를 담은 텍스처**다. 만드는 쪽과 쓰는 쪽을
나눠서 봐야 한다.

### 쓰는 쪽 — Designer 안에서 플로우맵을 소비하는 노드

```
vector_warp             input:color  +  vector_map:color   →  output
vector_warp_grayscale   input:gray   +  vector_map:color   →  output
```

`vector_map` 은 **양쪽 다 color** 다. RG 가 방향이다. 만든 플로우맵이 제대로 됐는지는
`vector_warp_grayscale` 에 노이즈를 물려 보면 바로 안다 — 흐름을 따라 늘어나면 맞다.

### 만드는 쪽

| 방법 | 노드 |
|---|---|
| 각도 맵에서 | 각도 그레이스케일 → 사인/코사인 → `rgba_merge` (R=x, G=y) |
| 형태의 경사에서 | height → `normal` → `channel_shuffle` 로 RG 만 |
| 스플라인에서 | `spline_flow_mapper` — `spline_coords:color` + `spline_data:color` 필요 |

**중립값은 0.5 다.** 0.5, 0.5 가 "안 움직임"이고 거기서 벗어난 만큼이 방향과 세기다. 검은
배경으로 두면 전부 왼쪽 아래로 흐른다.

**8bit 로 굽지 않는다.** 방향이 256단계로 양자화되면 흐름에 계단이 보인다. 16bit 를 쓴다.

## 함정

- **`flow_map` · `polar_transform` · `multi_directional_warp` 를 쓴다.** 셋 다 없는 이름이다.
  극좌표는 `cartesian_to_polar` / `polar_to_cartesian` (각각 `_grayscale` 짝 있음).
- **플로우맵 배경을 검게 둔다.** 중립은 0.5.
- **플로우맵과 팩 텍스처를 8bit sRGB 로 굽는다.** 데이터다. 16bit, sRGB off.
- **플립북 루프가 안 닫힌다.** 마지막 프레임과 첫 프레임을 겹쳐 본다.
- **`atlas_scatter` 를 스프라이트 시트에 쓴다.** 머티리얼 아틀라스용이다.
- **노이즈 뒤에 바로 `histogram_scan` 을 물리고 임계값이 안 맞는다고 한다.** `auto_levels` 를
  먼저 끼운다.
