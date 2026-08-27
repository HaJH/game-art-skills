---
name: procedural-texture-advisor
description: >
  Use when authoring or reviewing procedural textures in Adobe Substance 3D Designer —
  tileable PBR materials, noise and pattern generation, seamless tiling, scatter and shape
  work, height-first surface authoring, mesh baking (curvature, AO, position), VFX masks,
  channel packing, flipbooks, flowmaps, graph structure and exposed parameters, FX-Map and
  Pixel Processor logic, graph cost, and export settings. Also use when a Substance node
  name, its colour/grayscale variant, or whether a node exists at all is in question.
  Not for Stable Diffusion or ComfyUI image generation. Use
  /game-art:procedural-texture-advisor <topic> to look up a specific topic.
---

# Procedural Texture Advisor

Substance 3D Designer 안에서 절차적 텍스처를 **어떻게 만드는가**에 대한 조언·조회 레퍼런스.

## 이 스킬의 경계

**이 스킬은 Designer 안쪽만 안다.** 만든 텍스처를 어디에 두는지, 어떤 이름을 붙이는지, 엔진에서
어떤 임포트 설정으로 받는지, 애초에 구울지 절차적으로 둘지는 **부르는 쪽이 정한다.** 그 판단은
프로젝트 문서에 있고 이 스킬은 그것을 대신하지 않는다.

| 하려는 것 | 갈 곳 |
|---|---|
| 노드 배선을 **그림으로** 보여주기 (3노드 이상) | `/node-graph:substance-graph` |
| UE 머티리얼·나이아가라 **설계 판단** | `/game-art:vfx-material-advisor` |
| UE 안에서 이펙트 **레시피** | `/game-art:game-vfx-cookbook` |
| Stable Diffusion·ComfyUI 이미지 생성 | `/game-art:comfyui-advisor` |

노드 배선을 산문으로 풀면 틀린다 — 없는 노드를 지어내거나, 색/그레이스케일 변종을 잘못 고르거나,
입력 이름을 빠뜨린다. 배선 자체가 답이어야 하는 순간에는 그래프 스킬로 넘긴다.

## Usage

`/game-art:procedural-texture-advisor <topic>` — 토픽 조회.
`/game-art:procedural-texture-advisor` — 토픽 목록 출력.

## Topics

`$ARGUMENTS` 가 비어 있으면 이 목록만 출력하고 멈춘다.

```
== Workflow ==
  order        - 제작 순서. 무엇부터 만들고 무엇을 미루나
  height       - height 우선 원칙과 그 예외
  review       - 다 만든 그래프를 어떻게 뜯어보나

== Pattern ==
  tiling       - 심리스 타일링, make_it_tile 계열, 이음매 진단
  scatter      - tile_sampler / tile_generator / splatter / shape_splatter 선택
  shape        - 셰이프 랭귀지. 기본 도형에서 형태 만들기

== Surface ==
  pbr          - height 에서 basecolor / roughness / normal / AO 파생
  histogram    - histogram_scan / range / select. 대비와 마스크 추출
  aging        - 그런지, 에지 마모, 먼지, 변색

== Baking ==
  bake         - 메시 베이킹 (curvature, AO, position, normal, thickness)

== VFX ==
  noise        - VFX 용 노이즈 선택과 조합
  channel-pack - RGBA 채널 팩킹
  flipbook     - 플립북 / 스프라이트 시트
  flowmap      - 플로우맵 텍스처

== Graph ==
  structure    - 그래프 구조, 서브그래프, 재사용
  parameter    - 파라미터 노출, 프리셋, sbsar 인터페이스

== Custom Logic ==
  pixel        - Pixel Processor / Value Processor
  fxmap        - FX-Map

== Cost ==
  cost         - 연산 비용, 노드 해상도, 비트뎁스

== Output ==
  export       - 출력 포맷, 비트뎁스, 색공간, sbsar vs 비트맵
```

## Execution

`$ARGUMENTS` 가 주어졌을 때:

### 1. 토픽 정규화

별칭: `workflow`/`process`→`order` · `pipeline`→`order` · `heightmap`/`displacement`→`height`
· `debug`/`check`→`review` · `seamless`/`tile`→`tiling` · `distribute`/`splatter`→`scatter`
· `sdf`/`silhouette`→`shape` · `basecolor`/`roughness`/`normal`/`ao`/`channel`→`pbr`
· `levels`/`contrast`/`mask`→`histogram` · `grunge`/`wear`/`dirt`/`damage`→`aging`
· `baker`/`curvature`/`thickness`/`mesh`→`bake` · `perlin`/`cells`/`fractal`→`noise`
· `pack`/`packing`/`rgba`→`channel-pack` · `spritesheet`/`subuv`/`atlas`→`flipbook`
· `flow`/`vectorfield`→`flowmap` · `subgraph`/`reuse`/`organise`→`structure`
· `expose`/`preset`/`sbsar-input`→`parameter` · `function`/`value-processor`→`pixel`
· `quadrant`/`pattern-generator`→`fxmap` · `performance`/`optimise`/`resolution`/
`bitdepth`→`cost` · `publish`/`bake-out`/`png`/`format`→`export`

