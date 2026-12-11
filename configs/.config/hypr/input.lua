-- Keep only your personal input overrides here. Uncommented settings below
-- replace Omarchy's defaults.

local touchpad_scroll_factor = 1.0

hl.config({
  input = {
    touchpad = {
      -- Use natural (inverse) scrolling.
      natural_scroll = true,
      scroll_factor = touchpad_scroll_factor,
    },
  },
})

-- Keyboard layout and options.
-- See https://wiki.hypr.land/Configuring/Basics/Variables/#input
-- hl.config({
--   input = {
--     -- Use multiple keyboard layouts and switch between them with Left Alt + Right Alt.
--     kb_layout = "us,dk,eu",
--     kb_options = "omarchy:shift_caps_compose,grp:alts_toggle",
--
--     -- Use a specific keyboard variant if needed (e.g. intl for international keyboards).
--     kb_variant = "intl",
--
--     -- Change speed of keyboard repeat.
--     repeat_rate = 40,
--     repeat_delay = 250,
--
--     -- Start with numlock on by default.
--     numlock_by_default = true,
--
--     -- Increase sensitivity for mouse/trackpad (default: 0).
--     sensitivity = 0.35,
--
--     -- Turn off mouse acceleration (default: adaptive).
--     accel_profile = "flat",
--
--     touchpad = {
--       -- Use natural (inverse) scrolling.
--       natural_scroll = true,
--
--       -- Use two-finger clicks for right-click instead of lower-right corner.
--       clickfinger_behavior = true,
--
--       -- Control the speed of your scrolling.
--       scroll_factor = 0.4,
--
--       -- Enable the touchpad while typing.
--       disable_while_typing = false,
--
--       -- Left-click-and-drag with three fingers. Turn off Omarchy's
--       -- three-finger gestures with omarchy_default_gestures = false first.
--       drag_3fg = 1,
--
--       -- Make taps only click: a tap followed by a touch-and-move no longer
--       -- starts a drag or a text selection.
--       tap_and_drag = false,
--     },
--   },
-- })

-- Ignore the touchpad's three-finger tap. It is a middle click, which pastes
-- the last selected text in most apps. Limited to the touchpad, so a mouse's
-- middle button keeps working. Find your touchpad's name with: hyprctl devices
-- hl.bind("mouse:274", function() end, {
--   device = { inclusive = true, list = { "your-touchpad-name" } },
-- })

-- Align Omarchy's terminal-specific rules with the system touchpad setting.
o.window("(Alacritty|kitty|foot|com\\.mitchellh\\.ghostty)", { scroll_touchpad = touchpad_scroll_factor })
o.window({
  class = "(org\\.omarchy\\..*|TUI\\..*)",
  initial_title = "(Alacritty|kitty|foot|Ghostty)",
}, { scroll_touchpad = touchpad_scroll_factor })

-- Tune touchpad scrolling separately for Antigravity and the Craft suite.
o.window("^antigravity$", { scroll_touchpad = touchpad_scroll_factor * 0.6 })
o.window("(?i)^(ai\\.storyteller\\.)?(artcraft-launcher|craft-anything|deckcraft|gridcraft|wordcraft)$", {
  scroll_touchpad = touchpad_scroll_factor * 0.6,
})

-- Reduce the touchpad input that Nuvio translates into XWayland wheel steps.
o.window("^com-nuvio-app-MainKt$", { scroll_touchpad = touchpad_scroll_factor * 0.6 })

hl.config({
  gestures = {
    workspace_swipe_use_r = true, -- Include empty workspaces on the current monitor.
    workspace_swipe_distance = 250,
    workspace_swipe_cancel_ratio = 0.4,
    workspace_swipe_min_speed_to_force = 20,
  },
})

-- Replace Omarchy's horizontal workspace swipes with live window scrolling,
-- and its vertical 3-finger gestures with live workspace switching.
if omarchy_default_gestures ~= false then
  hl.gesture({ fingers = 3, direction = "left", action = "unset" })
  hl.gesture({ fingers = 3, direction = "right", action = "unset" })
  hl.gesture({ fingers = 3, direction = "up", action = "unset" })
  hl.gesture({ fingers = 3, direction = "down", action = "unset" })
end
hl.gesture({ fingers = 3, direction = "horizontal", action = require("hypr.scrolling-swipe") })
hl.gesture({ fingers = 3, direction = "vertical", action = "workspace" })
