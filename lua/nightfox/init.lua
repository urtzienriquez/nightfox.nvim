-- nightfox-minimal: a minimal nightfox/dayfox colorscheme plugin, plus
-- nvimfox (Neovim's default colorscheme, extended).
local M = {}

-- Every theme belongs to a family with a dark and a light variant; the
-- dark/light auto-detection switches within the family.
local themes = {
  nightfox = { family = "nightfox", module = "nightfox", light = false },
  dayfox = { family = "nightfox", module = "dayfox", light = true },
  nvimfox = { family = "nvimfox", module = "nvimfox", light = false },
  ["nvimfox-light"] = { family = "nvimfox", module = "nvimfox_light", light = true },
}
local families = {
  nightfox = { dark = "nightfox", light = "dayfox" },
  nvimfox = { dark = "nvimfox", light = "nvimfox-light" },
}

-- Default config
M.config = {
  style = "nightfox", -- theme family for auto dark/light: "nightfox" or "nvimfox"
  transparent = false,
  terminal_colors = true,
  dim_inactive = false,
  active_gutter = false, -- darker (bg0) gutter in the focused window
  inactive_cursorline = true, -- dashed underline on the cursor line of inactive windows
  code_block_bg = true, -- full-line bg tint on fenced code blocks
  statusline = true, -- set to false to disable the built-in statusline
}

-- Forward declaration: defined with the auto-detection code below.
local write_cached_theme

function M.setup(opts)
  local prev = M.config
  if opts then
    M.config = vim.tbl_deep_extend("force", M.config, opts)
  end
  if not families[M.config.style] then
    vim.notify(
      "nightfox-minimal: unknown style '" .. tostring(M.config.style) .. "'. Use 'nightfox' or 'nvimfox'.",
      vim.log.levels.ERROR
    )
    M.config.style = "nightfox"
  end
  -- Module auto-loads a theme on require, before setup() can change
  -- M.config; re-apply now so options aren't ignored for the first paint.
  -- Skip when nothing changed (e.g. bare setup()) to avoid a second load.
  local current = themes[vim.g.colors_name or ""]
  if not current then
    return
  end
  if opts and opts.style and current.family ~= M.config.style then
    -- Style given explicitly: switch to the same dark/light variant of that
    -- family, and remember it so the next startup paints it directly.
    -- (Only when `style` is passed, so a manual `:colorscheme nvimfox`
    -- isn't undone by setup() calls that only touch other options.)
    local mode = vim.o.background == "light" and "light" or "dark"
    local name = families[M.config.style][mode]
    M.load(name)
    write_cached_theme(name)
  elseif not vim.deep_equal(prev, M.config) then
    M.load(vim.g.colors_name)
  end
end

function M.load(name)
  name = name or "nightfox"

  local theme = themes[name]
  if not theme then
    vim.notify(
      "nightfox-minimal: unknown theme '" .. name .. "'. Use nightfox, dayfox, nvimfox or nvimfox-light.",
      vim.log.levels.ERROR
    )
    return
  end

  -- When 'background' changes (the terminal reported a theme switch, or
  -- `:set bg=light`), Neovim re-sources colors/<colors_name>.lua, i.e. asks
  -- for the theme that's already active. Follow 'background' instead: load
  -- the same family's variant for it. (Loading the old variant would force
  -- 'background' back mid-change and leave colors_name unset.)
  local want_light = vim.o.background == "light"
  if name == vim.g.colors_name and theme.light ~= want_light then
    name = families[theme.family][want_light and "light" or "dark"]
    theme = themes[name]
    if write_cached_theme then
      write_cached_theme(name)
    end
  end

  local raw = require("nightfox.palette." .. theme.module)
  local palette = raw.palette
  palette.meta = raw.meta

  local spec = raw.generate_spec(palette)
  spec.palette = palette

  if vim.g.colors_name then
    vim.cmd("hi clear")
  end
  if vim.fn.exists("syntax_on") == 1 then
    vim.cmd("syntax reset")
  end

  vim.o.termguicolors = true
  vim.g.colors_name = name
  vim.o.background = raw.meta.light and "light" or "dark"
  if spec.default_syntax then
    -- nvimfox builds on Neovim's default colorscheme: `hi clear` restores it
    -- for the 'background' just set (and unsets colors_name).
    vim.cmd("hi clear")
    vim.g.colors_name = name
  end

  local hl = require("nightfox.highlights")
  hl.apply(spec, M.config)

  if M.config.on_load then
    M.config.on_load(spec, palette)
  end

  -- nvimfox keeps the default's terminal colors and has no dimmed syntax.
  if M.config.terminal_colors and not spec.default_syntax then
    hl.apply_terminal(palette)
  end

  if M.config.dim_inactive and not spec.default_syntax then
    local factor = type(M.config.dim_inactive) == "number" and M.config.dim_inactive or 0.4
    hl.apply_dim_inactive(spec, factor, M.config)
  end

  if M.config.code_block_bg ~= false then
    hl.apply_code_blocks(spec)
  end

  if M.config.statusline ~= false then
    require("nightfox.statusline").apply(spec)
  else
    -- Undo a prior load where the statusline was enabled (e.g. the
    -- module's own auto-load, which always runs before setup() can
    -- disable it).
    vim.o.statusline = ""
  end

  vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("NightfoxSemanticTokens", { clear = true }),
    callback = function(args)
      local client = vim.lsp.get_client_by_id(args.data.client_id)
      if client then
        client.server_capabilities.semanticTokensProvider = nil
      end
    end,
  })
