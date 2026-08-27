# Workflows - ComfyUI 워크플로우

## ComfyUI 기본 개념

ComfyUI는 **노드 기반** 이미지 생성 도구. 각 노드가 하나의 기능을 담당하며, 노드를 연결하여 파이프라인을 구성한다.

**장점:**
- 각 단계를 시각적으로 확인 가능
- 유연한 파이프라인 구성
- 중간 결과를 캐싱하여 재실행 시 빠름
- 커스텀 노드로 기능 확장 가능

## 핵심 노드 (기본 제공)

### 입력/로딩 노드
| 노드 | 역할 |
|------|------|
| **Load Checkpoint** | 체크포인트 모델(.safetensors) 로드. MODEL, CLIP, VAE 출력 |
| **Load LoRA** | LoRA 가중치 로드. MODEL과 CLIP을 입력받아 적용 후 출력 |
| **Load VAE** | 별도 VAE 파일 로드 (체크포인트 내장 VAE 대신 사용할 때) |
| **Load Image** | 이미지 파일 로드 (img2img, ControlNet 입력 등) |

### 텍스트/조건 노드
| 노드 | 역할 |
|------|------|
| **CLIP Text Encode** | 텍스트 프롬프트 → CONDITIONING 변환. Positive/Negative 각각 필요 |
| **CLIP Set Last Layer** | CLIP의 마지막 레이어 설정. -1(기본) ~ -2 이상 변경 가능 |

### 샘플링 노드
| 노드 | 역할 |
|------|------|
| **KSampler** | 핵심 생성 노드. 모델/시드/스텝/CFG/샘플러/스케줄러/조건 입력 |
| **KSampler (Advanced)** | start_step/end_step 제어 가능. 멀티패스 생성에 사용 |
| **Empty Latent Image** | 빈 잠재 이미지 생성 (txt2img 시작점). 해상도 지정 |

### 출력 노드
| 노드 | 역할 |
|------|------|
| **VAE Decode** | 잠재 이미지 → 픽셀 이미지 변환 |
| **VAE Encode** | 픽셀 이미지 → 잠재 이미지 변환 (img2img 입력) |
| **Save Image** | 이미지를 파일로 저장 |
| **Preview Image** | 이미지를 UI에 표시 (저장 안 함) |

## 기본 워크플로우 패턴

### 1. txt2img (텍스트 → 이미지)

가장 기본적인 워크플로우. 텍스트 프롬프트로부터 이미지를 생성.

```
Load Checkpoint ──→ MODEL ──→ KSampler ──→ LATENT ──→ VAE Decode ──→ Save Image
       ├──→ CLIP ──→ CLIP Text Encode (positive) ──→ CONDITIONING ──↗
       ├──→ CLIP ──→ CLIP Text Encode (negative) ──→ CONDITIONING ──↗
       └──→ VAE ──────────────────────────────────────────────────→ VAE Decode
                    Empty Latent Image ──→ LATENT ──→ KSampler
```

### 2. img2img (이미지 → 이미지)

기존 이미지를 기반으로 변형. Empty Latent Image 대신 입력 이미지를 VAE Encode하여 사용.

```
Load Image ──→ VAE Encode ──→ LATENT ──→ KSampler ──→ ...
```

**Denoise Strength**: 0.0(원본 유지) ~ 1.0(완전 재생성). 일반적으로 0.4~0.7 사용.

### 3. Hires Fix (고해상도 보정)

저해상도에서 구도 잡고 → 고해상도로 업스케일하는 2단계 방식.

```
1단계: txt2img (512x512 또는 768x768)
    ↓
Upscale Latent (또는 이미지 업스케일러)
    ↓
2단계: KSampler (낮은 denoise, 0.3~0.5)
    ↓
최종 고해상도 이미지
```

**왜 직접 고해상도로 안 하나?**: SD 1.5는 512x512, SDXL은 1024x1024로 학습됨. 학습 해상도를 크게 벗어나면 구도 깨짐, 반복 패턴 등 문제 발생.

## 노드 연결 규칙

- **같은 타입의 소켓만 연결 가능** (MODEL↔MODEL, CLIP↔CLIP 등)
- **색상으로 타입 구분**: 보라(MODEL), 노랑(CLIP), 빨강(VAE), 주황(CONDITIONING), 분홍(LATENT), 파랑(IMAGE)
- **하나의 출력은 여러 입력에 연결 가능** (분기)
- **하나의 입력에는 하나의 출력만 연결 가능**

## 자주 쓰는 유틸리티 노드

| 노드 | 용도 |
|------|------|
| **Latent Upscale** | 잠재 공간에서 업스케일 (빠르지만 품질 보통) |
| **Upscale Image (using Model)** | 업스케일 모델(ESRGAN 등)로 이미지 업스케일 |
| **Image Scale** | 이미지 크기 조절 (리사이즈) |
| **Conditioning Combine** | 두 조건을 결합 |
| **Conditioning Set Area** | 조건을 특정 영역에만 적용 (영역별 프롬프트) |
| **Set Latent Noise Mask** | Inpainting용 마스크 설정 |

## 워크플로우 관리 팁

- **워크플로우 저장**: 이미지 메타데이터에 워크플로우가 저장됨. 이미지를 ComfyUI에 드래그하면 워크플로우 복원
- **그룹(Group)**: 관련 노드를 그룹으로 묶어 정리
- **Bypass(비활성화)**: 노드를 우클릭 → Bypass로 일시 비활성화 (디버깅에 유용)
- **Mute**: 노드 출력만 차단 (노드는 실행됨)
