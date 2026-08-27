# Pattern — 타일링 · 스캐터 · 셰이프

## 변종 규칙 — 이 문서 전체에 걸린다

**atomic 노드는 변종이 없다.** `blend` · `blur` · `warp` · `transformation_2d` · `levels` 같은
24개 atomic 필터는 입력 타입을 따라가므로 그레이스케일에도 컬러에도 그대로 물린다.

**라이브러리 노드는 변종이 있다.** 라이브러리 노드는 입력 타입이 고정된 그래프라서, 양쪽을
지원하려면 그래프를 두 벌 만들어야 한다. 그래서 779개 중 75개가 `_grayscale`, 37개가 `_color`
로 끝난다.

짝을 짓는 방식이 네 가지고, **맨이름이 어느 타입인지는 노드마다 다르다.**

| 형태 | 맨이름은 | 예 |
|---|---|---|
| 맨이름 + `_grayscale` | 컬러 | `make_it_tile_patch` / `make_it_tile_patch_grayscale` |
| 맨이름 + `_color` | 그레이스케일 | `tile_sampler` / `tile_sampler_color` |
| `_color` + `_grayscale` | 맨이름 없음 | `multi_directional_warp_color` / `_grayscale` |
| 맨이름뿐 | 한 타입만 지원 | `symmetry`, `edge_detect` |

규칙으로 외울 수 없다. 이름을 쓰기 전에 인덱스에서 짝이 있는지 확인한다:

```bash
cut -f2 node-index.txt | grep -i '^tile_sampler'
```

## tiling — 심리스 타일링

### 애초에 타일링으로 만드는 쪽이 먼저다

절차적으로 만든 것은 대개 그냥 타일링된다. 이음매는 **경계를 넘는 연산**에서 생기므로, 그런
연산을 안 쓰면 사후 처리가 필요 없다.

경계를 넘는 것들:

| 노드 | 무엇이 새나 |
|---|---|
| `transformation_2d` | 타일링 모드를 끄면 가장자리가 잘리거나 늘어난다 |
| `blur` · `blur_hq` · `non_uniform_blur` | 커널이 경계 밖을 읽는다 |
| `distance` | 경계에서 거리가 끊긴다 |
| `flood_fill` | 경계를 넘는 덩어리를 두 개로 센다 |
| `warp` · `directional_warp` | 왜곡이 경계를 밀어낸다 |

이들 대부분은 노드 파라미터에 타일링/랩 옵션이 있다. **끄기 전에 켜져 있는지부터 본다.**

### 사후 타일링 — 사진이나 이미 안 맞는 것

| 노드 | 쓸 때 |
|---|---|
| `make_it_tile_patch` / `_grayscale` | 패치를 덧대 이음매를 덮는다. 무늬가 불규칙할 때 |
| `make_it_tile_photo` / `_grayscale` | 가장자리를 블렌드한다. 무늬가 균질할 때 |
| `smart_auto_tile` | 위 둘을 자동으로 고른다. 먼저 시도해볼 것 |

**사후 타일링은 원인을 못 없앤다.** 절차적 그래프에서 이음매가 보이면 덮지 말고 어느 노드가
경계를 넘었는지 찾는다 — `workflow` 의 이음매 진단.

### 회전·반사

- `symmetry` — 축 대칭. 반복 리듬을 깨지 않고 요소를 늘린다
- `mirror` — 미러링
- `safe_transform` — 타일링을 깨지 않는 변환. 임의 각도 회전이 필요하면 `transformation_2d`
  대신 이쪽을 본다
- `quad_transform` — 네 모서리를 각각 옮기는 변환. 원근 보정

## scatter — 무엇을 어디에 얼마나

네 가지가 겹쳐 보이지만 고르는 기준은 명확하다.

