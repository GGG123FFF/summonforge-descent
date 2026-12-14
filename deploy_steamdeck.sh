#!/usr/bin/env bash
# Copies the Steam Deck build to the Deck over SSH and adds it to Steam as a non-Steam game.
#
#   ./deploy_steamdeck.sh                      # deck@steamdeck, into ~/Games/SummonforgeDescent
#   DECK=deck@192.168.1.50 ./deploy_steamdeck.sh
#
# One-time setup on the Deck (Desktop Mode, Konsole):
#   passwd                          # give the deck user a password if it has none
#   sudo systemctl enable --now sshd
# Then, from this PC, `ssh deck@steamdeck` should log in. (ssh-copy-id deck@steamdeck saves retyping it.)
#
# Sends build/steamdeck/ (made by ./build_steamdeck.sh), or the ready-built steamdeck/ folder from the release zip.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
SRC="$ROOT/build/steamdeck"
# the release zip ships a ready-built copy in steamdeck/, so use that when there is no local build
[[ -x "$SRC/SummonforgeDescent.x86_64" ]] || SRC="$ROOT/steamdeck"
NAME="SummonforgeDescent"
DECK="${DECK:-deck@steamdeck}"
DEST="${DEST:-Games/$NAME}"          # relative to the deck user's home

die() { printf '\nDEPLOY FAILED: %s\n' "$*" >&2; exit 1; }
[[ -x "$SRC/$NAME.x86_64" ]] || die "no build at $SRC/$NAME.x86_64 - run ./build_steamdeck.sh first"
command -v ssh >/dev/null || die "ssh is not installed on this machine"

echo "== Checking $DECK"
ssh -o ConnectTimeout=8 "$DECK" true || die "cannot reach $DECK over SSH (is the Deck awake, on this network, with sshd enabled?)"

echo "== Copying $SRC/ -> $DECK:~/$DEST/"
ssh "$DECK" "mkdir -p ~/$DEST"
if command -v rsync >/dev/null && ssh "$DECK" "command -v rsync" >/dev/null 2>&1; then
	rsync -av --delete --progress "$SRC/" "$DECK:$DEST/"
else
	scp -r "$SRC/." "$DECK:$DEST/"
fi
ssh "$DECK" "chmod +x ~/$DEST/$NAME.x86_64 ~/$DEST/run.sh"

echo "== Adding it to Steam"
# steamos-add-to-steam ships with SteamOS; it hands the file to the running Steam client, so it needs
# Steam open on the Deck (Desktop Mode or Game Mode) and the deck user's desktop session.
if ssh "$DECK" "command -v steamos-add-to-steam" >/dev/null 2>&1; then
	if ssh "$DECK" "export DISPLAY=:0 XDG_RUNTIME_DIR=/run/user/\$(id -u); steamos-add-to-steam ~/$DEST/$NAME.x86_64"; then
		echo "   Sent to Steam. It appears under Library > Non-Steam (restart Steam if it doesn't)."
	else
		echo "   steamos-add-to-steam could not reach Steam. On the Deck, in Desktop Mode: right-click"
		echo "   ~/$DEST/$NAME.x86_64 > Add to Steam."
	fi
else
	echo "   steamos-add-to-steam isn't on $DECK. In Steam: Games > Add a Non-Steam Game > Browse >"
	echo "   ~/$DEST/$NAME.x86_64"
fi

echo
echo "Done. On the Deck: Library > Non-Steam > $NAME (it starts fullscreen; Start opens the menu, Quit is on the title screen)."
