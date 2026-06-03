# Bimanual SO101 Teleoperation & VLA Training

End-to-end setup for the bimanual SO101 robot: teleoperation, dataset recording, VLA training (ACT / SmolVLA / GR00T), and real-robot inference.

## Documentation

| Topic | English | 한국어 |
|-------|---------|--------|
| Teleoperation setup | [TELEOP_SETUP_GUIDE.md](TELEOP_SETUP_GUIDE.md) | [TELEOP_SETUP_GUIDE_kr.md](TELEOP_SETUP_GUIDE_kr.md) |
| VLA training & inference | [VLA_TRAINING_GUIDE.md](VLA_TRAINING_GUIDE.md) | [VLA_TRAINING_GUIDE_kr.md](VLA_TRAINING_GUIDE_kr.md) |

## Quick Start

```bash
git clone https://github.com/Kantapia0814/bimanual-so101-teleop.git
cd bimanual-so101-teleop
bash setup_teleop.sh
```

Then follow the teleop guide for calibration and the training guide for data collection and model training.