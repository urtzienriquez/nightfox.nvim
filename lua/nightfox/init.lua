-- nightfox-minimal: a minimal nightfox/dayfox colorscheme plugin
local M = {}

local valid_themes = { nightfox = true, dayfox = true }

-- Default config
M.config = {
  transparent = false,
  terminal_colors = true,
  dim_inactive = false,
  active_gutter = false, -- darker (bg0) gutter in the focused window
  inactive_cursorline = true, -- dashed underline on the cursor line of inactive windows
  code_block_bg = true, -- full-line bg tint on fenced code blocks
  statusline = true, -- set to false to disable the built-in statusline
}

function M.setup(opts)
  local prev = M.config
  if opts then
    M.config = vim.tbl_deep_extend("force", M.config, opts)
  end
  -- Module auto-loads a theme on require, before setup() can change
  -- M.config; re-apply now so options aren't ignored for the first paint.
  -- Skip when nothing changed (e.g. bare setup()) to avoid a second load.
  if vim.g.colors_name and not vim.deep_equal(prev, M.config) then
    M.load(vim.g.colors_name)
  end
end

function M.load(name)
  name = name or "nightfox"

  if not valid_themes[name] then
    vim.notify("nightfox-minimal: unknown theme '" .. name .. "'. Use 'nightfox' or 'dayfox'.", vim.log.levels.ERROR)
    return
  end

  local raw = require("nightfox.palette." .. name)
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

  local hl = require("nightfox.highlights")
  hl.apply(spec, M.config)

  if M.config.on_load then
    M.config.on_load(spec, palette)
  end

  if M.config.terminal_colors then
    hl.apply_terminal(palette)
  end

  if M.config.dim_inactive then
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

-- GNOME dark/light auto-detection. Cached theme applies instantly on
-- startup; an async check corrects it if stale.
local state_file = vim.fn.stdpath("state") .. "/nightfox_theme"

local function read_cached_theme()
  local f = io.open(state_file, "r")
  if not f then
    return nil
  end
  local content = f:read("*a")
  f:close()
  content = content:gsub("%s+$", "")
  return valid_themes[content] and content or nil
end

local function write_cached_theme(name)
  local f = io.open(state_file, "w")
  if f then
    f:write(name)
    f:close()
  end
end

-- Used when the desktop theme can't (or shouldn't) be read: over SSH, or on
-- a machine without gsettings or without the GNOME schema.
local FALLBACK_THEME = "nightfox"

-- Over SSH the server's GNOME setting (if any) says nothing about the local
-- screen; without a desktop D-Bus session gsettings typically reports
-- 'default' (= light). sshd sets SSH_CONNECTION for every session, including
-- the remote Nvim started by :connect ssh://.
local over_ssh = vim.env.SSH_CONNECTION ~= nil or vim.env.SSH_TTY ~= nil

-- Skip every check when there's nothing meaningful to ask (and without
-- gsettings, vim.system would raise ENOENT).
local detect_theme = not over_ssh and vim.fn.executable("gsettings") == 1

-- gsettings values: 'prefer-dark', 'prefer-light', 'default' (= light).
-- Anything else (empty output, missing schema, error) -> nil.
local function theme_from_gsettings(out)
  if not out then
    return nil
  end
  if out:find("dark") then
    return "nightfox"
  end
  if out:find("light") or out:find("default") then
    return "dayfox"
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
  return theme_from_gsettings(output) or FALLBACK_THEME
end

-- Reloads only if the real theme differs from what's applied.
local function refresh_theme_from_gnome()
  if not detect_theme then
    return
  end
  vim.system(
    { "gsettings", "get", "org.gnome.desktop.interface", "color-scheme" },
    { text = true },
    function(res)
      local ok = res and res.code == 0
      local theme = (ok and theme_from_gsettings(res.stdout)) or FALLBACK_THEME
      vim.schedule(function()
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
  if not detect_theme then
    -- Nothing to detect with: use the fallback, and fix a stale cache.
    M.load(FALLBACK_THEME)
    if cached ~= FALLBACK_THEME then
      write_cached_theme(FALLBACK_THEME)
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
