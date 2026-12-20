
-- Import the wezterm module
local wezterm = require 'wezterm'
local appearance = require 'appearance'

-- Creates a config object which we will be adding our config to
local config = wezterm.config_builder()

-- (This is where our config will go)

-- Pick a colour scheme. WezTerm ships with more than 1,000!
-- Find them here: https://wezfurlong.org/wezterm/colorschemes/index.html
config.color_scheme = 'Solarized Dark (Gogh)'

-- Choose your favourite font, make sure it's installed on your machine
config.font = wezterm.font({ family = 'JetBrains Mono' })
-- And a font size that won't have you squinting
config.font_size = 12

-- Slightly transparent and blurred background
config.window_background_opacity = 0.95
-- config.macos_window_background_blur = 30
-- Removes the title bar, leaving only the tab bar. Keeps
-- the ability to resize by dragging the window's edges.
-- On macOS, 'RESIZE|INTEGRATED_BUTTONS' also looks nice if
-- you want to keep the window controls visible and integrate
-- them into the tab bar.
config.window_decorations = 'RESIZE'
-- Sets the font for the window frame (tab bar)
config.window_frame = {
  -- Berkeley Mono for me again, though an idea could be to try a
  -- serif font here instead of monospace for a nicer look?
  font = wezterm.font({ family = 'DejaVu Sans Mono', weight = 'Bold' }),
  font_size = 11,
}

config.enable_scroll_bar = true

config.set_environment_variables = {
  PATH = '/usr/local/bin:' .. os.getenv('PATH')
}

local mux = wezterm.mux

-- wezterm.on("gui-startup", function()
--   local tab, pane, window = mux.spawn_window{}
--   window:gui_window():maximize()
-- end)

wezterm.on("gui-startup", function()
  local tab, pane, window = mux.spawn_window(cmd or {})
  window:gui_window():toggle_fullscreen()
end)


config.native_macos_fullscreen_mode = false 


local function ssh_destination(process)
  if not process or process.executable:match('[^/]+$') ~= 'ssh' then
    return nil
  end

  local args = process.argv
  local index = 2
  while args[index] and args[index]:sub(1, 1) == '-' do
    local arg = args[index]
    index = index + 1
    if arg == '--' then
      break
    end

    -- OpenSSH options that take a value accept it attached or as the next argument.
    local value_option = arg:find('[BbcDEeFIiJLlmOoPpQRSWw]')
    if value_option == #arg then
      index = index + 1
    end
  end

  local target = args[index]
  if target and target:sub(1, 6):lower() == 'ssh://' then
    local ok, url = pcall(wezterm.url.parse, target)
    return ok and url.host or nil
  end
  return target and target:match('([^@]+)$')
end

local function segments_for_right_status(pane)
  local local_hostname = wezterm.hostname()
  local cwd = pane:get_current_working_dir()
  local hostname = cwd and cwd.scheme == 'file' and cwd.host
  if not hostname or hostname == '' or hostname:lower() == 'localhost'
      or hostname:lower() == local_hostname:lower() then
    hostname = ssh_destination(pane:get_foreground_process_info()) or local_hostname
  end

  return {
    hostname,
    wezterm.strftime('%a %b %-d %H:%M'),
  }
end

wezterm.on('update-status', function(window, pane)
  local SOLID_LEFT_ARROW = utf8.char(0xe0b2)
  local segments = segments_for_right_status(pane)

  local color_scheme = window:effective_config().resolved_palette
  -- Note the use of wezterm.color.parse here, this returns
  -- a Color object, which comes with functionality for lightening
  -- or darkening the colour (amongst other things).
  local bg = wezterm.color.parse(color_scheme.background)
  local fg = color_scheme.foreground

  -- Each powerline segment is going to be coloured progressively
  -- darker/lighter depending on whether we're on a dark/light colour
  -- scheme. Let's establish the "from" and "to" bounds of our gradient.
  local gradient_to, gradient_from = bg
  if appearance.is_dark() then
    gradient_from = gradient_to:lighten(0.2)
  else
    gradient_from = gradient_to:darken(0.2)
  end

  -- Yes, WezTerm supports creating gradients, because why not?! Although
  -- they'd usually be used for setting high fidelity gradients on your terminal's
  -- background, we'll use them here to give us a sample of the powerline segment
  -- colours we need.
  local gradient = wezterm.color.gradient(
    {
      orientation = 'Horizontal',
      colors = { gradient_from, gradient_to },
    },
    #segments -- only gives us as many colours as we have segments.
  )

  -- We'll build up the elements to send to wezterm.format in this table.
  local elements = {}

  for i, seg in ipairs(segments) do
    local is_first = i == 1

    if is_first then
      table.insert(elements, { Background = { Color = 'none' } })
    end
    table.insert(elements, { Foreground = { Color = gradient[i] } })
    table.insert(elements, { Text = SOLID_LEFT_ARROW })

    table.insert(elements, { Foreground = { Color = fg } })
    table.insert(elements, { Background = { Color = gradient[i] } })
    table.insert(elements, { Text = ' ' .. seg .. ' ' })
  end

  window:set_right_status(wezterm.format(elements))
end)

-- Table mapping keypresses to actions
config.keys = {
  -- Sends ESC + b and ESC + f sequence, which is used
  -- for telling your shell to jump back/forward.
  {
    -- When the left arrow is pressed
    key = 'LeftArrow',
    -- With the "Option" key modifier held down
    mods = 'OPT',
    -- Perform this action, in this case - sending ESC + B
    -- to the terminal
    action = wezterm.action.SendString '\x1bb',
  },
  {
    key = 'RightArrow',
    mods = 'OPT',
    action = wezterm.action.SendString '\x1bf',
  },
  {
    key = ',',
    mods = 'SUPER',
    action = wezterm.action.SpawnCommandInNewTab {
      cwd = wezterm.home_dir,
      args = { 'emacs', wezterm.config_file },
    },
  },
}


-- Returns our config to be evaluated. We must always do this at the bottom of this file
return config
