# Models - 모델 생태계

## 체크포인트 (Checkpoint)

Stable Diffusion의 핵심 모델 파일. U-Net + CLIP + VAE가 하나로 합쳐진 파일.

**파일 형식:**
- `.safetensors` — 안전한 형식 (권장). 악성 코드 실행 불가
- `.ckpt` — 레거시 형식. pickle 기반이라 보안 위험 있음. 가급적 사용 자제

**주요 체크포인트 계열:**

### SD 1.5 기반 (레거시, 가벼움)
| 모델 | 특징 | 용도 |
|------|------|------|
| **Stable Diffusion 1.5** | 기본 모델. 범용적 | 학습/실험 베이스 |
| **Realistic Vision** | 사실적 인물/풍경 | 실사 이미지 |
| **DreamShaper** | 반실사 + 판타지 | 다목적 |
| **Anything V5** | 애니메이션 스타일 | 애니/일러스트 |
| **RevAnimated** | 2.5D 스타일 | 반실사 일러스트 |

### SDXL 기반 (현재 생태계 중심)

SDXL이 커뮨니티 생태계의 중심축. 파인튜닝이 용이하고 LoRA 생태계가 가장 풍부.

**범용/실사:**
| 모델 | 특징 | 용도 |
|------|------|------|
| **SDXL Base 1.0** | 기본 모델 | 범용 |
| **Juggernaut XL** | 고품질 실사 | 인물/풍경 |
| **DreamShaper XL** | 다목적 고품질 | 범용 |

**애니/일러스트 (SDXL 변종 — 각각 독립된 LoRA 생태계 보유):**
| 모델 | 특징 | 태그 체계 | 용도 |
|------|------|-----------|------|
| **Pony Diffusion XL** | 멀티스타일 (애니~실사~3D) | score 태그 + Booru | 스타일 다양성 |
| **Illustrious XL** | 애니/일러스트 특화 최고 품질 | Booru 태그 | 애니/일러스트 집중 |
| **Animagine XL** | 애니메이션 특화 | Booru 태그 | 애니/일러스트 |

**Illustrious 파생 모델 (활발):**
- NoobAI-XL, Wai-ANI-illustrious 등 커뮤니티 파인튜닝 활발

**속도 특화 (SDXL 기반):**
| 모델 | 스텝 | 특징 |
|------|------|------|
| **SDXL Turbo** | 1~4 | Stability AI 공식 |
| **SDXL Lightning** | 1~4 | ByteDance 개발 |
| **Hyper-SD** | 1~4 | ByteDance, Lightning 후속 |
| **LCM LoRA** | 2~8 | LoRA 방식으로 적용 가능 |

**SDXL 변종 선택 기준:**
- 애니/일러스트만 → Illustrious 계열
- 여러 스타일 오가기 → Pony Diffusion XL
- 실사 → Juggernaut XL
- 핵심: **원하는 LoRA가 어느 생태계에 있는가**가 가장 현실적 기준

**LoRA 크로스 호환 주의:**
- Pony LoRA → Illustrious: 거의 안 됨 (가중치 구조 다름)
- SDXL LoRA → Flux: 완전 불가 (아키텍처 다름)
- CivitAI에서 "다중 모델 지원"은 대부분 별도 파일로 각각 학습된 것

### Flux 기반

**Flux.1:**
| 모델 | 특징 | 용도 |
|------|------|------|
| **Flux.1 [dev]** | 12B, 오픈소스 고품질 | 범용 T2I 주력 (비상업) |
| **Flux.1 [schnell]** | 4스텝 고속 생성 | 빠른 프리뷰 |

**Flux.2 (2025.11 공개):**
| 모델 | 파라미터 | 라이선스 | 용도 |
|------|---------|---------|------|
| **Flux.2 [pro]** | 비공개 | API 전용 | 최고 품질, 상업용 |
| **Flux.2 [max]** | 비공개 | API 전용 | 플래그십 상업 모델 |
| **Flux.2 [flex]** | 비공개 | API 전용 | 스텝/가이던스 조정 가능 |
| **Flux.2 [dev]** | 32B | 오픈 가중치 | 로컬 사용 가능 (비상업) |
| **Flux.2 [klein]** | 4B / 9B | Apache 2.0 | 경량, 실시간, 상업 가능 |

