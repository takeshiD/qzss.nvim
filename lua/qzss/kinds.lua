-- Semantic kinds, default labels, icon presets and highlight links.
local M = {}

-- Ordered list of every kind qzss produces.
M.list = {
  "Module", "Struct", "Enum", "EnumMember", "Trait", "Impl", "TraitImpl",
  "Function", "Method", "Constructor", "Field", "Property", "Constant",
  "Variable", "TypeAlias", "AssociatedType", "Class", "Interface", "Macro",
  "Object", "Array", "String", "Number", "Boolean", "Null", "Document",
}

-- Short kind labels shown at the end of a row (configurable).
M.labels = {
  Module = "mod", Struct = "struct", Enum = "enum", EnumMember = "variant",
  Trait = "trait", Impl = "impl", TraitImpl = "impl trait", Function = "fn",
  Method = "method", Constructor = "ctor", Field = "field", Property = "prop",
  Constant = "const", Variable = "var", TypeAlias = "type",
  AssociatedType = "assoc type", Class = "class", Interface = "interface",
  Macro = "macro", Object = "object", Array = "array", String = "string",
  Number = "number", Boolean = "bool", Null = "null", Document = "doc",
}

-- Icon presets. "unicode" (default) needs no Nerd Font; "ascii" is pure ASCII.
M.presets = {
  nerd = {
    Module = "󰏗", Struct = "󰙅", Enum = "", EnumMember = "", Trait = "",
    Impl = "󰡱", TraitImpl = "󰡱", Function = "󰊕", Method = "󰆧", Constructor = "",
    Field = "󰜢", Property = "", Constant = "󰏿", Variable = "󰀫", TypeAlias = "",
    AssociatedType = "", Class = "󰠱", Interface = "", Macro = "",
    Object = "󰅩", Array = "󰅪", String = "󰀬", Number = "󰎠", Boolean = "◩",
    Null = "󰟢", Document = "󰈙",
  },
  unicode = {
    Module = "▣", Struct = "◆", Enum = "⋄", EnumMember = "·", Trait = "◈",
    Impl = "⊂", TraitImpl = "⊃", Function = "ƒ", Method = "ⓜ", Constructor = "⊕",
    Field = "▪", Property = "▫", Constant = "π", Variable = "ν", TypeAlias = "≡",
    AssociatedType = "≔", Class = "©", Interface = "ⓘ", Macro = "!",
    Object = "{}", Array = "[]", String = "\"", Number = "#", Boolean = "◐",
    Null = "∅", Document = "§",
  },
  ascii = {
    Module = "M", Struct = "S", Enum = "E", EnumMember = "e", Trait = "T",
    Impl = "I", TraitImpl = "I", Function = "f", Method = "m", Constructor = "c",
    Field = ".", Property = ".", Constant = "K", Variable = "v", TypeAlias = "=",
    AssociatedType = "=", Class = "C", Interface = "i", Macro = "!",
    Object = "{", Array = "[", String = "\"", Number = "#", Boolean = "b",
    Null = "0", Document = "D",
  },
}

-- Fold markers per preset: { expanded, collapsed, leaf }.
M.markers = {
  nerd = { "", "", " " },
  unicode = { "▾", "▸", " " },
  ascii = { "-", "+", " " },
}

-- Default highlight links. Classic groups keep the colors in harmony with
-- whatever colorscheme is active; every group can be overridden.
M.hl_links = {
  Module = "Include", Struct = "Structure", Enum = "Type", EnumMember = "Constant",
  Trait = "Special", Impl = "Statement", TraitImpl = "Statement",
  Function = "Function", Method = "Function", Constructor = "Special",
  Field = "Identifier", Property = "Identifier", Constant = "Constant",
  Variable = "Identifier", TypeAlias = "Typedef", AssociatedType = "Typedef",
  Class = "Type", Interface = "Structure", Macro = "Macro",
  Object = "Structure", Array = "Special", String = "String", Number = "Number",
  Boolean = "Boolean", Null = "Comment", Document = "Title",
}

-- Float surface groups: the whole float (rows, empty area, border, title,
-- footer) is drawn with these, so one override restyles it.
M.float_links = {
  Float = "NormalFloat", FloatBorder = "FloatBorder",
  FloatTitle = "FloatTitle", FloatFooter = "FloatFooter",
}

-- winhighlight of a float window (see M.float_links).
M.float_winhighlight = table.concat({
  "Normal:QzssFloat", "NormalFloat:QzssFloat", "EndOfBuffer:QzssFloat",
  "FloatBorder:QzssFloatBorder", "FloatTitle:QzssFloatTitle",
  "FloatFooter:QzssFloatFooter",
  -- the winbar (title of a borderless float) does not inherit the window
  -- background, so it uses the surface group itself
  "WinBar:QzssFloat", "WinBarNC:QzssFloat",
}, ",")

---------------------------------------------------------------- float edge

-- A border counts as visible from this WCAG contrast ratio on, and a derived
-- border is mixed until it reaches EDGE_TARGET.
local EDGE_MIN, EDGE_TARGET = 2, 3

local function rgb(c)
  return math.floor(c / 65536) % 256, math.floor(c / 256) % 256, c % 256
end