| 노드 | 배치 | 쓸 때 |
|---|---|---|
| `tile_generator` / `_color` | 격자 | 벽돌, 타일, 판자. 규칙적인 것 |
| `tile_sampler` / `_color` | 격자 + 입력 이미지 | 격자인데 요소가 이미지일 때. 가장 자주 쓰는 것 |
| `tile_random` / `_color` | 격자 + 랜덤 | 격자성을 흐리고 싶을 때 |
| `splatter` / `_color` | 자유 배치 | 낙엽, 자갈. 격자가 아닌 것 |
| `splatter_circular` / `_color` | 원형 배치 | 방사형, 링 |
| `shape_splatter` | 자유 배치 + 데이터 출력 | 배치한 요소마다 마스크·색·인덱스가 필요할 때 |

### `shape_splatter` 를 언제 고르나

`splatter` 는 결과 이미지만 준다. `shape_splatter` 는 **배치 데이터를 같이 뱉는다** — 요소별
난수, 인덱스, 바운딩 박스. 요소마다 다른 색을 칠하거나, 요소 단위로 마스크를 뽑아야 하면
이쪽이다.

| 딸린 노드 | 무엇 |
|---|---|
| `shape_splatter_blend` / `_color` | 배치 결과를 합성 |
| `shape_splatter_to_mask` | 요소 마스크 추출 |
| `shape_splatter_data_extract` | 배치 데이터에서 원하는 채널 꺼내기 |

### 격자를 흐리는 법

`tile_generator` 계열은 그대로 두면 격자가 눈에 띈다. 순서대로 시도한다:

1. 노드 자체의 랜덤 파라미터 — position/rotation/scale random, mask random
2. 요소를 여러 개 섞기 — `tile_sampler` 의 입력 여러 장, 또는 `tile_random`
3. 배치 뒤 전체 왜곡 — 약한 `warp` 나 `directional_warp`
4. 그래도 남으면 배치를 두 벌 겹친다 — 스케일과 회전을 다르게

**4번부터 손대면 안 된다.** 1·2번이 훨씬 싸고 파라미터로 조절된다.

## shape — 형태 만들기

### 기본 도형에서 시작한다

`shape` (atomic 아님, 라이브러리 노드) 가 원·사각·삼각·초승달 등 기본 형태를 뱉는다.
`shape_base` 는 더 많은 프리셋을 가진 쪽이다.

형태를 키우는 순서:

```
shape → transformation_2d (비율·회전)
      → blend (다른 shape 와 합/차)
      → distance 또는 blur (경계 부드럽게)
      → shape_extrude (높이 주기)
```

### 실루엣이 먼저다

컬러도 노멀도 없이 **흑백 실루엣만으로 무엇인지 알아볼 수 있어야** 다음 단계로 간다.
실루엣이 애매한 채로 디테일을 올리면 디테일이 형태를 대신하려 들고, 결과는 지저분해진다.

### 경계 처리

| 원하는 것 | 노드 |
|---|---|
| 균일하게 부드러운 경계 | `blur` (커널 크기로) |
| 거리 기반 그라디언트 | `distance` — 마스크에서 안쪽으로 감쇠 |
| 풍화된 불규칙 경계 | `slope_blur` / `slope_blur_grayscale` + 노이즈 가이드 |
| 경계선만 뽑기 | `edge_detect` |
| 안쪽으로 밀어 넣기 | `distance` 후 `histogram_scan` — `surface` 참조 |

## 함정

- **`tile_sampler` 를 컬러 입력에 물린다.** 그레이스케일 쪽이다. 컬러는 `tile_sampler_color`.
- **격자를 왜곡으로만 흐린다.** 노드 자체 랜덤 파라미터를 안 보고 `warp` 부터 붙이면 형태가
  뭉개지고 비용만 오른다.
- **`make_it_tile_*` 를 절차적 그래프에 씌운다.** 원인이 그래프 안에 있는데 결과를 덮는 것이다.
- **`shape_splatter` 를 단순 배치에 쓴다.** 데이터 출력이 필요 없으면 `splatter` 가 싸다.
- **회전에 `transformation_2d` 를 쓰고 타일링이 깨졌다고 한다.** `safe_transform` 이 그 문제를
  위해 있다.
