---
name: vfx-material-advisor
description: >
  Use when designing or reviewing Material, Niagara, or visual effect systems in
  Unreal Engine. Covers material architecture (Master Material, MF, MI hierarchy),
  Niagara system/emitter/module design, VFX performance optimization (instruction count,
  overdraw, LOD), C++ integration patterns (Dynamic Material, Niagara Parameter,
  AnimNotify, DeveloperSettings asset management), DCC asset creation for VFX
  (Blender mesh/UV/vertex color),
  and shader math/algorithm reference (noise, SDF, UV manipulation, easing, dissolve,
  fresnel, flowmap, plus curated external shader resources).
  Use /game-art:vfx-material-advisor <topic> to look up a specific topic.
---

# VFX & Material Design Advisor

UE5 머티리얼/나이아가라 구조 설계 및 최적화 조언 레퍼런스.

## 노드 그래프를 설명해야 할 때 — 출력 스킬로 넘길 것

이 스킬은 **설계 판단**(구조 선택, 이미터 분리 기준, 성능 트레이드오프)을 담당한다. 구체적인 **노드 배선**을 설명해야 하는 순간이 오면 산문으로 풀지 말고 출력 스킬을 쓴다. 스펙 몇 줄로 실제 노드 그래프 그림 + 에디터에 Ctrl+V 되는 T3D가 나온다.

| 대상 | 스킬 |
|------|------|
| 머티리얼/셰이더 노드 네트워크 (3노드 이상) | `/unreal-graph:material-graph` |
| 나이아가라 스크립트 그래프 — Scratch Pad, 모듈, 다이나믹 인풋 | `/unreal-graph:niagara-graph` |

산문으로 노드 배선을 쓰면 실제로 틀린다 — 존재하지 않는 의사-HLSL 문법을 지어내거나("`Particles.Age.Get(Age)`"), Map Get에 핀을 추가하라는 전제를 빠뜨린다. 이미터 **스택**(어느 스테이지에 어떤 모듈이 어떤 순서로)은 와이어가 없으므로 그대로 표/트리로 쓰면 된다.

## Usage

`/game-art:vfx-material-advisor <topic>` — look up a specific topic.
`/game-art:vfx-material-advisor` — show available topics.

## Topics

If `$ARGUMENTS` is empty, display this topic list and stop:

```
== Material ==
  master         - Master Material 구조, 레이어링, 스위치 전략
  function       - Material Function 설계, 재사용 패턴
  instance       - Material Instance 계층, 파라미터 오버라이드
  parameter      - 파라미터 설계 (Scalar, Vector, Texture, Static Switch)
  domain         - Material Domain별 용도 (Surface, Deferred Decal, Post Process 등)
  blend          - Blend Mode 선택 기준 (Opaque, Masked, Translucent)

== Niagara ==
  system         - System > Emitter > Module 계층 구조
  module         - Scratch Pad 모듈, Custom Module 설계
  data-interface - Data Interface 종류 (Array, Mesh, Texture, Skeletal Mesh 등)
  renderer       - Renderer 선택 (Sprite, Mesh, Ribbon, Light, Component)
  sim-stage      - Simulation Stage (Spawn, Update, Event Handler)

== Optimization ==
  instruction    - 인스트럭션 카운트 기준, 복잡도 관리
  texture        - 텍스처 채널 팩킹, 아틀라스, 압축 포맷 선택
  overdraw       - 오버드로우 측정, 파티클 수/크기 가이드
  gpu-cpu        - Niagara GPU vs CPU Sim 선택 기준
  lod            - 머티리얼/파티클 LOD 전략

== Shader Math & Algorithm ==
  shader-math    - Noise, SDF, UV manipulation, easing, color math
  effect-algo    - Dissolve, fresnel, flowmap, scan line, shield, outline
  shader-ref     - 외부 셰이더 레퍼런스 모음 (repos, articles, tutorials)

== Asset Creation ==
  blender        - Blender 이펙트 메시/UV/버텍스컬러 제작 가이드
                   Substance Designer 텍스처 제작은 /game-art:procedural-texture-advisor

== Integration ==
  asset-mgmt     - DeveloperSettings + TSoftObjectPtr 에셋 관리 패턴
  tag-material   - 태그 기반 머티리얼 교체 (하이라이트 컴포넌트)
  niagara-data   - Niagara 배열 데이터 전달 (Array Data Interface)
  anim-notify    - AnimNotify 기반 이펙트 제어 (인터페이스 프록시)
  tween          - Tween 컴포넌트 이징 패턴
```

