#!/usr/bin/env bash
# backup.sh — phase 2: copy everything that isn't config to a backup drive.
#
#   ./backup.sh /run/media/winter/LACIE       # dry run: lists what would be copied, and sizes
#   ./backup.sh --go /run/media/winter/LACIE  # actually copy
#
# Copies into <dest>/respec-backup/. Safe to re-run; rsync only sends what changed.
# Config is NOT copied here; it's in this repo. Keys and identities ARE copied,
# so keep the backup drive somewhere private.

set -euo pipefail

GO=0
[[ ${1:-} == --go ]] && { GO=1; shift; }
DEST="${1:?usage: ./backup.sh [--go] <mounted backup drive>}"
[[ -d $DEST ]] || { echo "not a directory: $DEST" >&2; exit 1; }
OUT="$DEST/respec-backup"

# Paths under $HOME. Anything not listed is either in the repo, re-downloadable,
# or cache.
INCLUDE=(
    # keys and identities — secrets
    .ssh .gnupg yes yes.pub .reticulum .nomadnetwork
    .claude .claude.json
    # things the repo deliberately leaves out
    .local/share/fonts
    # app data
    .config/mozilla .config/Signal .config/net.imput.helium .config/Codex .config/obs-studio
    .config/strawberry .kodi .local/share/Steam .emacs.d/bookmarks.eld
    # your files
    projects Documents Downloads Videos pictures Pictures Wallpapers vm org davinci lacie
    # source trees built by hand
    inferno64 inferno-os newm st build github AnyAngleChessJS hobbyist-dotfiles
    shopping_list_scratch.md berlin4.jpg drone_1.jpeg d_berry.xspf
)

# Skipped even inside included folders.
EXCLUDE=(
    --exclude=.cache/
    --exclude=node_modules/
    --exclude=target/debug/
    --exclude=target/release/
    --exclude='*-backup-crashrecovery-*'
    --exclude='*.default-release-back-ovfs/'
    --exclude=lock
)

existing=()
for p in "${INCLUDE[@]}"; do
    [[ -e $HOME/$p ]] && existing+=("$p") || echo "  (not found, skipping) ~/$p"
done

echo
echo "On-disk size of what would be copied:"
(cd "$HOME" && du -shc "${existing[@]}" 2>/dev/null | sort -h | tail -15)
echo
df -h "$DEST" | tail -1 | awk '{print "Free on destination: " $4 " of " $2}'
echo

# -S keeps sparse files sparse; -H hard links; -A/-X ACLs and xattrs.
flags=(-aHAXS --relative --info=stats1 "${EXCLUDE[@]}")
if ((GO)); then
    mkdir -p "$OUT"
    (cd "$HOME" && rsync "${flags[@]}" --info=progress2 "${existing[@]/#/./}" "$OUT/")
    date -Is > "$OUT/BACKUP-TAKEN"
    mkdir -p "$OUT/etc-ssh"
    echo "Done → $OUT"
    echo "Still to do, needs root:  sudo cp -a /etc/ssh/ssh_host_* \"$OUT/etc-ssh/\""
else
    (cd "$HOME" && rsync -n "${flags[@]}" "${existing[@]/#/./}" "$OUT/" | tail -6)
    echo
    echo "Dry run only. Re-run with --go to copy."
fi
