# ── kakoune-lsp ───────────────────────────────────────────────────────────────
# Arch package `kakoune-lsp-git` ships its kakscript outside the autoload path,
# so it has to be sourced explicitly.

evaluate-commands %sh{
    for f in /usr/share/kak-lsp/rc/lsp.kak /usr/share/kak-lsp/rc/servers.kak; do
        [ -r "$f" ] && printf 'source %%{%s}\n' "$f"
    done
}

try %{
    # Gutter signs. The defaults are ASCII; these read better at a glance.
    set-option global lsp_diagnostic_line_error_sign   '✘'
    set-option global lsp_diagnostic_line_warning_sign '▲'
    set-option global lsp_diagnostic_line_info_sign    'i'
    set-option global lsp_diagnostic_line_hint_sign    '·'

    set-option global lsp_hover_max_info_lines 25
    set-option global lsp_hover_max_diagnostic_lines 10
    set-option global lsp_auto_show_code_actions true

    # servers.kak defaults Python to pylsp. Pick whatever is actually installed,
    # preferring a type checker plus ruff for lint/format.
    hook -group lsp-python global BufSetOption filetype=python %{
        evaluate-commands %sh{
            globs='root_globs = ["pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", ".git"]'
            servers=''
            for s in basedpyright-langserver pyright-langserver; do
                command -v "$s" >/dev/null 2>&1 || continue
                servers="$servers
[$s]
args = [\"--stdio\"]
$globs"
                break
            done
            if command -v ruff >/dev/null 2>&1; then
                servers="$servers
[ruff]
args = [\"server\"]
$globs"
            fi
            if [ -z "$servers" ] && command -v pylsp >/dev/null 2>&1; then
                servers="
[pylsp]
$globs"
            fi
            [ -n "$servers" ] || exit 0
            printf 'set-option buffer lsp_servers %%{%s\n}\n' "$servers"
        }
    }

    lsp-enable

    # Inlay hints earn their keep in Go (parameter names, inferred types) and
    # in C (aggregate initialisers). Enable them where a server provides them.
    hook global WinSetOption filetype=(go|rust|c|cpp|python) %{
        lsp-inlay-hints-enable window
        hook -once -always window WinSetOption filetype=.* %{
            lsp-inlay-hints-disable window
        }
    }

    # Diagnostics counters in the modeline.
    set-option global modelinefmt '%val{bufname} %opt{filetype}%opt{git_branch} │ %val{cursor_line}:%val{cursor_char_column} │ E%opt{lsp_diagnostic_error_count} W%opt{lsp_diagnostic_warning_count} │ {{context_info}} {{mode_info}}'
} catch %{
    echo -debug "lsp: kakoune-lsp not available (%val{error})"
}
