local swipe
local last_columns = {}
local FULLSCREEN_SWIPE_THRESHOLD = 25

local function workspace()
  local monitor = hl.get_active_monitor()
  return monitor and (monitor.active_special_workspace or monitor.active_workspace)
end

local function columns_on(ws)
  local columns = {}
  for _, window in ipairs(ws:get_windows()) do
    if window.mapped and not window.hidden and not window.floating then
      local layout = window.layout
      if layout and layout.column then
        last_columns[window.address] = layout.column.index
        columns[layout.column.index + 1] = { x = window.at.x, right = window.at.x + window.size.x }
      end
    end
  end
  local ordered = {}
  for _, column in pairs(columns) do
    ordered[#ordered + 1] = column
  end
  table.sort(ordered, function(a, b) return a.x < b.x end)
  return ordered
end

local function ordered_windows_on(ws)
  local entries = {}
  for _, window in ipairs(ws:get_windows()) do
    if window.mapped and not window.hidden and (not window.floating or (window.fullscreen or 0) > 0) then
      local layout = window.layout
      if layout and layout.column then
        last_columns[window.address] = layout.column.index
      end
      entries[#entries + 1] = {
        window = window,
        col = (layout and layout.column and layout.column.index) or last_columns[window.address],
        x = window.at.x,
        y = window.at.y,
        address = window.address,
      }
    end
  end

  local all_have_col = true
  for _, entry in ipairs(entries) do
    if entry.col == nil then
      all_have_col = false
      break
    end
  end

  table.sort(entries, function(a, b)
    if all_have_col and a.col ~= b.col then
      return a.col < b.col
    end
    if not all_have_col and a.x ~= b.x then
      return a.x < b.x
    end
    if a.y ~= b.y then
      return a.y < b.y
    end
    return a.address < b.address
  end)

  return entries
end

local function switch_fullscreen_window(ws, step)
  local entries = ordered_windows_on(ws)
  if #entries < 2 then return end

  local fs_win = ws.fullscreen_window or hl.get_active_window()
  local active = hl.get_active_window()
  local current_addr = (fs_win and fs_win.address) or (active and active.address)
  local current_idx = 1
  for i, entry in ipairs(entries) do
    if entry.address == current_addr then
      current_idx = i
      break
    end
  end

  local next_idx
  if hl.get_config("scrolling.wrap_focus") ~= false then
    next_idx = ((current_idx - 1 + step) % #entries) + 1
  else
    next_idx = math.max(1, math.min(#entries, current_idx + step))
  end
  if next_idx == current_idx then return end

  local target = entries[next_idx].window
  local fs_mode = (fs_win and fs_win.fullscreen and fs_win.fullscreen > 0 and fs_win.fullscreen)
    or (ws.fullscreen_mode and ws.fullscreen_mode > 0 and ws.fullscreen_mode)
    or 1
  local mode = fs_mode == 2 and "fullscreen" or "maximized"

  hl.dispatch(hl.dsp.focus({ window = "address:" .. target.address }))

  local now_active = hl.get_active_window()
  if not now_active or now_active.address ~= target.address then
    if fs_win and fs_win.address ~= target.address then
      hl.dispatch(hl.dsp.window.fullscreen({ mode = mode, action = "unset", window = fs_win }))
    end
    hl.dispatch(hl.dsp.focus({ window = "address:" .. target.address }))
  end

  local fresh_target = hl.get_window("address:" .. target.address) or target
  if (fresh_target.fullscreen or 0) ~= fs_mode then
    hl.dispatch(hl.dsp.window.fullscreen({ mode = mode, action = "set", window = fresh_target }))
  end

  if fs_win and fs_win.address ~= target.address then
    local fresh_fs = hl.get_window("address:" .. fs_win.address)
    if fresh_fs and (fresh_fs.fullscreen or 0) ~= 0 then
      hl.dispatch(hl.dsp.window.fullscreen({ mode = mode, action = "unset", window = fresh_fs }))
    end
  end
end

local function move(pixels)
  if math.abs(pixels) >= 0.01 then
    hl.dispatch(hl.dsp.layout(("move %+.3f"):format(pixels * swipe.direction)))
  end
end

local function update(event)
  local ws = workspace()
  if not swipe or not ws or ws.id ~= swipe.workspace then return end

  if swipe.fullscreen then
    swipe.delta_x = swipe.delta_x + (event.delta.x or 0)
    return
  end

  local delta = event.delta.x * 1.6
  local elapsed = event.time_ms - swipe.time
  if elapsed > 0 then
    swipe.velocity = swipe.velocity * 0.65 + delta / elapsed * 0.35
  end
  swipe.time = event.time_ms
  move(delta)
end

return {
  start = function(event)
    swipe = nil
    local ws = workspace()
    if not ws or ws.special then return end

    if ws.has_fullscreen then
      swipe = {
        workspace = ws.id,
        fullscreen = true,
        delta_x = event.delta.x or 0,
      }
      return
    end

    if ws.tiled_layout ~= "scrolling" then return end

    local direction = hl.get_config("scrolling.direction")
    if direction ~= "left" and direction ~= "right" then return end
    local columns = columns_on(ws)
    if #columns == 0 then return end

    swipe = {
      workspace = ws.id,
      direction = direction == "left" and -1 or 1,
      start_x = columns[1].x,
      time = event.time_ms,
      velocity = 0,
    }
    update(event)
  end,
  update = update,
  finish = function(event)
    local ws = workspace()
    if not swipe or not ws or ws.id ~= swipe.workspace then
      swipe = nil
      return
    end

    if swipe.fullscreen then
      local delta_x = swipe.delta_x
      swipe = nil
      if event.cancelled or math.abs(delta_x) < FULLSCREEN_SWIPE_THRESHOLD then return end
      -- Negative delta_x (fingers moving left with natural scrolling) moves right to the next window.
      switch_fullscreen_window(ws, delta_x < 0 and 1 or -1)
      return
    end

    local columns = columns_on(ws)
    if #columns > 0 then
      local monitor = ws.monitor
      local gaps_out = hl.get_config("general.gaps_out")
      local gaps_in = hl.get_config("general.gaps_in")
      local width = (monitor.transform % 2 == 0 and monitor.width or monitor.height) / monitor.scale
      local left = monitor.x + monitor.reserved.left + gaps_out.left + gaps_in.left
      local right = monitor.x + width - monitor.reserved.right - gaps_out.right - gaps_in.right
      local projection = math.max(-width * 2, math.min(width * 2, swipe.velocity * 250))
      if event.cancelled then projection = swipe.start_x - columns[1].x end

      local best, distance, best_is_pair
      for i, column in ipairs(columns) do
        local next_column = columns[i + 1]
        local shift = left - column.x
        -- Prefer the closest alignment with two complete columns on screen.
        local is_pair = next_column ~= nil and next_column.right + shift <= right + 1
        local candidate_distance = math.abs(shift - projection)
        if not distance or (is_pair and not best_is_pair)
          or (is_pair == best_is_pair and candidate_distance < distance) then
          best, distance, best_is_pair = shift, candidate_distance, is_pair
        end
      end
      move(best)
    end
    swipe = nil
  end,
}
