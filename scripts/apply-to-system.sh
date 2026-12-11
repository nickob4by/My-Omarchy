#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOME_DIR="$HOME"
DRY_RUN=0

if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=1
  echo "[dry-run] No files or system state will be modified."
fi

run() {
  if (( DRY_RUN )); then
    echo "[dry-run] $*"
  else
    "$@"
  fi
}

install_file() {
  local src="$1"
  local dst="$2"
  if (( DRY_RUN )); then
    echo "[dry-run] install $src -> $dst"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  cp -a "$src" "$dst"
  if grep -q "__HOME__" "$dst" 2>/dev/null; then
    sed -i "s|__HOME__|$HOME_DIR|g" "$dst"
  fi
}

echo "Applying Omarchy customizations from $REPO_DIR -> $HOME_DIR"

# 1. Config files & scripts
while IFS= read -r -d '' src; do
  rel="${src#"$REPO_DIR"/configs/}"
  install_file "$src" "$HOME_DIR/$rel"
done < <(find "$REPO_DIR/configs" -type f -print0)

# 2. Local themes & wallpapers
if [[ -d "$REPO_DIR/themes/local" ]]; then
  for d in "$REPO_DIR"/themes/local/*; do
    [[ -d "$d" ]] || continue
    name="$(basename "$d")"
    run mkdir -p "$HOME_DIR/.config/omarchy/themes/$name"
    run cp -a "$d/." "$HOME_DIR/.config/omarchy/themes/$name/"
  done
fi

if [[ -d "$REPO_DIR/wallpapers/Aether" ]]; then
  run mkdir -p "$HOME_DIR/Wallpapers/Aether"
  run cp -a "$REPO_DIR/wallpapers/Aether/." "$HOME_DIR/Wallpapers/Aether/"
fi

# 3. Upstream git themes
if [[ -f "$REPO_DIR/themes/upstream.tsv" ]]; then
  while IFS=$'\t' read -r name url sha; do
    [[ -n "$name" ]] || continue
    target="$HOME_DIR/.config/omarchy/themes/$name"
    if [[ ! -d "$target/.git" ]]; then
      run git clone "$url" "$target"
    fi
    run git -C "$target" fetch --all --tags --quiet || true
    run git -C "$target" checkout -q "$sha" || true
  done < "$REPO_DIR/themes/upstream.tsv"
fi

# 4. Custom plugins & upstream git plugins + patches
if [[ -d "$REPO_DIR/plugins/custom" ]]; then
  for d in "$REPO_DIR"/plugins/custom/*; do
    [[ -d "$d" ]] || continue
    name="$(basename "$d")"
    run mkdir -p "$HOME_DIR/.config/omarchy/plugins/$name"
    run cp -a "$d/." "$HOME_DIR/.config/omarchy/plugins/$name/"
  done
fi

if [[ -f "$REPO_DIR/plugins/upstream.tsv" ]]; then
  while IFS=$'\t' read -r name url sha; do
    [[ -n "$name" ]] || continue
    target="$HOME_DIR/.config/omarchy/plugins/$name"
    if [[ ! -d "$target/.git" ]]; then
      run git clone "$url" "$target"
    fi
    if (( ! DRY_RUN )); then
      git -C "$target" reset --hard -q
      git -C "$target" fetch --all --tags --quiet || true
      git -C "$target" checkout -q "$sha"
      patch_file="$REPO_DIR/plugins/patches/$name.patch"
      if [[ -f "$patch_file" ]]; then
        git -C "$target" apply "$patch_file"
      fi
    else
      echo "[dry-run] checkout $name @ $sha (and apply patch if present)"
    fi
  done < "$REPO_DIR/plugins/upstream.tsv"
fi

# Symlink plugin-provided binaries & superwhisper-panel if present
if [[ -e "$HOME_DIR/.config/omarchy/plugins/io.github.itsthecsguy.makase/bin/makase" ]]; then
  run mkdir -p "$HOME_DIR/.local/bin"
  run ln -sfn "$HOME_DIR/.config/omarchy/plugins/io.github.itsthecsguy.makase/bin/makase" "$HOME_DIR/.local/bin/makase"
fi
if [[ -d "/opt/superwhisper/assets/omarchy-plugin/superwhisper-panel" ]]; then
  run ln -sfn "/opt/superwhisper/assets/omarchy-plugin/superwhisper-panel" "$HOME_DIR/.config/omarchy/plugins/superwhisper-panel"
fi

# 5. Lock videos symlinks & defaults
if [[ -d "$HOME_DIR/.config/omarchy/plugins/io.github.sirjul1337.lock-explorer/videos" ]]; then
  run mkdir -p "$HOME_DIR/.config/omarchy/lock-videos"
  for vid in gruvbox-river.mp4 omarchy-eye.mp4 omarchy-storm.mp4; do
    src_vid="$HOME_DIR/.config/omarchy/plugins/io.github.sirjul1337.lock-explorer/videos/$vid"
    [[ -e "$src_vid" ]] && run ln -sfn "$src_vid" "$HOME_DIR/.config/omarchy/lock-videos/$vid"
  done
fi

# 6. Apply theme, font, icons, cursor-accent, and user systemd timers
if (( ! DRY_RUN )) && command -v omarchy >/dev/null 2>&1; then
  omarchy theme set everforest || true
  omarchy font set "JetBrainsMono Nerd Font" || true
  omarchy icons set Papercraft || true
fi

if (( ! DRY_RUN )) && [[ -x "$HOME_DIR/.config/omarchy/plugins/io.github.smoothpixels.cursor-accent/cursor-accent" ]]; then
  "$HOME_DIR/.config/omarchy/plugins/io.github.smoothpixels.cursor-accent/cursor-accent" follow || true
  "$HOME_DIR/.config/omarchy/plugins/io.github.smoothpixels.cursor-accent/cursor-accent" shape modern || true
fi

if (( ! DRY_RUN )) && command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload || true
  systemctl --user enable --now omarchy-calendar-sync.timer || true
  if [[ -d /sys/class/power_supply/BAT0 ]]; then
    systemctl --user enable --now battery-charge-alert.timer || true
  else
    echo "Skipping battery-charge-alert.timer (no BAT0 detected on this unit)."
  fi
fi

if (( ! DRY_RUN )); then
  command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1 || true
  command -v omarchy >/dev/null 2>&1 && omarchy restart shell >/dev/null 2>&1 || true
fi

echo "Apply complete."
