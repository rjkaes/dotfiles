-- Adaptive Theme for Neovim

-- Clear existing highlights
vim.cmd('highlight clear')
if vim.fn.exists('syntax_on') then
  vim.cmd('syntax reset')
end

-- Set theme name
vim.g.colors_name = 'wormbytes'

-- Define palettes
local palettes = {
  dark = {
    -- Base colors
    bg = '#1c1b1a',      -- warm neutral dark
    fg = '#E4E4E4',      -- white

    -- Grays (Dark to Light)
    gray1 = '#141312',
    gray2 = '#262626',
    gray3 = '#303030',
    gray4 = '#606060',
    gray5 = '#626262',
    gray6 = '#9F9F9F',
    gray7 = '#BABABA',
    gray8 = '#BEBEBE',
    gray9 = '#C3C3C3',
    gray10 = '#C6C6C6',
    gray11 = '#DADADA',

    -- Meaningful accent colors
    red = '#FEA0A4',        -- Soft red for errors/deletion
    green = '#9BC77C',      -- Natural green for strings/addition
    yellow = '#E5C07B',     -- Warm yellow for warnings/types
    blue = '#77C1FE',       -- Cool blue for keywords
    magenta = '#E99EFF',    -- Purple for functions/methods
    cyan = '#68C8D4',       -- Teal for constants/preprocessor
    orange = '#F7A86A',     -- Red-orange for numbers/operators/special

    -- Brighter variants for emphasis
    bright_red = '#FEB3AE',
    bright_green = '#A8E6A1',
    bright_yellow = '#FFD93D',
    bright_blue = '#8FCDFF',
    bright_magenta = '#F7AEF6',
    bright_cyan = '#66D9EF',
    bright_fg = '#E4E4E4',

    -- Special colors
    error = '#FEA0A4',
    warning = '#E5C07B',
    info = '#77C1FE',
    hint = '#BABABA',

    -- UI Specifics
    line_nr = '#989898',      -- gray6
    pmenu_sel_fg = '#1c1b1a', -- bg (dark on yellow)
    pmenu_sel_bg = '#E5C07B', -- yellow
    search_fg = '#000000',    -- black (bg)
    search_bg = '#E5C07B',    -- yellow (same as accent, already light)
    incsearch_bg = '#F7A86A', -- orange
    cursearch_bg = '#FFD93D',  -- bright yellow
    todo_bg = '#E5C07B',      -- yellow
    selection = '#2A2D3D',    -- tinted dark blue-gray
    cursor_line = '#2A2827',

    -- CodeCompanion
    chat_header = '#E4E4E4',  -- white (fg)
  },
  light = {
    -- Base colors
    bg = '#FAFAF8',      -- warm white
    fg = '#1C1C1C',      -- black

    -- Grays (Light to Dark)
    gray1 = '#EEEEE8',
    gray2 = '#E8E8E8',
    gray3 = '#E0E0E0',
    gray4 = '#B8B8B8',
    gray5 = '#9E9E9E',
    gray6 = '#636363',
    gray7 = '#5C5C5C',
    gray8 = '#525252',
    gray9 = '#3A3A3A',
    gray10 = '#2A2A2A',
    gray11 = '#1C1C1C',

    -- Meaningful accent colors (adjusted for light background)
    red = '#BF1A48',        -- Deep red for errors/deletion
    green = '#237216',      -- Rich green for strings/addition
    yellow = '#845C02',     -- Amber-gold for warnings/types
    blue = '#005FCB',       -- Strong blue for keywords
    magenta = '#7239D1',    -- Purple for functions/methods
    cyan = '#066C87',       -- Teal for constants/preprocessor
    orange = '#AF3F00',     -- Orange for numbers/operators/special

    -- Brighter variants for emphasis
    bright_red = '#C11B34',
    bright_green = '#037429',
    bright_yellow = '#716400',
    bright_blue = '#005CC5',
    bright_magenta = '#6F42C1',
    bright_cyan = '#026C89',
    bright_fg = '#1C1C1C',

    -- Special colors
    error = '#BF1A48',
    warning = '#845C02',
    info = '#005FCB',
    hint = '#5C5C5C',

    -- UI Specifics
    line_nr = '#737373',      -- gray6 (was gray5, too dim)
    pmenu_sel_fg = '#1C1C1C', -- fg (dark on gold)
    pmenu_sel_bg = '#DEA928', -- gold
    search_fg = '#1C1C1C',    -- black (fg)
    search_bg = '#F5E6A3',    -- light warm yellow
    incsearch_bg = '#F5CFA3', -- light warm orange
    cursearch_bg = '#FFDF5E',  -- vivid yellow
    todo_bg = '#F5E6A3',      -- light warm yellow
    selection = '#C0BDB6',    -- warm mid-gray (darkened for accent contrast)
    cursor_line = '#ECEBE6',

    -- CodeCompanion
    chat_header = '#1C1C1C',  -- black (fg)
  }
}

-- Select palette based on background
local colors = palettes[vim.o.background] or palettes.dark

