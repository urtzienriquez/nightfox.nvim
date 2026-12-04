-- nvimfox: Neovim's built-in (dark) colorscheme, with this plugin's
-- features (statusline, inactive cursor line, code blocks, LaTeX/Rnoweb/
-- R Markdown highlights) and a few additions: types in the builtin-type
-- color, namespaces/packages, tinted diagnostic virtual text.
local C = require("nightfox.color")

local meta = {
  name = "nvimfox",
  light = false,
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
  dark_green = "#005523",
  dark_cyan = "#007373",
  dark_blue = "#004c73",
  light_red = "#ffc0b9",
  light_green = "#b3f6c0",
  light_yellow = "#fce094",
  light_blue = "#a6dbff",
  light_magenta = "#ffcaff",
  light_cyan = "#8cf8f7",
}

-- Strings: a muted version of NvimLightGreen (same hue, ~35% less
-- saturated, slightly darker), softer on the dark background.
local muted_green = "#aed8b6"

local red = C.make_shade(nv.light_red, 0.15, -0.15)
local green = C.make_shade(muted_green, 0.15, -0.15)
local yellow = C.make_shade(nv.light_yellow, 0.15, -0.15)
local blue = C.make_shade(nv.light_blue, 0.15, -0.15)
local magenta = C.make_shade(nv.light_magenta, 0.15, -0.15)
local cyan = C.make_shade(nv.light_cyan, 0.15, -0.15)

local palette = {
  black = C.make_shade(nv.dark_grey3, 0.15, -0.15),
  red = red,
  green = green,
  yellow = yellow,
  blue = blue,
  magenta = magenta,
  cyan = cyan,
  white = C.make_shade(nv.light_grey3, 0.15, -0.15),
  -- Nvim's palette has no orange/pink/extra blues: reuse the closest hues.
  orange = yellow,
  pink = magenta,
  pblue = C.make_shade(nv.light_grey2, 0.15, -0.15),
  ecyan = cyan,

  comment = nv.light_grey4,

  bg0 = nv.dark_grey1, -- statusline, darkest
  bg1 = nv.dark_grey2, -- editor (Normal)
  bg2 = C.blend_hex(nv.dark_grey2, nv.dark_grey3, 0.5),
  bg3 = nv.dark_grey3, -- cursorline
  bg4 = nv.dark_grey4,

  fg0 = nv.light_grey1,
  fg1 = "#d2d4db", -- Normal text: the default's white (light_grey2), a bit softer
  fg2 = nv.light_grey3,
  fg3 = C.blend_hex(nv.dark_grey4, nv.light_grey4, 0.6), -- line numbers, muted UI

  sel0 = nv.dark_grey4, -- Visual (as in the default)
  sel1 = nv.dark_blue, -- Search, PmenuSel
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

  -- Syntax is Neovim's default (spec.default_syntax). These few colors are
  -- for this plugin's additions: namespaces/packages and
  -- the LaTeX/Rnoweb/R Markdown highlights.
  spec.default_syntax = true
  -- Softer colors: every default group using these gets the softer one.
  spec.recolor = {
    [nv.light_grey2] = pal.fg1, -- white
    [nv.light_green] = muted_green, -- strings
  }
  spec.syntax = {
    builtin1 = pal.blue.dim, -- namespaces/packages, markdown inline code
    conditional = pal.magenta.base, -- Rnoweb/jnoweb chunk headers
    func = pal.cyan.base, -- the default's Function cyan: R.nvim title
    keyword = pal.magenta.base, -- citations and refs in R Markdown/LaTeX
  }

  spec.diag = {
    error = pal.red.base,
    warn = pal.yellow.base,
    info = pal.cyan.base,
    hint = pal.blue.base,
    ok = pal.green.base,
  }

  -- Flat statusline segments, like Neovim's default (statusline.lua);
  -- inactive text in the default's StatusLineNC fg.
  spec.ui = {
    statusline_nc = { fg = nv.light_grey3 },
  }

  return spec
end

return { meta = meta, palette = palette, generate_spec = generate_spec }
