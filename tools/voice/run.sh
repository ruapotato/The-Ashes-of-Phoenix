#!/bin/sh
# Finds what the game says now, and voices what has no voice yet, in the background. Safe to run again at any time: it
# carries on where it stopped. Arguments go to generate.py (--retry-weak, --tier 1 ...).
#   tools/voice/run.sh            start            tail -f ~/.cache/ashes-voice/run.log      how it is getting on
#   pkill -f voice/generate.py    stop
cd "$(dirname "$0")/../.." || exit 1
if pgrep -f 'python tools/voice/generate.py' > /dev/null; then echo "already running"; exit 1; fi
mkdir -p ~/.cache/ashes-voice
python3 tools/voice/extract.py || exit 1
export OMP_NUM_THREADS=1 PYTHONWARNINGS=ignore PYTHONDONTWRITEBYTECODE=1
setsid nohup nice -n 3 taskset -c "${VOICE_CORES:-8-11}" ~/.venvs/zonos/bin/python tools/voice/generate.py --batch 30 --judges 6 --prune "$@" > ~/.cache/ashes-voice/run.log 2>&1 &
echo "pid $!, log ~/.cache/ashes-voice/run.log"
