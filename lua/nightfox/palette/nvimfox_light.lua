-- nvimfox-light: Neovim's built-in (light) colorscheme, extended. Uses only
-- Nvim's own palette (NvimDark*/NvimLight*); see nvimfox.lua.
local C = require("nightfox.color")

local meta = {
  name = "nvimfox-light",
  light = true,
}

-- Nvim palette (see :help NvimLightGrey1 and friends).
local nv = {
  dark_grey1 = "#07080d",
  dark_grey2 = "#14161b",
  dark_grey3 = "#2c2e33",
  dark_grey4 = "#4f5258",
  light_grey1 = "#eef1f8",
  light_grey2 = "#e0e2ea",
  light_grey3 = "#c4c6cd",
  light_grey4 = "#9b9ea4",
  dark_red = "#590008",
  dark_yellow = "#6b5300",
  dark_green = "#005523",
  dark_cyan = "#007373",
  dark_blue = "#004c73",
  dark_magenta = "#470045",
  light_green = "#b3f6c0",
  light_cyan = "#8cf8f7",
  light_blue = "#a6dbff",
}

local red = C.make_shade(nv.dark_red, 0.15, -0.15, true)
local green = C.make_shade(nv.dark_green, 0.15, -0.15, true)
local yellow = C.make_shade(nv.dark_yellow, 0.15, -0.15, true)
local blue = C.make_shade(nv.dark_blue, 0.15, -0.15, true)
local magenta = C.make_shade(nv.dark_magenta, 0.15, -0.15, true)
local cyan = C.make_shade(nv.dark_cyan, 0.15, -0.15, true)

local palette = {
  black = C.make_shade(nv.dark_grey2, 0.15, -0.15, true),
  red = red,
  green = green,
  yellow = yellow,
  blue = blue,
  magenta = magenta,
  cyan = cyan,
  white = C.make_shade(nv.light_grey3, 0.15, -0.15, true),
  -- Nvim's palette has no orange/pink/extra blues: reuse the closest hues.
  orange = yellow,
  pink = magenta,
  pblue = C.make_shade(nv.dark_grey2, 0.15, -0.15), -- @variable.parameter: plain text
  ecyan = cyan,

  comment = nv.dark_grey4,

  bg0 = nv.light_grey3, -- statusline, darker than the editor
  bg1 = nv.light_grey2, -- editor (Normal)
  bg2 = C.blend_hex(nv.light_grey2, nv.light_grey3, 0.4),
  bg3 = C.blend_hex(nv.light_grey2, nv.light_grey3, 0.7), -- cursorline
  bg4 = nv.light_grey4,

  fg0 = nv.dark_grey1,
  fg1 = nv.dark_grey2, -- Normal text
  fg2 = nv.dark_grey3,
  fg3 = C.blend_hex(nv.dark_grey4, nv.light_grey4, 0.45), -- line numbers, muted UI

  sel0 = nv.light_grey4, -- Visual (as in the default)
  sel1 = nv.light_blue, -- Search, PmenuSel
}

local function generate_spec(pal)
  local spec = {
    bg0 = pal.bg0,
    bg1 = pal.bg1,
    bg2 = pal.bg2,
    bg3 = pal.bg3,
    bg4 = pal.bg4,
    fg0 = pal.fg0,
    fg1 = pal.fg1,
    fg2 = pal.fg2,
    fg3 = pal.fg3,
    sel0 = pal.sel0,
    sel1 = pal.sel1,
  }

  -- Secondary roles use the lighter shade (.bright) here: on a light
  -- background that's the "softer" variant.
  spec.syntax = {
    bracket = spec.fg2,
    builtin0 = pal.cyan.bright,
    builtin1 = pal.blue.bright,
    builtin2 = spec.fg1, -- builtin constants (nil, true): plain, like the default
    builtin3 = pal.magenta.base, -- no red in syntax: purple instead
    comment = pal.comment,
    comment_italic = false, -- plain comments, like the default
    conditional = pal.magenta.base,
    const = spec.fg1,
    dep = spec.fg3,
    field = pal.blue.bright,
    func = pal.cyan.base,
    ident = spec.fg1,
    keyword = pal.magenta.base,
    return_is_keyword = true, -- `return` bold plain like other keywords
    number = spec.fg1,
    boolean = spec.fg1,
    operator = spec.fg2,
    preproc = pal.magenta.base, -- macros/preprocessor: purple (no red)
    regex = pal.yellow.bright,
    statement = pal.magenta.base,
    string = pal.green.base,
    type = pal.blue.base,
    variable = spec.fg1,
  }

  spec.diag = {
    error = pal.red.base,
    warn = pal.yellow.base,
    info = pal.cyan.base,
    hint = pal.blue.base,
    ok = pal.green.base,
  }

  spec.diag_bg = {
    error = C.blend_hex(spec.bg1, spec.diag.error, 0.15),
    warn = C.blend_hex(spec.bg1, spec.diag.warn, 0.15),
    info = C.blend_hex(spec.bg1, spec.diag.info, 0.15),
    hint = C.blend_hex(spec.bg1, spec.diag.hint, 0.15),
    ok = C.blend_hex(spec.bg1, spec.diag.ok, 0.15),
  }

  -- Neovim's own diff colors (unchanged from the default colorscheme).
  spec.diff = {
    fg = nv.dark_grey1,
    add = nv.light_green,
    change = nv.light_grey4,
    text = nv.light_cyan,
    delete = nil, -- no bg, just bold red filler
    delete_fg = nv.dark_red,
  }

  -- Statusline/tabline exactly as in Neovim's default colorscheme.
  spec.ui = {
    statusline = { fg = nv.dark_grey2, bg = nv.light_grey4 },
    statusline_nc = { fg = nv.dark_grey3, bg = nv.light_grey3 },
    tabline_sel = { fg = spec.fg1, bg = spec.bg1 }, -- default: fg=fg bg=bg
    remote = { fg = nv.dark_grey1, bg = nv.light_green }, -- default links DiffAdd
  }

  spec.git = {
    add = pal.green.base,
    removed = pal.red.base,
    changed = pal.cyan.base,
    conflict = pal.yellow.base,
    ignored = pal.comment,
  }

  return spec
end

return { meta = meta, palette = palette, generate_spec = generate_spec }
