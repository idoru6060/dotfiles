#!/usr/bin/env bash
# bootstrap.sh — turn a bare Arch/CachyOS install into your setup, one module at a time.
#
#   ./bootstrap.sh                      list modules
#   ./bootstrap.sh fish tmux driftwm    install packages, link configs, run setup
#   ./bootstrap.sh -n driftwm           dry run: print what would happen
#   ./bootstrap.sh --links-only fish    just (re)link configs, no packages or setup
#   ./bootstrap.sh --unlink kitty       remove a module's links from $HOME
#
# A module is a folder in modules/:
#   desc       one line, "category: description"
#   pkgs       repo packages, one per line (# comments ok)
#   aur        AUR packages
#   deps       other modules this one needs (pulled in automatically)
#   files/     mirrors $HOME; linked in with GNU Stow
#   setup.sh   one-time steps (enable services, root files); runs once per machine
#   NOTES      things worth knowing before you enable it
#
# Configs are linked file-by-file (stow --no-folding), so directories in $HOME
# stay real and app state like elpa/ or lazy-lock caches never lands in the repo.
# Existing files in the way are moved to <name>.pre-dotfiles.<timestamp>.

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODS="$REPO/modules"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles"
STAMP="$(date +%Y%m%d-%H%M%S)"

DRY=0 PKGS=1 LINKS=1 SETUP=1 UNLINK=0 FORCE_SETUP=0

