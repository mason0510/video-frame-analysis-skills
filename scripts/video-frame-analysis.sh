#!/usr/bin/env bash
# 功能：对本地视频执行元信息采集、带时间戳抽帧、拼图、OCR 和摘要落盘。
# 用法：bash src/video-frame-analysis.sh <输入视频> <输出目录>
set -euo pipefail

log() {
  printf '[video-frame-analysis] %s\n' "$*"
}

fail() {
  printf '[video-frame-analysis][ERROR] %s\n' "$*" >&2
  exit 1
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || fail "缺少依赖命令：$1"
}

resolve_ocr_lang() {
  local requested="$1"
  local supported matched lang
  supported="$(tesseract --list-langs 2>/dev/null | tail -n +2 || true)"
  matched=""
  IFS='+' read -r -a langs <<< "$requested"
  for lang in "${langs[@]}"; do
    if printf '%s\n' "$supported" | grep -qx "$lang"; then
      if [ -z "$matched" ]; then
        matched="$lang"
      else
        matched="$matched+$lang"
      fi
    fi
  done
  [ -n "$matched" ] || matched='eng'
  printf '%s\n' "$matched"
}

flatten_text() {
  tr '\n' ' ' | sed 's/[[:space:]]\+/ /g; s/^ //; s/ $//'
}

json_escape() {
  python3 - <<'PY' "$1"
import json, sys
print(json.dumps(sys.argv[1], ensure_ascii=False))
PY
}

main() {
  local input_video output_dir frame_interval frame_width ocr_lang duration frame_count fps_expr chosen_lang
  local ffprobe_output ocr_output ocr_json_output summary_output contact_output frame_pattern first_preview
  local drawtext_filter frame_file frame_name frame_text escaped_text

  require_cmd ffprobe
  require_cmd ffmpeg
  require_cmd tesseract
  require_cmd python3

  input_video="${1:-}"
  output_dir="${2:-}"
  [ -n "$input_video" ] || fail '缺少输入视频路径'
  [ -n "$output_dir" ] || fail '缺少输出目录路径'
  [ -f "$input_video" ] || fail "输入视频不存在：$input_video"

  frame_interval="${FRAME_INTERVAL_SECONDS:-8}"
  frame_width="${FRAME_WIDTH:-360}"
  ocr_lang="${OCR_LANG:-chi_sim+eng}"

  mkdir -p "$output_dir"
  ffprobe_output="$output_dir/ffprobe.txt"
  ocr_output="$output_dir/ocr.txt"
  ocr_json_output="$output_dir/ocr.json"
  summary_output="$output_dir/summary.txt"
  contact_output="$output_dir/contact.png"
  frame_pattern="$output_dir/frame_%02d.jpg"

  log '写入 ffprobe 元信息'
  ffprobe -hide_banner "$input_video" > "$ffprobe_output" 2>&1

  duration="$(ffprobe -v error -show_entries format=duration -of default=nk=1:nw=1 "$input_video" | awk '{printf "%d", ($1 < 1 ? 1 : $1)}')"
  if [ "$duration" -lt "$frame_interval" ]; then
    fps_expr="1/$duration"
  else
    fps_expr="1/$frame_interval"
  fi

  drawtext_filter="fps=$fps_expr,scale=$frame_width:-1,drawtext=text='%{pts\\:hms}':x=12:y=h-36:fontsize=20:fontcolor=white:box=1:boxcolor=black@0.55:boxborderw=6"

  log '抽取带时间戳的视频帧'
  ffmpeg -y -i "$input_video" -vf "$drawtext_filter" "$frame_pattern" >/dev/null 2>&1 || fail '抽帧失败'

  frame_count="$(find "$output_dir" -maxdepth 1 -name 'frame_*.jpg' | wc -l | tr -d ' ')"
  if [ "$frame_count" -eq 0 ]; then
    log '未抽到帧，回退到首帧抽取'
    ffmpeg -y -ss 00:00:00 -i "$input_video" -frames:v 1 -vf "scale=$frame_width:-1,drawtext=text='00\\:00\\:00':x=12:y=h-36:fontsize=20:fontcolor=white:box=1:boxcolor=black@0.55:boxborderw=6" "$output_dir/frame_01.jpg" >/dev/null 2>&1 || fail '首帧回退失败'
    frame_count=1
  fi

  chosen_lang="$(resolve_ocr_lang "$ocr_lang")"
  : > "$ocr_output"
  printf '[\n' > "$ocr_json_output"
  log "执行 OCR，语言：$chosen_lang"
  while IFS= read -r frame_file; do
    frame_name="$(basename "$frame_file")"
    printf -- '--- %s\n' "$frame_name" >> "$ocr_output"
    frame_text="$(tesseract "$frame_file" stdout -l "$chosen_lang" 2>/dev/null || true)"
    printf '%s\n\n' "$frame_text" >> "$ocr_output"
    escaped_text="$(json_escape "$frame_text")"
    printf '  {"frame": %s, "text": %s},\n' "$(json_escape "$frame_name")" "$escaped_text" >> "$ocr_json_output"
  done < <(find "$output_dir" -maxdepth 1 -name 'frame_*.jpg' | sort)
  python3 - <<'PY' "$ocr_json_output"
from pathlib import Path
p = Path(__import__('sys').argv[1])
text = p.read_text()
text = text.rstrip()
if text.endswith(','):
    text = text[:-1]
if text.endswith(',\n'):
    text = text[:-2] + '\n'
if text.endswith(',\r\n'):
    text = text[:-3] + '\r\n'
p.write_text(text + '\n]\n')
PY

  log '生成 contact sheet'
  ffmpeg -y -pattern_type glob -i "$output_dir/frame_*.jpg" -frames:v 1 -vf "tile=2x4" "$contact_output" >/dev/null 2>&1 || fail 'contact sheet 生成失败'

  first_preview="$(sed -n '1,40p' "$ocr_output" | flatten_text | cut -c1-300)"
  cat > "$summary_output" <<TXT
分析时间：$(date '+%Y-%m-%d %H:%M:%S %z')
输入视频：$input_video
输出目录：$output_dir
抽帧数量：$frame_count
抽帧策略：fps=$fps_expr
OCR 语言：$chosen_lang
产物：ffprobe.txt, contact.png, ocr.txt, ocr.json, frame_*.jpg
OCR 预览：$first_preview
TXT

  log '分析完成'
  log "摘要文件：$summary_output"
}

main "$@"