-- Terminal colors
vim.g.terminal_color_0 = colors.bg
vim.g.terminal_color_1 = colors.red
vim.g.terminal_color_2 = colors.green
vim.g.terminal_color_3 = colors.yellow
vim.g.terminal_color_4 = colors.blue
vim.g.terminal_color_5 = colors.magenta
vim.g.terminal_color_6 = colors.cyan
vim.g.terminal_color_7 = colors.fg
vim.g.terminal_color_8 = colors.gray6
vim.g.terminal_color_9 = colors.bright_red
vim.g.terminal_color_10 = colors.bright_green
vim.g.terminal_color_11 = colors.bright_yellow
vim.g.terminal_color_12 = colors.bright_blue
vim.g.terminal_color_13 = colors.bright_magenta
vim.g.terminal_color_14 = colors.bright_cyan
vim.g.terminal_color_15 = colors.bright_fg

-- Helper function to set highlights
local function hi(group, opts)
  vim.api.nvim_set_hl(0, group, opts)
end

-- =========================================
-- Semantic Abstractions (Base Groups)
-- =========================================

-- Severity & Status
hi('BaseError',   { fg = colors.error })
hi('BaseWarn',    { fg = colors.warning })
hi('BaseInfo',    { fg = colors.info })
hi('BaseHint',    { fg = colors.hint })
hi('BaseSuccess', { fg = colors.green })
hi('BaseErrorBold', { fg = colors.error, bold = true })
hi('BaseWarnBold',  { fg = colors.warning, bold = true })

-- Syntax Basics
hi('BaseComment',   { fg = colors.gray7, italic = true })
hi('BaseString',    { fg = colors.green })
hi('BaseCharacter', { link = 'BaseString' })
hi('BaseNumber',    { fg = colors.orange })
hi('BaseBoolean',   { fg = colors.red })
hi('BaseFloat',     { fg = colors.orange })
hi('BaseConstant',  { fg = colors.cyan })

hi('BaseFunction',  { fg = colors.magenta })
hi('BaseMethod',    { fg = colors.magenta })
hi('BaseKeyword',   { fg = colors.blue })
hi('BaseType',      { fg = colors.yellow })
hi('BaseProperty',  { fg = colors.bright_blue, italic = true })
hi('BaseIdentifier',{ fg = colors.fg })
hi('BaseOperator',  { fg = colors.orange })
hi('BaseSpecial',   { fg = colors.orange })
hi('BaseDelimiter', { fg = colors.gray9 })

hi('BasePreProc',   { fg = colors.cyan })
hi('BaseUrl',       { fg = colors.cyan, underline = true })

-- UI Basics
hi('BaseBg',        { bg = colors.bg })
hi('BaseFg',        { fg = colors.fg })
hi('BaseSubtext',   { fg = colors.gray7 })
hi('BaseDim',       { fg = colors.gray7 })
hi('BaseBorder',    { fg = colors.gray4 })
hi('BasePanel',     { bg = colors.gray1 })
hi('BaseSelection', { bg = colors.selection })

-- =========================================
-- Editor Highlights
-- =========================================
hi('Normal',       { fg = colors.fg, bg = colors.bg })
hi('NormalNC',     { fg = colors.gray9, bg = colors.bg })

hi('NormalFloat',  { fg = colors.fg, bg = colors.gray1 })
hi('FloatBorder',  { fg = colors.gray4, bg = colors.gray1 })
hi('FloatTitle',   { fg = colors.blue, bg = colors.gray1, bold = true })

hi('ColorColumn',  { fg = colors.fg, bg = colors.gray1 })
hi('Cursor',       { fg = colors.bg, bg = colors.fg })
hi('CursorLine',   { bg = colors.cursor_line })
  hi('CursorColumn', { bg = colors.cursor_line })
hi('CursorLineNr', { fg = colors.orange, bg = colors.cursor_line, bold = true })

hi('LineNr',       { fg = colors.line_nr })
hi('SignColumn',   { fg = colors.line_nr, bg = colors.bg })

hi('Visual',       { fg = colors.fg, bg = colors.selection })
hi('VisualNOS',    { link = 'BaseSelection' })

hi('Search',       { fg = colors.search_fg, bg = colors.search_bg })
hi('IncSearch',    { fg = colors.search_fg, bg = colors.incsearch_bg })
hi('CurSearch',    { fg = colors.search_fg, bg = colors.cursearch_bg })

hi('MatchParen',   { fg = colors.cyan, bg = colors.gray3, bold = true })

hi('VertSplit',    { fg = colors.gray4, bg = colors.bg })
hi('WinSeparator', { fg = colors.gray4, bg = colors.bg })

hi('StatusLine',   { fg = colors.fg, bg = colors.gray2 })
hi('StatusLineNC', { fg = colors.gray7, bg = colors.gray1 })
hi('WinBar',       { fg = colors.fg, bg = colors.bg })
hi('WinBarNC',     { fg = colors.gray7, bg = colors.bg })

hi('TabLine',      { fg = colors.gray8, bg = colors.gray1 })
hi('TabLineFill',  { fg = colors.gray7, bg = colors.gray1 })
hi('TabLineSel',   { fg = colors.fg, bg = colors.gray3, bold = true })

