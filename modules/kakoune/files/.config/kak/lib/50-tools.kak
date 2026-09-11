# ── Git ───────────────────────────────────────────────────────────────────────

# Change markers in the gutter, kept in sync on write and reload.
define-command -hidden git-diff-refresh %{ evaluate-commands %sh{
    [ -n "$kak_opt_git_branch" ] && echo 'try %{ git update-diff }'
}}
hook global BufOpenFile  .* %{ try %{ git show-diff } }
hook global BufWritePost .* git-diff-refresh
hook global BufReload    .* git-diff-refresh

declare-user-mode git
map global git s ': git status<ret>'      -docstring 'status'
map global git d ': git diff<ret>'        -docstring 'diff'
map global git l ': git log<ret>'         -docstring 'log'
map global git b ': git blame<ret>'       -docstring 'toggle blame annotations'
map global git B ': git blame-jump<ret>'  -docstring 'jump to the commit that added this line'
map global git a ': git add<ret>'         -docstring 'add current file'
map global git c ': git commit<ret>'      -docstring 'commit'
map global git n ': git next-hunk<ret>'   -docstring 'next hunk'
map global git p ': git prev-hunk<ret>'   -docstring 'previous hunk'
map global git r ': git show-diff<ret>'   -docstring 'refresh gutter diff'

# ── fzf ───────────────────────────────────────────────────────────────────────
# The bundled fzf addons shell out to the `terminal` command, so they need a
# windowing module (tmux, or a Wayland compositor helper) to be available.

# fzf's options are declared inside its modules, which are loaded lazily on
# first use — so configure them from ModuleLoaded hooks, not at startup.
hook global ModuleLoaded fzf %{
    set-option global fzf_preview true
    set-option global fzf_default_opts '--cycle --border --info=inline'
}
hook global ModuleLoaded fzf-file %{
    set-option global fzf_file_command 'fd --type f --follow --hidden --exclude .git'
}
hook global ModuleLoaded fzf-grep %{
    set-option global fzf_grep_command 'rg'
}

# ── Toggles ───────────────────────────────────────────────────────────────────

declare-user-mode toggle

declare-option -hidden bool relative_numbers true

define-command -hidden toggle-line-numbers %{ evaluate-commands %sh{
    if [ "$kak_opt_relative_numbers" = true ]; then
        echo 'set-option global relative_numbers false'
        echo 'add-highlighter -override global/number-lines number-lines -hlcursor -separator " │ " -min-digits 3'
    else
        echo 'set-option global relative_numbers true'
        echo 'add-highlighter -override global/number-lines number-lines -relative -hlcursor -separator " │ " -min-digits 3'
    fi
}}

define-command -hidden toggle-whitespaces %{
    try %{
        remove-highlighter global/whitespaces
    } catch %{
        add-highlighter global/whitespaces show-whitespaces -tab '→' -tabpad ' ' -spc ' ' -lf ' ' -nbsp '␣'
    }
}

define-command -hidden toggle-wrap %{
    try %{
        remove-highlighter window/wrap
    } catch %{
        add-highlighter window/wrap wrap -word -indent
    }
}

define-command -hidden toggle-format-on-save %{ evaluate-commands %sh{
    if [ "$kak_opt_format_on_save" = true ]; then
        echo 'set-option window format_on_save false'
    else
        echo 'set-option window format_on_save true'
    fi
    echo 'echo format_on_save is now %opt{format_on_save}'
}}

map global toggle w ': toggle-wrap<ret>'            -docstring 'soft wrap'
map global toggle s ': toggle-whitespaces<ret>'     -docstring 'whitespace symbols'
map global toggle n ': toggle-line-numbers<ret>'    -docstring 'relative / absolute line numbers'
map global toggle f ': toggle-format-on-save<ret>'  -docstring 'format on save'
map global toggle i ': lsp-inlay-hints-enable window<ret>'        -docstring 'inlay hints on'
map global toggle I ': lsp-inlay-hints-disable window<ret>'       -docstring 'inlay hints off'
map global toggle d ': lsp-inlay-diagnostics-enable window<ret>'  -docstring 'inlay diagnostics on'
map global toggle D ': lsp-inlay-diagnostics-disable window<ret>' -docstring 'inlay diagnostics off'
