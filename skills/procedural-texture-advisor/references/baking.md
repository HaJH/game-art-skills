# Baking — 메시에서 맵 굽기

## bake — 무엇을 왜 굽나

베이킹은 그래프 노드가 아니라 **별도의 베이커**가 한다. 메시를 입력으로 받아 UV 공간의 맵을
뱉고, 그 맵을 그래프의 입력 노드로 받아 쓴다.

절차적 그래프에서 베이크 맵이 필요한 이유는 하나다: **마스크가 메시의 형태를 알아야 하기 때문**.
모서리가 어디인지, 오목한 곳이 어디인지, 위아래가 어디인지를 타일러블 텍스처는 모른다.

## 라이브러리가 실제로 요구하는 맵

`mg_` 마스크 제너레이터들의 입력 시그니처가 답이다 (`io-index.txt` 에서 확인한 것):

```
mg_mask_builder      ambient_occlusion:gray  curvature:gray  position:gray
                     normalWS:color  grunge:gray  grunge2:gray  scatter:gray  mask:gray
mg_metal_edge_wear   ambient_occlusion:gray  curvature:gray  position:color
                     normalWS:color  input:gray  mask:gray
mg_dirt              ambient_occlusion:gray  curvature:gray  input:gray
                     mask:gray  position:color  world_space_normals:color
mg_edge_wear         curvature:gray  mask:gray
```

즉 **네 장이 사실상의 표준 세트**다:

| 맵 | 타입 | 무엇을 아는가 | 무엇에 쓰나 |
|---|---|---|---|
| curvature | gray | 볼록/오목 | 에지 마모, 모서리 강조 |
| ambient occlusion | gray | 가려진 정도 | 오목부 오염, 틈새 어둡게 |
| position | color / gray | 메시 안에서의 위치 | 높이별 변화, 그라디언트 |
| world space normal | color | 면이 향한 방향 | 위를 향한 면에만 먼지 |

**`mg_edge_wear` 는 curvature 하나만 받는다.** 베이크 맵이 없는 순수 절차적 그래프에서 마모를
넣고 싶으면 이쪽이 가장 가볍다 — height → normal → curvature 를 그래프 안에서 만들어 물리면
된다.

## 그래프 안에서 대신 만들기

타일러블 텍스처에는 메시가 없으므로 베이크할 대상 자체가 없다. 대신 그래프 안에서 만든다:

```
height ─→ normal ─→ curvature_smooth_v2 ─→ curvature (+ convexity, concavity)
       └─→ ambient_occlusion ───────────→ AO
```

position 과 world space normal 은 메시 고유의 정보라 **타일러블 그래프에서는 대체물이 없다.**
그 둘을 요구하는 `mg_` 노드는 타일러블 작업에 맞지 않는다고 보고 다른 노드를 고른다.

## 베이커 쪽에서 신경 쓸 것

- **하이폴리를 따로 준비한다.** 베이킹은 하이폴리의 디테일을 로우폴리 UV 로 옮기는 것이다.
  로우폴리만 구우면 실루엣 정보밖에 안 나온다.
- **케이지/거리를 조정한다.** 너무 짧으면 디테일이 빠지고, 너무 길면 다른 부분이 섞여 들어온다.
- **UV 가 겹치면 베이크가 깨진다.** 굽기 전에 UV 오버랩부터 본다.
- **안티에일리어싱은 굽는 시점에 건다.** 구운 뒤에 블러로 펴면 경계가 뭉갠다.

## 관련 노드

베이커가 아니라 그래프 노드지만 같은 데이터를 다룬다:

| 노드 | 시그니처 |
|---|---|
| `position_to_normal` | 포지션 맵에서 노멀 복원 |
| `rt_bent_normal` | 벤트 노멀 |
| `3d_texture_position` | 3D 텍스처 공간의 위치 |
| `ao_cancel` | `color:color` + `AO:gray` — basecolor 에 구워진 AO 제거 |

## 함정

- **베이크 맵을 요구하는 `mg_` 노드를 타일러블 그래프에 쓴다.** position·normalWS 는 대체물이
  없다. `mg_edge_wear` 처럼 curvature 만 받는 것을 고른다.
- **구운 AO 를 basecolor 에 남긴 채 다시 AO 를 곱한다.** 두 번 어두워진다. `ao_cancel` 로 뺀다.
- **curvature 를 height 에서 바로 뽑으려 한다.** curvature 계열 입력은 노멀(color)이다.
- **베이크 해상도를 최종 텍스처보다 낮게 잡는다.** 마스크 경계가 계단으로 나온다.