hi('Pmenu',        { fg = colors.fg, bg = colors.gray2 })
hi('PmenuSel',     { fg = colors.pmenu_sel_fg, bg = colors.pmenu_sel_bg })
hi('PmenuSbar',    { fg = colors.gray7, bg = colors.gray3 })
hi('PmenuThumb',   { fg = colors.gray9, bg = colors.gray5 })

hi('Folded',       { fg = colors.gray7, bg = colors.gray1 })
hi('FoldColumn',   { fg = colors.gray6, bg = colors.bg })

hi('DiffAdd',      { link = 'BaseSuccess' })
hi('DiffChange',   { link = 'BaseWarn' })
hi('DiffDelete',   { link = 'BaseError' })
hi('DiffText',     { link = 'BaseInfo' })
hi('Changed',      { link = 'BaseWarn' })

hi('SpellBad',     { fg = colors.red, undercurl = true })
hi('SpellCap',     { fg = colors.yellow, undercurl = true })
hi('SpellLocal',   { fg = colors.cyan, undercurl = true })
hi('SpellRare',    { fg = colors.magenta, undercurl = true })

hi('ErrorMsg',     { link = 'BaseErrorBold' })
hi('WarningMsg',   { link = 'BaseWarnBold' })
hi('ModeMsg',      { fg = colors.fg, bold = true })
hi('MoreMsg',      { fg = colors.green, bold = true })
hi('Question',     { fg = colors.cyan, bold = true })

hi('Conceal',      { link = 'BaseDim' })
hi('Directory',    { link = 'BaseKeyword' })
hi('NonText',      { link = 'BaseBorder' })
hi('ComplHint',    { link = 'BaseComment' })
hi('SpecialKey',   { link = 'BaseBorder' })
hi('Title',        { fg = colors.blue, bold = true })
hi('QuickFixLine', { fg = colors.fg, bg = colors.gray2 })

-- =========================================
-- Syntax Highlighting
-- =========================================
hi('Comment',      { link = 'BaseComment' })
hi('Constant',     { link = 'BaseConstant' })
hi('String',       { link = 'BaseString' })
hi('Character',    { link = 'BaseCharacter' })
hi('Number',       { link = 'BaseNumber' })
hi('Boolean',      { link = 'BaseBoolean' })
hi('Float',        { link = 'BaseFloat' })

hi('Identifier',   { link = 'BaseIdentifier' })
hi('Function',     { link = 'BaseFunction' })

hi('Statement',    { link = 'BaseKeyword' })
hi('Conditional',  { link = 'BaseKeyword' })
hi('Repeat',       { link = 'BaseKeyword' })
hi('Label',        { link = 'BaseKeyword' })
hi('Operator',     { link = 'BaseOperator' })
hi('Keyword',      { link = 'BaseKeyword' })
hi('Exception',    { link = 'BaseError' })

hi('PreProc',      { link = 'BasePreProc' })
hi('Include',      { link = 'BasePreProc' })
hi('Define',       { link = 'BasePreProc' })
hi('Macro',        { link = 'BasePreProc' })
hi('PreCondit',    { link = 'BasePreProc' })

hi('Type',         { link = 'BaseType' })
hi('StorageClass', { link = 'BaseType' })
hi('Structure',    { link = 'BaseType' })
hi('Typedef',      { link = 'BaseType' })

hi('Special',      { link = 'BaseSpecial' })
hi('SpecialChar',  { link = 'BaseSpecial' })
hi('Tag',          { fg = colors.magenta })
hi('Delimiter',    { link = 'BaseDelimiter' })
hi('SpecialComment', { fg = colors.cyan, italic = true })
hi('Debug',        { fg = colors.red })

hi('Underlined',   { fg = colors.blue, underline = true })
hi('Ignore',       { fg = colors.gray5 })
hi('Error',        { fg = colors.red, bg = colors.bg, bold = true })
hi('Todo',         { fg = colors.search_fg, bg = colors.todo_bg, bold = true })

-- =========================================
-- LSP Highlights
-- =========================================
hi('DiagnosticError',       { link = 'BaseError' })
hi('DiagnosticWarn',        { link = 'BaseWarn' })
hi('DiagnosticInfo',        { link = 'BaseInfo' })
hi('DiagnosticHint',        { link = 'BaseHint' })
hi('DiagnosticOk',          { link = 'BaseSuccess' })
hi('DiagnosticUnnecessary', { fg = colors.hint, undercurl = true })
hi('DiagnosticDeprecated',  { fg = colors.gray7, strikethrough = true })

hi('DiagnosticUnderlineError', { undercurl = true, sp = colors.error })
hi('DiagnosticUnderlineWarn',  { undercurl = true, sp = colors.warning })
hi('DiagnosticUnderlineInfo',  { undercurl = true, sp = colors.info })
hi('DiagnosticUnderlineHint',  { undercurl = true, sp = colors.hint })

