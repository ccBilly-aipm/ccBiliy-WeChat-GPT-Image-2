#!/usr/bin/env bash
# gen_image.sh
#
# Call Codex CLI's $imagegen (gpt-image-2) in Mode A (safe), then move and
# resample the result into the user's Downloads folder, following the
# ccBiliy-WeChat-GPT-Image-2 naming convention.
#
# Usage:
#   bash scripts/gen_image.sh \
#     --prompt "<五段式提示词>" \
#     --slug "<article-slug>" \
#     --index 01 \
#     --shot-title "<short-name>" \
#     [--aspect 16:9] \
#     [--request-size 1536x864] \
#     [--final-size 1600x900] \
#     [--ref /abs/path/to/reference.png] \
#     [--mode A|B] \
#     [--timeout-sec 300]
#
# Defaults:
#   aspect:       16:9
#   request-size: 1536x864    (multiple of 16, satisfies gpt-image-2 constraints)
#   final-size:   1600x900    (canonical 16:9 publishing size)
#   mode:         A           (safe; refuse Mode B unless --mode B is explicit)
#   timeout-sec:  300         (5 min; gpt-image-2 can take up to 2 min)
#
# Exit codes:
#   0 success — final path printed on stdout
#   2 bad args
#   3 codex / python3 / sips|convert missing
#   4 --ref file does not exist
#   5 codex exec failed (auth? network? model?)
#   6 no new image detected in ~/.codex/generated_images/
#   7 resize failed
#   8 destination conflict and auto-rename exhausted

set -euo pipefail

# ---------- defaults ----------
PROMPT=""
SLUG=""
INDEX=""
SHOT_TITLE=""
ASPECT="16:9"
REQUEST_SIZE="1536x864"
FINAL_SIZE="1600x900"
REF=""
MODE="A"
TIMEOUT_SEC=300
DOWNLOADS_DIR="${HOME}/Downloads"

# ---------- arg parse ----------
while [[ $# -gt 0 ]]; do
  case "$1" in
    --prompt)        PROMPT="$2"; shift 2 ;;
    --slug)          SLUG="$2"; shift 2 ;;
    --index)         INDEX="$2"; shift 2 ;;
    --shot-title)    SHOT_TITLE="$2"; shift 2 ;;
    --aspect)        ASPECT="$2"; shift 2 ;;
    --request-size)  REQUEST_SIZE="$2"; shift 2 ;;
    --final-size)    FINAL_SIZE="$2"; shift 2 ;;
    --ref)           REF="$2"; shift 2 ;;
    --mode)          MODE="$2"; shift 2 ;;
    --timeout-sec)   TIMEOUT_SEC="$2"; shift 2 ;;
    --downloads-dir) DOWNLOADS_DIR="$2"; shift 2 ;;
    -h|--help)
      sed -n '1,40p' "$0"; exit 0 ;;
    *)
      echo "[gen_image] unknown arg: $1" >&2; exit 2 ;;
  esac
done

# ---------- validate ----------
if [[ -z "$PROMPT" || -z "$SLUG" || -z "$INDEX" || -z "$SHOT_TITLE" ]]; then
  echo "[gen_image] required: --prompt, --slug, --index, --shot-title" >&2
  exit 2
fi

if ! command -v codex >/dev/null 2>&1; then
  echo "[gen_image] missing: codex CLI. Install with: npm i -g @openai/codex" >&2
  exit 3
fi
if ! command -v python3 >/dev/null 2>&1; then
  echo "[gen_image] missing: python3" >&2
  exit 3
fi

# Pick the right resize tool by OS
if [[ "$(uname -s)" == "Darwin" ]]; then
  RESIZE_TOOL="sips"
  if ! command -v sips >/dev/null 2>&1; then
    echo "[gen_image] missing: sips (should ship with macOS)" >&2; exit 3
  fi
else
  RESIZE_TOOL="convert"
  if ! command -v convert >/dev/null 2>&1; then
    echo "[gen_image] missing: ImageMagick 'convert'. Install: apt install imagemagick" >&2; exit 3
  fi
fi

if [[ -n "$REF" && ! -f "$REF" ]]; then
  echo "[gen_image] --ref file does not exist: $REF" >&2; exit 4
fi

# ---------- slugify shot-title ----------
# Keep ASCII only to avoid cross-platform encoding issues. Strip Chinese,
# convert spaces/underscores to hyphens, lowercase, collapse repeats.
shot_slug=$(
  printf '%s' "$SHOT_TITLE" \
  | LC_ALL=C tr '[:upper:]' '[:lower:]' \
  | LC_ALL=C sed -E 's/[^a-z0-9]+/-/g' \
  | LC_ALL=C sed -E 's/^-+|-+$//g'
)
if [[ -z "$shot_slug" ]]; then
  shot_slug="shot"
fi

slug_safe=$(
  printf '%s' "$SLUG" \
  | LC_ALL=C tr '[:upper:]' '[:lower:]' \
  | LC_ALL=C sed -E 's/[^a-z0-9]+/-/g' \
  | LC_ALL=C sed -E 's/^-+|-+$//g'
)
if [[ -z "$slug_safe" ]]; then
  slug_safe="article"
