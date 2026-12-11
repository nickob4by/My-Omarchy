#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOME_DIR="$HOME"

copy_rel() {
  local rel="$1"
  local src="$HOME_DIR/$rel"
  local dst="$REPO_DIR/configs/$rel"
  [[ -e "$src" ]] || return 0
  mkdir -p "$(dirname "$dst")"
  cp -a "$src" "$dst"
}

tokenize_home() {
  local file="$1"
  local token="${2:-__HOME__}"
  [[ -f "$file" ]] || return 0
  sed -i "s|$HOME_DIR|$token|g" "$file"
}

echo "Syncing system customizations into $REPO_DIR ..."

# Reset generated directories cleanly so removed files don't linger.
rm -rf "$REPO_DIR/configs" "$REPO_DIR/plugins/custom" "$REPO_DIR/plugins/patches" "$REPO_DIR/themes/local" "$REPO_DIR/wallpapers/Aether"
mkdir -p "$REPO_DIR/configs" "$REPO_DIR/plugins/custom" "$REPO_DIR/plugins/patches" "$REPO_DIR/themes/local" "$REPO_DIR/wallpapers/Aether" "$REPO_DIR/packages" "$REPO_DIR/state"

# 1. Single config files and scripts
SINGLE_FILES=(
  ".bashrc"
  ".config/alacritty/alacritty.toml"
  ".config/chrome-flags.conf"
  ".config/fcitx5/config"
  ".config/fcitx5/profile"
  ".config/foot/foot.ini"
  ".config/ghostty/config"
  ".config/git/config"
  ".config/gtk-3.0/bookmarks"
  ".config/gtk-3.0/custom-papers"
  ".config/gtk-4.0/gtk.css"
  ".config/kitty/kitty.conf"
  ".config/omarchy/defaults/dictation"
  ".config/omarchy/extensions/omarchy-menu.jsonc"
  ".config/omarchy/lock-explorer.json"
  ".config/omarchy/shell.json"
  ".config/omarchy/shell.toml"
  ".config/starship.toml"
  ".config/superwhisper/preferences.json"
  ".config/superwhisper/settings/settings.json"
  ".config/systemd/user/app-.scope.d/10-omarchy-cpu.conf"
  ".config/systemd/user/battery-charge-alert.service"
  ".config/systemd/user/battery-charge-alert.timer"
  ".config/systemd/user/omarchy-calendar-sync.service"
  ".config/systemd/user/omarchy-calendar-sync.timer"
  ".local/bin/battery-charge-alert"
  ".local/bin/omarchy-terminal-about"
  ".local/state/cursor-accent/config.json"
)

for rel in "${SINGLE_FILES[@]}"; do
  copy_rel "$rel"
done

# 2. Directory trees (excluding backup/lock files)
for f in "$HOME_DIR"/.config/fcitx5/conf/*.conf; do
  [[ -e "$f" ]] || continue
  copy_rel ".config/fcitx5/conf/$(basename "$f")"
done

for f in "$HOME_DIR"/.config/hypr/*.lua "$HOME_DIR"/.config/hypr/*.conf "$HOME_DIR"/.config/hypr/.luarc.json; do
  [[ -e "$f" ]] || continue
  copy_rel ".config/hypr/$(basename "$f")"
done

for d in branding themed; do
  if [[ -d "$HOME_DIR/.config/omarchy/$d" ]]; then
    mkdir -p "$REPO_DIR/configs/.config/omarchy/$d"
    cp -a "$HOME_DIR/.config/omarchy/$d/." "$REPO_DIR/configs/.config/omarchy/$d/"
  fi
done

if [[ -d "$HOME_DIR/.config/omarchy/hooks" ]]; then
  while IFS= read -r -d '' f; do
    rel="${f#"$HOME_DIR"/}"
    copy_rel "$rel"
  done < <(find "$HOME_DIR/.config/omarchy/hooks" -type f ! -name '*.bak*' ! -name '*.lock' -print0)
fi

for f in "$HOME_DIR"/.local/state/omarchy/toggles/hypr/*.lua; do
  [[ -e "$f" ]] || continue
  copy_rel ".local/state/omarchy/toggles/hypr/$(basename "$f")"
done

for f in "$HOME_DIR"/.local/state/omarchy/workspace-layouts/*.lua; do
  [[ -e "$f" ]] || continue
  copy_rel ".local/state/omarchy/workspace-layouts/$(basename "$f")"
done

# Custom launchers / webapps & icons
for f in "$HOME_DIR"/.local/share/applications/Nuvio.desktop \
         "$HOME_DIR"/.local/share/applications/omaland.desktop \
         "$HOME_DIR"/.local/share/applications/ai.storyteller.artcraft-launcher.desktop \
         "$HOME_DIR"/.local/share/applications/chrome-*.desktop; do
  [[ -e "$f" ]] || continue
  copy_rel ".local/share/applications/$(basename "$f")"
done

for f in "$HOME_DIR"/.local/share/icons/hicolor/512x512/apps/ai.storyteller.artcraft-launcher.png \
         "$HOME_DIR"/.local/share/icons/hicolor/512x512/apps/chrome-*.png; do
  [[ -e "$f" ]] || continue
  copy_rel ".local/share/icons/hicolor/512x512/apps/$(basename "$f")"
done

# Tokenize home directory paths for portability across usernames.
tokenize_home "$REPO_DIR/configs/.config/gtk-3.0/bookmarks" "__HOME__"
tokenize_home "$REPO_DIR/configs/.config/systemd/user/omarchy-calendar-sync.service" "%h"
for f in "$REPO_DIR"/configs/.config/omarchy/hooks/*/cursor-accent.sh; do
  [[ -f "$f" ]] && tokenize_home "$f" '$HOME'