**Flux.2 주요 개선 (vs Flux.1):**
- 다중 참조 이미지 (최대 10개)
- T2I + 이미지 편집 통합 (파인튜닝 불필요)
- 최대 4MP 해상도 편집
- Mistral-3 24B VLM 결합으로 이미지 이해력 강화
- 텍스트 렌더링 정확도 향상

### SD3 / SD3.5
- MMDiT 아키텍처, Triple CLIP
- 생태계 아직 얇음, 커뮤니티 반응 미온적
- 라이선스 논란으로 Flux에 비해 채택률 낮음

### 비디오 생성 모델
| 모델 | 파라미터 | VRAM (RTX 4090) | 속도 (5초 영상) | 강점 |
|------|---------|-----------------|-----------------|------|
| **Wan 2.1** (Alibaba) | 1.3B/14B | ~8GB (1.3B) | ~4분 (480P) | 최고 품질, 리얼리즘 |
| **LTX-Video** (Lightricks) | - | 12~24GB | ~30초 | 속도 최강 |
| **LTX-2** | - | 소비자 GPU 가능 | 빠름 | 영상+오디오 동시 생성 |
| **HunyuanVideo** (Tencent) | 13B | 60~80GB (풀) | ~2~3분 | 군중/다중 캐릭터 |
| **Mochi 1** (Genmo) | 10B | 24GB+ | - | 모션 품질 (Apache 2.0) |

### 오디오 생성 모델
| 모델 | 용도 | 특징 |
|------|------|------|
| **ACE-Step** | 음악 생성 | ComfyUI 네이티브 지원 |
| **InspireMusic** (Alibaba) | 음악/노래/오디오 | 다양한 생성 모드 |
| **Fish Speech V1.5** | TTS | 다국어 정확도 최고 |
| **CosyVoice2** | TTS (실시간) | 150ms 스트리밍 |
| **Qwen3-TTS** | TTS/음성 클론 | ComfyUI 커스텀 노드 지원 |
| **LTX-2** | 영상 연동 오디오 | 비디오와 동기화 |
| **ThinkSound** | 멀티모달 오디오 | 영상→오디오, 편집 |

## 추천 워크플로우 조합 (RTX 4090 기준)

```
[이미지]
  실시간 아이디어 탐색  → Flux.2 [klein] 4B (~0.5초)
  고품질 T2I 초안       → Flux.1 [dev] FP8 (~10~15초) ← 주력
  정밀 제어/스타일      → SDXL 변종 + LoRA/ControlNet
  최고 품질 (느림)      → Flux.2 [dev] 4bit (~45~60초)

[비디오]
  빠른 프리뷰           → LTX-Video
  고품질 영상           → Wan 2.1 (1.3B)
  영상+음향 동시        → LTX-2

[오디오]
  배경음악              → ACE-Step / InspireMusic
  내레이션/음성          → Fish Speech / Qwen3-TTS
  영상 효과음            → LTX-2 / ThinkSound
```

## 체크포인트 선택 기준

1. 원하는 스타일에 맞는 모델 선택 (실사? 애니? 판타지?)
2. 사용 가능한 VRAM 확인 (SD1.5 < SDXL < Flux)
3. **커뮤니티 생태계 확인 — 원하는 LoRA가 어디에 있는가가 핵심**

## LoRA (Low-Rank Adaptation)

체크포인트를 특정 스타일/캐릭터/개념에 맞게 미세 조정한 **소형 보조 모델**.

- 체크포인트를 바꾸지 않고 스타일이나 개념을 추가
- 파일 크기가 작음 (보통 10~200MB vs 체크포인트 2~7GB)
- 여러 LoRA를 동시에 적용 가능 (스택)
- **베이스 모델별로 호환 안 됨** — 반드시 맞는 버전 사용

