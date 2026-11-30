# VHS tape - a guided tour of anivim (modules/aspects/developement/editors/_anivim),
# styled with the live stylix theme: the Ryoku Bone base16 scheme andromeda
# uses (modules/aspects/stylix/_files/ryoku-bone.yaml) and stylix's
# monospace font (JetBrainsMono Nerd Font Mono).
#
# Run from the repository root:
#   vhs tapes/anivim.tape
#
# Everything is edited inside tapes/anivim-demo/ (small py/ts/json/lua/nix/md
# fixtures). anivim autosaves, so the tape resets that directory with
# `git checkout` before and after recording; commit the fixtures first.
#
# Keys worth knowing while reading this script - anivim swaps the movement
# keys to a thumb-down layout (core/keys.lua):  s/n/m/t = left/down/up/right
# (h/j/k/l are the swapped-in originals; j/k also double as search-next/mark).
# <leader> is Space.

Output tapes/anivim.gif
# Output tapes/anivim.mp4   # swap in for a smaller, crisper video instead

Require anivim
Require git

Set Shell "fish"
Set FontFamily "JetBrainsMono Nerd Font Mono"
Set FontSize 18
Set Width 1600
Set Height 900
Set Padding 20
Set BorderRadius 10
Set TypingSpeed 70ms
# base16 -> ANSI the way stylix maps it: base00 black, base08 red, base0B green,
# base0A yellow, base0D blue, base0E magenta, base0C cyan, base05 white,
# base03 bright black, base07 bright white; selection = base02.
# Hardcoded (VHS themes can't read the yaml) - keep in sync with ryoku-bone.yaml.
Set Theme {"name": "Ryoku Bone", "black": "#0b0a09", "red": "#e0563b", "green": "#abbaa0", "yellow": "#d3bfa3", "blue": "#c8d0e4", "magenta": "#d2c5db", "cyan": "#9bb8b3", "white": "#e4ddd0", "brightBlack": "#6f675d", "brightRed": "#e0563b", "brightGreen": "#abbaa0", "brightYellow": "#d3bfa3", "brightBlue": "#c8d0e4", "brightMagenta": "#d2c5db", "brightCyan": "#9bb8b3", "brightWhite": "#f7f2e8", "background": "#0b0a09", "foreground": "#e4ddd0", "cursor": "#e4ddd0", "selection": "#2b2721"}

# ---------------------------------------------------------------- setup
Hide
Type "rm -f ~/.local/state/anivim/swap/*anivim-demo*; git checkout -- tapes/anivim-demo 2>/dev/null; clear"
Enter
Show

# ------------------------------------------------- 1. start in this directory
Type "anivim"
Enter
Sleep 2.5s

# ------------------------------------------------- 2. the file picker (mini.pick)
# The dashboard (mini.starter) filters as you type; "find" leaves Find File
# (first match) and Find Word.
Type "find"
Sleep 800ms
Enter
Sleep 1.5s

# Fuzzy-match across the whole repo, then narrow down and open one.
Type "demo"
Sleep 1.5s
Ctrl+n
Sleep 400ms
Ctrl+n
Sleep 400ms
Ctrl+p
Sleep 400ms
Type "/py"
Sleep 1.2s
Enter

# ------------------------------------------------- 3. LSP: pyright
Sleep 5s
# Hover docs on the `greet()` call, then jump to its definition.
Type ":18"
Enter
Type "/greet()"
Enter
Sleep 600ms
Type "K"
Sleep 2.5s
Escape
Type "gd"
Sleep 1.5s
Enter
Sleep 1s

# <leader>ls: document symbols, fuzzy-filtered (breadcrumbs follow the cursor).
Type " ls"
Sleep 1.5s
Type "main"
Sleep 1.2s
Enter
Sleep 1s

# gr: every reference to `greet`, in mini.pick.
Type ":11"
Enter
Type "^ww"
Type "gr"
Sleep 2s
Enter
Sleep 1s

# <leader>rn: rename a symbol everywhere it's used.
Type " rn"
Sleep 1s
Ctrl+u
Type "say_hello"
Sleep 600ms
Enter
Sleep 2s

# Diagnostics appear as you type: give greet() an argument it doesn't take.
Type ":18"
Enter
Type "/say_hello()/e"
Enter
Type "i"
Type '"oops"'
Escape
Sleep 3s
Type "u"
Sleep 1.5s