done
for f in "$REPO_DIR"/configs/.local/share/applications/*.desktop; do
  [[ -f "$f" ]] && tokenize_home "$f" "__HOME__"
done

# 3. Plugins (custom, upstream TSV, and git diff patches)
: > "$REPO_DIR/plugins/upstream.tsv"
if [[ -d "$HOME_DIR/.config/omarchy/plugins" ]]; then
  for d in "$HOME_DIR"/.config/omarchy/plugins/*; do
    [[ -e "$d" ]] || continue
    name="$(basename "$d")"
    [[ -L "$d" ]] && continue
    if [[ -d "$d/.git" ]]; then
      url="$(git -C "$d" remote get-url origin)"
      sha="$(git -C "$d" rev-parse HEAD)"
      printf '%s\t%s\t%s\n' "$name" "$url" "$sha" >> "$REPO_DIR/plugins/upstream.tsv"
      if [[ -n "$(git -C "$d" status --porcelain)" ]]; then
        git -C "$d" -c diff.mnemonicPrefix=false diff --binary HEAD > "$REPO_DIR/plugins/patches/$name.patch"
      fi
    elif [[ -d "$d" ]]; then
      cp -a "$d" "$REPO_DIR/plugins/custom/$name"
    fi
  done
  sort -o "$REPO_DIR/plugins/upstream.tsv" "$REPO_DIR/plugins/upstream.tsv"
fi

# 4. Themes (local palettes + upstream TSV) and Aether wallpapers
: > "$REPO_DIR/themes/upstream.tsv"
if [[ -d "$HOME_DIR/.config/omarchy/themes" ]]; then
  for d in "$HOME_DIR"/.config/omarchy/themes/*; do
    [[ -d "$d" ]] || continue
    name="$(basename "$d")"
    if [[ -d "$d/.git" ]]; then
      url="$(git -C "$d" remote get-url origin)"
      sha="$(git -C "$d" rev-parse HEAD)"
      printf '%s\t%s\t%s\n' "$name" "$url" "$sha" >> "$REPO_DIR/themes/upstream.tsv"
    else
      cp -a "$d" "$REPO_DIR/themes/local/$name"
    fi
  done
  sort -o "$REPO_DIR/themes/upstream.tsv" "$REPO_DIR/themes/upstream.tsv"
fi

if [[ -d "$HOME_DIR/Wallpapers/Aether" ]]; then
  cp -a "$HOME_DIR/Wallpapers/Aether/." "$REPO_DIR/wallpapers/Aether/"
fi

# 5. Package lists
if command -v pacman >/dev/null 2>&1; then
  pacman -Qqe | sort > "$REPO_DIR/packages/pacman-explicit.txt"
  pacman -Qqm | sort > "$REPO_DIR/packages/aur-packages.txt"
fi

# 6. Omarchy current state summary
python3 - "$HOME_DIR" "$REPO_DIR/state/omarchy-defaults.json" <<'PY'
import json, os, subprocess, sys
from pathlib import Path

home = Path(sys.argv[1])
out = Path(sys.argv[2])

def read_text(p):
    try:
        return Path(p).read_text().strip()
    except OSError:
        return None

def cmd_out(args):
    try:
        return subprocess.check_output(args, text=True, stderr=subprocess.DEVNULL).strip()
    except Exception:
        return None

bg = None
bg_link = home / ".local/state/omarchy/current/background"
if bg_link.exists() or bg_link.is_symlink():
    bg = Path(os.path.realpath(bg_link)).name

cursor_cfg = {}
try:
    cursor_cfg = json.loads((home / ".local/state/cursor-accent/config.json").read_text())
except Exception:
    pass

lock_cfg = {}
try:
    lock_cfg = json.loads((home / ".config/omarchy/lock-explorer.json").read_text())
except Exception:
    pass

lock_videos = []
lv_dir = home / ".config/omarchy/lock-videos"
if lv_dir.is_dir():
    lock_videos = sorted(p.name for p in lv_dir.iterdir())

data = {
    "theme": read_text(home / ".local/state/omarchy/current/theme.name"),
    "background": bg,
    "font": cmd_out(["omarchy", "font", "current"]),
    "icons": cmd_out(["omarchy", "icons", "current"]),
    "dictation": read_text(home / ".config/omarchy/defaults/dictation"),
    "cursorAccent": {
        "mode": cursor_cfg.get("mode", "theme"),
        "shape": cursor_cfg.get("shape", "modern"),
    },
    "lockExplorer": lock_cfg,
    "lockVideos": lock_videos,
}
out.write_text(json.dumps(data, indent=2) + "\n")
PY

echo "Sync complete."
