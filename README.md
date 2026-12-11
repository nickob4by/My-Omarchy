# Omarchy System Sync

Complete, sanitized snapshot of all Omarchy, Hyprland, shell, plugin, theme, and user-level customizations from the primary machine, structured so an AI assistant (or the included script) can reproduce an identical environment on a second Omarchy unit.

## Repository Layout

- **`README.md`** — This guide (AI-ready runbook + hardware/safety notes).
- **`configs/`** — Mirror of customized files relative to `$HOME` (`.config/`, `.local/bin/`, `.local/share/`, `.local/state/`, `.bashrc`). Hardcoded home paths are tokenized as `__HOME__` or `$HOME` / `%h`.
- **`plugins/custom/`** — Locally authored plugins (`nickopgs.power`, `nickopgs.tray`, `nickopgs.workspaces`).
- **`plugins/upstream.tsv`** — Pinned upstream git plugins (`id`, `git_url`, `commit_sha`).
- **`plugins/patches/`** — `git diff` patches applied on top of pinned upstream plugins (`gotar.omarchy-themes`, `io.github.avillagran.omarchy-task-manager`, `io.github.pieter-uys.system-monitor`, `io.github.sirjul1337.lock-explorer`, `tmn73.calendar`).
- **`themes/local/`** — Locally created / Aether palette themes without an upstream git remote.
- **`themes/upstream.tsv`** — Pinned upstream git themes (`name`, `git_url`, `commit_sha`).
- **`wallpapers/Aether/`** — Custom Aether dark/light wallpapers (`~/Wallpapers/Aether`).
- **`packages/`** — Explicit `pacman` (`pacman-explicit.txt`), AUR (`aur-packages.txt`), and manual app notes (`extra-apps.md`).
- **`state/omarchy-defaults.json`** — Active theme (`everforest`), wallpaper, font (`JetBrainsMono Nerd Font`), icon theme (`Papercraft`), cursor-accent mode (`theme` / `modern`), and dictation default (`superwhisper`).
- **`scripts/apply-to-system.sh`** — Idempotent apply script (supports `--dry-run`).
- **`scripts/sync-from-system.sh`** — Refreshes this repo from the live primary system before pushing updates.

## Intentionally Excluded (Privacy & Machine-Specific)

Do **not** commit or overwrite these from another machine:
- `*.bak*` backup files
- `~/.config/omarchy/calendar-sync.json`, `calendar-local-events.json`, and `~/.local/state/omarchy/calendar-events.json` (personal Google Calendar auth/events)
- `~/.config/superwhisper/cloud-device-id`, `cloud-usage.json`, and auto-generated `shortcuts.lua` / `hypr-block.lua`
- `~/.local/state/*` runtime caches (`clipboard-history.json`, `makase/`, `omarchy-notification-center/`, `monitors/`)
- Chrome user profile data (Chrome webapps in `configs/.local/share/applications/chrome-*.desktop` reference Chrome profile app IDs; Chrome Sync or `omarchy webapp` can recreate them if IDs differ)

## AI Apply Instructions (For the Second Unit)

If you are the AI on the second unit, follow these steps carefully:

1. **Inspect hardware differences first**:
   - Check if `/sys/class/power_supply/BAT0` exists (laptop vs desktop). Only enable `battery-charge-alert.timer` on a laptop with `BAT0`.
   - Check `monitors.lua`: it currently defers to Omarchy's monitor panel (`~/.local/state/omarchy/monitors/`), which is safe across different displays.
   - Check if an IR camera exists before installing `facelock-bin` (AUR) and enabling face auth in `lock-explorer`.
2. **Install missing packages** from `packages/pacman-explicit.txt` and `packages/aur-packages.txt` (via `pacman` / `yay`), skipping hardware-specific ucode/firmware packages that don't match this unit's CPU/GPU (`intel-ucode` vs `amd-ucode`, `vulkan-intel`, etc.). See `packages/extra-apps.md` for `omasettings`, `Nuvio.AppImage`, and `artcraft-launcher`.
3. **Run `./scripts/apply-to-system.sh --dry-run`** first to preview all changes, then run `./scripts/apply-to-system.sh` (or apply step by step):
   - Clones pinned upstream themes into `~/.config/omarchy/themes/` and copies `themes/local/*` + `wallpapers/Aether/`.
   - Clones pinned upstream plugins into `~/.config/omarchy/plugins/`, applies `plugins/patches/*.patch`, copies `plugins/custom/*`, and links `superwhisper-panel` if `/opt/superwhisper/assets/omarchy-plugin/superwhisper-panel` exists.
   - Copies all files from `configs/` into `$HOME/`, replacing `__HOME__` with `$HOME`.
   - Recreates `~/.config/omarchy/lock-videos/` symlinks pointing to `io.github.sirjul1337.lock-explorer/videos/`.
   - Sets Omarchy theme (`everforest`), font (`JetBrainsMono Nerd Font`), icons (`Papercraft`), and cursor-accent (`follow` + `modern`).
   - Enables user systemd timers/services (`omarchy-calendar-sync.timer` and, if `BAT0` exists, `battery-charge-alert.timer`), reloads `hyprctl reload`, and restarts `omarchy-shell`.
4. **Verify**:
   - Confirm `omarchy theme current`, `omarchy font current`, `omarchy icons current`, `systemctl --user list-timers`, and Hyprland config (`hyprctl reload` with no errors).

## Updating This Repo From the Primary Unit

After making new tweaks on the primary unit:
```bash
./scripts/sync-from-system.sh
git status
git diff
git add -A && git commit -m "Sync Omarchy customizations" && git push
```
