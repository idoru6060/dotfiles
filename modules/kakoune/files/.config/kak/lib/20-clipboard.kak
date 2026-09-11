# ── Wayland clipboard ─────────────────────────────────────────────────────────
#
# Newline semantics, measured rather than assumed:
#   wl-copy        passes input through byte-for-byte  → use it plain
#   wl-copy -n     strips a trailing newline           → would break line yanks
#   wl-paste       appends a newline                   → never use it plain
#   wl-paste -n    passes through byte-for-byte        → always use -n

# `"` is a *list* register — one entry per selection. $kak_reg_dquote flattens
# it with spaces, which silently corrupts multi-cursor yanks. The quoted form
# round-trips through `set --` so the entries can be rejoined properly.
#
# Entries are separated by a newline only when the previous one didn't already
# end in one: whole-line selections (%<a-s>) concatenate as-is, word or search
# selections get one per line.
define-command -hidden -params 0..1 clipboard-push %{ nop %sh{
    target=$1                             # capture before `set --` clobbers $1
    eval "set -- $kak_quoted_reg_dquote"
    {
        nl='
'
        pending=''
        for sel; do
            printf '%s%s' "$pending" "$sel"
            case "$sel" in
                *"$nl") pending='' ;;
                *)      pending=$nl ;;
            esac
        done
    } | wl-copy $target --type text/plain >/dev/null 2>&1
}}

# execute-keys does not fire NormalKey hooks, and -save-regs '' stops Kakoune
# restoring `"` afterwards, so the push has to be explicit here.
define-command -hidden clipboard-yank %{
    execute-keys -save-regs '' y
    clipboard-push
}

evaluate-commands %sh{
    command -v wl-copy >/dev/null 2>&1 || {
        echo 'echo -debug "clipboard: wl-copy not found; clipboard hooks disabled"'
        exit 0
    }
    # Yanks reach the system clipboard; yanks *and* deletes reach the primary
    # selection (middle-click), which is cheap and never surprises you.
    # To mirror deletes and changes into the clipboard too, change the first
    # hook's filter to y|d|c.
    echo 'hook -group clipboard global NormalKey y     clipboard-push'
    echo 'hook -group clipboard global NormalKey y|d|c %{ clipboard-push --primary }'
}

map global user y ': clipboard-yank<ret>'  -docstring 'yank selections to clipboard'
map global user p '<a-!>wl-paste -n<ret>'  -docstring 'paste clipboard after'
map global user P '!wl-paste -n<ret>'      -docstring 'paste clipboard before'
map global user R '|wl-paste -n<ret>'      -docstring 'replace selections with clipboard'
