# Shader Math & Algorithm Reference

## shader-math — Core Math Functions

### Noise Functions

| Type | Description | Use Case |
|------|-------------|----------|
| **Perlin Noise** | Gradient noise, smooth interpolation | Terrain, organic distortion, cloud |
| **Simplex Noise** | Perlin 개선, 더 적은 artifact | 대부분의 Perlin 대체 |
| **Worley (Voronoi)** | Cell-based, 최근접 거리 | Caustics, 균열, 세포 패턴 |
| **Value Noise** | Lattice point 보간 | 간단한 랜덤 패턴 |
| **FBM (Fractal Brownian Motion)** | Noise 옥타브 합산 | 구름, 연기, 지형 디테일 |
| **Curl Noise** | Divergence-free noise field | Fluid motion, 파티클 궤적 |

**FBM pattern (HLSL):**
```hlsl
float fbm(float2 uv, int octaves) {
    float value = 0.0;
    float amplitude = 0.5;
    float frequency = 1.0;
    for (int i = 0; i < octaves; i++) {
        value += amplitude * noise(uv * frequency);
        amplitude *= 0.5;   // persistence
        frequency *= 2.0;   // lacunarity
    }
    return value;
}
```

**UE Custom node 사용 시**: Custom Expression 노드에 HLSL 직접 작성 가능. 단, `#include`는 `/Engine/Private/` 경로만 허용.

### SDF (Signed Distance Functions)

2D/3D 도형의 부호 있는 거리 함수. 조합(union/intersection/subtraction)으로 복잡한 형태 생성.

**기본 2D SDF:**
```hlsl
// Circle
float sdCircle(float2 p, float r) { return length(p) - r; }

// Box
float sdBox(float2 p, float2 b) {
    float2 d = abs(p) - b;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// Rounded Box
float sdRoundedBox(float2 p, float2 b, float r) {
    return sdBox(p, b - r) - r;
}
```

**SDF 연산:**
```hlsl
float opUnion(float d1, float d2) { return min(d1, d2); }
float opSubtract(float d1, float d2) { return max(-d1, d2); }
float opIntersect(float d1, float d2) { return max(d1, d2); }
float opSmoothUnion(float d1, float d2, float k) {
    float h = clamp(0.5 + 0.5 * (d2 - d1) / k, 0.0, 1.0);
    return lerp(d2, d1, h) - k * h * (1.0 - h);
}
```

**UE에서 SDF 활용**: Masked material의 Opacity Mask, UI 도형, 디졸브 마스크, 실드 이펙트 경계선.

### UV Manipulation

| Pattern | Formula | Use Case |
|---------|---------|----------|
| **Polar UV** | `atan2(uv.y, uv.x), length(uv)` | 방사형 패턴, 소용돌이 |
| **Radial Gradient** | `1.0 - length(uv - 0.5) * 2.0` | 원형 감쇠, 파티클 |
| **UV Scroll** | `uv + time * speed` | 흐르는 텍스처 |
| **UV Rotation** | `2x2 rotation matrix` | 텍스처 회전 |
| **UV Distortion** | `uv + noise(uv) * strength` | 열기, 물 굴절 |
| **Parallax** | `uv + viewDir.xy * height` | 깊이감 |
| **Flowmap** | `lerp(tex(uv+flow*t), tex(uv+flow*(t+0.5)), blend)` | 방향성 흐름 |

**UV Rotation (HLSL):**
```hlsl
float2 rotateUV(float2 uv, float angle, float2 pivot) {
    float s = sin(angle);
    float c = cos(angle);
    uv -= pivot;
    uv = float2(uv.x * c - uv.y * s, uv.x * s + uv.y * c);
    return uv + pivot;
}
```

### Easing & Interpolation

```hlsl
// Smooth step variations
float easeInQuad(float t)    { return t * t; }
float easeOutQuad(float t)   { return t * (2.0 - t); }
float easeInOutQuad(float t) { return t < 0.5 ? 2.0*t*t : -1.0 + (4.0-2.0*t)*t; }
float easeInCubic(float t)   { return t * t * t; }
float easeOutCubic(float t)  { float f = t - 1.0; return f*f*f + 1.0; }

// Sine easing
float easeInSine(float t)  { return 1.0 - cos(t * PI * 0.5); }
float easeOutSine(float t) { return sin(t * PI * 0.5); }

// Exponential
float easeOutExpo(float t) { return t == 1.0 ? 1.0 : 1.0 - pow(2.0, -10.0 * t); }

// Elastic
float easeOutElastic(float t) {
    return sin(-13.0 * (t + 1.0) * PI * 0.5) * pow(2.0, -10.0 * t) + 1.0;
}
```

### Color Math

