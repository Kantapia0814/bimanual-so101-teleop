# Bimanual SO101 VLA Training & Inference Guide

This guide covers the full workflow for the bimanual SO101 robot: collecting a teleoperated dataset, training a VLA (Vision-Language-Action) model, and running inference on the real robot.

> Korean version: [VLA_TRAINING_GUIDE_kr.md](VLA_TRAINING_GUIDE_kr.md)

---

## Table of Contents

1. [Workflow Overview](#1-workflow-overview)
2. [Data Collection](#2-data-collection)
3. [Dataset Validation](#3-dataset-validation)
4. [Choosing a Model](#4-choosing-a-model)
5. [ACT Training](#5-act-training)
6. [SmolVLA Training](#6-smolvla-training)
7. [GR00T N1.6 Training (optional)](#7-gr00t-n16-training-optional)
8. [Inference with Trained Models](#8-inference-with-trained-models)
9. [Troubleshooting](#9-troubleshooting)

---

## 1. Workflow Overview

```
[1] Data Collection (teleop + record) → 100+ episodes
        ↓
[2] Dataset Validation (visualize, check stats)
        ↓
[3] Model Training (ACT / SmolVLA / GR00T)
        ↓
[4] Inference with trained model (lerobot-record --policy.path=...)
```

Each step's key commands and gotchas are below.

---

## 2. Data Collection

### Recommended Dataset Specs

| Item | Recommendation |
|------|----------------|
| Episodes | At least 100, 200+ for stronger performance |
| Episode length | Time to complete one full task (30s–2min) |
| FPS | 30 |
| Cameras | 2–3 (top view + close-up of hands) |
| Variation | Same task, different positions/lighting/objects |

### Activate environment & verify ports

```bash
conda activate lerobot
ls /dev/ttyACM*
v4l2-ctl --list-devices
```

### Record command (bimanual SO101 + 3 cameras)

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

### Option reference

| Option | Meaning |
|--------|---------|
| `--dataset.repo_id` | Dataset identifier in HuggingFace style: `username/dataset_name` |
| `--dataset.single_task` | Natural-language instruction (used as language input by VLAs) |
| `--dataset.num_episodes` | Number of episodes to record |
| `--dataset.episode_time_s` | Max seconds per episode |
| `--dataset.reset_time_s` | Seconds between episodes to reset the scene |
| `--display_data=true` | Show live camera feeds during recording |

### Hotkeys during recording

| Key | Action |
|-----|--------|
| ➡ (right arrow) | End current episode, start the next |
| ⬅ (left arrow) | Discard current episode and re-record |
| Esc | Stop recording |

### Data location

```
~/.cache/huggingface/lerobot/USERNAME/bimanual_energy_bar/
├── data/                    # joint states, actions (Parquet)
├── videos/                  # camera footage (mp4)
└── meta/                    # metadata (info, episodes, tasks, ...)
```

### Tips for good data variety

- Vary object position slightly each episode (~3–5 cm range)
- Keep lighting consistent (avoid windows with changing daylight)
- Reset robot to the same initial pose at each episode start
- Discard failed episodes with ⬅ and re-record

---

## 3. Dataset Validation

Confirm the dataset is well-formed before training.

### Check videos

```bash
vlc ~/.cache/huggingface/lerobot/USERNAME/bimanual_energy_bar/videos/observation.images.left_top_cam/chunk-000/file-000.mp4
```

### Check episode count / duration

```bash
cat ~/.cache/huggingface/lerobot/USERNAME/bimanual_energy_bar/meta/info.json
```

Look for `total_episodes` and `total_frames`.

### Visualize the dataset

```bash
lerobot-dataset-visualize --dataset.repo_id=USERNAME/bimanual_energy_bar
```

Opens a web UI showing each episode's video + joint plots.

---

## 4. Choosing a Model

Pick based on dataset size and goals.

| Model | Params | Recommended GPU | Training time (100ep) | Notes |
|-------|--------|-----------------|-----------------------|-------|
| **ACT** | ~50M | 8GB+ | 1–2 hours | Light & fast, no language input |
| **SmolVLA** | ~450M | 8GB+ | 4–6 hours | VLA, takes language instructions |
| **Pi0** | ~3B | 24GB+ | 24–48 hours | Powerful but heavy |
| **GR00T N1.6** | 3B | 24GB+ | 8–12 hours | NVIDIA's official VLA |

> First time? Try **ACT** then **SmolVLA**. Larger models only when smaller ones fall short.

---

## 5. ACT Training

ACT (Action Chunking Transformer) is the lightest and fastest option.

### Training command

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

### Option reference

| Option | Meaning |
|--------|---------|
| `--policy.type=act` | Use the ACT policy |
| `--policy.repo_id` | (optional) HuggingFace destination on completion |
| `--batch_size` | Tune to your GPU memory (8–16 on a 5090) |
| `--steps` | Total training steps (100k recommended for ACT) |
| `--wandb.enable=true` | Weights & Biases logging (optional) |

### Output structure

```
outputs/act_bimanual_energy_bar/
├── checkpoints/
│   ├── 020000/      # intermediate
│   ├── 040000/
│   └── last/        # final ← use this for inference
│       └── pretrained_model/
└── wandb/
```

---

## 6. SmolVLA Training

SmolVLA is a small VLA that accepts language instructions.

### Training command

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

### Key differences for SmolVLA

| Option | Meaning |
|--------|---------|
| `--policy.path=lerobot/smolvla_base` | Start from pretrained SmolVLA-base |
| `--rename_map` | Map our camera names to SmolVLA's expected `camera1`, `camera2`, `camera3` |
| `--batch_size=4` | Smaller than ACT — SmolVLA is heavier |
| `--steps=20000` | Fewer steps; it's fine-tuning a pretrained model |

### Why the rename_map?

SmolVLA expects cameras named `camera1`, `camera2`, `camera3`. Our dataset uses `left_left_cam`, `left_top_cam`, `right_right_cam`, so we map them with `--rename_map`.

---

## 7. GR00T N1.6 Training (optional)

NVIDIA's GR00T N1.6 is a 3B-parameter VLA — more capable, but heavier on GPU memory.

### Prerequisites

```bash
git clone https://github.com/NVIDIA/Isaac-GR00T.git
cd Isaac-GR00T
uv sync
```

### Convert the dataset

GR00T uses its own data format, so convert from LeRobot first:

```bash
cd ~/Isaac-GR00T
python scripts/lerobot_conversion/convert_v3_to_v2.py \
    --input-path ~/.cache/huggingface/lerobot/USERNAME/bimanual_energy_bar \
    --output-path ./data/bimanual_energy_bar
```

### Training command (single GPU)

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

### Memory-saving tweaks

If GPU VRAM is tight, edit `gr00t/experiment/launch_finetune.py`:

```python
config.training.optim = "adamw_bnb_8bit"       # 8-bit Adam (~4x less VRAM)
config.training.gradient_checkpointing = True  # less activation memory
```

Requires `pip install bitsandbytes`.

### Sample training time

Approximately 4 hours for 20,000 steps on an RTX 5090 (32GB).

---

## 8. Inference with Trained Models

### ACT / SmolVLA / Pi0 inference

Add `--policy.path=` to `lerobot-record` to run the trained model:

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

### What changed

| Option | Meaning |
|--------|---------|
| `--policy.path` | Path to the trained checkpoint |
| (no `--teleop.*`) | No leader arms — the model drives the followers |
| `--dataset.repo_id` | Used to log evaluation runs (optional) |
| `--dataset.single_task` | Should match the training task string |

### GR00T inference (ZMQ server-client)

GR00T uses a server-client architecture:

**Terminal 1: policy server**

```bash
cd ~/Isaac-GR00T
uv run python gr00t/eval/run_gr00t_server.py \
    --model-path ./outputs/groot_n16_bimanual_full/checkpoint-20000 \
    --embodiment-tag NEW_EMBODIMENT \
    --device cuda:0 \
    --host 0.0.0.0 \
    --port 5555
```

**Terminal 2: robot client**

Write and run `examples/bimanual_so101/eval_bi_so101.py` (adapter for bimanual SO101).

---

## 9. Troubleshooting

### "CUDA out of memory"

- Lower `batch_size` (8 → 4 → 2)
- Increase `gradient_accumulation_steps` (effective batch size stays the same)
- Use 8-bit optimizer: `pip install bitsandbytes`

### Dataset not recognized

- Verify `--dataset.repo_id` matches the `username/dataset_name` format
- Confirm files exist at `~/.cache/huggingface/lerobot/USERNAME/...`

### Training crashed mid-run

LeRobot saves checkpoints to `outputs/JOB_NAME/checkpoints/`. Just rerun the same command — training resumes from the latest checkpoint.

### Robot moves erratically during inference

1. **Calibration**: must match the calibration used during training
2. **Camera placement**: same angles/positions as training
3. **Task instruction**: same phrasing as `--dataset.single_task`
4. **Underfit**: collect more data or train longer

### View wandb logs

```bash
wandb sync outputs/JOB_NAME/wandb/run-XXX
```

Or monitor live at `wandb.ai`.

---

## Verified Training Configurations

Settings verified with the `bimanual_energy_bar` dataset (100 episodes):

### ACT
- batch_size: 8
- steps: 100,000
- GPU: RTX 5090
- Training time: ~1.5 hours

### SmolVLA
- batch_size: 4
- steps: 20,000
- pretrained: `lerobot/smolvla_base`
- GPU: RTX 5090
- Training time: ~4 hours

### GR00T N1.6
- global_batch_size: 1
- gradient_accumulation_steps: 8
- max_steps: 20,000
- optimizer: `adamw_bnb_8bit` (VRAM savings)
- GPU: RTX 5090 (32GB)
- Training time: ~4 hours