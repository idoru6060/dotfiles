# ── Colours ───────────────────────────────────────────────────────────────────

colorscheme gruvbox-dark

# Faces added on top of the scheme. Kept here so swapping colorscheme only
# means editing the line above plus these three.
set-face global TrailingWhitespace default,rgb:5a2d2d
set-face global ColorColumn        default,rgb:32302f
set-face global Todo               rgb:fabd2f+b

# ── Terminal ──────────────────────────────────────────────────────────────────

set-option global ui_options \
    terminal_assistant=none \
    terminal_synchronized=true \
    terminal_set_title=true \
    terminal_padding_char=╎

# ── Gutter & structure ────────────────────────────────────────────────────────

# Relative numbers make <count>j / <count>k cheap; -hlcursor keeps the absolute
# line visible on the cursor row.
add-highlighter global/number-lines number-lines -relative -hlcursor -separator ' │ ' -min-digits 3
add-highlighter global/matching     show-matching

# Tabs and non-breaking spaces only. Spaces and line feeds stay invisible —
# the point is spotting a tab in a Python file, not decorating every space.
add-highlighter global/whitespaces show-whitespaces -tab '→' -tabpad ' ' -spc ' ' -lf ' ' -nbsp '␣'

add-highlighter global/trailing-ws regex '\h+$' 0:TrailingWhitespace
add-highlighter global/todo        regex '\b(TODO|FIXME|XXX|HACK|NOTE|BUG)\b' 0:Todo

# Soft wrap is for prose, not code — in code it breaks column alignment and
# makes <count>j lie. Toggle per-window with <space>tw.
hook global WinSetOption filetype=(markdown|asciidoc|mail|text|git-commit) %{
    add-highlighter -override window/wrap wrap -word -indent
}

# ── Modeline ──────────────────────────────────────────────────────────────────

# Cached so the modeline never shells out on redraw.
declare-option -docstring "git branch of the current buffer (cached)" str git_branch

define-command -hidden git-branch-update %{
    evaluate-commands %sh{
        branch=''
        case "$kak_buffile" in
            /*) branch=$(cd "${kak_buffile%/*}" 2>/dev/null &&
                         git rev-parse --abbrev-ref HEAD 2>/dev/null) ;;
        esac
        printf 'set-option buffer git_branch %%{%s}\n' "${branch:+ $branch}"
    }
}
hook global BufOpenFile  .* git-branch-update
hook global BufWritePost .* git-branch-update
hook global FocusIn      .* git-branch-update

set-option global modelinefmt '%val{bufname} %opt{filetype}%opt{git_branch} │ %val{cursor_line}:%val{cursor_char_column} │ {{context_info}} {{mode_info}}'