```hlsl
// RGB to HSV
float3 rgb2hsv(float3 c) {
    float4 K = float4(0.0, -1.0/3.0, 2.0/3.0, -1.0);
    float4 p = lerp(float4(c.bg, K.wz), float4(c.gb, K.xy), step(c.b, c.g));
    float4 q = lerp(float4(p.xyw, c.r), float4(c.r, p.yzx), step(p.x, c.r));
    float d = q.x - min(q.w, q.y);
    float e = 1.0e-10;
    return float3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

// HSV to RGB
float3 hsv2rgb(float3 c) {
    float3 p = abs(frac(c.xxx + float3(1.0, 2.0/3.0, 1.0/3.0)) * 6.0 - 3.0);
    return c.z * lerp(float3(1,1,1), clamp(p - 1.0, 0.0, 1.0), c.y);
}

// Overlay blend
float overlay(float base, float blend) {
    return base < 0.5 ? 2.0*base*blend : 1.0 - 2.0*(1.0-base)*(1.0-blend);
}
```

### Wave Functions

```hlsl
// Periodic patterns
float sawtooth(float t)  { return frac(t); }
float triangle(float t)  { return abs(2.0 * frac(t) - 1.0); }
float squareWave(float t) { return step(0.5, frac(t)); }

// Pulse (controllable width)
float pulse(float t, float width) {
    return step(0.5 - width*0.5, frac(t)) * step(frac(t), 0.5 + width*0.5);
}
```

### Pitfalls
- UE Custom 노드에서 `#include`는 제한적 — `/Engine/Private/Common.ush` 등만 가능
- `atan2`는 UE Material에서 `Arctangent2` 노드로 대체
- Noise 함수를 Custom 노드에 직접 구현하면 인스트럭션 비용 높음 — UE 내장 Noise 노드 우선 사용
- `pow(x, y)`에서 x가 음수면 NaN — `pow(abs(x), y)` 사용

---

## effect-algo — Common Effect Algorithms

### Dissolve

```hlsl
// Noise 기반 디졸브
float noise = tex2D(NoiseTex, uv).r;
float dissolve = step(DissolveAmount, noise);           // hard edge
float softDissolve = smoothstep(DissolveAmount - Edge, DissolveAmount, noise);  // soft edge

// Edge emission (디졸브 경계선 발광)
float edgeMask = smoothstep(DissolveAmount, DissolveAmount + EdgeWidth, noise)
               - smoothstep(DissolveAmount + EdgeWidth, DissolveAmount + EdgeWidth*2, noise);
float3 finalColor = lerp(BaseColor, EdgeColor * EdgeIntensity, edgeMask);
```

**UE 구현**: Opacity Mask에 noise - DissolveAmount 연결. Emissive에 edge mask * color.

### Fresnel / Rim Light

```hlsl
float fresnel = pow(1.0 - saturate(dot(Normal, ViewDir)), Power);
// Bias 추가
float fresnel = pow(1.0 - saturate(dot(Normal, ViewDir)), Power) * Scale + Bias;
```

**UE 구현**: Fresnel 내장 노드 있음 (ExponentIn, BaseReflectFractionIn).

### Flowmap

```hlsl
float2 flow = tex2D(FlowMap, uv).rg * 2.0 - 1.0;  // [-1,1] range
float phase0 = frac(Time * Speed);
float phase1 = frac(Time * Speed + 0.5);
float blend  = abs(phase0 * 2.0 - 1.0);  // triangle wave for blend

float3 tex0 = tex2D(MainTex, uv + flow * phase0);
float3 tex1 = tex2D(MainTex, uv + flow * phase1);
float3 result = lerp(tex0, tex1, blend);   // seamless loop
```

### Scan Line / Hologram

```hlsl
float scanLine = sin(WorldPos.z * Frequency + Time * ScrollSpeed);
scanLine = smoothstep(0.0, Thickness, scanLine);

// Hologram: scanline + fresnel + flicker
float hologram = scanLine * fresnel * (0.8 + 0.2 * sin(Time * FlickerSpeed));
```

### Edge Detection / Outline

```hlsl
// Depth-based edge (post-process)
float depth   = tex2D(SceneDepth, uv).r;
float depthL  = tex2D(SceneDepth, uv + float2(-TexelSize.x, 0)).r;
float depthR  = tex2D(SceneDepth, uv + float2( TexelSize.x, 0)).r;
float depthU  = tex2D(SceneDepth, uv + float2(0,  TexelSize.y)).r;
float depthD  = tex2D(SceneDepth, uv + float2(0, -TexelSize.y)).r;
float edge = abs(depthL - depthR) + abs(depthU - depthD);
edge = step(Threshold, edge);

// Normal-based edge (Sobel on scene normal)
// More stable for curved surfaces
```

### Shield / Force Field

```hlsl
// Intersection highlight (depth difference)
float sceneDepth = LinearEyeDepth(tex2D(SceneDepth, screenUV).r);
float pixelDepth = IN.screenPos.w;
float intersection = 1.0 - saturate((sceneDepth - pixelDepth) / IntersectionWidth);

// Combine with fresnel + hex pattern
float shield = max(fresnel, intersection) * HexPattern(uv);
```

### Distortion / Refraction

```hlsl
// Screen UV offset
float2 distortion = normalMap.rg * 2.0 - 1.0;
float2 distortedUV = screenUV + distortion * Strength;
float3 refracted = tex2D(SceneColor, distortedUV);
```

**UE 구현**: Refraction 핀 사용 (Translucent blend mode 필수).