end

-- Dark/light auto-detection.
--
-- 1. The terminal (preferred). Before user config, Neovim asks the terminal
--    for its background color (OSC 11) and sets 'background'; terminals with
--    theme-change reports (mode 2031: ghostty, kitty, foot, ...) make it
--    re-ask on every switch. This works over SSH too. When the terminal
--    answers, it's the single source of truth: M.load() follows 'background'
--    and GNOME is never polled, so there's no second switcher to race with.
-- 2. GNOME (fallback, e.g. GUIs or terminals that don't answer OSC 11). The
--    cached theme applies instantly on startup; an async gsettings check on
--    focus / SIGWINCH corrects it.
local state_file = vim.fn.stdpath("state") .. "/nightfox_theme"

local function read_cached_theme()
  local f = io.open(state_file, "r")
  if not f then
    return nil
  end
  local content = f:read("*a")
  f:close()
  content = content:gsub("%s+$", "")
  return themes[content] and content or nil
end

write_cached_theme = function(name)
  local f = io.open(state_file, "w")
  if f then
    f:write(name)
    f:close()
  end
end

-- Family to switch within: the loaded theme's (so a manual
-- `:colorscheme nvimfox` sticks across dark/light changes), else the
-- configured style.
local function current_family(fallback_theme)
  local t = themes[vim.g.colors_name or ""] or themes[fallback_theme or ""]
  return t and t.family or M.config.style
end

local function variant(mode, fallback_theme)
  return families[current_family(fallback_theme)][mode]
end

-- Used when the desktop theme can't (or shouldn't) be read: over SSH, or on
-- a machine without gsettings or without the GNOME schema.
local FALLBACK_MODE = "dark"

-- Over SSH the server's GNOME setting (if any) says nothing about the local
-- screen; without a desktop D-Bus session gsettings typically reports
-- 'default' (= light). sshd sets SSH_CONNECTION for every session, including
-- the remote Nvim started by :connect ssh://.
local over_ssh = vim.env.SSH_CONNECTION ~= nil or vim.env.SSH_TTY ~= nil

