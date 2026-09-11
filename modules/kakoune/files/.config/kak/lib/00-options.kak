# ── Core editing ──────────────────────────────────────────────────────────────

# Display width of a literal tab. Indentation width is set per-filetype in
# 30-lang.kak: `indentwidth 0` means "indent with real tabs" (Go), any other
# value means "indent with that many spaces" (Python, C).
set-option global tabstop 4
set-option global indentwidth 4

set-option global scrolloff 5,3

# Ask before reloading a buffer changed on disk; write via a temp file + rename
# so editors/watchers see atomic updates and hardlinks aren't clobbered.
set-option global autoreload ask
set-option global writemethod replace

# Don't nag about news from older releases on startup.
set-option global startup_info_version 20260521

# ── Save-time hygiene ─────────────────────────────────────────────────────────

declare-option -docstring "filetypes where trailing whitespace is meaningful" \
    str-list trim_exempt_filetypes markdown diff patch mail git-commit

# <a-d> deletes *without* yanking, so this never clobbers the " register (and
# therefore never fights the clipboard sync in 20-clipboard.kak).
define-command -hidden trim-trailing-whitespace %{
    try %{
        evaluate-commands %sh{
            for ft in $kak_opt_trim_exempt_filetypes; do
                [ "$ft" = "$kak_opt_filetype" ] || continue
                printf 'fail exempt filetype\n'
                exit 0
            done
        }
        execute-keys -draft '%s\h+$<ret><a-d>'
    }
}
hook global BufWritePre .* trim-trailing-whitespace

# `:w some/new/dir/file.c` should just work.
hook global BufWritePre .* %{ nop %sh{
    case "$kak_hook_param" in
        /*) mkdir -p -- "${kak_hook_param%/*}" ;;
    esac
}}

# ── Search ────────────────────────────────────────────────────────────────────

# Highlight matches while typing the search pattern.
set-option global incsearch true

# ── Misc quality of life ──────────────────────────────────────────────────────

# Keep the *grep*/*make* jump lists usable from any client.
set-option global grepcmd 'rg --column --with-filename --smart-case --hidden --glob=!.git/'