## Execution

When `$ARGUMENTS` is provided:

### 1. Normalize topic

Map aliases: `mat`→`master`, `mi`→`instance`, `mf`→`function`, `param`→`parameter`, `blend-mode`→`blend`, `emitter`→`system`, `scratch`→`module`, `di`→`data-interface`, `sprite`/`mesh-renderer`/`ribbon`→`renderer`, `spawn`/`update`→`sim-stage`, `perf`/`performance`→`instruction`, `pack`/`packing`→`texture`, `particle-count`→`overdraw`, `gpu`/`cpu`→`gpu-cpu`, `mesh-authoring`/`vfx-mesh`/`vertex-color`→`blender`, `highlight`→`tag-material`, `effect-manager`→`niagara-data`, `notify`→`anim-notify`, `ease`/`easing`→`tween`, `settings`/`soft-ptr`→`asset-mgmt`, `noise`/`sdf`/`uv`/`math`→`shader-math`, `dissolve`/`fresnel`/`flowmap`/`outline`/`shield`/`scanline`→`effect-algo`, `links`/`repos`/`resources`/`external`→`shader-ref`

### 2. Load reference

Read the matching reference file:

| Topics | File |
|--------|------|
| master, function, instance, parameter, domain, blend | [references/material-design.md](references/material-design.md) |
| system, module, data-interface, renderer, sim-stage | [references/niagara-design.md](references/niagara-design.md) |
| instruction, texture, overdraw, gpu-cpu, lod | [references/optimization.md](references/optimization.md) |
| shader-math, effect-algo, shader-ref | [references/shader-references.md](references/shader-references.md) |
| blender | [references/asset-creation.md](references/asset-creation.md) |
| asset-mgmt, tag-material, niagara-data, anim-notify, tween | [references/integration.md](references/integration.md) |

### 3. Search project source for examples

Use Grep to find real usage in the current project's `Source/` directory. Show 2-3 representative examples with surrounding context.

**Search patterns by topic:**

| Topic | Pattern | Scope |
|-------|---------|-------|
| master | `MaterialFunction\|MF_\|MaterialLayer` | `Content/**` |
| instance | `SetMaterial\|MaterialInstance` | `Source/**/*.cpp` |
| parameter | `SetScalarParameterValue\|SetVectorParameterValue\|SetTextureParameterValue` | `Source/**/*.cpp` |
| system | `UNiagaraSystem\|UNiagaraComponent` | `Source/**/*.h` |
| module | `ScratchPad\|NiagaraModule` | `Source/**/*.h` |
| data-interface | `NiagaraDataInterface\|SetNiagaraArray\|GetNiagaraArray` | `Source/**/*.cpp` |
| renderer | `NiagaraSpriteRenderer\|NiagaraMeshRenderer\|NiagaraRibbonRenderer` | `Content/**` |
| asset-mgmt | `DeveloperSettings\|TSoftObjectPtr\|RequestAsyncLoad` | `Source/**/*.h` |
| tag-material | `HighlightComponent\|SetMaterial\|ComponentHasTag\|SetRenderCustomDepth` | `Source/**/*.cpp` |
| niagara-data | `NiagaraDataInterfaceArrayFunctionLibrary\|SetNiagaraArrayVector\|GetNiagaraArrayVector` | `Source/**/*.cpp` |
| anim-notify | `UAnimNotifyState\|UAnimNotify\|NotifyTick\|NotifyBegin` | `Source/**/*.h` |
| tween | `Tween\|Easing\|FMath::InterpEase\|InterpTo` | `Source/**/*.cpp` |
| shader-math | `CustomExpression\|Noise\|SDF\|Fresnel\|RotateUV` | `Source/**/*.cpp` |
| effect-algo | `Dissolve\|Fresnel\|Flowmap\|ScanLine\|Distortion\|Intersection` | `Source/**/*.cpp` |
| shader-ref | (no project search — external reference only) | — |

### 4. Output format

```
## <Topic> — VFX Material Advisor

### Overview
- [Core concept and when to use]

### Design Guidelines
- [Key rules and best practices from reference]

### Pattern
[Standard UE pattern with code/node example from reference]

### Project Examples
**<file:line>**
[Actual project code excerpt with context]

### Pitfalls
- [Common mistakes for this topic]

### Related
- <related-topic-1> (`/game-art:vfx-material-advisor topic1`)
- <related-topic-2> (`/game-art:vfx-material-advisor topic2`)
```
