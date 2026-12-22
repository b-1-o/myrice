#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
    cat <<'EOF'
Usage:
  scripts/import-live-quickshell.sh --dry-run
  scripts/import-live-quickshell.sh --apply

Copies the current working ~/.config/quickshell source into this repository.
It does not modify ~/.config/quickshell.

Excluded:
  - state/ and user-specific settings/history
  - font binaries
  - local wallpaper/background images
  - logs, caches, databases and runtime files

The script never deletes files from the repository.
EOF
}

MODE="${1:---dry-run}"
case "$MODE" in
    --dry-run|--apply) ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "ERROR: run this script from inside a cloned MyRice repository." >&2
    exit 1
}
SRC="${HOME}/.config/quickshell"
DEST="${ROOT}/config/quickshell"

if [[ ! -f "$SRC/shell.qml" ]]; then
    echo "ERROR: $SRC/shell.qml was not found. The working Quickshell source is required." >&2
    exit 1
fi

if ! command -v rsync >/dev/null 2>&1; then
    echo "ERROR: rsync is required. Install it with: sudo pacman -S rsync" >&2
    exit 1
fi

mkdir -p "$DEST"

DRY=()
if [[ "$MODE" == "--dry-run" ]]; then
    DRY=(-n -i)
else
    DRY=(-i)
fi

echo "Source:      $SRC"
echo "Destination: $DEST"
echo "Mode:        $MODE"
echo
echo "No source files will be changed. No destination files will be deleted."
echo

rsync -a --human-readable --itemize-changes "${DRY[@]}" \
    --exclude='/.git/' \
    --exclude='/state/***' \
    --exclude='**/state/***' \
    --exclude='**/cache/***' \
    --exclude='**/logs/***' \
    --exclude='**/history/***' \
    --exclude='**/*.log' \
    --exclude='**/*.qslog' \
    --exclude='**/*.db' \
    --exclude='**/*.sqlite' \
    --exclude='**/*.sqlite3' \
    --exclude='**/*.ttf' \
    --exclude='**/*.otf' \
    --exclude='**/*.woff' \
    --exclude='**/*.woff2' \
    --exclude='**/assets/fonts/***' \
    --exclude='**/assets/wallpapers/***' \
    --exclude='**/assets/backgrounds/***' \
    --exclude='**/*.png' \
    --exclude='**/*.jpg' \
    --exclude='**/*.jpeg' \
    --exclude='**/*.webp' \
    --exclude='**/*.mp4' \
    --exclude='**/*.mkv' \
    --exclude='**/*.mp3' \
    --exclude='**/*.wav' \
    --exclude='**/spotify_cdp.py' \
    --exclude='**/spotify-queue.py' \
    "$SRC/" "$DEST/"

echo
if [[ "$MODE" == "--dry-run" ]]; then
    echo "Dry run complete. Nothing was copied."
    echo "Review the file list, then run with --apply."
else
    echo "Import complete."
    echo "Review the imported tree before committing:"
    echo "  git -C \"$ROOT\" status --short"
fi
