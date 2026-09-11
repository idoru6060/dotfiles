# ── Mappings ──────────────────────────────────────────────────────────────────
#
# <space> is ALREADY the user-mode leader in Kakoune (it and `,` were swapped in
# 2020.01.16). Do not map it to `,` — that hands the leader key to
# "clear selections to the main one" and leaves user mode unreachable.
#
# Hold <space> and pause: the docstrings below render as an info box.

# `#` has no default binding.
map global normal '#'     ': comment-line<ret>'  -docstring 'comment/uncomment lines'
map global normal '<a-#>' ': comment-block<ret>' -docstring 'comment/uncomment block'

# ── Leader: <space> ───────────────────────────────────────────────────────────

# Sub-modes
map global user g ': enter-user-mode git<ret>'    -docstring 'git…'
map global user t ': enter-user-mode toggle<ret>' -docstring 'toggle…'
map global user f ': fzf-mode<ret>'               -docstring 'fuzzy find…'
# %opt{lsp_servers} only resolves when kakoune-lsp loaded, so this is a cheap
# "is LSP available" probe.
try %{
    nop %opt{lsp_servers}
    map global user l ': enter-user-mode lsp<ret>' -docstring 'lsp…'
}

# Navigation
map global user b ': buffer '                     -docstring 'switch buffer'
map global user e ': edit '                       -docstring 'edit file'
map global user a ': alternative-file<ret>'       -docstring 'alternate file (impl ↔ header/test)'

# Search
map global user '/' ': grep '                              -docstring 'grep…'
map global user '*' ': grep -F -- %val{selection}<ret>'    -docstring 'grep selection (literal)'
map global user n   ': grep-next-match<ret>'               -docstring 'next grep match'
map global user N   ': grep-previous-match<ret>'           -docstring 'previous grep match'

# Build / check / format
map global user m ': make<ret>'             -docstring 'build (makecmd)'
map global user M ': make-next-error<ret>'  -docstring 'next build error'
map global user k ': lint<ret>'             -docstring 'lint buffer (lintcmd)'
map global user '=' ': format-buffer<ret>'  -docstring 'format buffer (formatcmd)'

# Editing
map global user c ': comment-line<ret>'   -docstring 'comment/uncomment lines'
map global user C ': comment-block<ret>'  -docstring 'comment/uncomment block'

# Files
map global user w ': write-all<ret>'      -docstring 'write all buffers'
map global user q ': delete-buffer<ret>'  -docstring 'close this buffer'

# LSP shortcuts worth a single keystroke. The full set lives under <space>l.
try %{
    nop %opt{lsp_servers}
    map global user d ': lsp-definition<ret>'    -docstring 'go to definition'
    map global user r ': lsp-references<ret>'    -docstring 'list references'
    map global user h ': lsp-hover<ret>'         -docstring 'hover info'
    map global user s ': lsp-goto-document-symbol<ret>' -docstring 'jump to symbol'
    map global user x ': lsp-code-actions<ret>'  -docstring 'code actions'
    map global user D ': lsp-diagnostics<ret>'   -docstring 'list diagnostics'
}
