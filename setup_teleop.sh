#!/bin/bash
# ============================================================
# Bimanual SO101 Teleoperation Environment Setup Script
# Target: Ubuntu 22.04/24.04 x86_64
# Usage: bash setup_teleop.sh
# ============================================================

set -e

echo "=========================================="
echo " Bimanual SO101 Teleoperation Setup"
echo "=========================================="

# ---------- 1. System packages ----------
echo "[1/5] Installing system packages..."
sudo apt update
sudo apt install -y \
    git curl wget build-essential \
    v4l-utils \
    libgl1-mesa-glx libglib2.0-0 \
    python3-dev

# USB serial permission (re-login required to take effect)
sudo usermod -aG dialout $USER
echo "  -> Added to dialout group (re-login to apply)"

# ---------- 2. Miniforge (conda) ----------
CONDA_BASE=""
if [ -f "$HOME/miniforge3/bin/conda" ]; then
    CONDA_BASE="$HOME/miniforge3"
elif [ -f "$HOME/anaconda3/bin/conda" ]; then
    CONDA_BASE="$HOME/anaconda3"
elif [ -f "$HOME/miniconda3/bin/conda" ]; then
    CONDA_BASE="$HOME/miniconda3"
elif command -v conda &> /dev/null; then
    CONDA_BASE="$(conda info --base 2>/dev/null)"
fi

if [ -n "$CONDA_BASE" ]; then
    echo "[2/5] conda already installed at $CONDA_BASE, skipping"
    eval "$($CONDA_BASE/bin/conda shell.bash hook)"
else
    echo "[2/5] Installing Miniforge..."
    curl -L -O "https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-$(uname)-$(uname -m).sh"
    bash Miniforge3-$(uname)-$(uname -m).sh -b -p $HOME/miniforge3
    eval "$($HOME/miniforge3/bin/conda shell.bash hook)"
    conda init bash
    rm -f Miniforge3-*.sh
fi

# ---------- 3. conda environment ----------
echo "[3/5] Creating lerobot conda environment (Python 3.12)..."
if conda env list | grep -q "^lerobot "; then
    echo "  -> lerobot environment already exists, skipping"
else
    conda create -y -n lerobot python=3.12
fi
conda activate lerobot

# ---------- 4. LeRobot installation ----------
echo "[4/5] Installing LeRobot..."
LEROBOT_DIR="$HOME/lerobot"
if [ ! -d "$LEROBOT_DIR" ]; then
    git clone https://github.com/huggingface/lerobot.git "$LEROBOT_DIR"
fi
cd "$LEROBOT_DIR"
git fetch origin
git checkout f90db58c  # verified commit

pip install -e ".[feetech]"
pip install feetech-servo-sdk==1.0.0
pip install opencv-python==4.13.0.92

# ---------- 5. Calibration file directories ----------
echo "[5/5] Setting up calibration directories..."
CALIB_DIR="$HOME/.cache/huggingface/lerobot/calibration"
mkdir -p "$CALIB_DIR/robots/so_follower"
mkdir -p "$CALIB_DIR/teleoperators/so_leader"

echo "  -> Copy your calibration files to the following paths:"
echo "     $CALIB_DIR/robots/so_follower/bimanual_follower_left.json"
echo "     $CALIB_DIR/robots/so_follower/bimanual_follower_right.json"
echo "     $CALIB_DIR/teleoperators/so_leader/bimanual_leader_left.json"
echo "     $CALIB_DIR/teleoperators/so_leader/bimanual_leader_right.json"

# ---------- Done ----------
echo ""
echo "=========================================="
echo " Installation complete!"
echo "=========================================="
echo ""
echo "Usage:"
echo "  1. Open a new terminal or run: source ~/.bashrc"
echo "  2. conda activate lerobot"
echo "  3. Run teleoperation with the command below:"
echo ""
cat << 'TELEOP_CMD'
lerobot-teleoperate \
    --robot.type=bi_so_follower \
    --robot.left_arm_config.port=/dev/ttyACM0 \
    --robot.right_arm_config.port=/dev/ttyACM1 \
    --robot.id=bimanual_follower \
    --teleop.type=bi_so_leader \
    --teleop.left_arm_config.port=/dev/ttyACM2 \
    --teleop.right_arm_config.port=/dev/ttyACM3 \
    --teleop.id=bimanual_leader
TELEOP_CMD
echo ""
echo "Note: Port numbers (/dev/ttyACMx) may vary depending on USB connection order."
echo "      Run 'ls /dev/ttyACM*' to verify and update accordingly."
echo "Note: Copy the 4 calibration JSON files from the original PC."
echo "      If this is a fresh setup, calibration will run automatically on first launch."
