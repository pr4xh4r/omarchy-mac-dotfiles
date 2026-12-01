-- macOS Tahoe Liquid Glass theme — tuned for speed & smoothness on Intel UHD 620

-- Window gaps and subtle glass borders
hl.config({
  general = {
    gaps_in  = 5,
    gaps_out = 10,
    border_size = 1,
    col = {
      active_border   = "0x48ffffff",
      inactive_border = "0x16ffffff",
    },
  },
})

-- Window opacity, rounding, shadows, and lightweight frosted glass blur
hl.config({
  decoration = {
    rounding = 16,

    active_opacity     = 0.96,
    inactive_opacity   = 0.88,
    fullscreen_opacity = 1.0,

    dim_inactive = true,
    dim_strength = 0.05,

    shadow = {
      enabled      = true,
      range        = 20,
      render_power = 3,
      color        = "rgba(00000028)",
    },

    -- Optimized 3-pass Kawase blur (~40% lighter on iGPU while staying crisp)
    blur = {
      enabled           = true,
      size              = 8,
      passes            = 3,
      vibrancy          = 0.24,
      vibrancy_darkness = 0.05,
      new_optimizations = true,
      xray              = false,
      popups            = true,
    },
  },

  misc = {
    font_family                  = "Inter",
    disable_hyprland_logo        = true,
    animate_manual_resizes       = false,
    animate_mouse_windowdragging = true,
  },
})

-- Snappy macOS-style spring animations
hl.config({
  animations = { enabled = true },
})

hl.animation({ leaf = "workspaces", enabled = true, speed = 3.8, bezier = "easeOutQuint", style = "slide"     })
hl.animation({ leaf = "windows",    enabled = true, speed = 3.0, bezier = "easeOutQuint", style = "popin 82%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2.8, bezier = "easeOutQuint", style = "popin 85%" })
hl.animation({ leaf = "layers",     enabled = true, speed = 2.5, bezier = "easeOutQuint", style = "fade"      })

-- afx TUI: centered floating window
o.window("afx", {
  float  = true,
  size   = { 680, 760 },
  center = true,
})

-- Layer rules: real frosted glass blur on bar, dock, navbar sheets, menus & notifications
hl.layer_rule({ match = { namespace = "pr4xh4r-dock" }, blur = true, ignore_alpha = 0.15, no_anim = true, animation = "none" })
hl.layer_rule({ match = { namespace = "omarchy-bar" }, blur = true, ignore_alpha = 0.10, no_anim = true, animation = "none" })
hl.layer_rule({ match = { namespace = "^(omarchy-keyboard-panel|omarchy-menu|omarchy-osd|omarchy-polkit|omarchy-reminders|omarchy-clipboard|omarchy-emojis|omarchy-image-selector|omarchy-network-qr)$" }, blur = true, ignore_alpha = 0.15, no_anim = true, animation = "none" })
hl.layer_rule({ match = { namespace = "omarchy-notifications" }, blur = true, ignore_alpha = 0.15 })

-- Opt another application in to Omarchy's standard transparency.
-- Find its class with: hyprctl clients
-- o.transparent_window("my-app")
-- o.transparent_window("my-app", "0.9 0.85") -- Custom active/inactive opacity.
