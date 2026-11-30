-- macOS-calibrated input settings & trackpad gestures (Hyprland 0.56+)

hl.config({
  input = {
    -- Fast, crisp key repeat
    repeat_rate  = 35,
    repeat_delay = 220,

    -- Adaptive accel curve matches macOS Magic Trackpad feel
    sensitivity = 0.0,

    touchpad = {
      -- macOS natural scrolling
      natural_scroll = true,

      -- Two-finger tap for right-click, three-finger for middle-click
      clickfinger_behavior = true,

      -- Tap-to-click & tap-and-drag
      tap_to_click = true,
      tap_and_drag = true,
      drag_lock    = 0,

      -- Smooth macOS scroll speed
      scroll_factor = 0.55,

      -- Keep touchpad active while typing
      disable_while_typing = false,
    },
  },

  gestures = {
    workspace_swipe_distance           = 240,
    workspace_swipe_invert             = true,
    workspace_swipe_cancel_ratio       = 0.35,
    workspace_swipe_min_speed_to_force = 20,
    workspace_swipe_create_new         = true,
  },
})

-- 3-finger horizontal swipe → 1:1 finger-tracking workspace switch (macOS Spaces)
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- 3-finger swipe UP → Apps / Launchpad launcher
hl.gesture({ fingers = 3, direction = "up", action = function()
  hl.dispatch(hl.dsp.exec_cmd("omarchy-menu toggle apps"))
end })

-- 3-finger swipe DOWN → Toggle macOS bottom Dock
hl.gesture({ fingers = 3, direction = "down", action = function()
  hl.dispatch(hl.dsp.exec_cmd("omarchy-shell pr4xh4r.dock toggle"))
end })

-- 4-finger swipe UP → True Fullscreen / Restore (hides top navbar automatically)
hl.gesture({ fingers = 4, direction = "up", action = function()
  hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen" }))
end })

-- 4-finger swipe DOWN → Pop window to centered float (or snap back to tile)
hl.gesture({ fingers = 4, direction = "down", action = function()
  local win = hl.get_active_window()
  if not win then return end
  if win.fullscreen ~= 0 then
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "unset" }))
  end
  local was_floating = win.floating
  hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
  if not was_floating then
    hl.dispatch(hl.dsp.window.resize({ x = 1080, y = 640 }))
    hl.dispatch(hl.dsp.window.center())
  end
end })

-- 4-finger swipe LEFT/RIGHT → Glide focus between windows on same workspace
hl.gesture({ fingers = 4, direction = "left", action = function()
  hl.dispatch(hl.dsp.focus({ direction = "left" }))
end })
hl.gesture({ fingers = 4, direction = "right", action = function()
  hl.dispatch(hl.dsp.focus({ direction = "right" }))
end })
