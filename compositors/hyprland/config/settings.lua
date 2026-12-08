hl.config({
  general = {
    border_size = 0,
    -- Zone-C Frost Workspace artboard: 12px between windows and to the screen edge, 6px under the bar
    gaps_in = 6,
    gaps_out = { top = 6, right = 12, bottom = 12, left = 12 },
    float_gaps = 6,
    resize_on_border = true,
    extend_border_grab_area = 30,
  },

  decoration = {
    rounding = 18,
    active_opacity = 1.0,
    inactive_opacity = 1.0,
    blur = {
      enabled = false, -- tat blur de nhe iGPU o 4K (bat lai: true)
      -- closer to the design's backdrop-filter: blur(20px) behind the 0.86 terminal and glass panels
      -- Toi uu cho iGPU UHD 770 o 4K: 2 pass nhe hon ~1/3 so voi 3 pass, nhin gan nhu nhau
      size = 8,
      passes = 2,
      new_optimizations = true,
      xray = false,
    },
    shadow = {
      enabled = false,
    },
  },

  input = {
    kb_layout = "us",
    kb_options = "grp:alt_shift_toggle",
    accel_profile = "flat",
    touchpad = {
      natural_scroll = true,
      disable_while_typing = false,
    },
  },

  -- Giu nguyen huong chia (tren/duoi hay trai/phai) khi resize, khong tu doi theo ti le khung.
  dwindle = {
    preserve_split = true,
  },

  -- window groups (tabs) in the Frost palette: acc pill for the active tab, surface for the rest
  group = {
    col = {
      border_active = "rgba(9fd3e0ff)",
      border_inactive = "rgba(34424aff)",
      border_locked_active = "rgba(ecdcaaff)",
      border_locked_inactive = "rgba(34424aff)",
    },
    groupbar = {
      font_family = "Geist",
      font_size = 12,
      height = 22,
      gradients = true,
      rounding = 8,
      gradient_rounding = 8,
      gaps_in = 4,
      gaps_out = 4,
      text_color = "rgba(162025ff)",
      text_color_inactive = "rgba(c6d3d9ff)",
      col = {
        active = "rgba(d6e6ecff)",
        inactive = "rgba(2a353bcc)",
        locked_active = "rgba(ecdcaaff)",
        locked_inactive = "rgba(2a353bcc)",
      },
    },
  },

  -- Lich ve khung hinh moi (tranh giat tren iGPU) + direct scanout cho game/video fullscreen
  render = {
    new_render_scheduling = true,
    direct_scanout = 2,
  },

  misc = {
    focus_on_activate = false,
    font_family = "JetBrains Mono",
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    -- keep drawing the desktop under the lock screen: the unlock iris (lock/FrostLockScreen.qml) opens onto it
    session_lock_xray = true,
    -- wake the screen in the compositor itself: after a suspend the shell's idle resume may never turn DPMS back on
    key_press_enables_dpms = true,
    mouse_move_enables_dpms = true,
  },
})

-- Motion: ease-out (fast start, soft landing) to open, a quicker ease-in to close. Speed is in
-- tenths of a second. Settings → Trợ năng → "Giảm chuyển động" turns all of it off.
hl.curve("myBezier", { type = "bezier", points = { {0.05, 0.9}, {0.1, 1.05} } })
hl.curve("zcOut", { type = "bezier", points = { {0.22, 1}, {0.36, 1} } })
hl.curve("zcIn", { type = "bezier", points = { {0.4, 0}, {1, 1} } })
hl.curve("zcMove", { type = "bezier", points = { {0.25, 1}, {0.5, 1} } })

hl.animation({ leaf = "windowsIn", enabled = true, speed = 3.5, bezier = "zcOut", style = "popin 90%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2.2, bezier = "zcIn", style = "popin 92%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3.5, bezier = "zcMove" })
-- shell panels, launcher, dialogs: a short pop and fade (the blur behind the glass fades with it)
hl.animation({ leaf = "layersIn", enabled = true, speed = 2.6, bezier = "zcOut", style = "popin 94%" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.8, bezier = "zcIn", style = "popin 96%" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 2.2, bezier = "zcOut" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.6, bezier = "zcIn" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 3, bezier = "zcOut" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 2.2, bezier = "zcIn" })
hl.animation({ leaf = "fadeSwitch", enabled = true, speed = 3, bezier = "zcOut" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "zcMove", style = "slide" })
hl.animation({ leaf = "specialWorkspaceIn", enabled = true, speed = 3, bezier = "zcOut", style = "slidevert" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 2.2, bezier = "zcIn", style = "slidevert" })

-- Flameshot: cua so chup phu kin man hinh, khong bi tile / nhet vao nhom tab.
-- Script ~/.local/bin/flameshot-gui bat fullscreen cho no de nam tren ca bar va vien dien.
hl.window_rule({
  name  = "flameshot-fullscreen",
  match = { class = "^(flameshot)$" },

  float        = true,
  move         = "0 0",
  size         = "monitor_w monitor_h",
  no_anim      = true,
  border_size  = 0,
  rounding     = 0,
  stay_focused = true,
})

