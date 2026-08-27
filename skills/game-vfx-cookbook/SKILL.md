---
name: game-vfx-cookbook
description: >
  Use when implementing specific visual effects in Unreal Engine — dissolve,
  shield, hologram, hit spark, trail, explosion, post-process, camera shake,
  screen effects, decals, vertex animation, UV-driven mesh effects (trail mesh,
  beam, charge disc, flowmap), environment effects (fog, rain, water),
  UI glitch/transition effects. Provides step-by-step recipes with node setups
  and implementation notes.
  Use /game-art:game-vfx-cookbook <category> to look up a specific category.
---

# Game VFX Cookbook

게임 시각 효과 구현 기법 레시피북. 카테고리별 효과 구현 방법과 핵심 기법을 제공한다.

## 레시피의 노드 배선은 출력 스킬로 내보낼 것

레시피는 **무엇을 만들지**를 말한다. 그 안의 노드 배선을 실제로 보여주거나 넘겨줄 때는 산문 대신 출력 스킬을 쓴다 — 그림과 함께 에디터에 Ctrl+V 되는 T3D가 나오므로, 읽는 사람이 노드를 손으로 다시 놓을 필요가 없다.

| 대상 | 스킬 |
|------|------|
| 머티리얼/셰이더 노드 네트워크 (3노드 이상) | `/unreal-graph:material-graph` |
| 나이아가라 스크립트 그래프 — Scratch Pad, 모듈, 다이나믹 인풋 | `/unreal-graph:niagara-graph` |

이미터 **스택**(스테이지별 모듈 목록과 입력값)은 노드 그래프가 아니라 리스트이므로 지금처럼 표/트리로 쓰는 게 맞다.

## Usage

`/game-art:game-vfx-cookbook <category>` — look up a specific category.
`/game-art:game-vfx-cookbook` — show available categories.

## Topics

If `$ARGUMENTS` is empty, display this category list and stop:

```
== Material Effects ==
  material       - 머티리얼 기반 효과 (디졸브, 프레넬, 홀로그램, 쉴드, 왜곡 등)

== Particle Effects ==
  particle       - 파티클 효과 (히트 스파크, 트레일, 폭발, 환경, 잔해 등)

== Screen Effects ==
  postprocess    - 포스트프로세스 효과 (블룸, 비네팅, 피격, 컬러 그레이딩 등)
  camera         - 카메라 효과 (스크린 셰이크, DOF, 슬로모션 등)

== World Effects ==
  lighting       - 라이팅 효과 (볼류메트릭, 갓레이, 림라이트 등)
  decal          - 디칼 효과 (바닥 균열, 마법진, 혈흔 등)

== Geometry Effects ==
  uv-mesh        - UV 기반 메시 이펙트 (트레일 메시, 빔, 충전 디스크, 플로우맵 등)
  mesh           - 메시/버텍스 효과 (버텍스 애니메이션, 모프 타겟, 왜곡 등)

== Environment ==
  environment    - 환경 효과 (안개, 비/눈, 물, 하늘 등)

== UI ==
  ui-effects     - UI 시각 효과 (글리치, 전환, 바 효과 등)
```

## Execution

When `$ARGUMENTS` is provided:

### 1. Normalize category

Map aliases: `mat`/`dissolve`/`shield`/`fresnel`/`hologram`→`material`, `hit`/`spark`/`trail`/`explosion`→`particle`, `pp`/`post`/`bloom`/`vignette`→`postprocess`, `cam`/`shake`/`dof`/`slowmo`→`camera`, `light`/`godray`/`rim`→`lighting`, `crack`/`footprint`/`magic-circle`→`decal`, `uv`/`beam`/`flowmap`/`trail-mesh`/`charge`→`uv-mesh`, `vertex`/`morph`/`deform`→`mesh`, `fog`/`rain`/`snow`/`water`/`sky`→`environment`, `ui`/`glitch`/`transition`→`ui-effects`

### 2. Load reference

Read the matching reference file:

| Category | File |
|----------|------|
| material | [references/material.md](references/material.md) |
| particle | [references/particle.md](references/particle.md) |
| postprocess | [references/postprocess.md](references/postprocess.md) |
| camera | [references/camera.md](references/camera.md) |
| lighting | [references/lighting.md](references/lighting.md) |
| decal | [references/decal.md](references/decal.md) |
| uv-mesh | [references/uv-mesh.md](references/uv-mesh.md) |
| mesh | [references/mesh.md](references/mesh.md) |
| environment | [references/environment.md](references/environment.md) |
| ui-effects | [references/ui-effects.md](references/ui-effects.md) |

### 3. Output format

Present the recipes from the loaded reference, formatted as:
```
## <Category> — Game VFX Cookbook

### <Effect Name>
**용도**: [사용 장면]
**핵심 기법**: [노드/기법 조합 요약]
**구현**: [상세 노드 연결/코드]
**변형**: [응용 가능한 변형]
```

If the user asks about a specific effect within a category, focus on that effect only.