### Pitfalls
- Dissolve에서 DissolveAmount 0/1 경계에서 artifact 주의 — clamp 필요
- Flowmap phase blending 없으면 텍스처 점프 발생
- Depth-based 이펙트는 카메라 near/far plane 설정에 민감
- Shield intersection은 Translucent에서만 동작 (SceneDepth 접근 필요)

---

## External References

### Essential — 셰이더 수학 기초

| Resource | Description |
|----------|-------------|
| [The Book of Shaders](https://thebookofshaders.com/) | 셰이더 프로그래밍 입문서. Noise, SDF, 패턴 생성 등 수학적 기초를 인터랙티브하게 설명. 엔진 무관. |
| [Inigo Quilez — Articles](https://iquilezles.org/articles/) | SDF, noise, 수학 함수, 절차적 패턴의 바이블. 특히 SDF 2D/3D, smooth min, palette 함수 필수. |
| [Inigo Quilez — Shadertoy](https://www.shadertoy.com/user/iq) | 위 아티클의 실제 구현. 알고리즘을 코드로 볼 때 유용. |

### Intermediate — 이펙트 구현 & 패턴

| Resource | Description |
|----------|-------------|
| [Shadertoy](https://www.shadertoy.com/) | GLSL 기반 실시간 셰이더 커뮤니티. 이펙트 알고리즘 검색 및 참고에 최적. |
| [Ronja's Shader Tutorials](https://www.ronja-tutorials.com/) | Unity 기반이지만 2D SDF, noise, dissolve, outline 등 알고리즘 설명이 명확. 수학 중심. |
| [Catlike Coding](https://catlikecoding.com/unity/tutorials/) | Flow map, noise, SDF, 절차적 생성 등. 수학적 원리 설명이 깊음. Unity 코드지만 이론 이전 가능. |
| [Ben Cloward — YouTube](https://www.youtube.com/@BenCloward) | **UE 기반** 셰이더 튜토리얼. Material Editor 노드 구성을 직접 보여줌. 가장 직접적으로 적용 가능. |

### Advanced — 셰이더 수학 & GPU

| Resource | Description |
|----------|-------------|
| [GPU Gems (NVIDIA)](https://developer.nvidia.com/gpugems/gpugems/contributors) | GPU 렌더링 기법 백과사전. Caustics, subsurface scattering, volumetric 등 고급 기법. |
| [GPU Pro / GPU Zen series](https://www.realtimerendering.com/) | 실시간 렌더링 기법 논문 모음. 최신 기법 참고. |
| [Lusion Labs — Case Studies](https://lusion.co/) | WebGL 기반 크리에이티브 이펙트. 예술적 셰이더 영감. |

### Code Repositories

| Repository | Description |
|------------|-------------|
| [przemyslawzaworski/Unity3D-CG-programming](https://github.com/przemyslawzaworski/Unity3D-CG-programming) | CG/HLSL 셰이더 예제 모음. Unity지만 HLSL 코드 자체는 UE Custom 노드에 이식 가능. Volumetric, raymarching, SDF 등 다양. |
| [lettier/3d-game-shaders-for-beginners](https://github.com/lettier/3d-game-shaders-for-beginners) | SSAO, bloom, depth of field, outline 등 게임 셰이더 기법을 단계별로 설명. 엔진 무관 이론. |
| [QianMo/Game-Programmer-Study-Notes](https://github.com/QianMo/Game-Programmer-Study-Notes) | GPU Gems, GPU Pro 시리즈 요약 + 셰이더 기법 정리. 방대한 레퍼런스 인덱스. |
| [Jam3/glsl-fast-gaussian-blur](https://github.com/Jam3/glsl-fast-gaussian-blur) | 최적화된 Gaussian blur 구현. Post-process blur 참고. |
| [ashima/webgl-noise](https://github.com/ashima/webgl-noise) | Simplex noise GLSL 레퍼런스 구현. Noise 함수 이식 시 참고. |

### UE Specific

| Resource | Description |
|----------|-------------|
| [Ryan Brucks — Blog](https://shaderbits.com/blog) | Epic Games TA 출신. UE 머티리얼 고급 기법 (Volumetric, Ray Marching in Material 등). |
| [UE Material Expressions Reference](https://dev.epicgames.com/documentation/en-us/unreal-engine/unreal-engine-material-expressions-reference) | 공식 Material Expression 문서. Custom 노드 대신 내장 노드 확인용. |

### Note on Cross-Engine Reference
- **GLSL → HLSL**: 문법 유사. `vec2/3/4` → `float2/3/4`, `mix` → `lerp`, `fract` → `frac`, `mod` → `fmod`, `texture` → `tex2D`
- **Unity CG/HLSL → UE HLSL**: 대부분 직접 이식 가능. `_Time` → `Time` 파라미터, `_MainTex` → 텍스처 파라미터로 대체
- **Shadertoy → UE Custom Node**: `fragCoord/iResolution` → `UV`, `iTime` → `Time` 파라미터. `mainImage` 함수 본체만 추출하여 Custom Expression에 사용
