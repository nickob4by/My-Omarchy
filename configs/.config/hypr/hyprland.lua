-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Disable all Omarchy default bindings. Add your own in hypr/bindings.lua.
-- omarchy_default_bindings = false
--
-- Or disable only bindings for Omarchy's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- omarchy_preinstalled_bindings = false
--
-- Disable Omarchy's default touchpad gestures. Add your own in hypr/input.lua.
-- omarchy_default_gestures = false

-- Load Omarchy defaults.
require("default.hypr.omarchy")

-- Put your personal overrides in these files. They're loaded after Omarchy's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")

-- Let update, file chooser/preview, document viewer, and utility windows follow
-- the current workspace layout instead of forcing floating on tiled workspaces.
o.window(
  "(org\\.omarchy\\.(btop|terminal|bash|about)|org\\.codeberg\\.dnkl\\.foot|org\\.gnome\\.(NautilusPreviewer|Papers)|Omarchy|About|TUI\\.float|xdg-desktop-portal-gtk|folio-chooser|folio-preview|omacalc|omaview|Share|(org\\.localsend\\.)?localsend(_app)?|^(1[pP]assword|com\\.onepassword\\.OnePassword)$|^([bB]itwarden)$)",
  { tag = "-floating-window", tile = true }
)
o.window({
  class = "(sublime_text|DesktopEditors|org.gnome.Nautilus)",
  title = "^(Open.*Files?|Open [F|f]older.*|Save.*Files?|Save.*As|Save|All Files|.*wants to [open|save].*|[C|c]hoose.*)$",
}, { tag = "-floating-window", tile = true })

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Add any other personal Hyprland configuration below.
-- o.window("qemu", { workspace = "5" })

-- Open Chrome web apps without the browser header. Super + Ctrl + F toggles it.
o.window("^(chrome|chromium)-.+$", { fullscreen_state = "0 2" })

require("hypr.popup-borders")
