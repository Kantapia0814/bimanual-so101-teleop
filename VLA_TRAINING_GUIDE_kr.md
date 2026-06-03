# Bimanual SO101 VLA 학습 및 추론 가이드 (한국어)

이 가이드는 양팔 SO101 로봇으로 데이터셋을 수집하고, VLA(Vision-Language-Action) 모델을 학습시킨 후, 실제 로봇에서 추론하는 전체 워크플로우를 다룹니다.

> English: [VLA_TRAINING_GUIDE.md](VLA_TRAINING_GUIDE.md)

---

## 목차

1. [전체 워크플로우 개요](#1-전체-워크플로우-개요)
2. [데이터셋 수집](#2-데이터셋-수집)
3. [데이터셋 검증](#3-데이터셋-검증)
4. [모델 선택](#4-모델-선택)
5. [ACT 학습](#5-act-학습)
6. [SmolVLA 학습](#6-smolvla-학습)
7. [GR00T N1.6 학습 (선택)](#7-gr00t-n16-학습-선택)
8. [학습된 모델로 추론](#8-학습된-모델로-추론)
9. [트러블슈팅](#9-트러블슈팅)

---

## 1. 전체 워크플로우 개요

```
[1] 데이터셋 수집 (텔레오퍼레이션 + 녹화) → 100+ 에피소드
        ↓
[2] 데이터셋 검증 (영상 확인, 통계 확인)
        ↓
[3] 모델 학습 (ACT / SmolVLA / GR00T)
        ↓
[4] 학습된 모델로 추론 (lerobot-record --policy.path=...)
```

각 단계의 핵심 명령어와 주의사항을 아래에 정리했습니다.

---

## 2. 데이터셋 수집

### 권장 데이터 사양

| 항목 | 권장값 |
|------|--------|
| 에피소드 수 | 최소 100개, 좋은 성능은 200+ |
| 에피소드 길이 | 작업 1회 완료 시간 (30초~2분) |
| FPS | 30 |
| 카메라 | 2~3개 (상단 뷰 + 손 가까이 뷰) |
| 작업 다양성 | 같은 작업, 다른 위치/조명/물체 |

### 환경 활성화 및 포트 확인

```bash
conda activate lerobot
ls /dev/ttyACM*
v4l2-ctl --list-devices
```

### 녹화 명령어 (양팔 SO101 + 카메라 3개)

```bash
lerobot-record \
    --robot.type=bi_so_follower \
    --robot.left_arm_config.port=/dev/ttyACM0 \
    --robot.left_arm_config.use_degrees=true \
    --robot.left_arm_config.cameras='{"left_cam": {"type": "opencv", "index_or_path": 0, "fps": 30, "width": 640, "height": 480, "warmup_s": 5, "fourcc": "MJPG"}, "top_cam": {"type": "opencv", "index_or_path": 4, "fps": 30, "width": 1280, "height": 720, "warmup_s": 5}}' \
    --robot.right_arm_config.port=/dev/ttyACM1 \
    --robot.right_arm_config.use_degrees=true \
    --robot.right_arm_config.cameras='{"right_cam": {"type": "opencv", "index_or_path": 2, "fps": 30, "width": 640, "height": 480, "warmup_s": 5, "fourcc": "MJPG"}}' \
    --robot.id=bimanual_follower \
    --teleop.type=bi_so_leader \
    --teleop.left_arm_config.port=/dev/ttyACM2 \
    --teleop.right_arm_config.port=/dev/ttyACM3 \
    --teleop.id=bimanual_leader \
    --dataset.repo_id=USERNAME/bimanual_energy_bar \
    --dataset.single_task="pick up energy bars with both hands and place them in the center box" \
    --dataset.num_episodes=100 \
    --dataset.episode_time_s=30 \
    --dataset.reset_time_s=10 \
    --display_data=true
```

### 옵션 설명

| 옵션 | 의미 |
|------|------|
| `--dataset.repo_id` | 데이터셋 식별자 (HuggingFace 형식: `username/dataset_name`) |
| `--dataset.single_task` | 자연어 작업 지시문 (VLA 학습 시 language input으로 사용) |
| `--dataset.num_episodes` | 녹화할 에피소드 수 |
| `--dataset.episode_time_s` | 에피소드당 최대 녹화 시간(초) |
| `--dataset.reset_time_s` | 다음 에피소드 시작 전 리셋 시간(초) |
| `--display_data=true` | 녹화 중 카메라 영상 표시 |

### 녹화 중 키 단축키

| 키 | 동작 |
|----|------|
| ➡ (오른쪽 화살표) | 현재 에피소드 종료 후 다음 에피소드 시작 |
| ⬅ (왼쪽 화살표) | 현재 에피소드 무효 처리하고 다시 녹화 |
| Esc | 녹화 종료 |

### 데이터 저장 위치

```
~/.cache/huggingface/lerobot/USERNAME/bimanual_energy_bar/
├── data/                    # 관절 상태, 액션 등 (Parquet)
├── videos/                  # 카메라 영상 (mp4)
└── meta/                    # 메타데이터 (info, episodes, tasks 등)
```

### 작업 다양성 확보 팁

- 물체 위치를 매번 약간 다르게 (3~5cm 범위)
- 조명을 일정하게 유지 (자연광 변화 주의)
- 에피소드 시작 시 로봇 초기 포즈 동일하게
- 실패한 에피소드는 ⬅로 다시 녹화

---

## 3. 데이터셋 검증

학습 전에 데이터셋이 제대로 저장됐는지 확인합니다.

### 영상 확인

```bash
# 첫 에피소드의 카메라 영상 재생
vlc ~/.cache/huggingface/lerobot/USERNAME/bimanual_energy_bar/videos/observation.images.left_top_cam/chunk-000/file-000.mp4
```

### 에피소드 수/시간 확인

```bash
cat ~/.cache/huggingface/lerobot/USERNAME/bimanual_energy_bar/meta/info.json
```

`total_episodes`와 `total_frames` 값 확인.

### LeRobot 데이터셋 시각화

```bash
lerobot-dataset-visualize --dataset.repo_id=USERNAME/bimanual_energy_bar
```

웹 브라우저에서 각 에피소드의 영상 + 관절 그래프를 볼 수 있습니다.

---

## 4. 모델 선택

데이터셋 크기와 목표에 따라 선택합니다.

| 모델 | 파라미터 | 권장 GPU | 학습 시간 (100ep) | 특징 |
|------|---------|---------|------------------|------|
| **ACT** | ~50M | 8GB+ | 1~2시간 | 가볍고 빠름, 언어 입력 없음 |
| **SmolVLA** | ~450M | 8GB+ | 4~6시간 | VLA, 언어 지시 가능 |
| **Pi0** | ~3B | 24GB+ | 24~48시간 | 강력하지만 GPU 많이 필요 |
| **GR00T N1.6** | 3B | 24GB+ | 8~12시간 | NVIDIA 공식 VLA |

> 처음 시작이라면 **ACT** → **SmolVLA** 순서 추천. 더 큰 모델은 작은 모델이 잘 안 될 때 시도.

---

## 5. ACT 학습

ACT(Action Chunking Transformer)는 가장 가볍고 빠른 모델입니다.

### 학습 명령어

```bash
conda activate lerobot
cd ~/lerobot

lerobot-train \
    --dataset.repo_id=USERNAME/bimanual_energy_bar \
    --policy.type=act \
    --policy.repo_id=USERNAME/act_bimanual_energy_bar \
    --output_dir=outputs/act_bimanual_energy_bar \
    --job_name=act_bimanual_energy_bar \
    --batch_size=8 \
    --steps=100000 \
    --wandb.enable=true
```

### 옵션 설명

| 옵션 | 의미 |
|------|------|
| `--policy.type=act` | ACT 정책 사용 |
| `--policy.repo_id` | (선택) 학습 완료 시 HuggingFace에 업로드할 경로 |
| `--batch_size` | GPU 메모리에 맞춰 조정 (5090 기준 8~16) |
| `--steps` | 총 학습 스텝 (ACT는 100k 권장) |
| `--wandb.enable=true` | Weights & Biases 로깅 (선택) |

### 학습 결과 위치

```
outputs/act_bimanual_energy_bar/
├── checkpoints/
│   ├── 020000/      # 중간 체크포인트
│   ├── 040000/
│   └── last/        # 최종 체크포인트 ← 추론 시 사용
│       └── pretrained_model/
└── wandb/
```

---

## 6. SmolVLA 학습

SmolVLA는 언어 지시를 받을 수 있는 작은 VLA 모델입니다.

### 학습 명령어

```bash
conda activate lerobot
cd ~/lerobot

lerobot-train \
    --dataset.repo_id=USERNAME/bimanual_energy_bar \
    --policy.path=lerobot/smolvla_base \
    --policy.repo_id=USERNAME/smolvla_bimanual_energy_bar \
    --output_dir=outputs/smolvla_bimanual_energy_bar \
    --job_name=smolvla_bimanual_energy_bar \
    --batch_size=4 \
    --steps=20000 \
    --wandb.enable=true \
    --rename_map='{"observation.images.left_left_cam": "observation.images.camera1", "observation.images.left_top_cam": "observation.images.camera2", "observation.images.right_right_cam": "observation.images.camera3"}'
```

### SmolVLA 핵심 차이점

| 옵션 | 의미 |
|------|------|
| `--policy.path=lerobot/smolvla_base` | 사전학습된 SmolVLA-base 모델에서 시작 |
| `--rename_map` | 카메라 이름을 SmolVLA가 기대하는 `camera1`, `camera2`, `camera3`로 매핑 |
| `--batch_size=4` | SmolVLA는 ACT보다 무거워서 batch size 작게 |
| `--steps=20000` | 사전학습 모델이라 fine-tuning이라 적은 스텝으로 충분 |

### rename_map이 필요한 이유

SmolVLA는 카메라 이름이 `camera1`, `camera2`, `camera3`이어야 합니다. 우리 데이터셋은 `left_left_cam`, `left_top_cam`, `right_right_cam`이라 이름을 변환해야 합니다.

---

## 7. GR00T N1.6 학습 (선택)

NVIDIA의 GR00T N1.6은 3B 파라미터 VLA로, 더 강력하지만 GPU 자원이 많이 필요합니다.

### 사전 준비

```bash
# Isaac-GR00T 별도 설치 필요
git clone https://github.com/NVIDIA/Isaac-GR00T.git
cd Isaac-GR00T
uv sync
```

### 데이터셋 변환

GR00T는 자체 데이터 포맷을 사용하므로 LeRobot 데이터를 변환해야 합니다:

```bash
cd ~/Isaac-GR00T
python scripts/lerobot_conversion/convert_v3_to_v2.py \
    --input-path ~/.cache/huggingface/lerobot/USERNAME/bimanual_energy_bar \
    --output-path ./data/bimanual_energy_bar
```

### 학습 명령어 (단일 GPU)

```bash
cd ~/Isaac-GR00T

CUDA_VISIBLE_DEVICES=0 PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True uv run python \
    gr00t/experiment/launch_finetune.py \
    --base-model-path nvidia/GR00T-N1.6-3B \
    --dataset-path ./data/bimanual_energy_bar \
    --embodiment-tag NEW_EMBODIMENT \
    --modality-config-path examples/bimanual_so101/bimanual_config.py \
    --num-gpus 1 \
    --output-dir ./outputs/groot_n16_bimanual_full \
    --save-total-limit 5 \
    --save-steps 2000 \
    --max-steps 20000 \
    --use-wandb \
    --global-batch-size 1 \
    --gradient-accumulation-steps 8
```

### GR00T 학습 최적화 (VRAM 절약)

GPU VRAM이 부족할 때 `gr00t/experiment/launch_finetune.py`에서 옵티마이저 변경:

```python
config.training.optim = "adamw_bnb_8bit"   # 8-bit Adam (VRAM 4분의 1)
config.training.gradient_checkpointing = True  # 활성화 메모리 절약
```

`pip install bitsandbytes` 필요.

### 학습 시간 예시

RTX 5090 (32GB) 기준 20,000 스텝 약 4시간.

---

## 8. 학습된 모델로 추론

### ACT / SmolVLA / Pi0 추론

`lerobot-record`에 `--policy.path=`를 추가하면 학습된 모델로 자동 동작합니다:

```bash
lerobot-record \
    --robot.type=bi_so_follower \
    --robot.left_arm_config.port=/dev/ttyACM0 \
    --robot.left_arm_config.use_degrees=true \
    --robot.left_arm_config.cameras='{"left_cam": {"type": "opencv", "index_or_path": 0, "fps": 30, "width": 640, "height": 480, "warmup_s": 5, "fourcc": "MJPG"}, "top_cam": {"type": "opencv", "index_or_path": 4, "fps": 30, "width": 1280, "height": 720, "warmup_s": 5}}' \
    --robot.right_arm_config.port=/dev/ttyACM1 \
    --robot.right_arm_config.use_degrees=true \
    --robot.right_arm_config.cameras='{"right_cam": {"type": "opencv", "index_or_path": 2, "fps": 30, "width": 640, "height": 480, "warmup_s": 5, "fourcc": "MJPG"}}' \
    --robot.id=bimanual_follower \
    --policy.path=outputs/smolvla_bimanual_energy_bar/checkpoints/last/pretrained_model \
    --dataset.repo_id=USERNAME/eval_run \
    --dataset.single_task="pick up energy bars with both hands and place them in the center box" \
    --dataset.num_episodes=5 \
    --display_data=true
```

### 변경점

| 옵션 | 의미 |
|------|------|
| `--policy.path` | 학습된 모델 체크포인트 경로 |
| `--teleop.*` 옵션들 제거 | 리더 암 없이 모델이 직접 제어 |
| `--dataset.repo_id` | 평가 결과 저장용 (선택) |
| `--dataset.single_task` | 학습 때 쓴 동일한 문장 권장 |

### GR00T 추론 (ZMQ 서버-클라이언트)

GR00T는 별도 서버-클라이언트 구조 필요:

**터미널 1: 정책 서버**

```bash
cd ~/Isaac-GR00T
uv run python gr00t/eval/run_gr00t_server.py \
    --model-path ./outputs/groot_n16_bimanual_full/checkpoint-20000 \
    --embodiment-tag NEW_EMBODIMENT \
    --device cuda:0 \
    --host 0.0.0.0 \
    --port 5555
```

**터미널 2: 로봇 클라이언트**

`examples/bimanual_so101/eval_bi_so101.py` 스크립트를 작성한 뒤 실행.

---

## 9. 트러블슈팅

### "CUDA out of memory"

- `batch_size`를 줄이세요 (8 → 4 → 2)
- `gradient_accumulation_steps`를 늘리세요 (효과는 batch_size 늘린 것과 동일)
- 8-bit 옵티마이저 사용: `pip install bitsandbytes`

### 데이터셋이 인식 안 됨

- `--dataset.repo_id`가 정확한지 확인 (`username/dataset_name` 형식)
- 데이터 위치 확인: `~/.cache/huggingface/lerobot/USERNAME/...`

### 학습 중간에 멈춤

LeRobot의 체크포인트는 `outputs/JOB_NAME/checkpoints/`에 저장됩니다. 동일한 명령어로 재실행하면 자동 재개.

### 추론 시 로봇이 이상하게 움직임

1. **캘리브레이션 확인**: 학습 때와 같은 캘리브레이션 파일 사용
2. **카메라 위치 확인**: 학습 때와 같은 각도/위치
3. **태스크 지시문 확인**: 학습 시 사용한 문장과 일치
4. **학습 부족**: 더 많은 데이터 또는 더 긴 학습 필요

### 학습 로그 보기 (wandb)

```bash
wandb sync outputs/JOB_NAME/wandb/run-XXX
```

또는 wandb 웹사이트(`wandb.ai`)에서 실시간 모니터링.

---

## 검증된 학습 설정 예시

다음은 `bimanual_energy_bar` 데이터셋(100 에피소드)으로 검증된 설정입니다:

### ACT
- batch_size: 8
- steps: 100,000
- GPU: RTX 5090
- 학습 시간: 약 1.5시간

### SmolVLA
- batch_size: 4
- steps: 20,000
- pretrained: `lerobot/smolvla_base`
- GPU: RTX 5090
- 학습 시간: 약 4시간

### GR00T N1.6
- global_batch_size: 1
- gradient_accumulation_steps: 8
- max_steps: 20,000
- optimizer: `adamw_bnb_8bit` (VRAM 절약)
- GPU: RTX 5090 (32GB)
- 학습 시간: 약 4시간