# Completion (blink.cmp).
Type "o"
Type "greeter."
Sleep 2.5s
Escape
Type "u"
Sleep 800ms

# Zen mode: centred, everything but the current block dimmed.
Type " ze"
Sleep 3s
Type " ze"
Sleep 1s

# ------------------------------------------------- 4. tabs, one filetype each (every one with its own LSP)
# which-key style popup (mini.clue): tap Space and wait.
Type " "
Sleep 2s
Escape

# New tab -> picker -> JSON. jsonls flags a trailing comma immediately.
Type " tn"
Sleep 800ms
Type " ff"
Sleep 1s
Type "demo/json"
Sleep 1s
Enter
Sleep 4s
Type ":8"
Enter
Type "A,"
Escape
Sleep 3s
Type "u"
Sleep 1.5s

# TypeScript: ts_ls hover with inlay hints for parameter and type names.
Type " tn"
Sleep 800ms
Type " ff"
Sleep 800ms
Type "demo/todos"
Sleep 800ms
Enter
Sleep 5s
Type ":8"
Enter
Type "/toggle"
Enter
Type "K"
Sleep 3s
Escape

# Lua: lua_ls hover, then comment toggle, surround and line moves.
Type " tn"
Sleep 800ms
Type " ff"
Sleep 800ms
Type "demo/calc"
Sleep 800ms
Enter
Sleep 5s
Type ":13"
Enter
Type "/M.add"
Enter
Type "K"
Sleep 3s
Escape
# Highlighted HACK/TODO/FIXME comments (mini.hipatterns).
Type "/HACK"
Enter
Sleep 1.5s
# Comment a line out with gcc, then undo.
Type ":13"
Enter
Type "gcc"
Sleep 1.2s
Type "u"
Sleep 600ms
# Surround the word "naive" with quotes (gsa + iw + "), then undo.
Type "/naive"
Enter
Type "gsaiw"
Type '"'
Sleep 1.2s
Type "u"
Sleep 600ms
# Drag the comment line down with Alt + the thumb-down key.
Type "/HACK"
Enter
Alt+n
Sleep 600ms
Alt+n
Sleep 1.2s

# A vertical split with Markdown beside it; hop between the windows.
Type " vs"
Sleep 1s
Type " ff"
Sleep 800ms
Type "demo/NOTES"
Sleep 800ms
Enter
Sleep 2s
Ctrl+W
Type "h"
Sleep 1s
Ctrl+W
Type "l"
Sleep 1s

# Nix: nixd hover shows the package description straight from nixpkgs.
Type " tn"
Sleep 800ms
Type " ff"
Sleep 800ms
Type "demo/packages"
Sleep 800ms
Enter
Sleep 8s
Type "/ripgrep"
Enter
Type "K"
Sleep 3.5s
Escape

# Cycle through the tabs (ends back on the Lua + Markdown tab).
Type "gT"
Sleep 1s
Type "gT"
Sleep 1s
Type "gT"
Sleep 1s
Type "gt"
Sleep 1s
Type "gt"
Sleep 1s

# ------------------------------------------------- 5. more pickers
# Open buffers.
# <leader>fb is also a prefix of <leader>fbm, and mini.clue waits for the next
# key instead of timing out, so <CR> runs the current mapping.
Type " fb"
Sleep 800ms
Enter
Sleep 1.5s
Escape
# Live grep across the repo.
Type " fg"
Sleep 800ms
Enter
Sleep 800ms
Type "HACK: nai[v]e"
Sleep 2s
Enter
Sleep 1.5s
# Live-preview colorschemes.
Type " ccs"
Sleep 1.5s
Ctrl+n
Sleep 800ms
Ctrl+n
Sleep 800ms
Escape
Sleep 800ms

# ------------------------------------------------- 6. extras
# File explorer (mini.files) - Miller columns, edits are real file ops.
Type "-"
Sleep 1.5s
Type "nnn"
Sleep 1.5s
Type "q"
Sleep 600ms
# Minimap sidebar.
Type " mm"
Sleep 2.5s
Type " mm"
Sleep 800ms

# ------------------------------------------------- teardown
Type ":qa!"
Enter
Sleep 800ms
Hide
Type "git checkout -- tapes/anivim-demo 2>/dev/null; clear"
Enter
Show
Sleep 500ms
