# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

<!-- The schema allows only web/ios/android/adaptive. The real surface is a
     Neovim terminal UI (text cells); see Operating Context. -->

## Users

Primary: people who use aerial.nvim today and would switch. They already know
what an outline plugin does, have an existing config and muscle memory, and
compare qzss against aerial on first open.

Their job: while reading or editing code, see the structure of the current
file, tell symbols apart at a glance, and jump to one, without leaving the
editor or losing their place.

## Product Purpose

qzss.nvim is a semantic code outline for Neovim, shown as a sidebar or a
floating window, with a Lua API that gives other plugins the same symbols
without opening any UI.

It exists because general-purpose outlines made some structures hard to read:
Rust `impl` blocks (trait vs self type, generics, `where` bounds), TypeScript
`class` / `interface` / `type` looking alike, JSON/YAML missing array indexes
and scalar values, and folded nodes losing their kind.

Success: an aerial user installs it, gets a better-looking and more readable
outline with no configuration, and can change any single behaviour with one
short setting.

## Positioning

Simple but functional. It aims to exceed aerial.nvim on two axes:

- **Extensibility**, delivered through the public Lua API and callbacks
  (symbols, current symbol, jump, fold, filter, events; `format_name`,
  `format_detail`, `get_icon`, `filter`). Integrations are a few lines of user
  code on top of that API, and the core stays small.
- **Beauty** of the outline itself.

Differentiating mechanism today: the Tree-sitter syntax tree is the authority
for structure and signatures, with LSP `DocumentSymbol` merged in. This is what
keeps Rust impls, generics and data-file values intact.

## Operating Context

- Runs inside Neovim 0.11+ in a terminal: a grid of text cells, monospace,
  keyboard-driven. No Nerd Font is required.
- Colours come from the user's colorscheme through highlight groups; qzss
  does not own a palette. It must look right across dark and light schemes.
- Used next to source code: a sidebar split, or a float over the code.
- Configured in Lua (`require("qzss").setup({...})`), usually through a plugin
  manager such as lazy.nvim. `setup()` is optional.
- Users compare it with aerial.nvim and wire it into pickers, statuslines and
  keymaps.

## Capabilities and Constraints

Confirmed:

- Tree-sitter extraction for Rust, TypeScript, TSX, JSON/JSONC and YAML.
  Other filetypes use an attached language server.
- Sidebar and float layouts, one outline per tab page, switchable while open
  with cursor row, folds and filter kept.
- Folded rows keep marker, icon, name, signature, kind and a hidden count.
- Exact jumps, including multibyte text and LSP UTF-16/UTF-32 offsets.
- Stable Lua API (`api_version = 1`) with a compatibility policy.
- No runtime Lua dependencies.

Known gaps (observed on 2026-12-24, not yet decided how to fix):

- The float sets no highlight groups of its own, so its border and background
  depend entirely on the colorscheme. In cyberdream the float has no visible
  edge; in onedark the area below the last row has a different background.
- The float has a fixed size and does not shrink to its content.

Undecided:

- Language breadth. aerial switchers expect many languages; qzss currently
  goes deep on five and relies on LSP for the rest. Whether users or other
  plugins can register extractors is not decided.
- Bundled integrations (Telescope, Snacks, fzf-lua, lualine). Currently none,
  by design; the README says qzss is not a drop-in replacement for aerial.
  This conflicts with the switcher audience and is open.
- Whether row and frame parts become swappable components.

## Brand Commitments

- Name: qzss.nvim. Commands use the `Qzss` prefix, highlight groups `Qzss<Kind>`.
- Independent implementation; contains no aerial.nvim code (credited as a
  design influence).
- MIT licence.

## Evidence on Hand

- README screenshots, real PTY captures: `docs/images/terminal-*.png` with the
  raw screen JSON next to each.
- API reference `docs/api.md`, help file `doc/qzss.txt`; every documented
  example is executed by `tests/docs_examples.lua`.
- Acceptance records: `docs/acceptance-evidence.md`,
  `docs/float-api-acceptance.md`.
- aerial.nvim study: `docs/upstream-research.md`.
- Fixtures used for all captures: `tests/fixtures/`.

Not on hand, do not fabricate: performance benchmarks, any measured comparison
with aerial.nvim, user testimonials, adoption numbers.

## Product Principles

1. **One feature, one line.** Each thing a user wants to change is one short
   setting. Defaults work with no `setup()` call.
2. **Fast in use.** Opening, refreshing and rendering must feel instant.
   Configuration brevity and runtime speed carry equal weight.
3. **Simple core, extension through the API.** New capabilities are exposed as
   API and callbacks before they are added as built-in features.
4. **Beautiful by default, in any colorscheme.** The outline should look
   finished without tuning, and follow the user's colours.
5. **Readable structure first.** Kinds stay distinguishable and context is
   never dropped, including when folded.
