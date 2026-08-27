# Fundamentals - Stable Diffusion 기초 원리

## Diffusion Process

Stable Diffusion은 **노이즈 제거(denoising)** 과정으로 이미지를 생성한다.

1. 순수 노이즈(랜덤 픽셀)에서 시작
2. 매 스텝마다 노이즈를 조금씩 제거
3. 텍스트 프롬프트가 "어떤 방향으로 노이즈를 제거할지" 안내
4. 최종적으로 프롬프트에 맞는 이미지가 나타남

**핵심 비유:** 대리석 조각 — 돌덩이(노이즈)에서 불필요한 부분을 깎아내어(denoising) 형상(이미지)을 만드는 것. 프롬프트는 조각가의 설계도.

## Latent Space

Stable Diffusion은 픽셀 공간이 아닌 **잠재 공간(Latent Space)**에서 작업한다.

- **픽셀 공간**: 512x512 이미지 = 786,432개 값 (512x512x3 RGB)
- **잠재 공간**: 같은 이미지를 64x64x4 = 16,384개 값으로 압축 표현
- 약 **48배 작은 데이터**로 동일한 정보를 처리 → 속도와 VRAM 효율

이 압축/복원을 담당하는 것이 VAE(Variational Autoencoder):
- **Encoder**: 이미지 → 잠재 표현 (img2img에서 사용)
- **Decoder**: 잠재 표현 → 이미지 (최종 출력 시 사용)

## CLIP (Contrastive Language-Image Pre-training)

텍스트 프롬프트를 모델이 이해할 수 있는 숫자 벡터(임베딩)로 변환하는 모델.

- 프롬프트의 각 토큰(단어/부분단어)을 벡터로 인코딩
- 최대 토큰 수 제한이 있음 (SD 1.5: 77토큰, SDXL: 77x2)
- 토큰 제한을 넘으면 뒷부분이 잘림 → 중요한 내용을 앞에 배치해야 하는 이유

**SDXL의 Dual CLIP:**
- SDXL은 두 개의 CLIP 모델(CLIP-L, CLIP-G)을 동시에 사용
- 더 풍부한 텍스트 이해가 가능

## U-Net / DiT

실제 노이즈 제거를 수행하는 핵심 신경망.

- **U-Net**: SD 1.5, SDXL에서 사용. U자 형태의 인코더-디코더 구조
- **DiT (Diffusion Transformer)**: SD3, Flux 등 최신 모델에서 사용. Transformer 기반
- CLIP 임베딩을 조건으로 받아 "이 텍스트에 맞게 노이즈를 제거"

**Cross-Attention**: U-Net 내부에서 텍스트 조건과 이미지 특징을 연결하는 메커니즘. 프롬프트의 각 단어가 이미지의 어떤 영역에 영향을 미칠지 결정.

## SD 모델 세대별 차이

| 세대 | 기본 해상도 | 아키텍처 | CLIP | 특징 |
|------|------------|---------|------|------|
| SD 1.5 | 512x512 | U-Net | CLIP-L (77토큰) | 가볍고 빠름, LoRA/커뮤니티 생태계 풍부 |
| SDXL | 1024x1024 | U-Net (대형) | Dual CLIP (77x2) | 고해상도, 더 나은 구도/텍스트 |
| SD3 | 1024x1024 | DiT (MMDiT) | Triple CLIP | 텍스트 렌더링 개선, 비교적 새로운 생태계 |
| Flux | 다양 | DiT | T5 + CLIP | 고품질, 텍스트 렌더링 우수 |

## 생성 과정 요약 (전체 파이프라인)

```
텍스트 프롬프트
    ↓ [CLIP Encoding]
텍스트 임베딩 (벡터)
    ↓
U-Net/DiT에서 반복 Denoising (N steps)
  - 매 스텝: 현재 잠재 이미지에서 노이즈 예측 → 제거
  - 텍스트 임베딩이 방향을 안내
    ↓
최종 잠재 이미지
    ↓ [VAE Decode]
출력 이미지 (픽셀)
```
