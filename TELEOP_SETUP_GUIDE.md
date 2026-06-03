# Bimanual SO101 Teleoperation Setup & Operation Guide

This guide walks you through setting up a bimanual SO101 robot teleoperation environment on a fresh Ubuntu PC, from scratch.

> Korean version: [TELEOP_SETUP_GUIDE_kr.md](TELEOP_SETUP_GUIDE_kr.md)

---

## Table of Contents

1. [Hardware Preparation](#1-hardware-preparation)
2. [Software Installation](#2-software-installation)
3. [Identifying USB Ports](#3-identifying-usb-ports)
4. [Motor ID Setup (new motors only)](#4-motor-id-setup-new-motors-only)
5. [Calibration](#5-calibration)
6. [Running Teleoperation](#6-running-teleoperation)
7. [Teleoperation with Cameras](#7-teleoperation-with-cameras)
8. [Recording Data](#8-recording-data)
9. [Troubleshooting](#9-troubleshooting)

---

## 1. Hardware Preparation

### Required Equipment

| Item | Qty | Notes |
|------|-----|-------|
| SO101 Follower Arms | 2 | Left & right (STS3215 motors x6 each) |
| SO101 Leader Arms | 2 | Left & right (STS3215 motors x6 each) |
| USB cables | 4 | One per arm (USB-A to micro-USB or USB-C) |
| Power adapters | As needed | For each leader/follower board |
| Cameras (optional) | 3 | 1 Orbbec Femto Bolt + 2 USB webcams |

### Connection

1. Connect **2 follower arms** to USB ports
2. Connect **2 leader arms** to USB ports
3. **Plug in power adapters** to each board (verify LEDs)
4. Connect cameras via USB if used

> ⚠️ Without power, motors won't respond and you'll get connection errors.

---

## 2. Software Installation

### Automated (Recommended)

```bash
bash setup_teleop.sh
```

### Manual

#### 2-1. System packages

```bash
sudo apt update
sudo apt install -y git curl wget build-essential v4l-utils libgl1-mesa-glx libglib2.0-0 python3-dev
```

#### 2-2. USB serial permission

```bash
sudo usermod -aG dialout $USER
# Log out and back in to apply
```

#### 2-3. Miniforge (conda)

```bash
curl -L -O "https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-$(uname)-$(uname -m).sh"
bash Miniforge3-$(uname)-$(uname -m).sh -b -p $HOME/miniforge3
eval "$($HOME/miniforge3/bin/conda shell.bash hook)"
conda init bash
source ~/.bashrc
```

#### 2-4. Create conda environment

```bash
conda create -y -n lerobot python=3.12
conda activate lerobot
```

#### 2-5. Install LeRobot

```bash
cd ~
git clone https://github.com/huggingface/lerobot.git
cd lerobot
git checkout f90db58c  # verified commit
pip install -e ".[feetech]"
pip install feetech-servo-sdk==1.0.0
pip install opencv-python==4.13.0.92
```

#### 2-6. Verify installation

```bash
conda activate lerobot
lerobot-teleoperate --help
# If help message prints without errors, installation succeeded
```

---

## 3. Identifying USB Ports

`/dev/ttyACM*` numbers can change every time you reconnect arms. **Always verify.**

### Method 1: Unplug-test (most reliable)

```bash
# 1. With everything connected
ls /dev/ttyACM*
# e.g., /dev/ttyACM0  /dev/ttyACM1  /dev/ttyACM2  /dev/ttyACM3

# 2. Unplug the left follower's USB only
ls /dev/ttyACM*
# The missing number = left follower

# 3. Replug and repeat for each arm
```

### Method 2: dmesg

```bash
sudo dmesg | grep ttyACM | tail -20
```

### Method 3: v4l2 (cameras)

```bash
v4l2-ctl --list-devices
```

### Record your mapping

```
/dev/ttyACM? - Left follower
/dev/ttyACM? - Right follower
/dev/ttyACM? - Left leader
/dev/ttyACM? - Right leader
```

---

## 4. Motor ID Setup (new motors only)

> Skip if your arms already have motor IDs assigned.

Each SO101 arm has 6 motors that must be assigned IDs 1–6. Factory-new motors are all ID=1, so you'll connect them one by one to assign IDs.

```bash
conda activate lerobot

# Follower arms
lerobot-setup-motors --robot.type=so101_follower --robot.port=/dev/ttyACM0

# Leader arms
lerobot-setup-motors --teleop.type=so101_leader --teleop.port=/dev/ttyACM2
```

Follow the on-screen prompts to connect motors one at a time and assign IDs 1–6.

---

## 5. Calibration

Calibration sets each motor's home position and operating range. Values are robot-specific — perform fresh calibration or copy existing files.

### Option A: Copy existing calibration files (same robot)

From the source PC:

```bash
scp ~/.cache/huggingface/lerobot/calibration/robots/so_follower/bimanual_follower_left.json  NEW_USER@NEW_IP:~/.cache/huggingface/lerobot/calibration/robots/so_follower/
scp ~/.cache/huggingface/lerobot/calibration/robots/so_follower/bimanual_follower_right.json NEW_USER@NEW_IP:~/.cache/huggingface/lerobot/calibration/robots/so_follower/
scp ~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader/bimanual_leader_left.json  NEW_USER@NEW_IP:~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader/
scp ~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader/bimanual_leader_right.json NEW_USER@NEW_IP:~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader/
```

Pre-create the target directories on the new PC:

```bash
mkdir -p ~/.cache/huggingface/lerobot/calibration/robots/so_follower
mkdir -p ~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader
```

### Option B: Calibrate from scratch

If no calibration file is found, the script enters calibration mode automatically on first run.

```bash
conda activate lerobot

lerobot-teleoperate \
    --robot.type=bi_so_follower \
    --robot.left_arm_config.port=/dev/ttyACM0 \
    --robot.right_arm_config.port=/dev/ttyACM1 \
    --robot.id=bimanual_follower \
    --teleop.type=bi_so_leader \
    --teleop.left_arm_config.port=/dev/ttyACM2 \
    --teleop.right_arm_config.port=/dev/ttyACM3 \
    --teleop.id=bimanual_leader
```

Calibration flow:

1. Script asks "Press ENTER to use provided calibration, or type 'c' to recalibrate"
2. Type `c` and Enter
3. **Follower arm**: move each joint to the positions instructed on screen
4. **Leader arm**: same as above
5. JSON files are saved automatically

### Calibration file locations

```
~/.cache/huggingface/lerobot/calibration/
├── robots/so_follower/
│   ├── bimanual_follower_left.json
│   └── bimanual_follower_right.json
└── teleoperators/so_leader/
    ├── bimanual_leader_left.json
    └── bimanual_leader_right.json
```

### Re-calibrating specific arms

Delete only the files you want to recalibrate, then run teleoperation again:

```bash
rm ~/.cache/huggingface/lerobot/calibration/robots/so_follower/bimanual_follower_left.json
```

---

## 6. Running Teleoperation

```bash
conda activate lerobot
cd ~/lerobot

lerobot-teleoperate \
    --robot.type=bi_so_follower \
    --robot.left_arm_config.port=/dev/ttyACM0 \
    --robot.right_arm_config.port=/dev/ttyACM1 \
    --robot.id=bimanual_follower \
    --teleop.type=bi_so_leader \
    --teleop.left_arm_config.port=/dev/ttyACM2 \
    --teleop.right_arm_config.port=/dev/ttyACM3 \
    --teleop.id=bimanual_leader
```

> ⚠️ Replace port numbers with the values you found in section 3.

When successful, moving the leader arms causes the follower arms to follow.
Exit: `Ctrl+C`

---

## 7. Teleoperation with Cameras

### Find camera devices

```bash
v4l2-ctl --list-devices
ls /dev/video*
```

> A USB camera usually creates two `/dev/video` nodes (first is video, second is metadata). Use `ffplay /dev/videoX` to confirm which node carries the actual stream.

### Camera mapping (example)

| Camera name | Purpose | Device (example) | Resolution |
|-------------|---------|------------------|------------|
| left_left_cam | Left-arm side view | /dev/video0 | 640x480 |
| left_top_cam | Top overview (Orbbec) | /dev/video4 | 1280x720 |
| right_right_cam | Right-arm side view | /dev/video2 | 640x480 |

### Run command

```bash
lerobot-teleoperate \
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
    --display_data=true
```

> **Camera naming rule**: cameras `left_cam` and `top_cam` registered under the left arm become `left_left_cam` and `left_top_cam` in observations (lerobot auto-prefixes with the arm side). The right arm's `right_cam` becomes `right_right_cam`.

> **Preventing frame drops**: always add `"fourcc": "MJPG"` for USB 2.0 webcams. The default codec (YUYV) is uncompressed and saturates USB bandwidth, dropping frames. Plug the two USB webcams into different USB port groups for further bandwidth isolation.

> **`--display_data=true`**: shows live camera feeds while teleoperating.

---

## 8. Recording Data

Use `lerobot-record` to capture episodes while teleoperating:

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
    --dataset.single_task="pick up energy bars with both hands and place them in the center box"
```

- Start/stop each episode by following on-screen key prompts
- Episodes are saved to `~/.cache/huggingface/lerobot/USERNAME/bimanual_energy_bar/`
- See [VLA_TRAINING_GUIDE.md](VLA_TRAINING_GUIDE.md) for the full data-to-training workflow

---

## 9. Troubleshooting

### "ModuleNotFoundError: No module named 'scservo_sdk'"

```bash
conda activate lerobot
pip install feetech-servo-sdk
```

### "Permission denied: /dev/ttyACM*"

```bash
sudo usermod -aG dialout $USER
# log out and log back in
```

### "FeetechMotorsBus motor check failed - Missing motor IDs"

- **Check power**: verify the board's LED is on
- **Try a different USB cable**
- **Re-check port number**: `ls /dev/ttyACM*`

### Camera shows no video

```bash
v4l2-ctl --list-devices
```

- One physical camera can create 2 `/dev/video` nodes (only the first carries video)
- 3D cameras like Orbbec create 4 `/dev/video` nodes (only video0 is RGB)
- Use `ffplay /dev/videoX` to verify which node is the actual stream

### "lerobot-teleoperate: command not found"

```bash
conda activate lerobot
# If still missing:
cd ~/lerobot && pip install -e ".[feetech]"
```

### "Mismatch between calibration values..."

- Press Enter: use existing calibration file (fine for the same robot)
- Type `c` + Enter: redo calibration

---

## Verified Environment

| Item | Version |
|------|---------|
| OS | Ubuntu 22.04 / 24.04 |
| Python | 3.12.13 |
| LeRobot | 0.5.1 (commit: f90db58c) |
| PyTorch | 2.10.0 |
| feetech-servo-sdk | 1.0.0 |
| opencv-python | 4.13.0.92 |
| Motor model | STS3215 (model number: 777) |
