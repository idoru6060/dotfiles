#!/usr/bin/env bash
# capture.sh — copy live configs from $HOME into modules/<name>/files/.
#
# Each module's `capture` file lists paths relative to $HOME. Symlinks are
# followed, so configs that currently live in ~/hobbyist-dotfiles or
# ~/.config/dotfiles are copied as real files. Nothing in $HOME is modified.
#
# Run it any time before the wipe to pick up edits you've made since.
#   ./capture.sh              # every module
#   ./capture.sh fish tmux    # just these
#
# Once a module has been deployed with bootstrap.sh, its live files ARE the
# repo files (stow symlinks), so there's nothing left to capture for it.

set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO"

# Never copy these, whatever module asks for them.
EXCLUDES=(
    --exclude=.git
    --exclude='*.bak'
    --exclude='*.bak.*'
    --exclude='*.pacnew'
    --exclude=eln-cache
    --exclude=elpa
    --exclude=auto-save-list
    --exclude=.cpcache
    --exclude=fish_variables
    --exclude=screenshot.png
    --exclude=__pycache__
)

if (($#)); then modules=("$@"); else
    modules=()
    for f in modules/*/capture; do modules+=("$(basename "$(dirname "$f")")"); done
fi

status=0
for m in "${modules[@]}"; do
    list="modules/$m/capture"
    [[ -f $list ]] || { echo "  -    $m (nothing to capture)"; continue; }
    dest="modules/$m/files"
    # If a captured path already resolves into this repo, the module is deployed
    # here and $HOME points at $dest — wiping $dest would lose the live config.
    # stow links file by file, so look at every link under the path, not just
    # the path itself.
    deployed=""
    while read -r path _; do
        [[ -z $path || $path == \#* ]] && continue
        while IFS= read -r -d '' l; do
            if [[ "$(readlink -f "$l")" == "$REPO"/* ]]; then deployed=${l#"$HOME"/}; break 2; fi
        done < <(find "$HOME/$path" -type l -print0 2>/dev/null)
    done < "$list"
    if [[ -n $deployed ]]; then
        echo "  skip $m (~/$deployed is already linked from this repo)"
        continue
    fi
    rm -rf "$dest"
    mkdir -p "$dest"
    while read -r path _; do
        [[ -z $path || $path == \#* ]] && continue
        if [[ ! -e $HOME/$path ]]; then
            echo "  miss $m: ~/$path"
            continue
        fi
        # /./ anchors --relative so the path under $HOME is recreated in dest.
        if ! rsync -aL --relative "${EXCLUDES[@]}" "$HOME/./$path" "$dest/"; then
            echo "  FAIL $m: ~/$path"
            status=1
        fi
    done < "$list"
    echo "  ok   $m ($(find "$dest" -type f | wc -l) files)"
done
exit $status
