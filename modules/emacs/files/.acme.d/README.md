# acme.d — acme(1), inside Emacs

An Emacs configuration that tries to *be* Rob Pike's acme rather than an IDE.
Three-button mouse language, window tags, columns, `+Errors` windows, the sam
command language behind `Edit`, and `win` shell windows.

No packages. No MELPA. No network. Nine files of Emacs Lisp and nothing else.

    aemacs                 # or: emacs --init-directory=~/.acme.d

Your existing `~/.emacs.d` is never touched.

## The mouse is the interface

| | |
|---|---|
| **B1** | select |
| **B2** | execute the indicated text |
| **B3** | look: open a file, jump to an address, or search |

Chords — press and *hold* the first button:

| | |
|---|---|
| 1 then 2 | Cut |
| 1 then 3 | Paste |
| 1 then 2 then 3 | Snarf (copy; leaves the file undirtied) |
| 2 then 1 | append the last B1 selection as a final argument |

Shift-B3 searches backward. If you're on a laptop: **Ctrl-B1 = B2**, **Alt-B1 = B3**.

Sweep with B2/B3 to indicate several words; a bare *click* expands to the
largest run of filename characters under it, exactly as acme(1) describes.

## Tags

Every window has a tag — the pale blue header line:

    ■ /home/winter/x.c  Del Snarf Undo Put Get | Look Edit ,x/foo/d

Left of the bar acme maintains; right of the bar is yours. **B1 on the tag**
edits your half; **B2** on a word executes it; **B2 right of the bar** runs the
whole of your text. `■` means the window is dirty, `□` clean.

The square at the far left is acme's **layout box**. Click it to grow the
window: B1 a little, B2 as much as it can while leaving the other tags visible,
B3 takes over the column.

(Real acme lets you sweep inside the tag. Emacs header lines can't be swept, so
"B2 right of the bar runs all of it" is the compromise. `C-c t` edits the tag
from the keyboard.)

## Executing

B2 on a capitalised word runs a built-in:

    Del Delete Delcol New Newcol Zerox Sort
    Put Putall Get Undo Redo Cut Snarf Paste
    Look Edit Send Exit Dump Load ID Indent Tab Font Kill
    Win Guide Hl

Anything else is a shell command, run by **rc(1)** in the window's directory,
with output going to that directory's `+Errors` window. `$%`, `$samfile`,
`$winid` and `$acmeaddr` are set, as in acme.

Prefixes act on the selection:

    |cmd    pipe the selection through cmd, replace it
    <cmd    replace the selection with cmd's output
    >cmd    send the selection to cmd, output to +Errors

`Hl` toggles syntax highlighting, which is off — acme has none. `Font` flips
the window between Go Mono and proportional Go.

## Edit — the sam language

`Edit` runs a sam(1) program on the window's body. Implemented:

    addresses   .  $  0  N  #N  /re/  ?re?  ,  a,b  a;b  +N  -N  +/re/  -/re/
    commands    p d a i c s m t = x y g v { } | < > w u

Regular expressions are POSIX ERE, as in sam — `(a|b)+`, not `\(a\|b\)+`.
Backreferences in replacements are `\0`–`\9`.

    Edit ,x/[ \t]+$/d          strip trailing whitespace
    Edit ,s/foo/bar/g          global substitute
    Edit /func main/+1,/^}/p   print a function body to +Errors
    Edit ,x/^/ i/> /           quote every line

Prepare a long program in a scratch window, put `Edit` in the tag of the window
you want to change, and use the 2-1 chord — exactly as acme(1) suggests.

Verified against the real `sam` binary in plan9port for address semantics
(`$` is end-of-file, not the last line; `/a/;/b/` spans from match to match).

## Button 3, in order

1. `:addr` — a sam address in this window
2. a URL, or `printf(3)` → the man page
3. `<stdio.h>` → searched for in `acme-include-dirs`
4. `file`, `file:27`, `file:/regexp/` → opened, address evaluated
5. anything else → literal, case-sensitive search in this body, wrapping

Trailing `:` and `,` are stripped first, so B3 on `acme.c:127:` in a compiler
diagnostic does the right thing.

## Columns

Windows live in columns. `Newcol` adds one on the right, `Delcol` removes one,
`New` opens a window in the current column, `Sort` orders a column by name,
`Zerox` gives you a second window on the same text. New buffers always appear
in the current column, below the tallest window there.

## Keyboard

Emacs' own bindings still work. Added:

| | |
|---|---|
| `Esc` | select the text typed since the last mouse action (with a selection: Cut) |
| `C-c c` | execute (type a command) |
| `C-c l` | look |
| `C-c e` | Edit |
| `C-c t` | edit this window's tag |
| `C-c n` / `C-c C-n` | New / Newcol |
| `C-c d` | Del |
| `C-c w` | Win |
| `C-c g` | Guide |

## Layout

    ~/.acme.d/
      early-init.el     chrome off before the first frame
      init.el           defaults, plan9 environment, startup layout
      guide             your command palette (edit it freely)
      var/              backups, autosaves, custom.el
      lisp/
        acme-theme.el   the palette from acme.c, and Font
        acme-col.el     columns and window placement
        acme-mouse.el   B1/B2/B3, chords, expansion, Esc
        acme-exec.el    built-ins, <|>, rc, +Errors, Dump/Load
        acme-look.el    button 3 plumbing
        acme-edit.el    the sam interpreter
        acme-tag.el     tags as header lines
        acme-win.el     win(1) windows
        acme.el         the global mode

## Knobs

In `init.el` or `M-x customize-group RET acme`:

    acme-default-proportional   t → bodies start in proportional Go, as real
                                acme does.  Off by default because code.
    acme-shell                  defaults to plan9port's rc
    acme-use-plumber            t → try plumb(1) before falling back to search
    acme-font-height            110
    acme-include-dirs           for <foo.h>

## Notes

`Hl` cannot turn font-lock *on* in a buffer whose major mode provides no
`font-lock-defaults` (fundamental-mode, `+Errors`); it says so rather than
lying.

`Win` runs `rc -i`. Under a pipe rc prints its `%` prompt after the output
rather than before, so the first line of a win window looks prompt-less. That's
rc, not this.

Only the `.el` sources are installed — no `.elc`. Emacs' native compiler picks
them up on load, and a stale `.elc` after you edit a file is a trap.

## Colours

Straight out of `acme.c`:

| | |
|---|---|
| body | `#FFFFEA` |
| body selection | `#EEEE9E` |
| tag | `#EAFFFF` |
| tag selection | `#9EEEEE` |
| border | `#8888CC` |