-- True once the terminal has answered an OSC 11 query. At this point
-- (plugin load, after Neovim's startup query) 'background' being set means
-- the terminal answered (or the user set it explicitly: follow that too).
local terminal_reports = vim.api.nvim_get_option_info2("background", {}).was_set

-- "rgb:RRRR/GGGG/BBBB" (1-4 hex digits per channel) -> "dark"/"light",
-- with the same luminance rule as Neovim's own detection.
local function mode_from_osc11(seq)
  local r, g, b = seq:match("^\027%]11;rgba?:(%x+)/(%x+)/(%x+)")
  if not r then
    return nil
  end
  local function intensity(c)
    c = c:sub(1, 4)
    return tonumber(c, 16) / (16 ^ #c - 1)
  end
  local luminance = 0.299 * intensity(r) + 0.587 * intensity(g) + 0.114 * intensity(b)
  return luminance < 0.5 and "dark" or "light"
end

-- Follow every terminal answer ourselves. Neovim's own handler stops for
-- good once 'background' is set by a script, and M.load() sets it on every
-- load, so after the first theme switch it would ignore the terminal.
vim.api.nvim_create_autocmd("TermResponse", {
  group = vim.api.nvim_create_augroup("NightfoxTermBackground", { clear = true }),
  callback = function(ev)
    local seq = ev.data and ev.data.sequence or ""
    if not seq:find("^\027%]11;") then
      return
    end
    terminal_reports = true
    local mode = mode_from_osc11(seq)
    if mode and vim.o.background ~= mode then
      vim.schedule(function()
        -- Setting 'background' re-sources colors/<colors_name>.lua, and
        -- M.load() then loads the family's variant for it.
        if vim.o.background ~= mode then
          vim.o.background = mode
        end
      end)
    end
  end,
})

-- Skip every check when there's nothing meaningful to ask (and without
-- gsettings, vim.system would raise ENOENT).
local detect_theme = not over_ssh and vim.fn.executable("gsettings") == 1

-- gsettings values: 'prefer-dark', 'prefer-light', 'default' (= light).
-- Returns "dark"/"light"; anything else (empty output, missing schema,
-- error) -> nil.
local function mode_from_gsettings(out)
  if not out then
    return nil
  end
  if out:find("dark") then
    return "dark"
  end
  if out:find("light") or out:find("default") then
    return "light"
  end
  return nil
end

-- Only used on the very first run, before any cache exists.
local function get_gnome_theme_sync()
  local handle = io.popen("gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null")
  local output = handle and handle:read("*a") or ""
  if handle then
    handle:close()
  end
  return variant(mode_from_gsettings(output) or FALLBACK_MODE)
end

-- Ask the terminal for its background color again. Neovim's own persistent
-- OSC 11 handler receives the answer and updates 'background' if it changed
-- (and M.load() follows). Covers terminals that answer OSC 11 but don't push
-- theme-change notifications. Asked twice: the desktop toggle (e.g. a qtile
-- key sending SIGWINCH) can reach Neovim before the terminal has switched.
local function requery_terminal()
  local q = "\027]11;?\007"
  pcall(vim.api.nvim_ui_send, q)
  vim.defer_fn(function()
    pcall(vim.api.nvim_ui_send, q)
  end, 300)
end

-- Reloads only if the real theme differs from what's applied.
local function refresh_theme_from_gnome()
  if terminal_reports then
    requery_terminal()
    return
  end
  if not detect_theme then
    return
  end
  vim.system(
    { "gsettings", "get", "org.gnome.desktop.interface", "color-scheme" },
    { text = true },
    function(res)
      local ok = res and res.code == 0
      local mode = (ok and mode_from_gsettings(res.stdout)) or FALLBACK_MODE
      vim.schedule(function()
        local theme = variant(mode)
        if vim.g.colors_name ~= theme then
          M.load(theme)
        end
        write_cached_theme(theme)
      end)
    end
  )
end

-- Register early: M.load() sets 'background', which re-sources
-- colors/<name>.lua, which calls require("nightfox"). Without this, that
-- require hits a "loop" error while this file is still loading.
package.loaded["nightfox"] = M

-- Apply on startup, unless already set by user config.
if not vim.g.colors_name then
  local cached = read_cached_theme()
  if terminal_reports then
    -- The terminal already told Neovim its background: use that variant of
    -- the last-used family.
    local theme = variant(vim.o.background == "light" and "light" or "dark", cached)
    M.load(theme)
    if cached ~= theme then
      write_cached_theme(theme)
    end
  elseif not detect_theme then
    -- Nothing to detect with: dark variant of the last-used family, and
    -- fix a stale cache.
    local fallback = variant(FALLBACK_MODE, cached)
    M.load(fallback)
    if cached ~= fallback then
      write_cached_theme(fallback)
    end
  elseif cached then
    M.load(cached)
  else
    local theme = get_gnome_theme_sync()
    M.load(theme)
    write_cached_theme(theme)
  end
  -- Deferred: spawning gsettings costs ~1ms, and the cached theme is
  -- already applied, so this only needs to fix a stale cache.
  vim.schedule(refresh_theme_from_gnome)
end

-- FocusGained only, debounced, so rapid focus toggling doesn't spam
-- subprocess spawns.
local last_check_ms = 0
local MIN_CHECK_INTERVAL_MS = 2000

vim.api.nvim_create_autocmd("FocusGained", {
  group = vim.api.nvim_create_augroup("NightfoxGnomeSync", { clear = true }),
  callback = function()
    local now = vim.uv.now()
    if now - last_check_ms < MIN_CHECK_INTERVAL_MS then
      return
    end
    last_check_ms = now
    refresh_theme_from_gnome()
  end,
})

-- Push-based sync
local sigwinch = vim.uv.new_signal()
if sigwinch then
  sigwinch:start("sigwinch", vim.schedule_wrap(refresh_theme_from_gnome))
end

return M