-- Thanh "... is sharing a window/your screen" cua Chrome: nut Hide cua Chrome xin minimize,
-- Hyprland khong co minimize nen cho no vao special workspace an ngay khi mo.
hl.window_rule({
  name  = "chrome-sharing-indicator",
  match = { class = "^$", title = "^.* is sharing (a window|your screen|a tab|this tab).*$" },

  workspace = "special:sharing silent",
})

-- Hop thoai chon file (portal GTK / KDE, file chooser cua app): portal mo float o 0,0 voi chieu cao
-- gan bang man hinh nen bi bar de len. Ep kich thuoc vua vung lam viec va dat giua man hinh.
hl.window_rule({
  name  = "file-dialog-fit",
  match = { class = "^(xdg-desktop-portal-gtk|Xdg-desktop-portal-gtk|xdg-desktop-portal-kde|org.freedesktop.impl.portal.desktop.kde)$" },

  float  = true,
  size   = "(monitor_w*0.6) (monitor_h*0.75)",
  center = true,
})

-- Papers (doc PDF) va cac app GNOME/libadwaita tu nho trang thai "phong to" roi xin maximize luc mo,
-- nen de len het cac cua so khac. Bo qua yeu cau do de chung tile nhu app khac (SUPER+F van phong to duoc).
hl.window_rule({
  name  = "papers-no-maximize",
  match = { class = "^(org.gnome.Papers)$" },

  suppress_event = "maximize",
})

-- Cua so Picture-in-Picture cua Chrome/Firefox (YouTube...): noi tren cung, ghim theo moi workspace
-- (pin = di theo man hinh dang dung), dat goc duoi phai, giu ty le khung video.
hl.window_rule({
  name  = "pip-pinned",
  match = { title = "^(Picture in picture|Picture-in-Picture)$" },

  float             = true,
  pin               = true,
  keep_aspect_ratio = true,
  size              = "(monitor_w*0.3) (monitor_w*0.3*9/16)",
  move              = "(monitor_w-window_w-24) (monitor_h-window_h-24)",
})

-- PiP keo len sat dinh man hinh thi phan tren bi thanh bar (layer Top, nhan chuot) de len: bam vao
-- do la bam vao bar, nen "nam khong duoc". Khi PiP dung yen ~0.8s ma mep tren nam duoi bar,
-- day no xuong ngay duoi bar. Timer cu (neu reload) duoc tat truoc de khong chay trung.
local PIP_TOP = 60   -- bar chiem 46px (reserved) + khoang trong
if _G.__pip_guard then _G.__pip_guard:set_enabled(false) end
local pip_last = {}
_G.__pip_guard = hl.timer(function()
  for _, w in ipairs(hl.get_windows() or {}) do
    local at = w.at or {}
    local x, y = at.x or at[1], at.y or at[2]
    local t = w.title or ""
    if (t == "Picture in picture" or t == "Picture-in-Picture") and x and y and w.floating and w.mapped then
      local key, pos = w.address, x .. "," .. y
      local last = pip_last[key]
      if y < PIP_TOP and last and last.pos == pos then
        last.n = last.n + 1
        if last.n >= 2 then
          hl.dispatch(hl.dsp.window.move({ x = x, y = PIP_TOP, window = "address:" .. w.address }))
          pip_last[key] = nil
        end
      else
        pip_last[key] = { pos = pos, n = 0 }
      end
    end
  end
end, { timeout = 400, type = "repeat" })

-- Zone-C's own apps (Tệp, Giám sát hệ thống, Cửa hàng ứng dụng, Cài đặt) are ordinary windows: they
-- tile like every other app instead of floating over the workspace.

-- Zone-C Frost: frosted glass behind the shell's panels, bar pills and desktop cards (backdrop-filter in
-- the design). ignore_alpha keeps the blur to the glass itself, not the transparent rest of each layer.
-- Layers that are always there (wallpaper, desktop, bar, edges) or animate themselves: no pop.
hl.layer_rule({
  name  = "zone-c-static",
  match = { namespace = "^(wallpaper-bg|qs-desktop|qs-widget-.*|quickshell|qs-sidemusic|qs-electric-border|qs-floating-overlay|zone-c-dim|zone-c-flash|zone-c-draw|qs-screenshot-overlay|assistant-bg|qs-identify|qs-toasts|qs-popups)$" },

  no_anim = true,
})

hl.layer_rule({
  name  = "zone-c-glass",
  match = { namespace = "^(qs-.*)$" },

  blur         = true,
  ignore_alpha = 0.5,
})

-- Desktop cards: their drop shadow (rgba 0,0,0,0.38) already crossed 0.5 here and got frosted into a
-- hard-edged slab under each card; 0.65 still blurs the 0.74 glass but leaves the shadow alone.
hl.layer_rule({
  name  = "zone-c-desktop-glass",
  match = { namespace = "^qs-desktop$" },

  blur         = true,
  ignore_alpha = 0.65,
})