say()  { printf '\033[1;34m::\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
run()  { if ((DRY)); then printf '   would run: %s\n' "$*"; else "$@"; fi; }

list_modules() {
    local cat last=""
    for d in "$MODS"/*/; do
        local m; m="$(basename "$d")"
        [[ -f $d/desc ]] || continue
        IFS= read -r line < "$d/desc"
        printf '%s\t%s\t%s\n' "${line%%:*}" "$m" "${line#*: }"
    done | sort -t$'\t' -k1,1 -k2,2 | while IFS=$'\t' read -r cat m desc; do
        [[ $cat != "$last" ]] && printf '\n\033[1m%s\033[0m\n' "$cat" && last=$cat
        printf '  %-18s %s\n' "$m" "$desc"
    done
    echo
    echo "Usage: ./bootstrap.sh [-n] [--links-only] [--unlink] [--force-setup] <module>..."
}

# Strip comments and blank lines from a list file.
entries() { [[ -f $1 ]] && sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$1" || true; }

# Expand deps depth-first, keeping order and dropping repeats.
declare -A SEEN=()
ORDER=()
resolve() {
    local m=$1
    [[ -n ${SEEN[$m]:-} ]] && return
    [[ -d $MODS/$m ]] || { warn "no such module: $m"; exit 1; }
    SEEN[$m]=1
    local d
    for d in $(entries "$MODS/$m/deps"); do resolve "$d"; done
    ORDER+=("$m")
}

ensure_paru() {
    command -v paru >/dev/null && return
    if pacman -Si paru >/dev/null 2>&1; then
        run sudo pacman -S --needed --noconfirm paru
    else
        say "paru isn't in your repos (plain Arch) — building paru-bin from the AUR"
        run sudo pacman -S --needed --noconfirm base-devel git
        local tmp; tmp="$(mktemp -d)"
        run git clone https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
        ((DRY)) || (cd "$tmp/paru-bin" && makepkg -si --noconfirm)
        rm -rf "$tmp"
    fi
}

install_packages() {
    local -a want_repo=() want_aur=() repo=() aur=() missing=()
    local m p
    for m in "${ORDER[@]}"; do
        mapfile -t -O "${#want_repo[@]}" want_repo < <(entries "$MODS/$m/pkgs")
        mapfile -t -O "${#want_aur[@]}"  want_aur  < <(entries "$MODS/$m/aur")
    done
    ((${#want_repo[@]} + ${#want_aur[@]})) || return 0

    # A repo package that isn't in *these* repos (e.g. a cachyos-only package on
    # plain Arch) gets one more chance in the AUR before being reported missing.
    # Right after a minimal install the sync databases can be empty, which
    # would make every repo package look missing.
    if (($(pacman -Slq 2>/dev/null | wc -l) < 1000)); then
        run sudo pacman -Sy
    fi
    local -A avail=()
    while read -r p; do avail[$p]=1; done < <(pacman -Slq 2>/dev/null)
    for p in "${want_repo[@]}"; do
        if [[ -n ${avail[$p]:-} ]]; then repo+=("$p"); else want_aur+=("$p"); fi
    done
    if ((${#want_aur[@]})); then
        ensure_paru
        for p in "${want_aur[@]}"; do
            if [[ -n ${avail[$p]:-} ]]; then repo+=("$p")
            elif paru -Si --aur "$p" >/dev/null 2>&1; then aur+=("$p")
            else missing+=("$p"); fi
        done
    fi

    if ((${#repo[@]})); then
        say "pacman: ${#repo[@]} packages"
        run sudo pacman -S --needed "${repo[@]}"
    fi
    if ((${#aur[@]})); then
        say "AUR: ${aur[*]}"
        run paru -S --needed --aur "${aur[@]}"
    fi
    if ((${#missing[@]})); then
        warn "not found in your repos or the AUR, skipped: ${missing[*]}"
    fi
}

link_module() {
    local m=$1 src="$MODS/$1/files" f rel target
    [[ -d $src ]] || return 0
    command -v stow >/dev/null || run sudo pacman -S --needed --noconfirm stow

    # A symlinked directory on the way to a target (e.g. ~/.config/fish ->
    # ~/hobbyist-dotfiles/...) means moving "aside" would rename files in some
    # other repo, and stow would refuse anyway. Bail before touching anything.
    local -A blocked=()
    local home_real p b
    home_real="$(readlink -f "$HOME")"
    while IFS= read -r -d '' f; do
        rel="${f#"$src"/}"
        p="$HOME/$(dirname "$rel")"
        while [[ $p != "$HOME" && ! -e $p ]]; do p="$(dirname "$p")"; done
        [[ "$(readlink -f "$p")" == "$home_real${p#"$HOME"}" ]] && continue
        while [[ $p != "$HOME" ]]; do
            [[ -L $p ]] && blocked["$p"]=1
            p="$(dirname "$p")"
        done
    done < <(find "$src" \( -type f -o -type l \) -print0)
    if ((${#blocked[@]})); then
        warn "skipping $m: these directories are symlinks; move or remove them first:"
        for b in "${!blocked[@]}"; do printf '     %s -> %s\n' "$b" "$(readlink "$b")"; done
        return 0
    fi

    # Move aside anything real that's in the way (skel's .bashrc, an app's
    # first-run config). Our own links are left alone so re-runs are no-ops.
    while IFS= read -r -d '' f; do
        rel="${f#"$src"/}"
        target="$HOME/$rel"
        if [[ -L $target ]]; then
            [[ "$(readlink -f "$target")" == "$(readlink -f "$f")" ]] && continue
            run rm "$target"
        elif [[ -e $target ]]; then
            echo "   moving aside ~/$rel → ~/$rel.pre-dotfiles.$STAMP"
            run mv "$target" "$target.pre-dotfiles.$STAMP"
        fi
    done < <(find "$src" \( -type f -o -type l \) -print0)

    say "linking $m"
    run stow --no-folding -d "$MODS/$m" -t "$HOME" -R files
}

unlink_module() {
    local m=$1
    [[ -d $MODS/$m/files ]] || return 0
    say "unlinking $m"
    run stow -d "$MODS/$m" -t "$HOME" -D files
}

setup_module() {
    local m=$1 script="$MODS/$1/setup.sh"
    [[ -x $script ]] || return 0
    if [[ -e $STATE/setup-done/$m && $FORCE_SETUP == 0 ]]; then
        echo "   setup for $m already ran (--force-setup to redo)"
        return 0
    fi
    say "setup: $m"
    if ((DRY)); then sed -n '/^set -euo/,$p' "$script" | tail -n +2 | sed 's/^/   would run: /'; return 0; fi
    if bash "$script"; then
        mkdir -p "$STATE/setup-done" && touch "$STATE/setup-done/$m"
    else
        warn "setup for $m failed; fix it and re-run ./bootstrap.sh $m"
    fi
}

args=()
while (($#)); do
    case $1 in
        -n|--dry-run)  DRY=1 ;;
        --links-only)  PKGS=0 SETUP=0 ;;
        --no-setup)    SETUP=0 ;;
        --force-setup) FORCE_SETUP=1 ;;
        --unlink)      UNLINK=1 ;;
        -h|--help)     sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        -*)            warn "unknown option $1"; exit 1 ;;
        *)             args+=("$1") ;;
    esac
    shift
done

if ((${#args[@]} == 0)); then list_modules; exit 0; fi

if ((UNLINK)); then
    for m in "${args[@]}"; do unlink_module "$m"; done
    exit 0
fi

for m in "${args[@]}"; do resolve "$m"; done
say "modules: ${ORDER[*]}"
for m in "${ORDER[@]}"; do
    [[ -f $MODS/$m/NOTES ]] && { printf '\n\033[1m%s notes\033[0m\n' "$m"; sed 's/^/   /' "$MODS/$m/NOTES"; }
done
echo

((PKGS))  && install_packages
if ((LINKS)); then for m in "${ORDER[@]}"; do link_module  "$m"; done; fi
if ((SETUP)); then for m in "${ORDER[@]}"; do setup_module "$m"; done; fi
say "done"
