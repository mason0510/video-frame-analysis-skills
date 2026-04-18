#!/usr/bin/env bash
# 测试说明：验证 video-frame-analysis 最小闭环是否可用。
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TEST_TMP_DIR="$ROOT_DIR/tests/.tmp"
INPUT_VIDEO="$TEST_TMP_DIR/test-input.mp4"
OUTPUT_DIR="$TEST_TMP_DIR/output"
SCRIPT_PATH="$ROOT_DIR/scripts/video-frame-analysis.sh"

mkdir -p "$TEST_TMP_DIR"

# 生成测试样例视频，仅供测试，不用于验收展示。
ffmpeg -y \
  -f lavfi -i color=c=white:s=360x640:d=3 \
  -vf "drawtext=text='VIDEO FRAME ANALYSIS TEST':fontcolor=black:fontsize=24:x=20:y=120,drawtext=text='YES 43c NO 57c':fontcolor=blue:fontsize=28:x=40:y=240" \
  -c:v libx264 -pix_fmt yuv420p \
  "$INPUT_VIDEO" >/dev/null 2>&1

bash "$SCRIPT_PATH" "$INPUT_VIDEO" "$OUTPUT_DIR"

[ -f "$OUTPUT_DIR/ffprobe.txt" ]
[ -f "$OUTPUT_DIR/contact.png" ]
[ -f "$OUTPUT_DIR/summary.txt" ]
[ -f "$OUTPUT_DIR/ocr.txt" ]
[ -f "$OUTPUT_DIR/ocr.json" ]
ls "$OUTPUT_DIR"/frame_*.jpg >/dev/null 2>&1

grep -qi 'VIDEO FRAME ANALYSIS TEST\|YES 43c NO 57c' "$OUTPUT_DIR/ocr.txt"
grep -q 'contact.png' "$OUTPUT_DIR/summary.txt"
grep -q 'OCR 语言' "$OUTPUT_DIR/summary.txt"
grep -q 'frame' "$OUTPUT_DIR/ocr.json"

echo '测试通过：video-frame-analysis 最小闭环可用。'
