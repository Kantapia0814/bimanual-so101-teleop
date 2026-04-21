# 수동 설치 가이드 — Bimanual SO101 텔레오퍼레이션

`setup_teleop.sh`가 중간에 실패했을 때 아래 단계를 순서대로 수행하세요.

---

## 언제 이 가이드를 사용하나요?

`setup_teleop.sh` 실행 중 아래와 같은 오류가 발생한 경우:

```
ERROR: File or directory already exists: '/home/user/miniforge3'
```

이는 conda(miniforge3)가 이미 설치되어 있지만 PATH에 등록되지 않아
스크립트가 재설치를 시도한 것입니다. 아래 단계를 따라 수동으로 이어서 설치하세요.

---

## 1단계: 시스템 패키지 설치

```bash
sudo apt update
sudo apt install -y git curl wget build-essential v4l-utils libgl1-mesa-glx libglib2.0-0 python3-dev
```

---

## 2단계: USB 시리얼 권한 추가

```bash
sudo usermod -aG dialout $USER
```

> ⚠️ 영구 적용을 위해 이후 로그아웃 후 재로그인이 필요합니다.
> 즉시 임시 적용이 필요하면 아래 명령어를 사용하세요:
> ```bash
> sudo chmod a+rw /dev/ttyACM0 /dev/ttyACM1 /dev/ttyACM2 /dev/ttyACM3
> ```

---

## 3단계: conda(miniforge3) 활성화

### miniforge3가 이미 설치된 경우 (오류가 발생한 경우)

```bash
eval "$($HOME/miniforge3/bin/conda shell.bash hook)"
conda init bash
source ~/.bashrc
```

### miniforge3가 설치되어 있지 않은 경우

```bash
curl -L -O "https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-$(uname)-$(uname -m).sh"
bash Miniforge3-$(uname)-$(uname -m).sh -b -p $HOME/miniforge3
eval "$($HOME/miniforge3/bin/conda shell.bash hook)"
conda init bash
source ~/.bashrc
rm -f Miniforge3-*.sh
```

---

## 4단계: lerobot conda 환경 생성

```bash
conda create -y -n lerobot python=3.12
conda activate lerobot
```

---

## 5단계: LeRobot 클론 및 설치

```bash
git clone https://github.com/huggingface/lerobot.git ~/lerobot
cd ~/lerobot
git checkout f90db58c
pip install -e ".[feetech]"
pip install feetech-servo-sdk==1.0.0
pip install opencv-python==4.13.0.92
```

---

## 6단계: 설치 확인

```bash
conda activate lerobot
lerobot-teleoperate --help
```

에러 없이 도움말이 출력되면 설치 성공입니다.

---

## 7단계: 캘리브레이션 디렉토리 생성

```bash
mkdir -p ~/.cache/huggingface/lerobot/calibration/robots/so_follower
mkdir -p ~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader
```

---

## 이후 단계

설치 완료 후 [TELEOP_SETUP_GUIDE_kr.md](TELEOP_SETUP_GUIDE_kr.md)의 3단계(USB 포트 확인)부터 이어서 진행하세요.
