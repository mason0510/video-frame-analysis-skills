# video-frame-analysis-skills

> A skill-first open-source repository for Codex/Claude Code/OpenCode to analyze local product demo videos with ffprobe, timestamped frame extraction, contact sheet generation, OCR, and summary output.

## What this repo is

This is **not** a generic video tool repo.

This repository is packaged as a **directly installable skill repo** so users can install it into Codex-like agents and reuse the workflow immediately.

## Install

```bash
npx skills add https://github.com/mason0510/video-frame-analysis-skills -g --all
```

After installation, restart your Codex / Claude Code / OpenCode session.

## Trigger examples

Use when:
- you need to inspect a local product demo video
- you need OCR from app walkthrough screenshots inside a video
- you want timestamped frames + contact sheet + summary files
- you don't want to hand-write ffmpeg/tesseract commands every time

## Local usage

```bash
bash scripts/video-frame-analysis.sh /path/to/demo.mp4 ./out/demo-analysis
```

Outputs:
- `ffprobe.txt`
- `frame_*.jpg`
- `contact.png`
- `ocr.txt`
- `ocr.json`
- `summary.txt`

## Requirements

```bash
ffmpeg -version
ffprobe -version
tesseract --version
```

## Test

```bash
bash tests/test_video_frame_analysis.sh
```

## Repo structure

```text
video-frame-analysis-skills/
├── SKILL.md
├── README.md
├── agents/openai.yaml
├── scripts/video-frame-analysis.sh
├── references/output-format.md
└── tests/test_video_frame_analysis.sh
```

## License

MIT