**사용법 (ComfyUI):**
- Load LoRA 노드 사용
- MODEL과 CLIP을 입력으로 받아 가중치 적용 후 출력
- `strength_model`: 모델에 대한 적용 강도 (기본 1.0)
- `strength_clip`: CLIP에 대한 적용 강도 (기본 1.0)

**강도 조절 팁:**
- 0.5~0.8: 자연스러운 적용 (권장 시작점)
- 1.0: 전체 강도 적용
- 1.0 초과: 과적용 — 아티팩트 발생 가능
- 여러 LoRA 스택 시 각 강도를 낮춰야 함 (합계 1.5 이하 권장)

**LoRA 종류:**
- **스타일 LoRA**: 특정 화풍, 렌더링 스타일
- **캐릭터 LoRA**: 특정 인물/캐릭터 학습
- **컨셉 LoRA**: 특정 의상, 포즈, 장면 등
- **디테일 LoRA**: 손, 눈 등 세부 품질 향상

## VAE (Variational Autoencoder)

잠재 공간 ↔ 픽셀 공간 변환을 담당.

- 체크포인트에 보통 내장되어 있음
- 별도 VAE를 사용하면 색상/디테일이 달라질 수 있음

**자주 사용되는 VAE:**
| VAE | 대상 | 특징 |
|-----|------|------|
| **vae-ft-mse-840000** | SD 1.5 | 범용, 안정적. 색상 밸런스 좋음 |
| **kl-f8-anime2** | SD 1.5 (애니) | 선명한 색상 |
| **sdxl_vae** | SDXL | SDXL 기본 VAE |
| **ae (Flux)** | Flux | Flux 전용 VAE |

**VAE 선택 기준:**
- 체크포인트 내장 VAE로 충분한 경우가 많음
- 색이 바래 보이거나 흐릿하면 별도 VAE 시도
- 체크포인트 제작자가 권장하는 VAE가 있으면 사용

## 임베딩 (Textual Inversion / Embedding)

CLIP 텍스트 인코더에 새로운 "단어"를 추가하는 방식.

- 특정 스타일이나 개념을 하나의 토큰으로 표현
- 네거티브 프롬프트용으로 많이 사용 (품질 저하 요소 제거)
- 파일 크기 매우 작음 (수 KB)

**대표적인 네거티브 임베딩:**
- **EasyNegative**: 일반적인 결함 제거
- **BadDream / UnrealisticDream**: 실사 모델용 결함 제거
- **bad-hands-5**: 손 결함 감소

**사용법 (ComfyUI):**
- 임베딩 파일을 `embeddings/` 폴더에 배치
- 프롬프트에서 `embedding:파일명` 형태로 참조
- 예: `embedding:EasyNegative`

## 모델 다운로드 소스

| 소스 | 특징 |
|------|------|
| **CivitAI** | 최대 커뮤니티. 모델+LoRA+워크플로우+예시 통합 허브 |
| **Hugging Face** | 공식 모델 배포처. 기술 문서 상세 |

**CivitAI AIR (AI Resource) 시스템:**
- URN 형식으로 모델을 고유하게 참조: `urn:air:{base}:{type}:civitai:{modelId}@{versionId}`
- civitai_comfy_nodes 설치 시 AIR로 자동 다운로드/로드 가능
- 워크플로우 공유 시 모델 자동 해석의 핵심

**다운로드 시 확인사항:**
1. `.safetensors` 형식 선호
2. 모델 세대 확인 (SD1.5용 LoRA를 SDXL에 쓸 수 없음)
3. 트리거 워드 확인 (LoRA 활성화에 필요한 특정 키워드)
4. 권장 설정 확인 (CFG, 샘플러, 강도 등)

## 워크플로우 커뮤니티

| 플랫폼 | 특징 |
|--------|------|
| **CivitAI** | 모델+워크플로우 통합 허브. 사실상 메인 |
| **ComfyWorkflows** | 워크플로우 전문 공유 |
| **Comfy.org Templates** | 공식 기본 템플릿 |
| **GitHub 리포지토리들** | 기술 문서가 잘 된 고급 워크플로우 |
| **Shakker AI** | 온라인 워크플로우 매니저 |