fi

# Normalize index to 2-digit zero-pad
if [[ "$INDEX" =~ ^[0-9]+$ ]]; then
  printf -v INDEX_PAD '%02d' "$INDEX"
else
  INDEX_PAD="$INDEX"
fi

dest_dir="${DOWNLOADS_DIR}/${slug_safe}-xiaohei-images"
mkdir -p "$dest_dir"

dest_path="${dest_dir}/${INDEX_PAD}-${shot_slug}.png"

# ---------- conflict handling: append -v2, -v3, ... up to -v9 ----------
if [[ -e "$dest_path" ]]; then
  for v in 2 3 4 5 6 7 8 9; do
    candidate="${dest_dir}/${INDEX_PAD}-${shot_slug}-v${v}.png"
    if [[ ! -e "$candidate" ]]; then
      dest_path="$candidate"
      break
    fi
  done
  if [[ -e "$dest_path" ]]; then
    echo "[gen_image] destination exists and -v2..v9 exhausted: $dest_path" >&2
    exit 8
  fi
fi

# ---------- compose Mode A wrapper instructions ----------
# We append a strict instruction so Codex only generates and only prints
# the absolute path of the resulting PNG on the final line.
MODE_A_TAIL=$'\n\nGenerate the image and then print ONLY the absolute path of the resulting PNG on the final line of your reply. Do NOT copy, move, or modify the file.'

# Sandbox & approval flags
CODEX_FLAGS=(--skip-git-repo-check --sandbox workspace-write)

if [[ "$MODE" == "B" ]]; then
  echo "[gen_image] WARNING: Mode B requested — --dangerously-bypass-approvals-and-sandbox enabled." >&2
  CODEX_FLAGS+=(--dangerously-bypass-approvals-and-sandbox)
fi

# Reference image
REF_FLAGS=()
if [[ -n "$REF" ]]; then
  REF_FLAGS+=(-i "$REF")
fi

# ---------- snapshot sessions dir ----------
SESSIONS_DIR="${CODEX_HOME:-$HOME/.codex}/generated_images"
mkdir -p "$SESSIONS_DIR"
before_snapshot=$(mktemp)
trap 'rm -f "$before_snapshot"' EXIT
find "$SESSIONS_DIR" -type f -name 'ig_*.png' 2>/dev/null | sort > "$before_snapshot" || true

# ---------- run codex ----------
full_prompt="\$imagegen ${PROMPT}${MODE_A_TAIL}"

set +e
codex_stdout=$(timeout "${TIMEOUT_SEC}s" codex exec "${CODEX_FLAGS[@]}" "${REF_FLAGS[@]}" "$full_prompt" 2>/tmp/gen_image.codex.err)
codex_rc=$?
set -e

if [[ $codex_rc -ne 0 ]]; then
  echo "[gen_image] codex exec failed (rc=$codex_rc). stderr tail:" >&2
  tail -n 30 /tmp/gen_image.codex.err >&2 || true
  exit 5
fi

# ---------- find the new image ----------
# 1) Try parsing the last absolute path from stdout
src_path=$(
  printf '%s' "$codex_stdout" \
  | grep -oE '(/[^[:space:]]+/ig_[A-Za-z0-9]+\.png)' \
  | tail -n 1 \
  || true
)

# 2) Fallback: diff sessions dir, pick newest
if [[ -z "$src_path" || ! -f "$src_path" ]]; then
  after_snapshot=$(find "$SESSIONS_DIR" -type f -name 'ig_*.png' 2>/dev/null | sort)
  new_files=$(comm -13 "$before_snapshot" <(printf '%s\n' "$after_snapshot"))
  if [[ -z "$new_files" ]]; then
    # last-resort: newest in last 3 minutes
    src_path=$(find "$SESSIONS_DIR" -name 'ig_*.png' -mmin -3 -type f -print0 2>/dev/null \
      | xargs -0 ls -t 2>/dev/null | head -n 1 || true)
  else
    src_path=$(printf '%s\n' "$new_files" | xargs -I{} ls -t {} 2>/dev/null | head -n 1)
  fi
fi

if [[ -z "$src_path" || ! -f "$src_path" ]]; then
  echo "[gen_image] no new image found in $SESSIONS_DIR" >&2
  exit 6
fi

# ---------- copy then resize ----------
cp "$src_path" "$dest_path"

# Parse final size (WxH)
W="${FINAL_SIZE%x*}"
H="${FINAL_SIZE#*x}"

set +e
if [[ "$RESIZE_TOOL" == "sips" ]]; then
  # sips arg order is HEIGHT WIDTH
  sips -z "$H" "$W" "$dest_path" >/dev/null
  resize_rc=$?
else
  convert "$dest_path" -resize "${W}x${H}!" "$dest_path"
  resize_rc=$?
fi
set -e

if [[ $resize_rc -ne 0 ]]; then
  echo "[gen_image] resize failed (rc=$resize_rc), keeping original size at $dest_path" >&2
  exit 7
fi

# ---------- done ----------
echo "$dest_path"
exit 0
