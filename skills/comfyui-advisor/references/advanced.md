# Advanced - 고급 기법 개요

이 문서는 각 기법의 **개념과 용도**를 다룬다. 깊이 있는 워크플로우 구성은 추후 전문 스킬에서 다룰 예정.

## ControlNet

입력 이미지의 **구조적 정보**(포즈, 윤곽선, 깊이 등)를 추출하여 생성 이미지의 구도를 제어하는 기법.

**핵심 아이디어:** "이 포즈/구도를 유지하면서 다른 스타일로 그려줘"

### 주요 ControlNet 모델

| 모델 | 입력 | 용도 |
|------|------|------|
| **Canny** | 윤곽선(엣지) | 외곽선 기반 구도 제어 |
| **Depth** | 깊이 맵 | 원근/공간감 유지 |
| **OpenPose** | 관절 포즈 | 인물 포즈 제어 |
| **Scribble** | 손 스케치 | 러프 스케치 → 완성 이미지 |
| **Lineart** | 선화 | 선화 채색 |
| **SoftEdge** | 부드러운 윤곽 | Canny보다 유연한 구도 |
| **Normal Map** | 노멀 맵 | 표면 디테일/조명 제어 |
| **Tile** | 타일/패턴 | 디테일 유지 업스케일, 텍스처 |
| **IP-Adapter** | 참조 이미지 | 스타일/구도 참조 (아래 별도 설명) |

### ComfyUI에서의 사용
- **Apply ControlNet** 노드: CONDITIONING에 ControlNet 조건을 추가
- **strength**: 제어 강도 (0.0~2.0, 보통 0.5~1.0)
- **start_percent / end_percent**: 전체 스텝 중 ControlNet이 적용되는 구간
  - 초반에만 적용(0.0~0.5): 대략적 구도만 잡고 세부는 자유롭게
  - 전체 적용(0.0~1.0): 엄격한 구도 제어

### Preprocessor (전처리기)
- 입력 이미지에서 ControlNet 조건 맵을 추출하는 노드
- 예: Canny Edge Detector, Depth Estimator (MiDaS/Zoe), OpenPose Detector
- 직접 조건 맵을 그릴 수도 있음 (스케치, 깊이 맵 등)

## IP-Adapter (Image Prompt Adapter)

참조 이미지의 **스타일이나 주제**를 생성에 반영. ControlNet과 달리 구조가 아닌 "느낌"을 전달.

**핵심 아이디어:** "이 이미지 같은 분위기/스타일로 만들어줘"

**모델 종류:**
| 모델 | 용도 |
|------|------|
| **IP-Adapter** | 기본. 스타일 + 내용 반영 |
| **IP-Adapter Plus** | 더 강한 이미지 유사성 |
| **IP-Adapter Face** | 얼굴 특징 전이 |
| **IP-Adapter FaceID** | 얼굴 ID 보존 (InsightFace 필요) |

**weight 조절:**
- 0.3~0.5: 가벼운 스타일 참조
- 0.7~1.0: 강한 유사성
- 높을수록 텍스트 프롬프트 영향력 감소

## Inpainting

이미지의 **특정 영역만** 마스크로 지정하여 재생성.

**용도:**
- 얼굴이나 손 수정
- 특정 요소 교체/추가/제거
- 배경 일부 수정

**ComfyUI 워크플로우:**
1. 원본 이미지 + 마스크 이미지 준비
2. VAE Encode (for Inpainting) 또는 Set Latent Noise Mask 사용
3. KSampler에서 denoise 조절 (0.5~0.8 일반적)

**팁:**
- 마스크 경계를 약간 넓게 잡으면 자연스러운 블렌딩
- Inpainting 전용 모델이 별도로 있음 (경계 처리 우수)
- denoise가 낮으면 원본에 가깝고, 높으면 자유로운 재생성

## Outpainting

이미지 **바깥 영역을 확장**하여 새 콘텐츠 생성.

- Inpainting의 변형. 캔버스를 확장하고 빈 영역을 마스크로 지정
- 원본 이미지의 스타일/내용과 일관되게 확장

## Upscaling (업스케일)

저해상도 이미지를 고해상도로 확대.

### 방법별 비교
| 방법 | 속도 | 품질 | VRAM | 설명 |
|------|------|------|------|------|
| **Latent Upscale** | 빠름 | 보통 | 낮음 | 잠재 공간에서 보간. 빠르지만 디테일 부족 |
| **Pixel Upscale (모델)** | 보통 | 높음 | 중간 | ESRGAN 등 업스케일 모델 사용 |
| **Hires Fix** | 느림 | 높음 | 높음 | 업스케일 후 KSampler로 디테일 추가 |
| **Tiled Upscale** | 느림 | 높음 | 낮음 | 이미지를 타일로 분할하여 처리. VRAM 절약 |

### 주요 업스케일 모델
| 모델 | 특징 |
|------|------|
| **4x-UltraSharp** | 범용 고품질 |
| **4x_NMKD-Siax** | 실사 이미지에 강함 |
| **4x-AnimeSharp** | 애니메이션 스타일 특화 |
| **ESRGAN_4x** | 기본 업스케일러 |

## Regional Prompting (영역별 프롬프트)

이미지의 서로 다른 영역에 서로 다른 프롬프트를 적용.

**예시:** 왼쪽에는 "red haired girl", 오른쪽에는 "blue ocean"

**ComfyUI 방법:**
- **Conditioning Set Area** 노드로 영역별 조건 설정
- **Conditioning Combine**으로 합침
- 또는 커스텀 노드 사용 (ComfyUI-Impact-Pack 등)

## CLIP Skip

CLIP 모델의 마지막 N개 레이어를 건너뛰는 설정.

- **CLIP Skip 1** (기본): 모든 레이어 사용. 프롬프트에 가장 충실
- **CLIP Skip 2**: 마지막 1개 레이어 스킵. 약간 더 창의적/예술적
- 애니메이션 모델은 CLIP Skip 2를 권장하는 경우가 많음
- ComfyUI: **CLIP Set Last Layer** 노드에서 `-1`(Skip 1) 또는 `-2`(Skip 2) 설정
