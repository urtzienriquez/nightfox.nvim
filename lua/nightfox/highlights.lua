-- Applies all highlight groups for a given spec
local M = {}

local function hi(name, opts)
  vim.api.nvim_set_hl(0, name, opts)
end

local function link(name, target)
  vim.api.nvim_set_hl(0, name, { link = target })
end

-- ============================================================================
-- M.apply — main highlight pass
-- ============================================================================

function M.apply(spec, config)
  local syn = spec.syntax
  local trans = config and config.transparent or false
  local bg1 = trans and "NONE" or spec.bg1
  local active_gutter = config and config.active_gutter or false
  local gutter_bg = active_gutter and spec.bg0 or spec.bg1
  -- nvimfox: Neovim's default colorscheme (restored by `hi clear` in load())
  -- stays as is; only this plugin's features and a few additions are set.
  local default = spec.default_syntax
  -- Cleared on every load, so nightfox/dayfox don't inherit nvimfox's
  -- cmdline Pmenu switch.
  local cmdline_pmenu_group = vim.api.nvim_create_augroup("NightfoxCmdlinePmenu", { clear = true })

  if not default then
    -- --------------------------------------------------------------------------
    -- EDITOR › Core
    -- --------------------------------------------------------------------------

    hi("Normal", { fg = spec.fg1, bg = bg1 })
    hi("NormalNC", { fg = spec.fg1, bg = trans and "NONE" or spec.bg1 })
    hi("NormalFloat", { fg = spec.fg1, bg = spec.bg1 })
    hi("FloatBorder", { fg = spec.fg3 })
    hi("ColorColumn", { bg = spec.bg2 })
    hi("Conceal", { fg = spec.bg4 })
    hi("EndOfBuffer", { fg = spec.bg1 })
    hi("NonText", { fg = spec.bg4 })
    hi("Whitespace", { fg = spec.bg3 })
    link("SpecialKey", "FloatBorder")

    -- --------------------------------------------------------------------------
    -- EDITOR › Cursor & current line
    -- --------------------------------------------------------------------------

    hi("Cursor", { fg = spec.bg1, bg = spec.fg1 })
    hi("CursorLine", { bg = spec.bg3 })
    -- Cursor line of inactive windows: just a dashed underline, no bg.
    hi("CursorLineNC", { underdashed = true, sp = spec.fg3 })
    hi("CursorLineNr", { bg = gutter_bg, fg = spec.diag.warn, bold = true })
    hi("CursorLineNrNC", { fg = spec.fg3, bold = true })
    hi("MsgArea", { fg = spec.fg1, bg = spec.bg1 })
    link("lCursor", "Cursor")
    link("CursorIM", "Cursor")
    link("CursorColumn", "CursorLine")

    -- --------------------------------------------------------------------------
    -- EDITOR › Gutter (line numbers, signs, folds)
    -- --------------------------------------------------------------------------

    hi("LineNr", { fg = spec.fg3, bg = gutter_bg })
    hi("SignColumn", { fg = spec.fg3, bg = gutter_bg })
    hi("FoldColumn", { fg = spec.fg3, bg = gutter_bg })

    hi("LineNrNC", { fg = spec.fg3, bg = spec.bg1 })
    hi("LineNrAboveNC", { fg = spec.fg3, bg = spec.bg1 })
    hi("LineNrBelowNC", { fg = spec.fg3, bg = spec.bg1 })
    hi("SignColumnNC", { fg = spec.fg3, bg = spec.bg1 })
    hi("FoldColumnNC", { fg = spec.fg3, bg = spec.bg1 })
    hi("Folded", { fg = spec.fg3, bg = spec.bg2 })

    -- --------------------------------------------------------------------------
    -- EDITOR › Windows & splits
    -- --------------------------------------------------------------------------

    hi("WinSeparator", { fg = spec.fg3 })
    hi("WinBar", { fg = spec.fg3, bg = bg1, bold = true })
    hi("WinBarNC", { fg = spec.fg3, bg = bg1, bold = true })
    link("VertSplit", "WinSeparator")

    -- --------------------------------------------------------------------------
    -- EDITOR › Statusline & tabline
    -- --------------------------------------------------------------------------

    hi("StatusLine", { fg = spec.fg3, bg = spec.bg0 })
    hi("StatusLineNC", { fg = spec.fg3, bg = spec.bg0 })
    -- " @hostname " badge shown over SSH (default and nightfox statuslines).
    hi("StatusLineRemote", { fg = spec.bg0, bg = spec.palette.green.base, bold = true })
    hi("TabLine", { fg = spec.fg3, bg = spec.bg0 })
    hi("TabLineFill", { bg = spec.bg0 })
    hi("TabLineSel", { fg = spec.fg2, bg = spec.bg1, bold = true })
    hi("Title", { fg = syn.func, bold = true, bg = "NONE" })

    -- --------------------------------------------------------------------------
    -- EDITOR › Popup menu
    -- --------------------------------------------------------------------------

    hi("Pmenu", { bg = spec.bg2 })
    hi("PmenuSel", { bg = spec.sel1 })
    hi("PmenuSbar", { bg = spec.bg2 })
    hi("PmenuThumb", { bg = spec.bg3 })
    link("WildMenu", "Pmenu")

    -- --------------------------------------------------------------------------
    -- EDITOR › Selection & search
    -- --------------------------------------------------------------------------

    hi("Visual", { bg = spec.sel0 })
    hi("Search", { fg = spec.fg1, bg = spec.sel1 })
    hi("IncSearch", { fg = spec.bg1, bg = spec.diag.warn })
    hi("Substitute", { fg = spec.bg1, bg = spec.diag.error })
    hi("MatchParen", { fg = spec.diag.warn, bold = true })
    link("VisualNOS", "Visual")
    link("CurSearch", "IncSearch")

    -- --------------------------------------------------------------------------
    -- EDITOR › Messages & prompts
    -- --------------------------------------------------------------------------

    hi("ModeMsg", { fg = spec.diag.warn, bold = true })
    hi("MoreMsg", { fg = spec.diag.info, bold = true })
    hi("ErrorMsg", { fg = spec.diag.error })
    hi("WarningMsg", { fg = spec.diag.warn })
    hi("Directory", { fg = syn.func })
    link("Question", "MoreMsg")
    link("QuickFixLine", "CursorLine")

    -- --------------------------------------------------------------------------
    -- EDITOR › Spell
    -- --------------------------------------------------------------------------

    hi("SpellBad", { sp = spec.diag.error, undercurl = true })
    hi("SpellCap", { sp = spec.diag.warn, undercurl = true })
    hi("SpellLocal", { sp = spec.diag.info, undercurl = true })
    hi("SpellRare", { sp = spec.diag.info, undercurl = true })

    -- --------------------------------------------------------------------------
    -- EDITOR › Misc formatting
    -- --------------------------------------------------------------------------

    hi("Underlined", { underline = true })
    hi("Bold", { bold = true })
    hi("Italic", { italic = true })

  else
    -- spec.recolor: replace colors of the default groups (nvimfox: softer
    -- white), wherever they are used (fg, bg or sp).
    if spec.recolor then
      local map = {}
      for from, to in pairs(spec.recolor) do
        map[tonumber(from:sub(2), 16)] = to
      end
      for name, h in pairs(vim.api.nvim_get_hl(0, {})) do
        if not h.link then
          local changed = false
          for _, key in ipairs({ "fg", "bg", "sp" }) do
            if h[key] and map[h[key]] then
              h[key] = map[h[key]]
              changed = true
            end
          end
          if changed then
            hi(name, h)
          end
        end
      end
    end
    -- Floats (completion menu, documentation, signature help, mini.clue,
    -- ...) on the editor background; 'winborder' keeps them apart.
    local normal_hl = vim.api.nvim_get_hl(0, { name = "Normal" })
    local float_pmenu = { bg = normal_hl.bg }
    -- The cmdline completion menu has no border: keep the default's grey
    -- there, so it doesn't blend with the buffer text behind it.
    local cmdline_pmenu = vim.api.nvim_get_hl(0, { name = "Pmenu", link = false })
    hi("Pmenu", float_pmenu)
    hi("NormalFloat", { bg = normal_hl.bg })
    vim.api.nvim_create_autocmd("CmdlineEnter", {
      group = cmdline_pmenu_group,
      callback = function()
        hi("Pmenu", cmdline_pmenu)
      end,
    })
    vim.api.nvim_create_autocmd("CmdlineLeave", {
      group = cmdline_pmenu_group,
      callback = function()
        hi("Pmenu", float_pmenu)
      end,
    })
    -- Groups used by this plugin's features (inactive-window cursor line
    -- and cursor line number), on top of the default UI.
    hi("CursorLineNC", { underdashed = true, sp = spec.fg3 })
    -- Cursor line number in the warning color (the default: bold only).
    local warn = vim.api.nvim_get_hl(0, { name = "WarningMsg", link = false })
    hi("CursorLineNr", { fg = warn.fg, bold = true })
    local line_nr = vim.api.nvim_get_hl(0, { name = "LineNr", link = false })
    hi("CursorLineNrNC", { fg = line_nr.fg, bold = true })
    for _, g in ipairs({ "LineNr", "LineNrAbove", "LineNrBelow", "SignColumn", "FoldColumn" }) do
      link(g .. "NC", g)
    end
    -- Diagnostic virtual text on a tinted background (the default's colors).
    local C = require("nightfox.color")
    local normal_bg = string.format("#%06x", vim.api.nvim_get_hl(0, { name = "Normal" }).bg)
    for _, d in ipairs({ "Error", "Warn", "Info", "Hint", "Ok" }) do
      local fg = vim.api.nvim_get_hl(0, { name = "Diagnostic" .. d, link = false }).fg
      if fg then
        local hex = string.format("#%06x", fg)
        hi("DiagnosticVirtualText" .. d, { fg = hex, bg = C.blend_hex(normal_bg, hex, 0.15) })
      end
    end
  end

  -- --------------------------------------------------------------------------
  -- EDITOR › Notification area (msg filetype)
  -- --------------------------------------------------------------------------

  hi("MsgNotificationArea", { fg = spec.fg3, bg = "NONE" })
  hi("MsgBorder", { fg = spec.fg3, bg = "NONE" })
  vim.api.nvim_create_autocmd("FileType", {
    pattern = { "msg" },
    callback = function()
      local win = vim.api.nvim_get_current_win()
      vim.wo[win].winhighlight = "NormalFloat:MsgNotificationArea,FloatBorder:MsgBorder"
    end,
  })

  if not default then
    -- --------------------------------------------------------------------------
    -- SYNTAX › Base groups
    -- --------------------------------------------------------------------------

    -- Comments
    hi("Comment", { fg = syn.comment, italic = true })

    -- Constants
    -- hi("Constant", { fg = syn.const })
    hi("Constant", { fg = spec.fg1, bold = true })
    hi("String", { fg = syn.string })
    hi("Number", { fg = syn.number })
    hi("Error", { fg = spec.diag.error })
    hi("Todo", { fg = spec.bg1, bg = spec.diag.info })
    link("Character", "String")
    link("Float", "Number")
    link("Boolean", "WarningMsg")

    -- Identifiers & functions
    hi("Identifier", { fg = syn.ident })
    hi("Function", { fg = syn.func })

    -- Statements & control flow
    hi("Statement", { fg = syn.keyword })
    hi("Conditional", { fg = syn.conditional })
    hi("Operator", { fg = syn.operator })
    -- hi("Keyword", { fg = syn.keyword })
    hi("Keyword", { fg = spec.fg1, bold = true })
    link("Repeat", "Conditional")
    link("Label", "Conditional")
    link("Exception", "Keyword")

    -- Pre-processor
    hi("PreProc", { fg = syn.preproc })
    link("Include", "PreProc")
    link("Define", "PreProc")
    link("Macro", "PreProc")
    link("PreCondit", "PreProc")

    -- Types
    hi("Type", { fg = syn.type })
    link("StorageClass", "Type")
    link("Structure", "Type")
    link("Typedef", "Type")

    -- Special
    hi("Special", { fg = syn.ident })
    link("SpecialChar", "Special")
    link("Tag", "Special")
    link("Delimiter", "Special")
    link("SpecialComment", "Special")
    link("Debug", "Special")

  end

  -- Markdown / LaTeX additions (all themes)
  hi("markdownCode", { fg = syn.keyword })
  hi("@markup.raw.markdown_inline", { fg = syn.builtin1 })
  hi("@string.escape.markdown_inline", { fg = syn.keyword })
  link("@markup.math.latex", "Function")
  link("@operator.latex", "Function")

  if not default then

    -- --------------------------------------------------------------------------
    -- DIFF › Buffer-level diff highlights
    -- --------------------------------------------------------------------------

    -- No fg on DiffAdd/DiffChange/DiffText so syntax colors stay visible.
    hi("DiffAdd", { bg = spec.diff.add })
    hi("DiffChange", { bg = spec.diff.change })
    hi("DiffDelete", { fg = spec.diff.delete_fg, bg = spec.diff.delete, bold = true })
    hi("DiffText", { bg = spec.diff.text, bold = true })
    link("DiffTextAdd", "DiffText")

    -- --------------------------------------------------------------------------
    -- DIFF › diff/patch filetype syntax
    -- --------------------------------------------------------------------------

    hi("diffAdded", { fg = spec.git.add })
    hi("diffRemoved", { fg = spec.git.removed })
    hi("diffChanged", { fg = spec.git.changed })
    hi("diffOldFile", { fg = spec.diag.warn })
    hi("diffNewFile", { fg = spec.diag.hint })
    hi("diffFile", { fg = spec.diag.info })
    hi("diffLine", { fg = syn.builtin2 })
    hi("diffIndexLine", { fg = syn.preproc })

    -- --------------------------------------------------------------------------
    -- DIAGNOSTICS
    -- --------------------------------------------------------------------------

    -- Base colors
    hi("DiagnosticError", { fg = spec.diag.error })
    hi("DiagnosticWarn", { fg = spec.diag.warn })
    hi("DiagnosticInfo", { fg = spec.diag.info })
    hi("DiagnosticHint", { fg = spec.diag.hint })
    hi("DiagnosticOk", { fg = spec.diag.ok })

    -- Sign column
    link("DiagnosticSignError", "DiagnosticError")
    link("DiagnosticSignWarn", "DiagnosticWarn")
    link("DiagnosticSignInfo", "DiagnosticInfo")
    link("DiagnosticSignHint", "DiagnosticHint")
    link("DiagnosticSignOk", "DiagnosticOk")

    -- Virtual text (tinted background)
    hi("DiagnosticVirtualTextError", { fg = spec.diag.error, bg = spec.diag_bg.error })
    hi("DiagnosticVirtualTextWarn", { fg = spec.diag.warn, bg = spec.diag_bg.warn })
    hi("DiagnosticVirtualTextInfo", { fg = spec.diag.info, bg = spec.diag_bg.info })
    hi("DiagnosticVirtualTextHint", { fg = spec.diag.hint, bg = spec.diag_bg.hint })
    hi("DiagnosticVirtualTextOk", { fg = spec.diag.ok, bg = spec.diag_bg.ok })

    -- Underlines
    hi("DiagnosticUnderlineError", { undercurl = true, sp = spec.diag.error })
    hi("DiagnosticUnderlineWarn", { undercurl = true, sp = spec.diag.warn })
    hi("DiagnosticUnderlineInfo", { undercurl = true, sp = spec.diag.info })
    hi("DiagnosticUnderlineHint", { undercurl = true, sp = spec.diag.hint })
    hi("DiagnosticUnderlineOk", { undercurl = true, sp = spec.diag.ok })

    -- --------------------------------------------------------------------------
    -- TREESITTER › Variables
    -- --------------------------------------------------------------------------

    link("@variable", "Identifier")
    link("@variable.builtin", "@property")
    -- link("@variable.parameter", "@property")
    hi("@variable.parameter", { fg = spec.palette.pblue.base })
    hi("@variable.member", { fg = syn.builtin1 })

    -- --------------------------------------------------------------------------
    -- TREESITTER › Constants
    -- --------------------------------------------------------------------------

    link("@constant", "Constant")
    hi("@constant.builtin", { fg = syn.builtin2 })
    link("@constant.macro", "Macro")

    -- --------------------------------------------------------------------------
    -- TREESITTER › Strings & characters
    -- --------------------------------------------------------------------------

    link("@string", "String")
    hi("@string.regexp", { fg = syn.regex })
    hi("@string.escape", { fg = syn.regex, bold = true })
    link("@string.special", "Special")
    hi("@string.special.url", { fg = syn.const, italic = true, underline = true })
    link("@character", "Character")
    link("@character.special", "SpecialChar")

    -- --------------------------------------------------------------------------
    -- TREESITTER › Numbers & booleans
    -- --------------------------------------------------------------------------

    link("@boolean", "Boolean")
    link("@number", "Number")
    link("@number.float", "Float")

    -- --------------------------------------------------------------------------
    -- TREESITTER › Types
    -- --------------------------------------------------------------------------

    link("@type", "Type")
    link("@type.builtin", "Type")

    -- --------------------------------------------------------------------------
    -- TREESITTER › Functions & constructors
    -- --------------------------------------------------------------------------

    link("@function", "Function")
    hi("@function.builtin", { fg = syn.builtin0 })
    hi("@function.macro", { fg = syn.builtin0 })
    hi("@function.call.lua", { fg = syn.builtin0 })
    hi("@constructor", { fg = syn.operator })

    -- --------------------------------------------------------------------------
    -- TREESITTER › Keywords
    -- --------------------------------------------------------------------------

    link("@keyword", "Keyword")
    -- hi("@keyword.function", { fg = syn.keyword })
    link("@keyword.function", "Keyword")
    link("@keyword.operator", "Keyword")
    -- hi("@keyword.operator", { fg = syn.operator })
    hi("@keyword.return", { fg = syn.builtin0 })
    hi("@keyword.luadoc", { fg = spec.palette.magenta.bright })
    link("@keyword.return.lua", "Keyword")
    link("@keyword.import", "Include")
    link("@keyword.storage", "StorageClass")
    link("@keyword.repeat", "Keyword")
    link("@keyword.exception", "Exception")
    link("@keyword.conditional", "Keyword")

    -- --------------------------------------------------------------------------
    -- TREESITTER › Operators & punctuation
    -- --------------------------------------------------------------------------

    link("@operator", "Operator")
    hi("@punctuation.delimiter", { fg = syn.bracket })
    hi("@punctuation.bracket", { fg = syn.bracket })
    hi("@punctuation.special", { fg = syn.builtin1 })

    -- --------------------------------------------------------------------------
    -- TREESITTER › Modules, labels, attributes, properties
    -- --------------------------------------------------------------------------

    hi("@module", { fg = syn.builtin1 })
    hi("@module.python", { fg = syn.ident })
    link("@label", "Label")
    link("@attribute", "Constant")
    hi("@property", { fg = syn.field })

    -- --------------------------------------------------------------------------
    -- TREESITTER › Comments
    -- --------------------------------------------------------------------------

    link("@comment", "Comment")
    hi("@comment.error", { fg = spec.bg1, bg = spec.diag.error })
    hi("@comment.warning", { fg = spec.bg1, bg = spec.diag.warn })
    hi("@comment.todo", { fg = spec.bg1, bg = spec.diag.hint })
    hi("@comment.note", { fg = spec.bg1, bg = spec.diag.info })

    -- --------------------------------------------------------------------------
    -- TREESITTER › Tags (HTML / XML / JSX)
    -- --------------------------------------------------------------------------

    link("@tag", "Keyword")
    hi("@tag.attribute", { fg = syn.func, italic = true })
    hi("@tag.delimiter", { fg = syn.builtin1 })

  else
    -- nvimfox: a few additions to the default, for readability.
    -- Types: every type in the default's builtin-type color (cyan).
    link("@type", "@type.builtin")
    link("@type.definition", "@type.builtin")
    -- Namespaces and packages (std::, dplyr::, library(dplyr), using X).
    hi("@module", { fg = syn.builtin1 })
  end
  -- Package names in library()/require()/using (queries/{r,julia}).
  link("@module.package", "@module")

  -- --------------------------------------------------------------------------
  -- TREESITTER › Markup (Markdown / LaTeX)
  -- --------------------------------------------------------------------------

  hi("@markup.heading.1.markdown", { fg = spec.diag.warn, bg = bg1 })
  link("@markup.heading.2.markdown", "@markup.heading.1.markdown")
  link("@markup.heading.3.markdown", "@markup.heading.1.markdown")
  link("@markup.heading.4.markdown", "@markup.heading.1.markdown")
  link("@markup.heading.5.markdown", "@markup.heading.1.markdown")
  link("@markup.heading.6.markdown", "@markup.heading.1.markdown")
  hi("@markup.link.label.markdown_inline", { fg = syn.keyword, underline = false })
  hi("@markup.link.label.latex", { fg = syn.keyword })
  link("@markup.link.markdown_inline", "@markup.link.label.markdown_inline")

  if not default then
    -- --------------------------------------------------------------------------
    -- GIT › Signs
    -- --------------------------------------------------------------------------

    hi("GitSignsAdd", { fg = spec.git.add })
    hi("GitSignsChange", { fg = spec.git.changed })
    hi("GitSignsDelete", { fg = spec.git.removed })

    -- --------------------------------------------------------------------------
    -- fugitive
    -- --------------------------------------------------------------------------

    hi("fugitiveHash", { fg = syn.field })

    -- --------------------------------------------------------------------------
    -- PLUGINS › Telescope
    -- --------------------------------------------------------------------------

    hi("TelescopeBorder", { fg = spec.bg4 })
    hi("TelescopeSelectionCaret", { fg = spec.palette.orange.base })
    link("TelescopeSelection", "CursorLine")
    link("TelescopeMatching", "Search")

    -- --------------------------------------------------------------------------
    -- PLUGINS › fzf-lua
    -- --------------------------------------------------------------------------

    hi("FzfLuaNormal", { fg = spec.fg1, bg = spec.bg1 })
    hi("FzfLuaBorder", { fg = spec.fg3, bg = spec.bg1 })
    hi("FzfLuaTitle", { fg = spec.fg3, bg = spec.bg1, bold = true })
    link("FzfLuaPreviewNormal", "FzfLuaNormal")
    link("FzfLuaPreviewBorder", "FzfLuaBorder")
    link("FzfLuaPreviewTitle", "FzfLuaTitle")

    -- --------------------------------------------------------------------------
    -- PLUGINS › Snacks
    -- --------------------------------------------------------------------------

    hi("SnacksPickerTitle", { fg = spec.fg3, bg = spec.bg1, bold = true })
    link("SnacksTitle", "SnacksPickerTitle")

    -- --------------------------------------------------------------------------
    -- PLUGINS › nvim-cmp
    -- --------------------------------------------------------------------------

    hi("CmpDocumentation", { fg = spec.fg1, bg = spec.bg0 })
    hi("CmpDocumentationBorder", { fg = spec.sel0, bg = spec.bg0 })
    hi("CmpItemAbbr", { fg = spec.fg1 })
    hi("CmpItemAbbrMatch", { fg = syn.func })
    hi("CmpItemAbbrMatchFuzzy", { fg = syn.func })
    link("CmpItemKindDefault", "Identifier")
    link("CmpItemKindFunction", "Function")
    link("CmpItemKindMethod", "Function")
    link("CmpItemKindVariable", "Identifier")
    link("CmpItemKindConstant", "Constant")
    link("CmpItemKindClass", "Type")
    link("CmpItemKindStruct", "Type")
    link("CmpItemKindKeyword", "Keyword")
    link("CmpItemKindOperator", "Operator")
    link("CmpItemMenu", "Comment")

    -- --------------------------------------------------------------------------
    -- PLUGINS › blink.cmp
    -- --------------------------------------------------------------------------

    hi("BlinkCmpMenu", { bg = spec.bg1, fg = spec.fg1 })
    hi("BlinkCmpMenuBorder", { bg = spec.bg1, fg = spec.fg3 })
    hi("BlinkCmpMenuSelection", { bg = spec.sel1, fg = spec.fg1, bold = true })
    hi("BlinkCmpDocSeparator", { bg = spec.bg1, fg = spec.palette.blue.base })
    hi("BlinkCmpLabelMatch", { fg = spec.palette.blue.bright, bold = true })
    link("BlinkCmpDoc", "BlinkCmpMenu")
    link("BlinkCmpDocBorder", "BlinkCmpMenuBorder")
    link("BlinkCmpSignatureHelp", "BlinkCmpMenu")
    link("BlinkCmpSignatureHelpBorder", "BlinkCmpMenuBorder")

    -- --------------------------------------------------------------------------
    -- PLUGINS › which-key
    -- --------------------------------------------------------------------------

    link("WhichKey", "Identifier")
    link("WhichKeyGroup", "Function")
    link("WhichKeyDesc", "Keyword")
    link("WhichKeySeparator", "Comment")
    link("WhichKeyFloat", "NormalFloat")
    link("WhichKeyValue", "Comment")

    -- --------------------------------------------------------------------------
    -- PLUGINS › lazy.nvim
    -- --------------------------------------------------------------------------

    hi("LazyH1", { fg = spec.bg1, bg = spec.diag.hint })

    -- --------------------------------------------------------------------------
    -- PLUGINS › mini.statusline
    -- --------------------------------------------------------------------------

    hi("MiniStatuslineModeNormal",  { fg = spec.bg1, bg = spec.palette.blue.base, bold = true })
    hi("MiniStatuslineModeInsert",  { fg = spec.bg1, bg = spec.palette.green.base, bold = true })
    hi("MiniStatuslineModeVisual",  { fg = spec.bg1, bg = spec.palette.magenta.base, bold = true })
    hi("MiniStatuslineModeReplace", { fg = spec.bg1, bg = spec.palette.red.base, bold = true })
    hi("MiniStatuslineModeCommand", { fg = spec.bg1, bg = spec.palette.yellow.base, bold = true })
    hi("MiniStatuslineModeOther",   { fg = spec.bg1, bg = spec.palette.cyan.base, bold = true })
    hi("MiniStatuslineDevinfo",     { fg = spec.fg1, bg = spec.bg2 })
    hi("MiniStatuslineFilename",    { fg = spec.fg3, bg = spec.bg0 })
    hi("MiniStatuslineFileinfo",    { fg = spec.fg2, bg = spec.bg2 })
    hi("MiniStatuslineInactive",    { fg = spec.fg3, bg = spec.bg0 })

  end

  -- --------------------------------------------------------------------------
  -- RMD / Pandoc ref highlighting (matchadd — overrides treesitter bold spans)
  -- --------------------------------------------------------------------------

  hi("NightfoxRmdRef", { fg = syn.keyword })
  M.apply_rmd_refs(spec)

  -- --------------------------------------------------------------------------
  -- AUTOCMDS › Gutter dimming: the cursor line number always dims in
  -- inactive windows; the bg swap (bg0 → bg1) is opt-in via
  -- config.active_gutter
  -- --------------------------------------------------------------------------

  local rnvim_ft = { r = true, rmd = true, quarto = true }

  local GUTTER_NC = active_gutter
      and table.concat({
        "LineNr:LineNrNC",
        "LineNrAbove:LineNrAboveNC",
        "LineNrBelow:LineNrBelowNC",
        "SignColumn:SignColumnNC",
        "FoldColumn:FoldColumnNC",
        "CursorLineNr:CursorLineNrNC",
      }, ",")
    or "CursorLineNr:CursorLineNrNC"

  local function is_empty()
    if vim.bo.modified or vim.fn.bufname("%") ~= "" then
      return false
    end
    return vim.fn.line("$") == 1 and vim.fn.getline(1) == ""
  end

  -- Inactive-window cursor marker: in a window you leave, the cursor line
  -- gets a dashed underline (CursorLineNC) so you can see where you'll land
  -- when you come back. 'cursorline' is forced on while inactive and the
  -- window's own values are restored on re-entry.
  local inactive_cul = not (config and config.inactive_cursorline == false)

  local function cul_eligible(wn)
    if vim.api.nvim_win_get_config(wn).relative ~= "" then
      return false
    end
    local bt = vim.bo.buftype
    return bt ~= "terminal" and bt ~= "prompt"
  end

  -- Window-local only (like :setlocal): `vim.wo[wn].x = v` also sets the
  -- global value, which new windows inherit.
  local function get_local(wn, name)
    return vim.api.nvim_get_option_value(name, { win = wn })
  end
  local function set_local(wn, name, value)
    vim.api.nvim_set_option_value(name, value, { win = wn, scope = "local" })
  end

  local function mark_cursorline(wn)
    if vim.w[wn].nightfox_cul == nil then
      vim.w[wn].nightfox_cul = { cul = get_local(wn, "cursorline"), opt = get_local(wn, "cursorlineopt") }
    end
    set_local(wn, "cursorline", true)
    local opt = get_local(wn, "cursorlineopt")
    if not (opt:find("line") or opt:find("both")) then
      set_local(wn, "cursorlineopt", opt .. ",line")
    end
  end

  local function unmark_cursorline(wn)
    local saved = vim.w[wn].nightfox_cul
    if saved == nil then
      -- A new window (e.g. :tab split, :tab te) copies the local options of
      -- the window it was opened from, which may already be marked (a new
      -- tab leaves the old window first). Undo the copied mark.
      if get_local(wn, "cursorlineopt") == vim.go.cursorlineopt .. ",line" then
        set_local(wn, "cursorlineopt", vim.go.cursorlineopt)
        set_local(wn, "cursorline", vim.go.cursorline)
      end
      return
    end
    set_local(wn, "cursorline", saved.cul)
    set_local(wn, "cursorlineopt", saved.opt)
    vim.w[wn].nightfox_cul = nil
  end

  local function set_gutter(force_dim)
    local wn = vim.api.nvim_get_current_win()
    local ft = vim.bo.filetype
    local base_ft = ft:match("^([^%.]+)") or ft
    local dim = force_dim or is_empty()
    local targets = ""
    if dim then
      targets = GUTTER_NC
    end
    if inactive_cul then
      if force_dim and cul_eligible(wn) then
        mark_cursorline(wn)
        targets = targets .. ",CursorLine:CursorLineNC"
      elseif not force_dim then
        unmark_cursorline(wn)
      end
    end
    if rnvim_ft[ft] or rnvim_ft[base_ft] then
      targets = targets == "" and "Title:RNvimTitle" or (targets .. ",Title:RNvimTitle")
    end
    if get_local(wn, "winhighlight") ~= targets then
      set_local(wn, "winhighlight", targets)
    end
  end

  local group = vim.api.nvim_create_augroup("NightfoxGutterNC", { clear = true })
  vim.api.nvim_create_autocmd({ "WinLeave", "FocusLost" }, {
    group = group,
    callback = function()
      set_gutter(true)
    end,
  })
  vim.api.nvim_create_autocmd({ "WinEnter", "FocusGained", "BufEnter" }, {
    group = group,
    callback = function()
      set_gutter(false)
    end,
  })
  vim.api.nvim_create_autocmd({ "InsertEnter", "TextChanged", "TextChangedI" }, {
    group = group,
    callback = function()
      set_gutter(false)
    end,
  })

  -- Latex section special highlight
  link("LatexDocument", "DiagnosticVirtualTextWarn")
  hi("LatexSection", { fg = spec.diag.warn, bold = true })
  hi("LatexFrametitle", { fg = spec.diag.info, bold = true })
  hi("LatexChunkHeader", { fg = syn.conditional })
  vim.api.nvim_create_autocmd({ "BufEnter", "FileType" }, {
    pattern = { "tex", "rnoweb", "jnoweb" },
    callback = function()
      vim.fn.matchadd("LatexDocument", [[^\\begin{document}]], 100)
      vim.fn.matchadd("LatexDocument", [[^\\end{document}]], 100)
      vim.fn.matchadd("LatexSection", [[^\\.*section\*\?{.*}]], 100)
      vim.fn.matchadd("LatexFrametitle", [[^\s*\\frametitle{.*}]], 100)
      vim.fn.matchadd("LatexChunkHeader", [[^<<.\{-}>>=]], 101)
      vim.fn.matchadd("LatexChunkHeader", [[^@$]], 101)
      vim.fn.matchadd("DiagnosticVirtualTextWarn", [[\\todo]], 101)
    end,
  })

  -- Pandoc / citation & LaTeX ref highlights (rmd / quarto / pandoc / markdown only)
  local pandoc_ft = { rmd = true, quarto = true, pandoc = true, markdown = true }
  vim.api.nvim_create_augroup("NightfoxPandocHighlights", { clear = true })
  vim.api.nvim_create_autocmd({ "FileType", "ColorScheme" }, {
    pattern = vim.tbl_keys(pandoc_ft),
    callback = function()
      hi("pandocCiteKey", { fg = syn.keyword })
      hi("pandocCiteAnchor", { fg = syn.keyword })
      hi("pandocCiteLocator", { fg = syn.keyword })
      hi("pandocPCite", { fg = syn.keyword })
      hi("texRefZone", { fg = syn.keyword })
      hi("texStatement", { fg = syn.keyword })
      hi("texDelimiter", { fg = syn.keyword })
    end,
  })
end

-- ============================================================================
-- M.apply_terminal
-- ============================================================================

function M.apply_terminal(palette)
  local p = palette
  vim.g.terminal_color_0 = p.black.base
  vim.g.terminal_color_8 = p.black.bright
  vim.g.terminal_color_1 = p.red.base
  vim.g.terminal_color_9 = p.red.bright
  vim.g.terminal_color_2 = p.green.base
  vim.g.terminal_color_10 = p.green.bright
  vim.g.terminal_color_3 = p.yellow.base
  vim.g.terminal_color_11 = p.yellow.bright
  vim.g.terminal_color_4 = p.blue.base
  vim.g.terminal_color_12 = p.blue.bright
  vim.g.terminal_color_5 = p.magenta.base
  vim.g.terminal_color_13 = p.magenta.bright
  vim.g.terminal_color_6 = p.cyan.base
  vim.g.terminal_color_14 = p.cyan.bright
  vim.g.terminal_color_7 = p.white.base
  vim.g.terminal_color_15 = p.white.bright
end

-- ============================================================================
-- M.apply_dim_inactive
-- ============================================================================

function M.apply_dim_inactive(spec, factor, config)
  local C = require("nightfox.color")

  local function dim(hex)
    return C.blend_hex(hex, spec.bg1, factor)
  end

  local syn = spec.syntax
  local groups = {
    NormalNCDim = { fg = dim(spec.fg1), bg = C.blend_hex(spec.bg1, spec.bg0, 0.7) },
    CommentDim = { fg = dim(syn.comment), italic = true },
    ConstantDim = { fg = dim(syn.const) },
    StringDim = { fg = dim(syn.string) },
    NumberDim = { fg = dim(syn.number) },
    IdentifierDim = { fg = dim(syn.ident) },
    FunctionDim = { fg = dim(syn.func) },
    KeywordDim = { fg = dim(syn.keyword) },
    TypeDim = { fg = dim(syn.type) },
    StatementDim = { fg = dim(syn.keyword) },
    PreProcDim = { fg = dim(syn.preproc) },
    OperatorDim = { fg = dim(syn.operator) },
    SpecialDim = { fg = dim(syn.func) },
  }

  for name, opts in pairs(groups) do
    vim.api.nvim_set_hl(0, name, opts)
  end

  local winhighlight = table.concat({
    "Normal:NormalNCDim",
    "CursorLineNr:CursorLineNrNC",
    "Comment:CommentDim",
    "Constant:ConstantDim",
    "String:StringDim",
    "Number:NumberDim",
    "Identifier:IdentifierDim",
    "Function:FunctionDim",
    "Keyword:KeywordDim",
    "Type:TypeDim",
    "Statement:StatementDim",
    "PreProc:PreProcDim",
    "Operator:OperatorDim",
    "Special:SpecialDim",
  }, ",")
  -- Runs after the NightfoxGutterNC handler and replaces its winhighlight,
  -- so keep the inactive cursor-line marker here too.
  if not (config and config.inactive_cursorline == false) then
    winhighlight = winhighlight .. ",CursorLine:CursorLineNC"
  end

  local group = vim.api.nvim_create_augroup("NightfoxDimInactive", { clear = true })
  vim.api.nvim_create_autocmd({ "WinLeave", "FocusLost" }, {
    group = group,
    callback = function()
      vim.wo.winhighlight = winhighlight
    end,
  })
  vim.api.nvim_create_autocmd({ "WinEnter", "FocusGained", "BufEnter" }, {
    group = group,
    callback = function()
      vim.wo.winhighlight = ""
    end,
  })
end

-- ============================================================================
-- Fenced code block background (extmark-based)
-- ============================================================================

local NS = vim.api.nvim_create_namespace("nightfox_code_blocks")

local ENABLED_FT = {
  markdown = true,
  rmd = true,
  quarto = true,
  pandoc = true,
  rnoweb = true,
  jnoweb = true,
}

local function get_open_fence(line)
  local backticks = line:match("^%s*(`+)")
  if backticks and #backticks >= 3 then
    return "`", #backticks
  end
  local tildes = line:match("^%s*(~+)")
  if tildes and #tildes >= 3 then
    return "~", #tildes
  end
  return nil
end

local function is_close_fence(line, char, count)
  local found = line:match("^%s*(" .. vim.pesc(char) .. "+)%s*$")
  return found ~= nil and #found >= count
end

local function mark_row(bufnr, row)
  vim.api.nvim_buf_set_extmark(bufnr, NS, row, 0, {
    line_hl_group = "NightfoxCodeBlock",
    hl_eol = true,
    priority = 90,
  })
end

local function redraw_code_blocks(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  local ft = vim.bo[bufnr].filetype
  local base_ft = ft:match("^([^%.]+)") or ft
  if not ENABLED_FT[base_ft] and not ENABLED_FT[ft] then
    return
  end

  vim.api.nvim_buf_clear_namespace(bufnr, NS, 0, -1)

  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)

  -- Noweb code chunks (Rnw, jnw): <<...>>= ... @
  if ft == "rnoweb" or ft == "jnoweb" then
    for i, line in ipairs(lines) do
      if line:match("^<<(.*)>>=%s*$") then
        local start_row = i - 1
        local j = i + 1
        while j <= #lines do
          if lines[j]:find("^@%s*$") then
            for row = start_row, j - 1 do
              mark_row(bufnr, row)
            end
            break
          end
          j = j + 1
        end
      end
    end
    return
  end

  -- Fenced code blocks: ``` ... ```
  local inside = false
  local fence_char, fence_count, fence_start

  for i, line in ipairs(lines) do
    if not inside then
      local char, count = get_open_fence(line)
      if char then
        inside = true
        fence_char = char
        fence_count = count
        fence_start = i - 1
      end
    elseif is_close_fence(line, fence_char, fence_count) then
      for row = fence_start, i - 1 do
        mark_row(bufnr, row)
      end
      inside = false
      fence_char = nil
      fence_count = nil
      fence_start = nil
    end
  end
end

function M.apply_code_blocks(spec)
  hi("NightfoxCodeBlock", { bg = spec.bg2 })
  hi("RNvimTitle", { fg = spec.syntax.func, bg = "NONE", bold = true })
  vim.cmd("silent! hi! link rmdChunk NightfoxCodeBlock")

  local group = vim.api.nvim_create_augroup("NightfoxCodeBlocks", { clear = true })
  vim.api.nvim_create_autocmd(
    { "BufEnter", "BufWritePost", "TextChanged", "TextChangedI", "BufWinEnter", "WinEnter", "CursorMoved" },
    {
      group = group,
      callback = function(ev)
        vim.schedule(function()
          vim.schedule(function()
            redraw_code_blocks(ev.buf)
          end)
        end)
      end,
    }
  )

  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(bufnr) then
      vim.schedule(function()
        redraw_code_blocks(bufnr)
      end)
    end
  end
end

-- ============================================================================
-- RMD / Pandoc ref highlighting (matchadd — overrides treesitter bold spans)
-- ============================================================================

local REF_PATTERNS = {
  [[@ref([^)]*)]], -- \@ref(tab:something) — the \ is eaten by the parser
  [[\\ref{[^}]*}]], -- \ref{appendix1}
}

