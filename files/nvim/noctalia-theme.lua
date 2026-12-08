-- Managed by ~/dev-setup. Edit files/nvim/noctalia-theme.lua there, then run ./install.sh --only theme.

local plugins = {
  catppuccin = { "catppuccin/nvim", name = "catppuccin" },
  everforest = { "sainnhe/everforest" },
  gruvbox = { "ellisonleao/gruvbox.nvim" },
  gruvbox_material = { "sainnhe/gruvbox-material" },
  rose_pine = { "rose-pine/neovim", name = "rose-pine" },
}

-- Each variant is the plugin's closest match to the palette's background color.
local themes = {
  {
    palettes = { "Everforest" }, -- darker than every variant, so hard; light medium (#efebd4)
    plugin = "everforest",
    colorscheme = "everforest",
    dark = { g = { everforest_background = "hard" } },
    light = { g = { everforest_background = "medium" } },
  },
  {
    palettes = { "Everforest Alt" }, -- medium (#2d353b); light hard (#fffbef)
    plugin = "everforest",
    colorscheme = "everforest",
    dark = { g = { everforest_background = "medium" } },
    light = { g = { everforest_background = "hard" } },
  },
  {
    palettes = { "Everforest Material" }, -- near-black (#161616), so hard; light hard (#fffbef)
    plugin = "everforest",
    colorscheme = "everforest",
    g = { everforest_background = "hard" },
  },

  {
    palettes = { "Gruvbox", "GruvboxAlt" }, -- medium (#282828; light #fbf1c7)
    plugin = "gruvbox",
    colorscheme = "gruvbox",
    setup = { gruvbox = { contrast = "" } },
  },

  {
    palettes = { "Gruvbox Material Hard" }, -- #1d2021 (light #f9f5d7), material foreground
    plugin = "gruvbox_material",
    colorscheme = "gruvbox-material",
    g = { gruvbox_material_background = "hard", gruvbox_material_foreground = "material" },
  },
  {
    palettes = { "Gruvbox Material Medium" }, -- #282828 (light #fbf1c7), material foreground
    plugin = "gruvbox_material",
    colorscheme = "gruvbox-material",
    g = { gruvbox_material_background = "medium", gruvbox_material_foreground = "material" },
  },
  {
    palettes = { "Gruvbox Material" }, -- soft: #32302f (light #f2e5bc), material foreground
    plugin = "gruvbox_material",
    colorscheme = "gruvbox-material",
    g = { gruvbox_material_background = "soft", gruvbox_material_foreground = "material" },
  },

  -- The accent in community palette names (Blue, Mauve, ...) is Noctalia's own; the colorscheme has none.
  {
    palettes = { "Catppuccin", "Catppuccin Mocha *" },
    plugin = "catppuccin",
    dark = { colorscheme = "catppuccin-mocha" },
    light = { colorscheme = "catppuccin-latte" },
  },
  {
    palettes = { "Catppuccin Macchiato *" },
    plugin = "catppuccin",
    dark = { colorscheme = "catppuccin-macchiato" },
    light = { colorscheme = "catppuccin-latte" },
  },
  {
    palettes = { "Catppuccin Frappe *" },
    plugin = "catppuccin",
    dark = { colorscheme = "catppuccin-frappe" },
    light = { colorscheme = "catppuccin-latte" },
  },

  {
    palettes = { "Rosé Pine", "Rose Pine Alt" }, -- main (#191724)
    plugin = "rose_pine",
    dark = { colorscheme = "rose-pine-main" },
    light = { colorscheme = "rose-pine-dawn" },
  },
  {
    palettes = { "Rose Pine Moon", "Rose Pine Moon Alt" }, -- moon (#232136)
    plugin = "rose_pine",
    dark = { colorscheme = "rose-pine-moon" },
    light = { colorscheme = "rose-pine-dawn" },
  },
}

local uv = vim.uv or vim.loop
local state_file = (vim.env.XDG_STATE_HOME or (vim.env.HOME .. "/.local/state")) .. "/dev-setup/palette"

local function read_state()
  local f = io.open(state_file, "r")
  if not f then
    return nil
  end
  local name, mode = f:read("*l"), f:read("*l")
  f:close()
  if not name or name == "" then
    return nil
  end
  return name, mode == "light" and "light" or "dark"
end

local function matches(pattern, name)
  if pattern:sub(-1) == "*" then
    return name:sub(1, #pattern - 1) == pattern:sub(1, -2)
  end
  return name == pattern
end

local function find_theme(name)
  for _, theme in ipairs(themes) do
    for _, pattern in ipairs(theme.palettes) do
      if matches(pattern, name) then
        return theme
      end
    end
  end
end

local function resolve(theme, mode)
  local shared = {}
  for key, value in pairs(theme) do
    if key ~= "palettes" and key ~= "dark" and key ~= "light" then
      shared[key] = value
    end
  end
  return vim.tbl_deep_extend("force", shared, theme[mode] or {})
end

local applied

local function apply()
  local name, mode = read_state()
  if not name or applied == name .. "\n" .. mode then
    return
  end
  applied = name .. "\n" .. mode
  local theme = find_theme(name)
  if not theme then
    return
  end
  local s = resolve(theme, mode)
  vim.o.background = mode
  for key, value in pairs(s.g or {}) do
    vim.g[key] = value
  end
  for module, opts in pairs(s.setup or {}) do
    require(module).setup(opts)
  end
  local ok, err = pcall(vim.cmd.colorscheme, s.colorscheme)
  if not ok then
    vim.notify(("noctalia-theme: %s (palette %q): %s"):format(s.colorscheme, name, err), vim.log.levels.WARN)
  end
end

-- dev-theme-sync replaces the file by renaming a temporary one over it, so watch the folder.
local function watch()
  local dir = vim.fs.dirname(state_file)
  vim.fn.mkdir(dir, "p")
  local handle = uv.new_fs_event()
  if not handle then
    return
  end
  handle:start(dir, {}, vim.schedule_wrap(function(err, filename)
    if not err and filename == "palette" then
      apply()
    end
  end))
end

local specs = {}
for _, plugin in pairs(plugins) do
  specs[#specs + 1] = vim.tbl_extend("force", plugin, { lazy = true, priority = 1000 })
end
specs[#specs + 1] = {
  name = "noctalia-theme",
  dir = vim.fn.stdpath("config"),
  lazy = false,
  -- After LazyVim (priority 10000) applies its own colorscheme, so the palette's wins.
  priority = 1000,
  config = function()
    apply()
    watch()
  end,
}
return specs
