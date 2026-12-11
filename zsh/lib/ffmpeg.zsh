#!/usr/bin/env zsh

ffmpeg-create-time-lapse() {
  local source_dir="$1"
  local frames_out_dir="$2"
  local out_dir="$3"
  local source_extension="$4"
  local out_extension="${5:-mov}"
  local framerate="${6:-10}"

  local f base
  for f in "$source_dir"/*."$source_extension"(N); do
    [[ -e "$f" ]] || continue
    base="${f:t}"
    rm -f "${frames_out_dir:-/dev/null}"/* 2>/dev/null
    if ffmpeg -i "$f" -vf fps=2 "${frames_out_dir}/%06d.png"; then
      ffmpeg -framerate "$framerate" -i "${frames_out_dir}/%06d.png" "${out_dir}/${base%.*}.${out_extension}"
    fi
  done
}

ffmpeg-merge-videos() {
  ffmpeg -f concat -i "$1" -c copy "$2"
}

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh ffmpeg in ${SECONDS}s."
fi