local REF_FT = {
  markdown = true,
  rmd = true,
  quarto = true,
  pandoc = true,
}

function M.apply_rmd_refs(spec)
  local group = vim.api.nvim_create_augroup("NightfoxRmdRefs", { clear = true })

  local function repaint(bufnr)
    if not vim.api.nvim_buf_is_valid(bufnr) then
      return
    end
    local ft = vim.bo[bufnr].filetype
    local base_ft = ft:match("^([^%.]+)") or ft
    if not REF_FT[base_ft] and not REF_FT[ft] then
      return
    end

    for _, winid in ipairs(vim.fn.win_findbuf(bufnr)) do
      -- clear old matches for this group in this window
      for _, match in ipairs(vim.fn.getmatches(winid)) do
        if match.group == "NightfoxRmdRef" then
          vim.fn.matchdelete(match.id, winid)
        end
      end
      -- add fresh matches
      for _, pat in ipairs(REF_PATTERNS) do
        vim.fn.matchadd("NightfoxRmdRef", pat, 20, -1, { window = winid })
      end
    end
  end

  vim.api.nvim_create_autocmd({ "BufEnter", "BufWinEnter", "FileType", "ColorScheme" }, {
    group = group,
    callback = function(ev)
      vim.schedule(function()
        vim.schedule(function()
          repaint(ev.buf)
        end)
      end)
    end,
  })

  -- paint any already-loaded buffers immediately
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(bufnr) then
      vim.schedule(function()
        vim.schedule(function()
          repaint(bufnr)
        end)
      end)
    end
  end
end

return M
