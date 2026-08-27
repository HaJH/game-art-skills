# Game Art Skills

Advisor and cookbook skills for game art authoring: Unreal materials and Niagara, VFX recipes, Substance 3D Designer procedural textures, and Stable Diffusion / ComfyUI image generation.

## Skills

| Skill | Use when |
|---|---|
| `/game-art:vfx-material-advisor` | Use when designing or reviewing Material, Niagara, or visual effect systems in Unreal Engine. Covers material architecture (Master Material, MF, MI hierarchy), Niagara system/emitter/module design, VFX performance optimization (instruction count, overdraw, LOD), C++ integration patterns (Dynamic Material, Niagara Parameter, AnimNotify, DeveloperSettings asset management), DCC asset creation for VFX (Blender mesh/UV/vertex color), and shader math/algorithm reference (noise, SDF, UV manipulation, easing, dissolve, fresnel, flowmap, plus curated external shader resources). Use /game-art:vfx-material-advisor <topic> to look up a specific topic. |
| `/game-art:game-vfx-cookbook` | Use when implementing specific visual effects in Unreal Engine — dissolve, shield, hologram, hit spark, trail, explosion, post-process, camera shake, screen effects, decals, vertex animation, UV-driven mesh effects (trail mesh, beam, charge disc, flowmap), environment effects (fog, rain, water), UI glitch/transition effects. Provides step-by-step recipes with node setups and implementation notes. Use /game-art:game-vfx-cookbook <category> to look up a specific category. |
| `/game-art:procedural-texture-advisor` | Use when authoring or reviewing procedural textures in Adobe Substance 3D Designer — tileable PBR materials, noise and pattern generation, seamless tiling, scatter and shape work, height-first surface authoring, mesh baking (curvature, AO, position), VFX masks, channel packing, flipbooks, flowmaps, graph structure and exposed parameters, FX-Map and Pixel Processor logic, graph cost, and export settings. Also use when a Substance node name, its colour/grayscale variant, or whether a node exists at all is in question. Not for Stable Diffusion or ComfyUI image generation. Use /game-art:procedural-texture-advisor <topic> to look up a specific topic. |
| `/game-art:comfyui-advisor` | Use when asking questions about Stable Diffusion image generation, ComfyUI workflows, model selection, prompt engineering, generation parameters, or troubleshooting image quality issues. Covers fundamentals through advanced techniques. |

## Install

Clone into your skills directory and the plugin loads on the next session:

```
git clone https://github.com/HaJH/game-art-skills.git ~/.claude/skills/game-art
```

To try it without installing: `claude --plugin-dir ./game-art-skills`.