-- LSP Semantic Tokens
hi('LspReferenceText',  { bg = colors.gray2 })
hi('LspReferenceRead',  { bg = colors.gray2 })
hi('LspReferenceWrite', { bg = colors.gray3 })
hi('LspSignatureActiveParameter', { fg = colors.orange, bold = true })
hi('LspInlayHint',         { link = 'BaseDim' })
hi('LspCodeLens',          { link = 'BaseDim' })
hi('LspCodeLensSeparator', { link = 'BaseDim' })

-- -----------------------------------------
-- LSP Semantic Token Highlights
-- -----------------------------------------
-- When an LSP attaches it provides @lsp.type.* highlights at higher priority
-- than treesitter captures. Without explicit links these fall back to Neovim's
-- built-in defaults, which often resolve to different colors than the TS
-- equivalents (causing a visible "flash" when the LSP finishes loading).

-- Link each semantic token type to its treesitter counterpart so that TS and
-- LSP agree on colors from the start.
hi('@lsp.type.class',         { link = 'Structure' })
hi('@lsp.type.decorator',     { link = '@attribute' })
hi('@lsp.type.enum',          { fg = colors.bright_cyan })
hi('@lsp.type.enumMember',    { link = '@constant' })
hi('@lsp.type.event',         { fg = colors.bright_red })
hi('@lsp.type.function',      { link = '@function' })
hi('@lsp.type.interface',     { fg = colors.cyan, italic = true })
hi('@lsp.type.method',        { link = '@function.method' })
hi('@lsp.type.modifier',      { link = '@keyword.modifier' })
hi('@lsp.type.namespace',     { fg = colors.gray9 })
hi('@lsp.type.number',        { link = '@number' })
hi('@lsp.type.operator',      { link = '@operator' })
hi('@lsp.type.parameter',     { link = '@variable.parameter' })
hi('@lsp.type.property',      { link = '@property' })
hi('@lsp.type.regexp',        { link = '@string.regexp' })
hi('@lsp.type.string',        { link = '@string' })
hi('@lsp.type.struct',        { fg = colors.bright_magenta })
hi('@lsp.type.type',          { link = '@type' })
hi('@lsp.type.typeParameter', { fg = colors.bright_yellow, italic = true })
hi('@lsp.type.macro',         { link = '@function.macro' })

-- Additional standard LSP semantic tokens (Rust, Python, rust-analyzer).
-- Cover lifetimes, generics, Self/self, derive helpers, format specifiers,
-- type aliases, and unresolved-reference diagnostics. Linked to treesitter
-- captures so colors stay consistent when the LSP attaches.
hi('@lsp.type.boolean',             { link = '@boolean' })
hi('@lsp.type.builtinType',         { link = '@type.builtin' })
hi('@lsp.type.deriveHelper',        { link = '@attribute' })
hi('@lsp.type.escapeSequence',      { link = '@string.escape' })
hi('@lsp.type.formatSpecifier',     { link = '@markup.list' })
hi('@lsp.type.generic',             { link = '@lsp.type.typeParameter' })
hi('@lsp.type.lifetime',            { link = '@keyword.storage' })
hi('@lsp.type.selfKeyword',         { link = '@variable.builtin' })
hi('@lsp.type.selfTypeKeyword',     { link = '@type.builtin' })
hi('@lsp.type.typeAlias',           { link = '@type.definition' })
hi('@lsp.type.namespace.python',    { link = '@variable' })
hi('@lsp.type.unresolvedReference', { undercurl = true, sp = colors.error })

-- C# / Roslyn-specific semantic tokens beyond the LSP standard.
hi('@lsp.type.recordClass',          { fg = colors.yellow,        bold = true })
hi('@lsp.type.recordStruct',         { fg = colors.bright_magenta, bold = true })
hi('@lsp.type.delegate',             { fg = colors.magenta,       italic = true })
hi('@lsp.type.extensionMethod',      { fg = colors.bright_magenta, italic = true })
hi('@lsp.type.field',                { fg = colors.cyan })
hi('@lsp.type.controlKeyword',       { fg = colors.bright_blue,   bold = true })
hi('@lsp.type.operatorOverloaded',   { fg = colors.magenta,       bold = true })

