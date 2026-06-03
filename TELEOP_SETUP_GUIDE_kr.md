# Bimanual SO101 텔레오퍼레이션 설치 및 실행 가이드

이 가이드는 새 Ubuntu PC에서 양팔(bimanual) SO101 로봇의 텔레오퍼레이션 환경을 처음부터 구축하는 전체 과정을 다룹니다.

---

## 목차

1. [하드웨어 준비](#1-하드웨어-준비)
2. [소프트웨어 설치](#2-소프트웨어-설치)
3. [USB 포트 확인](#3-usb-포트-확인)
4. [모터 ID 설정 (새 모터인 경우만)](#4-모터-id-설정-새-모터인-경우만)
5. [캘리브레이션](#5-캘리브레이션)
6. [텔레오퍼레이션 실행](#6-텔레오퍼레이션-실행)
7. [카메라 포함 텔레오퍼레이션](#7-카메라-포함-텔레오퍼레이션)
8. [데이터 녹화](#8-데이터-녹화)
9. [트러블슈팅](#9-트러블슈팅)

---

## 1. 하드웨어 준비

### 필요 장비

| 장비 | 수량 | 비고 |
|------|------|------|
| SO101 팔로워 암 | 2개 | 왼팔, 오른팔 (STS3215 모터 x6 각) |
| SO101 리더 암 | 2개 | 왼팔, 오른팔 (STS3215 모터 x6 각) |
| USB 케이블 | 4개 | 각 암당 1개 (USB-A to micro-USB 또는 USB-C) |
| 전원 어댑터 | 필요 시 | 리더/팔로워 보드 전원 공급 |
| 카메라 (선택) | 3개 | Orbbec Femto Bolt 1개 + USB 웹캠 2개 |

### 연결

1. **팔로워 암 2개**를 PC의 USB 포트에 연결
2. **리더 암 2개**를 PC의 USB 포트에 연결
3. **전원 어댑터**를 각 보드에 연결 (LED 점등 확인!)
4. 카메라가 있으면 USB로 연결

> ⚠️ 전원이 연결되지 않으면 모터가 응답하지 않아 연결 에러가 발생합니다.

---

## 2. 소프트웨어 설치

### 자동 설치 (권장)

```bash
# 설치 스크립트 다운로드 후 실행
bash setup_teleop.sh
```

### 수동 설치

#### 2-1. 시스템 패키지

```bash
sudo apt update
sudo apt install -y git curl wget build-essential v4l-utils libgl1-mesa-glx libglib2.0-0 python3-dev
```

#### 2-2. USB 시리얼 권한

```bash
sudo usermod -aG dialout $USER
# 적용하려면 로그아웃 후 다시 로그인
```

#### 2-3. Miniforge (conda) 설치

```bash
curl -L -O "https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-$(uname)-$(uname -m).sh"
bash Miniforge3-$(uname)-$(uname -m).sh -b -p $HOME/miniforge3
eval "$($HOME/miniforge3/bin/conda shell.bash hook)"
conda init bash
source ~/.bashrc
```

#### 2-4. conda 환경 생성

```bash
conda create -y -n lerobot python=3.12
conda activate lerobot
```

#### 2-5. LeRobot 설치

```bash
cd ~
git clone https://github.com/huggingface/lerobot.git
cd lerobot
git checkout f90db58c  # 검증된 커밋
pip install -e ".[feetech]"
pip install feetech-servo-sdk==1.0.0
pip install opencv-python==4.13.0.92
```

#### 2-6. 설치 확인

```bash
conda activate lerobot
lerobot-teleoperate --help
# 에러 없이 help 출력되면 설치 성공
```

---

## 3. USB 포트 확인

PC에 암을 연결할 때마다 `/dev/ttyACM*` 번호가 달라질 수 있습니다. **반드시 매번 확인**하세요.

### 방법 1: 하나씩 뽑아서 확인 (가장 확실)

```bash
# 1. 모두 연결한 상태에서 확인
ls /dev/ttyACM*
# 예: /dev/ttyACM0  /dev/ttyACM1  /dev/ttyACM2  /dev/ttyACM3

# 2. 왼팔 팔로워 USB만 뽑고 확인
ls /dev/ttyACM*
# 사라진 번호 = 왼팔 팔로워

# 3. 다시 꽂고, 다음 암을 뽑아서 반복
```

### 방법 2: dmesg 확인

```bash
sudo dmesg | grep ttyACM | tail -20
```

### 방법 3: v4l2 (카메라 확인용)

```bash
v4l2-ctl --list-devices
```

### 포트 매핑 기록

확인한 결과를 아래 형식으로 기록해 두세요:

```
/dev/ttyACM? - 왼팔 팔로워
/dev/ttyACM? - 오른팔 팔로워
/dev/ttyACM? - 왼팔 리더
/dev/ttyACM? - 오른팔 리더
```

---

## 4. 모터 ID 설정 (새 모터인 경우만)

> 이미 모터 ID가 설정된 암이면 이 단계를 건너뛰세요.

SO101 한 팔에는 모터 6개가 있고, 각각 ID 1~6이어야 합니다.
새 모터는 공장 출하 시 모두 ID=1이므로, **모터를 하나씩 연결**하면서 ID를 설정해야 합니다.

```bash
conda activate lerobot

# 팔로워 암 모터 설정
lerobot-setup-motors \
    --robot.type=so101_follower \
    --robot.port=/dev/ttyACM0

# 리더 암 모터 설정
lerobot-setup-motors \
    --teleop.type=so101_leader \
    --teleop.port=/dev/ttyACM2
```

화면 안내에 따라 모터를 하나씩 연결하고 ID를 1~6 순서대로 할당합니다.

---

## 5. 캘리브레이션

캘리브레이션은 모터의 원점(home position)과 작동 범위를 설정합니다.
**로봇마다 고유한 값**이므로 반드시 수행하거나 기존 파일을 복사해야 합니다.

### 방법 A: 기존 캘리브레이션 파일 복사 (같은 로봇인 경우)

원본 PC에서 아래 4개 파일을 복사합니다:

```bash
# 원본 PC에서 실행 (새 PC의 IP를 넣으세요)
scp ~/.cache/huggingface/lerobot/calibration/robots/so_follower/bimanual_follower_left.json  새PC_USER@새PC_IP:~/.cache/huggingface/lerobot/calibration/robots/so_follower/
scp ~/.cache/huggingface/lerobot/calibration/robots/so_follower/bimanual_follower_right.json 새PC_USER@새PC_IP:~/.cache/huggingface/lerobot/calibration/robots/so_follower/
scp ~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader/bimanual_leader_left.json  새PC_USER@새PC_IP:~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader/
scp ~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader/bimanual_leader_right.json 새PC_USER@새PC_IP:~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader/
```

새 PC에서 디렉토리를 미리 만들어야 합니다:

```bash
mkdir -p ~/.cache/huggingface/lerobot/calibration/robots/so_follower
mkdir -p ~/.cache/huggingface/lerobot/calibration/teleoperators/so_leader
```

### 방법 B: 새로 캘리브레이션 수행

캘리브레이션 파일이 없으면 첫 실행 시 자동으로 캘리브레이션 모드에 진입합니다.

```bash
conda activate lerobot

# 텔레오퍼레이션을 실행하면 캘리브레이션이 없는 팔에 대해 자동 안내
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

캘리브레이션 절차:

1. 프로그램이 "Press ENTER to calibrate..." 메시지를 표시
2. `c`를 입력하고 Enter
3. **팔로워 암**: 화면 안내에 따라 각 관절을 지정된 위치로 이동
4. **리더 암**: 동일하게 수행
5. 완료되면 자동으로 JSON 파일이 저장됨

### 캘리브레이션 파일 위치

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

## 6. 텔레오퍼레이션 실행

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

> ⚠️ 포트 번호는 3번에서 확인한 값으로 바꾸세요.

성공하면 리더 암을 움직일 때 팔로워 암이 따라 움직입니다.
종료: `Ctrl+C`

---

## 7. 카메라 포함 텔레오퍼레이션

카메라 3대를 포함하여 실행하려면:

### 카메라 장치 확인

```bash
v4l2-ctl --list-devices
ls /dev/video*
```

> USB 카메라는 보통 `/dev/video` 번호 2개를 생성합니다 (첫 번째가 영상, 두 번째가 메타데이터).
> 실제 영상이 나오는 번호를 확인하세요: `ffplay /dev/video0`

### 카메라 매핑 (예시)

| 카메라 이름 | 용도 | 장치 (예시) | 해상도 |
|------------|------|------------|--------|
| left_left_cam | 왼팔 측면 카메라 | /dev/video4 | 640x480 |
| left_top_cam | 상단 전체 뷰 (Orbbec) | /dev/video0 | 1280x720 |
| right_right_cam | 오른팔 측면 카메라 | /dev/video6 | 640x480 |

### 실행 명령어

```bash
lerobot-teleoperate \
    --robot.type=bi_so_follower \
    --robot.left_arm_config.port=/dev/ttyACM0 \
    --robot.left_arm_config.use_degrees=true \
    --robot.left_arm_config.cameras='{"left_cam": {"type": "opencv", "index_or_path": 4, "fps": 30, "width": 640, "height": 480, "warmup_s": 5, "fourcc": "MJPG"}, "top_cam": {"type": "opencv", "index_or_path": 0, "fps": 30, "width": 1280, "height": 720, "warmup_s": 5}}' \
    --robot.right_arm_config.port=/dev/ttyACM1 \
    --robot.right_arm_config.use_degrees=true \
    --robot.right_arm_config.cameras='{"right_cam": {"type": "opencv", "index_or_path": 6, "fps": 30, "width": 640, "height": 480, "warmup_s": 5, "fourcc": "MJPG"}}' \
    --robot.id=bimanual_follower \
    --teleop.type=bi_so_leader \
    --teleop.left_arm_config.port=/dev/ttyACM2 \
    --teleop.right_arm_config.port=/dev/ttyACM3 \
    --teleop.id=bimanual_leader \
    --display_data=true
```

> **카메라 이름 규칙**: 왼팔 config에 `left_cam`, `top_cam`을 등록하면 lerobot이 자동으로 `left_left_cam`, `left_top_cam`으로 prefix를 붙입니다. 오른팔의 `right_cam`은 `right_right_cam`이 됩니다.

> **프레임 드롭 방지**: USB 2.0 카메라는 `"fourcc": "MJPG"`를 꼭 추가하세요. 기본 코덱(YUYV)은 비압축이라 USB 대역폭을 많이 차지해서 프레임이 떨어집니다. 또한 두 USB 카메라를 물리적으로 다른 USB 포트 그룹에 꽂으면 대역폭 경쟁을 줄일 수 있습니다.

> **`--display_data=true`**: 텔레오퍼레이션 중 카메라 영상을 화면에 표시합니다.

---

## 8. 데이터 녹화

텔레오퍼레이션하면서 데이터를 녹화하려면 `lerobot-record`를 사용합니다:

```bash
lerobot-record \
    --robot.type=bi_so_follower \
    --robot.left_arm_config.port=/dev/ttyACM0 \
    --robot.left_arm_config.use_degrees=true \
    --robot.left_arm_config.cameras='{"left_cam": {"type": "opencv", "index_or_path": 4, "fps": 30, "width": 640, "height": 480, "warmup_s": 5, "fourcc": "MJPG"}, "top_cam": {"type": "opencv", "index_or_path": 0, "fps": 30, "width": 1280, "height": 720, "warmup_s": 5}}' \
    --robot.right_arm_config.port=/dev/ttyACM1 \
    --robot.right_arm_config.use_degrees=true \
    --robot.right_arm_config.cameras='{"right_cam": {"type": "opencv", "index_or_path": 6, "fps": 30, "width": 640, "height": 480, "warmup_s": 5, "fourcc": "MJPG"}}' \
    --robot.id=bimanual_follower \
    --teleop.type=bi_so_leader \
    --teleop.left_arm_config.port=/dev/ttyACM2 \
    --teleop.right_arm_config.port=/dev/ttyACM3 \
    --teleop.id=bimanual_leader \
    --dataset.repo_id=mycroft2/bimanual_energy_bar \
    --dataset.single_task="pick up energy bars with both hands and place them in the center box"
```

- 녹화 시작/종료는 화면 안내에 따라 키 입력
- 에피소드 단위로 저장됨
- 최소 100개 에피소드 권장

---

## 9. 트러블슈팅

### "ModuleNotFoundError: No module named 'scservo_sdk'"

```bash
conda activate lerobot
pip install feetech-servo-sdk
```

### "Permission denied: /dev/ttyACM*"

```bash
sudo usermod -aG dialout $USER
# 로그아웃 후 다시 로그인
```

### "FeetechMotorsBus motor check failed - Missing motor IDs"

- **전원 확인**: 보드에 전원 LED가 켜져 있는지 확인
- **USB 케이블 확인**: 다른 케이블로 교체 시도
- **포트 번호 확인**: `ls /dev/ttyACM*`로 재확인

### 카메라 영상이 안 나옴

```bash
v4l2-ctl --list-devices
```

- 하나의 물리 카메라가 `/dev/video` 2개를 생성할 수 있음 (첫 번째만 영상)
- Orbbec 같은 3D 카메라는 `/dev/video` 4개를 생성 (video0만 RGB)
- `ffplay /dev/videoX`로 실제 영상 확인

### "lerobot-teleoperate: command not found"

```bash
conda activate lerobot
# 아직 안 되면:
cd ~/lerobot && pip install -e ".[feetech]"
```

### 캘리브레이션 불일치 경고

"Mismatch between calibration values..." 메시지가 나오면:
- Enter: 기존 캘리브레이션 파일 사용 (같은 로봇이면 이걸로 충분)
- `c` + Enter: 캘리브레이션 다시 수행

---

## 참고: 현재 검증된 환경

| 항목 | 버전 |
|------|------|
| OS | Ubuntu 22.04 / 24.04 |
| Python | 3.12.13 |
| LeRobot | 0.5.1 (commit: f90db58c) |
| PyTorch | 2.10.0 |
| feetech-servo-sdk | 1.0.0 |
| opencv-python | 4.13.0.92 |
| 모터 모델 | STS3215 (model number: 777) |