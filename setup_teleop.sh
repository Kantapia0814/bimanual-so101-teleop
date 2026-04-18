#!/bin/bash
# ============================================================
# Bimanual SO101 텔레오퍼레이션 환경 설치 스크립트
# 대상: Ubuntu 22.04/24.04 x86_64
# 사용법: bash setup_teleop.sh
# ============================================================

set -e

echo "=========================================="
echo " Bimanual SO101 텔레오퍼레이션 환경 설치"
echo "=========================================="

# ---------- 1. 시스템 패키지 ----------
echo "[1/5] 시스템 패키지 설치..."
sudo apt update
sudo apt install -y \
    git curl wget build-essential \
    v4l-utils \
    libgl1-mesa-glx libglib2.0-0 \
    python3-dev

# USB 시리얼 권한 (재로그인 필요)
sudo usermod -aG dialout $USER
echo "  → dialout 그룹 추가 완료 (재로그인 후 적용)"

# ---------- 2. Miniforge (conda) 설치 ----------
if ! command -v conda &> /dev/null; then
    echo "[2/5] Miniforge 설치..."
    curl -L -O "https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-$(uname)-$(uname -m).sh"
    bash Miniforge3-$(uname)-$(uname -m).sh -b -p $HOME/miniforge3
    eval "$($HOME/miniforge3/bin/conda shell.bash hook)"
    conda init bash
    rm -f Miniforge3-*.sh
else
    echo "[2/5] conda 이미 설치됨, 건너뜀"
    eval "$(conda shell.bash hook)"
fi

# ---------- 3. conda 환경 생성 ----------
echo "[3/5] lerobot conda 환경 생성 (Python 3.12)..."
if conda env list | grep -q "^lerobot "; then
    echo "  → lerobot 환경 이미 존재, 건너뜀"
else
    conda create -y -n lerobot python=3.12
fi
conda activate lerobot

# ---------- 4. LeRobot 설치 ----------
echo "[4/5] LeRobot 설치..."
LEROBOT_DIR="$HOME/lerobot"
if [ ! -d "$LEROBOT_DIR" ]; then
    git clone https://github.com/huggingface/lerobot.git "$LEROBOT_DIR"
fi
cd "$LEROBOT_DIR"
git fetch origin
git checkout f90db58c  # 검증된 커밋

pip install -e ".[feetech]"
pip install feetech-servo-sdk==1.0.0
pip install opencv-python==4.13.0.92

# ---------- 5. 캘리브레이션 파일 복사 ----------
echo "[5/5] 캘리브레이션 파일 설정..."
CALIB_DIR="$HOME/.cache/huggingface/lerobot/calibration"
mkdir -p "$CALIB_DIR/robots/so_follower"
mkdir -p "$CALIB_DIR/teleoperators/so_leader"

echo "  → 캘리브레이션 파일을 아래 경로에 복사하세요:"
echo "     $CALIB_DIR/robots/so_follower/bimanual_follower_left.json"
echo "     $CALIB_DIR/robots/so_follower/bimanual_follower_right.json"
echo "     $CALIB_DIR/teleoperators/so_leader/bimanual_leader_left.json"
echo "     $CALIB_DIR/teleoperators/so_leader/bimanual_leader_right.json"

# ---------- 완료 ----------
echo ""
echo "=========================================="
echo " 설치 완료!"
echo "=========================================="
echo ""
echo "사용법:"
echo "  1. 터미널을 새로 열거나: source ~/.bashrc"
echo "  2. conda activate lerobot"
echo "  3. 아래 명령어로 텔레오퍼레이션 실행:"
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
echo "※ 포트 번호(/dev/ttyACMx)는 USB 연결 순서에 따라 다를 수 있습니다."
echo "   ls /dev/ttyACM* 으로 확인 후 맞게 수정하세요."
echo "※ 캘리브레이션 파일 4개를 원본 PC에서 복사해야 합니다."