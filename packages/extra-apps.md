# Manual / Non-Repo Apps & Tools

These items on the primary machine are not plain `pacman` / AUR packages:

1. **omasettings**
   - Cloned from: `https://github.com/joeyvigil/omasettings` (at `~/omasettings`)
   - Installed via `./install.sh` / symlinked at `~/.local/bin/omasettings`

2. **Nuvio Desktop** (referenced in `~/.config/hypr/input.lua` touchpad rule & `Nuvio.desktop`)
   - Installed under `~/.local/opt/nuvio-desktop/Nuvio.AppImage` + `Nuvio.png`
   - Upstream: `https://github.com/NuvioMedia/NuvioDesktop`

3. **ArtCraft Launcher** (referenced in `~/.config/hypr/input.lua` touchpad rule & `ai.storyteller.artcraft-launcher.desktop`)
   - Installed under `~/.local/opt/artcraft-launcher/`

4. **Superwhisper Omarchy Plugin**
   - Provided by `superwhisper-bin` at `/opt/superwhisper/assets/omarchy-plugin/superwhisper-panel`
   - Symlinked into `~/.config/omarchy/plugins/superwhisper-panel`

5. **makase CLI symlink**
   - `~/.local/bin/makase` -> `~/.config/omarchy/plugins/io.github.itsthecsguy.makase/bin/makase`

6. **Chrome Webapps**
   - `configs/.local/share/applications/chrome-*.desktop` and matching icons in `configs/.local/share/icons/hicolor/512x512/apps/chrome-*.png` (Messenger, Muse, Facebook, X, Gemini).
   - Note: Chrome `--app-id` values belong to the Default Chrome profile; if Chrome Sync is used or apps are reinstalled via `omarchy webapp`, update the IDs if needed.
