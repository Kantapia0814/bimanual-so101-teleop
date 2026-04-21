# Manual Installation Guide — Bimanual SO101 Teleoperation

Use this guide when `setup_teleop.sh` fails partway through.

---

## When to Use This Guide

If you see the following error while running `setup_teleop.sh`:

```
ERROR: File or directory already exists: '/home/user/miniforge3'
```

This means conda (miniforge3) is already installed but not registered in PATH,
causing the script to attempt a re-install. Follow the steps below to complete installation manually.

---

## Step 1: Install System Packages

```bash
sudo apt update
sudo apt install -y git curl wget build-essential v4l-utils libgl1-mesa-glx libglib2.0-0 python3-dev
```

---

## Step 2: Add USB Serial Permission

```bash
sudo usermod -aG dialout $USER
```

> ⚠️ A logout and re-login is required for permanent effect.
> For an immediate temporary fix, run:
> ```bash
> sudo chmod a+rw /dev/ttyACM0 /dev/ttyACM1 /dev/ttyACM2 /dev/ttyACM3
> ```

---

## Step 3: Activate conda (miniforge3)

### If miniforge3 is already installed (the error case above)

```bash
eval "$($HOME/miniforge3/bin/conda shell.bash hook)"
conda init bash
source ~/.bashrc
```

### If miniforge3 is not installed

```bash
curl -L -O "https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-$(uname)-$(uname -m).sh"
bash Miniforge3-$(uname)-$(uname -m).sh -b -p $HOME/miniforge3
eval "$($HOME/miniforge3/bin/conda shell.bash hook)"
conda init bash
source ~/.bashrc
rm -f Miniforge3-*.sh
```

---

## Step 4: Create lerobot conda Environment

```bash
conda create -y -n lerobot python=3.12
conda activate lerobot
```

---

## Step 5: Clone and Install LeRobot

```bash
git clone https://github.com/huggingface/lerobot.git ~/lerobot
cd ~/lerobot
git checkout f90db58c
pip install -e ".[feetech]"
pip install feetech-servo-sdk==1.0.0
pip install opencv-python==4.13.0.92
```

---

## Step 6: Verify Installation

```bash
conda activate lerobot
lerobot-teleoperate --help
```

If the help text prints without errors, installation was successful.

---

## Step 7: Create Calibration Directories

```bash
mkdir -p ~/.cache/huggingface/lerobot/calibration/robots/so_follower
mkdir -p ~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader
```

---

## Next Steps

After installation, continue from Step 3 (USB Port Identification) in [TELEOP_SETUP_GUIDE.md](TELEOP_SETUP_GUIDE.md).