-- XML doc comments (///<summary>, <paramref>, ...) — keep prose quiet,
-- accent the tag structure so it scans like markup, not code.
hi('@lsp.type.xmlDocCommentText',            { fg = colors.gray8,   italic = true })
hi('@lsp.type.xmlDocCommentDelimiter',       { fg = colors.gray6 })
hi('@lsp.type.xmlDocCommentName',            { fg = colors.cyan,    italic = true })
hi('@lsp.type.xmlDocCommentAttributeName',   { fg = colors.magenta, italic = true })
hi('@lsp.type.xmlDocCommentAttributeQuotes', { fg = colors.gray6 })
hi('@lsp.type.xmlDocCommentAttributeValue',  { fg = colors.green,   italic = true })

-- Clear groups where treesitter sub-groups are more specific than the LSP
-- token. An empty table removes the highlight so TS captures like
-- @comment.todo, @keyword.import, @keyword.exception etc. win.
hi('@lsp.type.comment',  {})
hi('@lsp.type.keyword',  {})
-- Clear variable so TS sub-captures (@variable.parameter, @variable.builtin) win.
hi('@lsp.type.variable', {})

-- Builtin and deprecated overrides — the LSP "defaultLibrary" modifier marks
-- stdlib/builtin symbols which treesitter captures as @*.builtin with distinct
-- styling (bold, different color). Without these the builtin styling is lost.
hi('@lsp.typemod.variable.defaultLibrary', { link = '@variable.builtin' })
hi('@lsp.typemod.function.defaultLibrary', { link = '@function.builtin' })
hi('@lsp.typemod.type.defaultLibrary',     { link = '@type.builtin' })
hi('@lsp.typemod.constant.defaultLibrary', { link = '@constant.builtin' })
hi('@lsp.typemod.method.defaultLibrary',     { link = '@function.builtin' })
hi('@lsp.typemod.class.defaultLibrary',      { link = '@type.builtin' })
hi('@lsp.typemod.struct.defaultLibrary',     { link = '@type.builtin' })
hi('@lsp.typemod.enum.defaultLibrary',       { link = '@type.builtin' })
hi('@lsp.typemod.interface.defaultLibrary',  { link = '@type.builtin' })
hi('@lsp.typemod.enumMember.defaultLibrary', { link = '@constant.builtin' })
hi('@lsp.typemod.namespace.defaultLibrary',  { link = '@module.builtin' })
hi('@lsp.typemod.variable.readonly',         { link = '@constant' })
hi('@lsp.typemod.keyword.async',             { link = '@keyword.coroutine' })
hi('@lsp.typemod.macro.defaultLibrary',      { link = '@function.builtin' })
hi('@lsp.typemod.typeAlias.defaultLibrary',  { link = '@type.builtin' })

-- Injected languages (e.g. regex/SQL in string literals) plus modifiers for
-- Rust statics and function-pointer / closure-typed variables.
hi('@lsp.typemod.keyword.injected',  { link = '@keyword' })
hi('@lsp.typemod.operator.injected', { link = '@operator' })
hi('@lsp.typemod.string.injected',   { link = '@string' })
hi('@lsp.typemod.variable.injected', { link = '@variable' })
hi('@lsp.typemod.variable.callable', { link = '@function' })
hi('@lsp.typemod.variable.static',   { link = '@constant' })
hi('@lsp.mod.deprecated',                  { strikethrough = true })

-- Standard modifier styling — these provide visual cues the LSP exclusively
-- knows about. They stack additively on top of the base @lsp.type.* color.
hi('@lsp.mod.readonly', { italic = true })
hi('@lsp.mod.static',   { italic = true })
hi('@lsp.mod.abstract', { italic = true })

-- =========================================
-- Treesitter Highlights (modern captures, nvim-treesitter ≥ Jan 2024)
-- =========================================
-- Captures that fall back correctly through the hierarchy (e.g.
-- @keyword.conditional → @keyword → Keyword → BaseKeyword) are omitted.
-- Only captures where the fallback gives the wrong color, or where an
-- explicit anchor improves clarity, are defined here.

-- Fallback anchors & misc
hi('@comment',              { link = 'BaseComment' })
hi('@error',                { link = 'Error' })
hi('@none',                 { link = 'BaseFg' })
hi('@operator',             { link = 'BaseOperator' })

-- Punctuation
hi('@punctuation.delimiter', { link = 'BaseDelimiter' })
hi('@punctuation.bracket',   { link = 'BaseDelimiter' })
hi('@punctuation.special',   { link = 'BaseSpecial' })

-- Variables & identifiers
hi('@variable',                  { link = 'BaseIdentifier' })
hi('@variable.builtin',          { fg = colors.red, italic = true })
hi('@variable.parameter',        { fg = colors.fg, italic = true })
hi('@variable.parameter.builtin', { fg = colors.red })
hi('@variable.member',           { link = 'BaseProperty' })
hi('@property',                  { link = 'BaseProperty' })

-- Constants
hi('@constant',         { link = 'BaseConstant' })
hi('@constant.builtin', { fg = colors.cyan, bold = true })
hi('@constant.macro',   { link = 'BasePreProc' })
hi('@boolean',          { link = 'BaseBoolean' })

-- Functions
hi('@method',                { link = 'BaseFunction' })
hi('@namespace',             { link = 'BaseType' })
hi('@function',              { link = 'BaseFunction' })
hi('@function.builtin',      { fg = colors.magenta, bold = true })
hi('@function.call',         { link = 'BaseFunction' })
hi('@function.macro',        { link = 'BasePreProc' })
hi('@function.method',       { link = 'BaseMethod' })
hi('@function.method.call',  { link = 'BaseMethod' })
hi('@constructor',           { link = 'BaseType' })

-- Keywords — only those that need a different color than @keyword → BaseKeyword
hi('@keyword',                 { link = 'BaseKeyword' })
hi('@keyword.function',        { link = 'BaseKeyword' })
hi('@keyword.operator',        { link = 'BaseKeyword' })
hi('@keyword.return',          { link = 'BaseKeyword' })
hi('@keyword.import',          { link = 'BasePreProc' })
hi('@keyword.exception',       { link = 'BaseError' })
hi('@keyword.directive',       { link = 'BasePreProc' })
hi('@keyword.directive.define', { link = 'BasePreProc' })
hi('@keyword.storage',         { link = 'BaseType' })
hi('@keyword.modifier',        { fg = colors.blue, italic = true })
hi('@keyword.debug',           { link = 'Debug' })

-- Types & modules
hi('@type',            { link = 'BaseType' })
hi('@type.builtin',    { fg = colors.yellow, bold = true })
hi('@type.definition', { link = 'BaseType' })
hi('@type.qualifier',  { link = 'BaseKeyword' })
hi('@attribute',       { link = 'BaseConstant' })
hi('@module',          { link = 'BaseType' })
hi('@module.builtin',  { link = 'BaseType' })

-- Strings & characters
hi('@string',                { link = 'BaseString' })
hi('@string.escape',         { link = 'BaseSpecial' })
hi('@string.special',        { link = 'BaseSpecial' })
hi('@string.regexp',         { link = 'BaseSpecial' })
hi('@string.special.symbol', { link = 'BaseConstant' })
hi('@string.special.url',    { link = 'BaseUrl' })
hi('@character',             { link = 'BaseCharacter' })
hi('@character.special',     { link = 'BaseSpecial' })

-- Numbers
hi('@number',       { link = 'BaseNumber' })
hi('@number.float', { link = 'BaseFloat' })

-- Comment annotations
hi('@comment.documentation', { link = 'BaseComment' })
hi('@comment.error',         { link = 'DiagnosticError' })
hi('@comment.warning',       { link = 'DiagnosticWarn' })
hi('@comment.todo',          { link = 'Todo' })
hi('@comment.note',          { link = 'DiagnosticInfo' })

-- Markup (Markdown) — no @markup Vim fallback group, so all need explicit defs
hi('@markup.heading',        { link = 'Title' })
hi('@markup.heading.1',      { fg = colors.blue, bold = true })
hi('@markup.heading.2',      { fg = colors.cyan, bold = true })
hi('@markup.heading.3',      { fg = colors.green, bold = true })
hi('@markup.heading.4',      { fg = colors.yellow, bold = true })
hi('@markup.heading.5',      { fg = colors.magenta, bold = true })
hi('@markup.heading.6',      { fg = colors.gray9, bold = true })
hi('@markup.strong',         { bold = true })
hi('@markup.italic',         { italic = true })
hi('@markup.strikethrough',  { strikethrough = true })
hi('@markup.underline',      { underline = true })
hi('@markup.raw',            { link = 'BaseString' })
hi('@markup.raw.block',      { link = 'BaseString' })
hi('@markup.link',           { link = 'BaseConstant' })
hi('@markup.link.label',     { link = 'BaseConstant' })
hi('@markup.link.url',       { link = 'BaseUrl' })
hi('@markup.list',           { link = 'BaseSpecial' })
hi('@markup.list.checked',   { link = 'BaseSuccess' })
hi('@markup.list.unchecked', { link = 'BaseDim' })
hi('@markup.quote',          { fg = colors.gray7, italic = true })
hi('@markup.math',           { link = 'BaseNumber' })

-- Tags (HTML/JSX/TSX)
hi('@tag',           { link = 'Tag' })
hi('@tag.builtin',   { fg = colors.blue, bold = true })
hi('@tag.attribute', { link = 'BaseType' })
hi('@tag.delimiter', { link = 'BaseDelimiter' })

-- Diff
hi('@diff.plus',  { link = 'BaseSuccess' })
hi('@diff.minus', { link = 'BaseError' })
hi('@diff.delta', { link = 'BaseWarn' })

-- Language-specific overrides
hi('@attribute.html',     { link = 'BaseType' })
hi('@tag.html',           { link = 'BaseKeyword' })
hi('@tag.builtin.html',   { fg = colors.blue, bold = true })
hi('@property.css',       { link = 'BaseConstant' })
hi('@property.scss',      { link = 'BaseConstant' })
hi('@tag.css',            { link = 'BaseKeyword' })
hi('@tag.scss',           { link = 'BaseKeyword' })
hi('@attribute.css',      { link = 'BaseType' })
hi('@attribute.scss',     { link = 'BaseType' })
hi('@property.json',      { link = 'BaseConstant' })
hi('@variable.member.json', { link = 'BaseConstant' })

-- =========================================
-- Plugin Highlights
-- =========================================

-- Indent Blankline
hi('IblIndent', { fg = colors.gray2 })
hi('IblScope',  { link = 'BaseBorder' })

-- Lazy.nvim
hi('LazyNormal',       { fg = colors.fg, bg = colors.gray1 })
hi('LazyH1',           { fg = colors.blue, bold = true })
hi('LazyButton',       { fg = colors.fg, bg = colors.gray3 })
hi('LazyButtonActive', { fg = colors.bg, bg = colors.blue })

-- mini.nvim
hi('MiniStatuslineNormal',         { link = 'StatusLine' })
hi('MiniStatuslineInactive',       { link = 'StatusLineNC' })
hi('MiniCompletionActiveParameter',{ link = 'LspSignatureActiveParameter' })
hi('MiniCursorword',               { link = 'LspReferenceText' })
hi('MiniCursorwordCurrent',        { link = 'LspReferenceWrite' })
hi('MiniIndentscopeSymbol',        { link = 'IblScope' })
-- Mason.nvim
hi('MasonHeader',              { fg = colors.bg, bg = colors.blue, bold = true })
hi('MasonHighlight',           { link = 'BaseKeyword' })
hi('MasonHighlightBlock',      { fg = colors.bg, bg = colors.blue })
hi('MasonHighlightBlockBold',  { fg = colors.bg, bg = colors.blue, bold = true })

-- CodeCompanion
hi('CodeCompanionChatInfo',       { link = 'BaseInfo' })
hi('CodeCompanionChatError',      { link = 'BaseError' })
hi('CodeCompanionChatWarn',       { link = 'BaseWarn' })
hi('CodeCompanionChatSubtext',    { link = 'BaseSubtext' })
hi('CodeCompanionChatHeader',     { fg = colors.chat_header, bold = true })
hi('CodeCompanionChatSeparator',  { link = 'BaseBorder' })
hi('CodeCompanionChatTokens',     { fg = colors.cyan, italic = true })
hi('CodeCompanionChatTool',       { link = 'BaseFunction' })
hi('CodeCompanionChatToolGroups', { link = 'BaseType' })
hi('CodeCompanionChatVariable',   { link = 'BaseIdentifier' })
hi('CodeCompanionVirtualText',    { link = 'BaseSubtext' })

-- Markview
hi('MarkviewPalette0', { fg = colors.fg, bg = colors.gray2 })
hi('MarkviewPalette0Fg', { fg = colors.fg })
hi('MarkviewPalette0Bg', { bg = colors.gray2 })
hi('MarkviewPalette0Sign', { fg = colors.fg, bg = colors.gray2 })

hi('MarkviewPalette1', { fg = colors.blue, bg = colors.gray2 })
hi('MarkviewPalette1Fg', { fg = colors.blue })
hi('MarkviewPalette1Bg', { bg = colors.gray2 })
hi('MarkviewPalette1Sign', { fg = colors.blue, bg = colors.gray2 })

hi('MarkviewPalette2', { fg = colors.green, bg = colors.gray2 })
hi('MarkviewPalette2Fg', { fg = colors.green })
hi('MarkviewPalette2Bg', { bg = colors.gray2 })
hi('MarkviewPalette2Sign', { fg = colors.green, bg = colors.gray2 })

hi('MarkviewPalette3', { fg = colors.yellow, bg = colors.gray2 })
hi('MarkviewPalette3Fg', { fg = colors.yellow })
hi('MarkviewPalette3Bg', { bg = colors.gray2 })
hi('MarkviewPalette3Sign', { fg = colors.yellow, bg = colors.gray2 })

hi('MarkviewPalette4', { fg = colors.magenta, bg = colors.gray2 })
hi('MarkviewPalette4Fg', { fg = colors.magenta })
hi('MarkviewPalette4Bg', { bg = colors.gray2 })
hi('MarkviewPalette4Sign', { fg = colors.magenta, bg = colors.gray2 })

hi('MarkviewPalette5', { fg = colors.cyan, bg = colors.gray2 })
hi('MarkviewPalette5Fg', { fg = colors.cyan })
hi('MarkviewPalette5Bg', { bg = colors.gray2 })
hi('MarkviewPalette5Sign', { fg = colors.cyan, bg = colors.gray2 })

hi('MarkviewPalette6', { fg = colors.orange, bg = colors.gray2 })
hi('MarkviewPalette6Fg', { fg = colors.orange })
hi('MarkviewPalette6Bg', { bg = colors.gray2 })
hi('MarkviewPalette6Sign', { fg = colors.orange, bg = colors.gray2 })

hi('MarkviewCode', { fg = colors.fg, bg = colors.gray1 })
hi('MarkviewCodeInfo', { fg = colors.gray7, bg = colors.bg })
hi('MarkviewCodeFg', { fg = colors.fg })
hi('MarkviewInlineCode', { fg = colors.green, bg = colors.bg })

-- Git Signs
hi('GitSignsAdd',    { link = 'BaseSuccess' })
hi('GitSignsChange', { link = 'BaseWarn' })
hi('GitSignsDelete', { link = 'BaseError' })

-- Snacks
hi('SnacksPickerDir',            { fg = colors.gray6 })
hi('SnacksPickerListCursorLine', { bg = colors.cursor_line })
hi('SnacksPickerMatch',          { fg = colors.blue, bold = true })
hi('SnacksPickerInput',          { link = 'Pmenu' })
hi('SnacksPickerInputBorder',    { link = 'FloatBorder' })
hi('SnacksPickerInputTitle',     { link = 'FloatTitle' })

-- Blink.cmp completion menu
hi('BlinkCmpMenu',              { link = 'NormalFloat' })
hi('BlinkCmpMenuBorder',        { link = 'FloatBorder' })
hi('BlinkCmpMenuSelection',     { link = 'PmenuSel' })
hi('BlinkCmpLabel',             { link = 'Pmenu' })
hi('BlinkCmpLabelMatch',        { fg = colors.blue, bold = true })
hi('BlinkCmpLabelDeprecated',   { fg = colors.gray7, strikethrough = true })
hi('BlinkCmpLabelDescription',  { link = 'BaseSubtext' })
hi('BlinkCmpKind',              { link = 'BaseFg' })
hi('BlinkCmpKindText',          { link = 'BaseString' })
hi('BlinkCmpKindMethod',        { link = 'BaseFunction' })
hi('BlinkCmpKindFunction',      { link = 'BaseFunction' })
hi('BlinkCmpKindConstructor',   { link = 'BaseType' })
hi('BlinkCmpKindField',         { link = 'BaseProperty' })
hi('BlinkCmpKindVariable',      { link = 'BaseIdentifier' })
hi('BlinkCmpKindClass',         { link = 'BaseType' })
hi('BlinkCmpKindInterface',     { link = 'BaseType' })
hi('BlinkCmpKindModule',        { link = 'BasePreProc' })
hi('BlinkCmpKindProperty',      { link = 'BaseProperty' })
hi('BlinkCmpKindUnit',          { link = 'BaseNumber' })
hi('BlinkCmpKindValue',         { link = 'BaseConstant' })
hi('BlinkCmpKindEnum',          { link = 'BaseType' })
hi('BlinkCmpKindKeyword',       { link = 'BaseKeyword' })
hi('BlinkCmpKindSnippet',       { link = 'BaseSpecial' })
hi('BlinkCmpKindColor',         { link = 'BaseSpecial' })
hi('BlinkCmpKindFile',          { link = 'BaseIdentifier' })
hi('BlinkCmpKindReference',     { link = 'BaseConstant' })
hi('BlinkCmpKindFolder',        { link = 'BaseIdentifier' })
hi('BlinkCmpKindEnumMember',    { link = 'BaseConstant' })
hi('BlinkCmpKindConstant',      { link = 'BaseConstant' })
hi('BlinkCmpKindStruct',        { link = 'BaseType' })
hi('BlinkCmpKindEvent',         { link = 'BaseSpecial' })
hi('BlinkCmpKindOperator',      { link = 'BaseOperator' })
hi('BlinkCmpKindTypeParameter', { link = 'BaseType' })
hi('BlinkCmpGhostText',         { link = 'BaseComment' })
hi('BlinkCmpDoc',               { link = 'NormalFloat' })
hi('BlinkCmpDocBorder',         { link = 'FloatBorder' })
hi('BlinkCmpSignatureHelp',     { link = 'NormalFloat' })
hi('BlinkCmpSignatureHelpActiveParameter', { fg = colors.orange, bold = true })

-- Telescope picker
hi('TelescopeNormal',        { link = 'NormalFloat' })
hi('TelescopeBorder',        { link = 'FloatBorder' })
hi('TelescopePromptNormal',  { link = 'NormalFloat' })
hi('TelescopePromptBorder',  { link = 'FloatBorder' })
hi('TelescopePromptTitle',   { link = 'FloatTitle' })
hi('TelescopePromptPrefix',  { link = 'BaseKeyword' })
hi('TelescopeResultsNormal', { link = 'NormalFloat' })
hi('TelescopeResultsBorder', { link = 'FloatBorder' })
hi('TelescopeResultsTitle',  { link = 'FloatTitle' })
hi('TelescopePreviewNormal', { link = 'NormalFloat' })
hi('TelescopePreviewBorder', { link = 'FloatBorder' })
hi('TelescopePreviewTitle',  { link = 'FloatTitle' })
hi('TelescopeSelection',     { link = 'PmenuSel' })
hi('TelescopeSelectionCaret',{ link = 'BaseKeyword' })
hi('TelescopeMultiSelection',{ link = 'BaseType' })
hi('TelescopeMatching',      { fg = colors.blue, bold = true })

-- Trouble.nvim
hi('TroubleNormal',         { link = 'NormalFloat' })
hi('TroubleText',           { link = 'BaseFg' })
hi('TroubleCount',          { link = 'BaseNumber' })
hi('TroubleSource',         { link = 'BaseSubtext' })
hi('TroubleSignError',      { link = 'DiagnosticError' })
hi('TroubleSignWarning',    { link = 'DiagnosticWarn' })
hi('TroubleSignInformation',{ link = 'DiagnosticInfo' })
hi('TroubleSignHint',       { link = 'DiagnosticHint' })
-- WhichKey
hi('WhichKey',          { link = 'BaseConstant' })
hi('WhichKeyGroup',     { link = 'BaseKeyword' })
hi('WhichKeyDesc',      { link = 'BaseFg' })
hi('WhichKeySeperator', { link = 'BaseDim' })
hi('WhichKeyFloat',     { link = 'NormalFloat' })
hi('WhichKeyBorder',    { link = 'FloatBorder' })

