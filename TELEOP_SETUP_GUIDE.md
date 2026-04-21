# Bimanual SO101 Teleoperation Setup Guide

This guide covers the complete process of building a bimanual SO101 robot teleoperation environment from scratch on a new Ubuntu PC.

---

## Table of Contents

1. [Hardware Preparation](#1-hardware-preparation)
2. [Software Installation](#2-software-installation)
3. [USB Port Identification](#3-usb-port-identification)
4. [Motor ID Configuration (New Motors Only)](#4-motor-id-configuration-new-motors-only)
5. [Calibration](#5-calibration)
6. [Running Teleoperation](#6-running-teleoperation)
7. [Teleoperation with Cameras](#7-teleoperation-with-cameras)
8. [Data Recording](#8-data-recording)
9. [Troubleshooting](#9-troubleshooting)

---

## 1. Hardware Preparation

### Required Equipment

| Equipment | Qty | Notes |
|-----------|-----|-------|
| SO101 Follower Arm | 2 | Left and right (STS3215 motor x6 each) |
| SO101 Leader Arm | 2 | Left and right (STS3215 motor x6 each) |
| USB Cable | 4 | One per arm (USB-A to micro-USB or USB-C) |
| Power Adapter | As needed | Power supply for leader/follower boards |
| Camera (optional) | 3 | 1x Orbbec Femto Bolt + 2x USB webcam |

### Connections

1. Connect **2 follower arms** to the PC's USB ports
2. Connect **2 leader arms** to the PC's USB ports
3. Connect the **power adapter** to each board (confirm LED is lit!)
4. Connect cameras via USB if available

> ⚠️ Without power connected, motors will not respond and connection errors will occur.

---

## 2. Software Installation

### Automatic Installation (Recommended)

```bash
bash setup_teleop.sh
```

> ⚠️ If `setup_teleop.sh` fails due to a conda detection issue, refer to [MANUAL_INSTALL.md](MANUAL_INSTALL.md) for manual installation steps.

### Manual Installation

See [MANUAL_INSTALL.md](MANUAL_INSTALL.md) for step-by-step manual installation instructions.

---

## 3. USB Port Identification

The `/dev/ttyACM*` port numbers may change every time you connect the arms. **Always verify before running.**

### Method 1: Unplug One at a Time (Most Reliable)

```bash
# 1. Check with all arms connected
ls /dev/ttyACM*
# e.g.: /dev/ttyACM0  /dev/ttyACM1  /dev/ttyACM2  /dev/ttyACM3

# 2. Unplug only the left follower USB and check again
ls /dev/ttyACM*
# The missing number = left follower

# 3. Reconnect and repeat for each arm
```

### Method 2: dmesg

```bash
sudo dmesg | grep ttyACM | tail -20
```

### Method 3: v4l2 (for camera verification)

```bash
v4l2-ctl --list-devices
```

### Port Mapping Record

Record your findings in this format:

```
/dev/ttyACM? - Left follower
/dev/ttyACM? - Right follower
/dev/ttyACM? - Left leader
/dev/ttyACM? - Right leader
```

---

## 4. Motor ID Configuration (New Motors Only)

> Skip this step if motor IDs are already configured.

Each SO101 arm has 6 motors that must be assigned IDs 1–6.
New motors ship with all IDs set to 1, so you must connect them **one at a time** and assign IDs sequentially.

```bash
conda activate lerobot

# Follower arm motor setup
lerobot-setup-motors \
    --robot.type=so101_follower \
    --robot.port=/dev/ttyACM0

# Leader arm motor setup
lerobot-setup-motors \
    --teleop.type=so101_leader \
    --teleop.port=/dev/ttyACM2
```

Follow the on-screen instructions to connect motors one by one and assign IDs 1 through 6.

---

## 5. Calibration

Calibration sets the home position and range of motion for each motor.
Values are **unique per robot** — you must either perform calibration or copy existing calibration files.

### Option A: Copy Existing Calibration Files (Same Robot)

Copy the following 4 files from the original PC:

```bash
# Run on the original PC (replace with new PC's user and IP)
scp ~/.cache/huggingface/lerobot/calibration/robots/so_follower/bimanual_follower_left.json  NEW_USER@NEW_PC_IP:~/.cache/huggingface/lerobot/calibration/robots/so_follower/
scp ~/.cache/huggingface/lerobot/calibration/robots/so_follower/bimanual_follower_right.json NEW_USER@NEW_PC_IP:~/.cache/huggingface/lerobot/calibration/robots/so_follower/
scp ~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader/bimanual_leader_left.json  NEW_USER@NEW_PC_IP:~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader/
scp ~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader/bimanual_leader_right.json NEW_USER@NEW_PC_IP:~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader/
```

Create the directories on the new PC beforehand:

```bash
mkdir -p ~/.cache/huggingface/lerobot/calibration/robots/so_follower
mkdir -p ~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader
```

### Option B: Perform New Calibration

If no calibration files are found, the program will automatically enter calibration mode on first run.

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

Calibration procedure:

1. The program displays "Press ENTER to calibrate..."
2. Type `c` and press Enter
3. **Follower arms**: Move each joint to the specified position as instructed on screen
4. **Leader arms**: Repeat the same process
5. JSON calibration files are saved automatically upon completion

### Calibration File Locations

```
~/.cache/huggingface/lerobot/calibration/
├── robots/so_follower/
│   ├── bimanual_follower_left.json
│   └── bimanual_follower_right.json
└── teleoperators/so_leader/
    ├── bimanual_leader_left.json
    └── bimanual_leader_right.json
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

> ⚠️ Replace port numbers with the values identified in step 3.

When successful, the follower arms will mirror the leader arm movements.
To stop: `Ctrl+C`

---

## 7. Teleoperation with Cameras

To run with all 3 cameras:

### Identify Camera Devices

```bash
v4l2-ctl --list-devices
ls /dev/video*
```

> A single USB camera typically creates 2 `/dev/video` entries (first is video, second is metadata).
> Verify which number outputs actual video: `ffplay -f v4l2 -input_format mjpeg /dev/video0`

### Camera Mapping (Example)

| Camera Name | Purpose | Device (example) | Resolution |
|-------------|---------|-----------------|------------|
| left_cam | Left arm side view | /dev/video8 | 640x480 |
| top_cam | Top overview (Orbbec) | /dev/video4 | 1280x720 |
| right_cam | Right arm side view | /dev/video10 | 640x480 |

### Run Command

```bash
lerobot-teleoperate \
    --robot.type=bi_so_follower \
    --robot.left_arm_config.port=/dev/ttyACM0 \
    --robot.left_arm_config.use_degrees=true \
    --robot.left_arm_config.cameras='{"left_cam": {"type": "opencv", "index_or_path": 8, "fps": 30, "width": 640, "height": 480, "warmup_s": 5, "fourcc": "MJPG"}, "top_cam": {"type": "opencv", "index_or_path": 4, "fps": 30, "width": 1280, "height": 720, "warmup_s": 5}}' \
    --robot.right_arm_config.port=/dev/ttyACM1 \
    --robot.right_arm_config.use_degrees=true \
    --robot.right_arm_config.cameras='{"right_cam": {"type": "opencv", "index_or_path": 10, "fps": 30, "width": 640, "height": 480, "warmup_s": 5, "fourcc": "MJPG"}}' \
    --robot.id=bimanual_follower \
    --teleop.type=bi_so_leader \
    --teleop.left_arm_config.port=/dev/ttyACM2 \
    --teleop.right_arm_config.port=/dev/ttyACM3 \
    --teleop.id=bimanual_leader \
    --display_data=true
```

> **Camera naming convention**: Cameras registered under the left arm config (e.g. `left_cam`, `top_cam`) are automatically prefixed by lerobot as `left_left_cam`, `left_top_cam`. The right arm's `right_cam` becomes `right_right_cam`.

> **Preventing frame drops**: Always add `"fourcc": "MJPG"` for USB 2.0 cameras. The default YUYV codec is uncompressed and consumes significant USB bandwidth. Plugging the two USB cameras into physically separate USB port groups also reduces bandwidth contention.

> **`--display_data=true`**: Displays live camera feeds on screen during teleoperation.

---

## 8. Data Recording

Use `lerobot-record` to record data while teleoperating:

```bash
lerobot-record \
    --robot.type=bi_so_follower \
    --robot.left_arm_config.port=/dev/ttyACM0 \
    --robot.left_arm_config.use_degrees=true \
    --robot.left_arm_config.cameras='{"left_cam": {"type": "opencv", "index_or_path": 8, "fps": 30, "width": 640, "height": 480, "warmup_s": 5, "fourcc": "MJPG"}, "top_cam": {"type": "opencv", "index_or_path": 4, "fps": 30, "width": 1280, "height": 720, "warmup_s": 5}}' \
    --robot.right_arm_config.port=/dev/ttyACM1 \
    --robot.right_arm_config.use_degrees=true \
    --robot.right_arm_config.cameras='{"right_cam": {"type": "opencv", "index_or_path": 10, "fps": 30, "width": 640, "height": 480, "warmup_s": 5, "fourcc": "MJPG"}}' \
    --robot.id=bimanual_follower \
    --teleop.type=bi_so_leader \
    --teleop.left_arm_config.port=/dev/ttyACM2 \
    --teleop.right_arm_config.port=/dev/ttyACM3 \
    --teleop.id=bimanual_leader \
    --dataset.repo_id=YOUR_HF_USERNAME/YOUR_DATASET_NAME \
    --dataset.single_task="describe your task in English"
```

- Follow on-screen prompts to start and stop recording
- Data is saved in episode units
- A minimum of 100 episodes is recommended

---

## 9. Troubleshooting

### "ModuleNotFoundError: No module named 'scservo_sdk'"

```bash
conda activate lerobot
pip install feetech-servo-sdk
```

### "Permission denied: /dev/ttyACM*"

```bash
# Apply immediately (resets on reboot)
sudo chmod a+rw /dev/ttyACM0 /dev/ttyACM1 /dev/ttyACM2 /dev/ttyACM3

# Apply permanently (requires re-login)
sudo usermod -aG dialout $USER
```

### "FeetechMotorsBus motor check failed - Missing motor IDs"

- **Check power**: Confirm the LED on the board is lit
- **Check USB cable**: Try a different cable
- **Check port numbers**: Re-run `ls /dev/ttyACM*`

### Camera feed not showing

```bash
v4l2-ctl --list-devices
```

- A single physical camera may create 2 `/dev/video` entries (only the first outputs video)
- 3D cameras like Orbbec create 4 `/dev/video` entries (only video0 is RGB)
- Use `ffplay -f v4l2 -input_format mjpeg /dev/videoX` to verify actual video output

### Camera feed choppy (frame drops)

- If using a USB hub, connect cameras directly to PC ports
- Add `"fourcc": "MJPG"` to the camera config
- Connect the two USB cameras to physically separate USB port groups

### "lerobot-teleoperate: command not found"

```bash
conda activate lerobot
# If still not found:
cd ~/lerobot && pip install -e ".[feetech]"
```

### Calibration mismatch warning

If you see "Mismatch between calibration values...":
- Press Enter: use existing calibration file (sufficient if it's the same robot)
- Type `c` + Enter: redo calibration

### setup_teleop.sh fails with miniforge3 error

```
ERROR: File or directory already exists: '/home/humanoid/miniforge3'
```

The script failed to detect an existing conda installation. Refer to [MANUAL_INSTALL.md](MANUAL_INSTALL.md) to complete the remaining steps manually.

---

## Reference: Verified Environment

| Item | Version |
|------|---------|
| OS | Ubuntu 22.04 / 24.04 |
| Python | 3.12.13 |
| LeRobot | 0.5.1 (commit: f90db58c) |
| PyTorch | 2.10.0 |
| feetech-servo-sdk | 1.0.0 |
| opencv-python | 4.13.0.92 |
| Motor model | STS3215 (model number: 777) |
