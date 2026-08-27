# Prompts - 프롬프트 엔지니어링

## 프롬프트 기본 구조

프롬프트는 이미지 생성의 "지시문". 잘 구성된 프롬프트가 결과 품질을 크게 좌우한다.

### 권장 구조 (일반적 순서)

```
[품질 태그], [주제/인물], [동작/포즈], [의상/외형], [배경/환경], [조명], [카메라/구도], [스타일]
```

**예시:**
```
masterpiece, best quality, 1girl, long black hair, standing in flower field,
white dress, golden hour lighting, from below, oil painting style
```

**왜 이 순서?**: CLIP은 앞쪽 토큰에 더 많은 가중치를 부여하는 경향이 있음. 가장 중요한 요소를 앞에 배치.

## Positive Prompt (긍정 프롬프트)

원하는 이미지를 서술. **있어야 할 것**을 기술.

### 자주 사용되는 품질 태그
| 태그 | 효과 |
|------|------|
| `masterpiece` | 전반적 품질 향상 |
| `best quality` | 디테일 향상 |
| `high resolution` | 선명도 향상 |
| `detailed` | 세부 묘사 증가 |
| `8k uhd` | 고해상도 느낌 |
| `photorealistic` | 실사 스타일 (실사 모델용) |
| `illustration` | 일러스트 스타일 (애니 모델용) |

### 구도/카메라 관련
| 태그 | 효과 |
|------|------|
| `close-up` | 클로즈업 |
| `full body` | 전신 |
| `portrait` | 인물 초상 |
| `from above/below/side` | 카메라 앵글 |
| `wide shot` | 넓은 화면 |
| `dynamic angle` | 역동적 앵글 |
| `depth of field` | 배경 흐림 (피사계 심도) |

### 조명 관련
| 태그 | 효과 |
|------|------|
| `golden hour` | 황금빛 석양 조명 |
| `dramatic lighting` | 강한 명암 대비 |
| `soft lighting` | 부드러운 조명 |
| `studio lighting` | 스튜디오 조명 |
| `rim lighting` | 윤곽 조명 |
| `volumetric lighting` | 체적 조명 (빛줄기) |
| `backlit` | 역광 |

## Negative Prompt (부정 프롬프트)

원하지 않는 요소를 서술. **없어야 할 것**을 기술.

### 범용 네거티브 프롬프트 (시작점)
```
worst quality, low quality, normal quality, lowres, blurry, jpeg artifacts,
watermark, text, signature, username, artist name
```

### 인물 관련 추가
```
bad anatomy, bad hands, extra fingers, missing fingers, extra limbs,
deformed, disfigured, mutated, ugly, duplicate
```

### 네거티브 임베딩 활용
```
embedding:EasyNegative, embedding:BadDream
```
→ 긴 네거티브 프롬프트를 하나의 토큰으로 압축. 토큰 절약 + 효과적

## 가중치 (Weight)

특정 단어의 영향력을 조절.

### ComfyUI/A1111 공통 문법
| 문법 | 효과 | 예시 |
|------|------|------|
| `(word)` | 1.1배 강조 | `(beautiful eyes)` |
| `((word))` | 1.21배 강조 (1.1^2) | `((detailed face))` |
| `(word:1.5)` | 1.5배 강조 (수치 지정) | `(red hair:1.3)` |
| `(word:0.5)` | 0.5배 약화 | `(background:0.5)` |

**가중치 팁:**
- 1.0이 기본. 1.3~1.5 이상은 아티팩트 위험
- 너무 높은 가중치 → 이미지 왜곡, 색번짐, 구도 깨짐
- 약화(0.5 등)는 "완전 제거"가 아님. 영향력을 줄일 뿐

## BREAK 키워드

프롬프트를 청크(chunk)로 분리. 각 청크가 별도의 77토큰 블록으로 처리됨.

```
red haired girl in blue dress BREAK forest background with sunlight
```

**용도:**
- 긴 프롬프트에서 개념 간 혼합(bleed) 방지
- "빨간 머리인데 드레스도 빨간색으로 됨" 같은 문제 완화

## 프롬프트 작성 팁

### DO
- 구체적으로 작성 ("girl" 보다 "young woman with long black hair")
- 시각적으로 묘사 가능한 것만 작성 (감정, 추상 개념은 효과 제한적)
- 원하는 스타일을 명확히 (모델 특성에 맞는 태그 사용)
- 토큰 수 의식 — 핵심 요소를 앞에 배치

### DON'T
- 자연어 문장으로 길게 쓰지 않기 (태그/키워드 나열이 더 효과적)
- 부정문 사용 안 하기 ("no glasses" → 네거티브 프롬프트에 "glasses" 추가)
- 모순되는 태그 사용 안 하기 ("photorealistic, anime style")
- 과도한 품질 태그 남발 안 하기 (3~4개면 충분)

## 모델별 프롬프트 차이

| 모델 유형 | 프롬프트 스타일 |
|-----------|----------------|
| **SD 1.5** | 태그 기반. Danbooru 태그 잘 작동 |
| **SDXL** | 자연어도 비교적 잘 이해. 태그 + 서술 혼합 가능 |
| **Pony/Animagine** | Danbooru 태그 체계 최적화. `score_9, score_8_up` 등 품질 태그 |
| **Flux** | 자연어 서술에 강함. 긴 문장도 잘 처리 |

**핵심:** 사용하는 체크포인트/LoRA의 제작자 권장 프롬프트 스타일을 확인할 것.