### 2. 레퍼런스 로드

| 토픽 | 파일 |
|---|---|
| order, height, review | [references/workflow.md](references/workflow.md) |
| tiling, scatter, shape | [references/patterns.md](references/patterns.md) |
| pbr, histogram, aging | [references/surface.md](references/surface.md) |
| bake | [references/baking.md](references/baking.md) |
| noise, channel-pack, flipbook, flowmap | [references/vfx-textures.md](references/vfx-textures.md) |
| structure, parameter | [references/graph-authoring.md](references/graph-authoring.md) |
| pixel, fxmap | [references/custom-logic.md](references/custom-logic.md) |
| cost | [references/performance.md](references/performance.md) |
| export | [references/export.md](references/export.md) |

### 3. 인덱스와 대조한다 — 필수

**노드 이름과 입력 슬롯을 답에 쓰기 전에 대조한다.** 이 스킬의 두 가지 실패 모드가 여기서
걸러진다: 없는 이름을 지어내는 것과, 있는 이름을 엉뚱한 타입에 물리는 것.

두 인덱스 모두 설치본에서 생성한 것이고, **읽지 말고 조회한다** (합쳐 1600줄이라 통째로 올리면
답보다 크다).

**이름이 실재하는가** — `node-index.txt` (atomic 24 · ui 28 · library 779):

```bash
awk -F'\t' -v n=NAME 'tolower($2)==tolower(n){print $1}' node-index.txt
```

`atomic`/`ui`/`node` 중 하나가 나오면 존재하고, 아무것도 안 나오면 없는 이름이다.
`flow_map` · `polar_transform` · `multi_directional_warp` 는 전부 없다. 비슷한 이름을 찾을
때는 `cut -f2 node-index.txt | grep -i KEYWORD`.

**어느 슬롯에 무엇이 들어가는가** — `io-index.txt` (라이브러리 노드 779개의 이미지 입출력):

```bash
awk -F'\t' -v n=NAME 'tolower($1)==tolower(n)' io-index.txt
```

`이름 / 입력(슬롯:color|gray|either) / 출력 / 패키지` 가 나온다. 타입이 안 맞으면 연결 자체가
안 되므로 **배선을 제안할 때는 이걸 본다.** 이름만으로는 알 수 없다 — `curvature_smooth` 는
이름과 달리 height 가 아니라 노멀맵(color)을 받고, `slope_blur` 는 `Source:color` +
`Effect:gray` 로 두 슬롯의 타입이 다르다.

인덱스에 없으면 **지어내지 말고 없다고 말한다.** 버전이 다르면 재생성한다 —
`tools/generate-node-index.sh`, `tools/generate-io-index.py`.

**색/그레이스케일 변종.** 라이브러리 노드 779개 중 75개가 `_grayscale`, 37개가 `_color` 로
끝난다. 맨이름이 어느 타입인지는 노드마다 다르다(`tile_sampler` 는 그레이스케일,
`make_it_tile_patch` 는 컬러). 짝이 있는지까지 확인하고 답한다.

### 4. 출력 형식

```
## <토픽> — Procedural Texture Advisor

### 무엇인가
- [개념과 언제 쓰나]

### 지침
- [레퍼런스의 규칙]

### 노드
[대조 통과한 이름만. 색/그레이스케일 변종 명시]

### 함정
- [이 토픽에서 자주 틀리는 것]

### 관련
- <토픽> (`/game-art:procedural-texture-advisor <토픽>`)
```

## 흔한 실수

| 실수 | 고침 |
|---|---|
| 기억으로 노드 이름을 적는다 | 3단계 대조를 거친다. 없는 이름을 자신 있게 쓰는 것이 이 스킬의 최대 실패 모드다 |
| 컬러 그래프에 `_grayscale` 노드를 물린다 | 변종을 확인한다. 타입이 안 맞으면 연결 자체가 안 된다 |
| 슬롯 타입을 이름에서 추측한다 | `io-index.txt` 를 본다. `curvature_smooth` 는 height 가 아니라 노멀을 받는다 |
| 배선을 산문으로 길게 설명한다 | 3노드 넘어가면 `/node-graph:substance-graph` |
| 어디에 저장하고 어떻게 임포트할지까지 답한다 | 스킬 범위 밖. 부르는 쪽 프로젝트 규약이 정한다 |
| 인덱스를 통째로 읽는다 | `awk` 로 조회한다. 1600줄이 답보다 커진다 |
