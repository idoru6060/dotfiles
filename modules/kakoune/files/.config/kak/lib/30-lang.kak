# ── Per-language settings ─────────────────────────────────────────────────────

# ── Space indentation helpers ────────────────────────────────────────────────
# Kakoune's <tab> inserts a literal tab. For space-indented filetypes, convert
# it on the fly and make <backspace> eat a whole indent level.

define-command -hidden soft-tabs-enable %{
    remove-hooks window soft-tabs

    # <tab> types a literal tab; @ converts it to `tabstop` spaces in place.
    hook -group soft-tabs window InsertChar '\t' %{ execute-keys -draft 'h@' }

    # <backspace> has already removed one space by the time this fires, so the
    # job is to delete whatever is left over past the previous indent stop:
    # `(?:\h{N})*` eats whole indent levels and `\h{1,N-1}\z` takes the
    # remainder. Capping at N-1 is what makes an exact multiple match nothing
    # instead of backtracking into a level and eating a whole extra indent.
    #
    # (`(?!\h{N})` would express this more directly, but Kakoune's regex engine
    # does not honour brace quantifiers inside a lookahead — it never matches.)
    evaluate-commands %sh{
        [ "${kak_opt_indentwidth:-0}" -ge 2 ] || exit 0
        printf 'hook -group soft-tabs window InsertDelete %s %%{ try %%{\n' "' '"
        printf '    execute-keys -draft %s\n' \
            "%{h<a-h>s\\A(?:\\h{$kak_opt_indentwidth})*\\K\\h{1,$((kak_opt_indentwidth - 1))}\\z<ret><a-d>}"
        printf '}}\n'
    }

    hook -once -always window WinSetOption filetype=.* %{ remove-hooks window soft-tabs }
}

# ── Python ────────────────────────────────────────────────────────────────────

hook global WinSetOption filetype=python %{
    set-option window indentwidth 4
    set-option window tabstop 4
    soft-tabs-enable
    add-highlighter -override window/colorcolumn column 89 ColorColumn

    evaluate-commands %sh{
        # Prefer ruff; fall back to whatever is installed.
        for f in 'ruff format --quiet -' 'black --quiet -' 'autopep8 -'; do
            command -v "${f%% *}" >/dev/null 2>&1 || continue
            printf 'set-option window formatcmd %%{%s}\n' "$f"
            break
        done
        for l in 'ruff check --output-format=concise' 'flake8' 'pyflakes'; do
            command -v "${l%% *}" >/dev/null 2>&1 || continue
            printf 'set-option window lintcmd %%{%s}\n' "$l"
            break
        done
    }
}

# ── Go ────────────────────────────────────────────────────────────────────────

hook global WinSetOption filetype=go %{
    # indentwidth 0 means "indent with a real tab" — gofmt's house style.
    set-option window indentwidth 0
    set-option window tabstop 4

    set-option window makecmd 'go build ./...'
    set-option window lintcmd 'go vet ./...'

    evaluate-commands %sh{
        if command -v goimports >/dev/null 2>&1; then
            echo 'set-option window formatcmd goimports'
        else
            echo 'set-option window formatcmd gofmt'
        fi
    }

    # gofmt is not optional in Go, so this one defaults on.
    set-option window format_on_save true
}

# ── C ─────────────────────────────────────────────────────────────────────────

hook global WinSetOption filetype=(c|cpp) %{
    set-option window indentwidth 4
    set-option window tabstop 4
    soft-tabs-enable
    add-highlighter -override window/colorcolumn column 81 ColorColumn

    set-option window makecmd 'make -j'

    evaluate-commands %sh{
        command -v clang-format >/dev/null 2>&1 &&
            printf 'set-option window formatcmd %%{clang-format --assume-filename=%s}\n' "$kak_buffile"
    }
}

# ── Format on save ────────────────────────────────────────────────────────────

declare-option -docstring "run format-buffer before writing this buffer" \
    bool format_on_save false

hook -group format global BufWritePre .* %{ evaluate-commands %sh{
    [ "$kak_opt_format_on_save" = true ] || exit 0
    [ -n "$kak_opt_formatcmd" ] || exit 0
    echo format-buffer
}}

# ── Alternate file ────────────────────────────────────────────────────────────
# c-family.kak and go.kak already ship <ft>-alternative-file; dispatch to them.

define-command alternative-file -docstring "jump to the alternate file (impl ↔ header/test)" %{
    try %{
        evaluate-commands "%opt{filetype}-alternative-file"
    } catch %{
        fail "no alternate file for filetype '%opt{filetype}'"
    }
}
