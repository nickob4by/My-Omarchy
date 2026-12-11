-- Keep Omarchy popup, menu, notification, and tooltip outlines at the Hyprland window border width.
local path = os.getenv("HOME") .. "/.config/omarchy/shell.toml"
local target_order = { "popups", "menu", "notifications", "tooltip" }
local target_sections = { popups = true, menu = true, notifications = true, tooltip = true }
local width_keys = {
  "border-width", "border-width-top", "border-width-right",
  "border-width-bottom", "border-width-left",
}

local function sync_popup_borders()
  local width = hl.get_config("general.border_size")
  if type(width) ~= "number" then return end

  local input = io.open(path, "r")
  local current = ""
  if input then
    current = input:read("*a")
    input:close()
  end

  local managed_widths = {}
  for _, key in ipairs(width_keys) do
    managed_widths[key] = true
  end

  local lines = {}
  local active_section = nil
  local seen_sections = {}
  local function append_widths()
    for _, key in ipairs(width_keys) do
      lines[#lines + 1] = key .. " = " .. width
    end
  end

  local content = current
  if content:sub(-1) ~= "\n" then content = content .. "\n" end
  for line in content:gmatch("([^\n]*)\n") do
    local section = line:match("^%s*%[([^]]+)%]")
    if section then
      active_section = section
      lines[#lines + 1] = line
      if target_sections[section] and not seen_sections[section] then
        seen_sections[section] = true
        append_widths()
      end
    else
      local key = line:match("^%s*([%w_-]+)%s*=")
      if not (active_section and target_sections[active_section] and managed_widths[key]) then
        lines[#lines + 1] = line
      end
    end
  end
  for _, section in ipairs(target_order) do
    if not seen_sections[section] then
      if #lines > 0 and lines[#lines] ~= "" then lines[#lines + 1] = "" end
      lines[#lines + 1] = "[" .. section .. "]"
      append_widths()
    end
  end

  local updated = table.concat(lines, "\n") .. "\n"
  if updated == current then return end

  local temp = path .. ".popup-border-sync"
  local output = assert(io.open(temp, "w"))
  assert(output:write(updated))
  assert(output:close())
  assert(os.rename(temp, path))
end

hl.on("config.reloaded", sync_popup_borders)
