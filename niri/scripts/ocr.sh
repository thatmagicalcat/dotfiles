#!/bin/sh

grim -g "$(slurp)" /tmp/ocr.png
tesseract -l eng /tmp/ocr.png /tmp/ocr

text=$(cat /tmp/ocr.txt)

wl-copy <<EOF
$text
EOF

notify-send "OCR" "$text" --expire-time=2000