local function luminance(c)
  local function lin(v)
    v = v / 255
    return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
  end
  local r, g, b = rgb(c)
  return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
end

--- WCAG contrast ratio (1..21) of two 0xRRGGBB colors.
function M.contrast(a, b)
  local la, lb = luminance(a), luminance(b)
  if la < lb then
    la, lb = lb, la
  end
  return (la + 0.05) / (lb + 0.05)
end

--- Mix `t` (0..1) of color `a` into color `b`.
function M.blend(a, b, t)
  local ar, ag, ab = rgb(a)
  local br, bg, bb = rgb(b)
  local function mix(x, y)
    return math.floor(y + (x - y) * t + 0.5)
  end
  return mix(ar, br) * 65536 + mix(ag, bg) * 256 + mix(ab, bb)
end

--- Pure edge check. Colors are 0xRRGGBB numbers:
---   border_fg / border_bg  the colorscheme's FloatBorder (either may be nil)
---   float_bg, editor_bg    the surfaces on both sides of the border
---   fg                     the text color to derive from
--- Returns nil when the border already separates the float from the editor:
--- the line is visible on its own cell, or the border cell is a band that
--- stands out from the editor. Otherwise returns a border color: `fg` mixed
--- into the border cell background, as little as needed to reach EDGE_TARGET.
function M.float_edge(border_fg, border_bg, float_bg, editor_bg, fg)
  local cell = border_bg or float_bg
  local line = border_fg or fg
  if M.contrast(line, cell) >= EDGE_MIN or M.contrast(cell, editor_bg) >= EDGE_MIN then
    return nil
  end
  for t = 0.3, 0.95, 0.05 do
    local c = M.blend(fg, cell, t)
    if M.contrast(c, cell) >= EDGE_TARGET then
      return c
    end
  end
  return fg
end

-- last border spec qzss derived, to tell it from a group the user defined
local derived_border

-- QzssFloatBorder follows the colorscheme's FloatBorder unless that border
-- would be invisible; then a visible color is derived from the scheme's own
-- colors. Runs once per setup() / :colorscheme, never per render.
local function setup_float_border(overrides)
  local name = "QzssFloatBorder"
  local cur = vim.api.nvim_get_hl(0, { name = name })
  local ours = vim.tbl_isempty(cur) or cur.default or cur.link == "FloatBorder"
    or (derived_border ~= nil and cur.fg == derived_border.fg and cur.bg == derived_border.bg)
  if overrides.FloatBorder ~= nil or overrides[name] ~= nil or not ours then
    return -- set by the user (highlights option, :highlight) or the colorscheme
  end
  local function hl(n)
    return vim.api.nvim_get_hl(0, { name = n, link = false })
  end
  local dark = vim.o.background ~= "light"
  local normal, float, border = hl("Normal"), hl("QzssFloat"), hl("FloatBorder")
  local editor_bg = normal.bg or float.bg or (dark and 0x000000 or 0xffffff)
  local float_bg = float.bg or editor_bg
  local fg = float.fg or normal.fg or (dark and 0xffffff or 0x000000)
  local edge = M.float_edge(border.fg, border.bg, float_bg, editor_bg, fg)
  if edge then
    derived_border = { fg = edge, bg = border.bg, ctermfg = border.ctermfg, ctermbg = border.ctermbg }
    vim.api.nvim_set_hl(0, name, derived_border)
  else
    derived_border = nil
    vim.api.nvim_set_hl(0, name, { link = "FloatBorder" })
  end
end

function M.setup_highlights(overrides)
  local set = function(name, spec)
    if type(spec) == "string" then
      spec = { link = spec }
    end
    spec = vim.tbl_extend("force", { default = true }, spec)
    vim.api.nvim_set_hl(0, name, spec)
  end
  for kind, link in pairs(M.hl_links) do
    set("Qzss" .. kind, link)
  end
  set("QzssDetail", "Comment")
  -- Kind labels use the colorscheme's Comment color (readable in practically
  -- every theme, unlike NonText) in italics so they do not blend into the
  -- detail text. Re-derived on :colorscheme; override with highlights.KindLabel.
  local comment = vim.api.nvim_get_hl(0, { name = "Comment", link = false })
  if comment.fg or comment.ctermfg then
    set("QzssKindLabel", { fg = comment.fg, ctermfg = comment.ctermfg, italic = true })
  else
    set("QzssKindLabel", "Comment")
  end
  set("QzssFold", "Special")
  set("QzssFoldCount", "Comment")
  set("QzssKeyword", "Keyword")
  set("QzssTraitName", "Special")
  set("QzssSelfType", "Type")
  set("QzssCurrent", "CursorLine")
  set("QzssMessage", "WarningMsg")
  for name, link in pairs(M.float_links) do
    set("Qzss" .. name, link)
  end
  -- user overrides are applied without `default` so they win
  for name, spec in pairs(overrides or {}) do
    local group = name:match("^Qzss") and name or ("Qzss" .. name)
    if type(spec) == "string" then
      spec = { link = spec }
    end
    vim.api.nvim_set_hl(0, group, spec)
  end
  -- after the overrides: the edge is measured against the user's QzssFloat,
  -- and a QzssFloatBorder the user set is left alone
  setup_float_border(overrides or {})
end

return M
