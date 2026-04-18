# Output Format

```text
out/demo/
├── ffprobe.txt
├── frame_01.jpg
├── frame_02.jpg
├── ...
├── contact.png
├── ocr.txt
├── ocr.json
└── summary.txt
```

## Notes

- `ffprobe.txt`: raw media metadata
- `frame_*.jpg`: timestamped extracted frames
- `contact.png`: grid overview for quick human scan
- `ocr.txt`: plain OCR text grouped by frame
- `ocr.json`: structured OCR output for downstream processing
- `summary.txt`: quick summary with key paths and OCR preview
