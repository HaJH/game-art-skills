# Export — Designer 가 무엇을 뱉는가

**여기까지가 이 스킬이다.** 나온 파일을 어디에 두는지, 어떤 이름을 붙이는지, 엔진에서 어떤
임포트 설정으로 받는지는 부르는 쪽 프로젝트가 정한다.

## 두 가지 산출물

| | 무엇 | 언제 |
|---|---|---|
| 비트맵 (png/tga/exr/…) | 계산이 끝난 이미지 | 받는 쪽이 텍스처만 필요할 때 |
| `.sbsar` | 쿠킹된 그래프. 파라미터가 살아 있다 | 받는 쪽에서 값을 바꿔야 할 때 |

`.sbsar` 는 파라미터가 살아 있는 대신 런타임에 계산 비용이 있다. 값을 안 바꿀 것이면 비트맵이
싸다.

`.sbs` 는 편집용 원본이고 배포물이 아니다. 다만 **원본 없는 텍스처는 고칠 수 없으므로** 어딘가에
남긴다 — 어디에 남길지는 프로젝트 규약.

## 출력 노드 — identifier 와 usage

출력 노드는 두 가지 이름을 갖는다.

| | 형태 | 예 |
|---|---|---|
| identifier | 전부 소문자 | `basecolor` `normal` `roughness` `metallic` `height` `ambientocclusion` `opacity` `specularlevel` |
| usage | camelCase | `baseColor` `normal` `roughness` `metallic` `height` `ambientOcclusion` `opacity` `specularLevel` |

(Designer 의 `resources/templates/01_01_pbr_metallic_roughness.sbs` 에서 확인한 것.)

**usage 를 반드시 붙인다.** 받는 쪽이 어떤 출력이 어떤 채널인지 자동으로 잡는 근거가 usage 다.
안 붙이면 이름으로 추측하거나 사람이 손으로 연결해야 한다.

표준 세트 밖의 usage 도 템플릿에 있다 — `coatColor` `coatNormal` `coatRoughness`
`coatSpecularLevel` `coatOpacity` `sheenColor` `sheenRoughness` `sheenOpacity`
`anisotropyLevel` `anisotropyAngle` `translucency` `scatteringDistanceScale` `IOR`
`specularEdgeColor` `scatter`.

## 색공간과 비트뎁스

**색인가 데이터인가로 갈린다.**

| 출력 | 색공간 | 비트뎁스 |
|---|---|---|
| basecolor, 그 외 색 | sRGB | 8bit |
| normal | 선형 | 8bit (16bit 도 무방) |
| roughness, metallic, AO, opacity | 선형 | 8bit |
| height | 선형 | **16bit** |
| 플로우맵·팩 텍스처 | 선형 | **16bit** |

`basecolor` 를 제외한 거의 전부가 **값**이지 색이 아니다. sRGB 로 굽으면 감마가 먹어서 값이
틀어진다.

height 와 플로우맵을 8bit 로 굽지 않는다 — 계단이 노멀과 흐름에서 증폭된다.

## 커맨드라인

설치본에 세 개가 있다.

| 실행 파일 | 무엇 |
|---|---|
| `sbscooker` | `.sbs` → `.sbsar` |
| `sbsrender` | `.sbsar` → 이미지 |
| `sbsupdater` | 옛 `.sbs` 를 현재 포맷으로 |

### `sbsrender render` 의 주요 옵션

```
--input, --inputs <path>          입력 sbsar
--input-graph <graph_url>         패키지에 그래프가 여럿일 때 고르기
--input-graph-output <name>       특정 출력만
--input-graph-output-usage <name> usage 로 출력 고르기
--output-path <path>
--output-name <name>
--output-format <format>          png tga tif exr dds psd bmp jpg hdr webp ...  (기본 png)
--output-bit-depth <name>         8 | 16 | 16f | 32f
--output-colorspace <string>
--set-value <input_identifier>@<value>
--set-output-bit-depth <arg>      출력별
--set-output-format <arg>         출력별
--use-preset <name>
```

`--output-bit-depth` 는 **출력 이미지의 깊이만** 바꾼다. 계산은 쿠킹된 그래프의 깊이로 그대로
돈다 — 그래프가 8bit 로 계산했다면 16bit 로 뽑아도 정보가 늘지 않는다. 정밀도가 필요하면
그래프 쪽 비트뎁스를 올린다 (`performance`).

### 배치

파라미터를 바꿔가며 여러 장 뽑는 것이 `--set-value` 다. 플립북 프레임, 변형 세트, 해상도별
버전이 전부 같은 방식이다.

```bash
sbscooker --inputs material.sbs --output-path ./cooked
sbsrender render --input ./cooked/material.sbsar \
  --set-value wear@0.8 --output-name material_worn --output-path ./out
```

## 함정

- **usage 를 안 붙인다.** 받는 쪽이 채널을 자동으로 못 잡는다
- **identifier 를 camelCase 로 쓴다.** identifier 는 소문자, usage 가 camelCase 다
- **전부 sRGB 로 굽는다.** basecolor 말고는 데이터다
- **height 를 8bit 로 굽는다.** 노멀에서 띠가 보인다
- **`--output-bit-depth` 로 정밀도를 올리려 한다.** 계산 깊이는 안 바뀐다
- **`.sbs` 를 배포한다.** 배포물은 `.sbsar` 나 비트맵이다. `.sbs` 는 원본
- **출력 노드에 디버그용을 남긴다.** sbsar 인터페이스에 그대로 나온다
