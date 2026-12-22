#!/usr/bin/env bash
# Builds the standalone Steam Deck (Linux x86_64) game: build/steamdeck/SummonforgeDescent.x86_64,
# one self-contained executable with the game data (.pck) embedded.
#
#   ./build_steamdeck.sh            # uses $GODOT, else linux/godot, else godot on PATH
#   GODOT=/path/to/Godot_v4.3-stable_linux.x86_64 ./build_steamdeck.sh
#
# Needs Godot 4.3-stable and its Linux export templates in
#   ~/.local/share/godot/export_templates/4.3.stable/linux_release.x86_64
# (pass --get-templates to download them from the official GitHub release and check the SHA-512).
#
# The game reads its art, music and sound as raw files at runtime (Image.load_from_file,
# AudioStreamOggVorbis.load_from_file), not as imported Godot resources. So the export runs from a
# staged copy of project/ in which every PNG, OGG and font is marked "keep" (packed as-is), leaving
# the project folder itself untouched.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
NAME="SummonforgeDescent"
OUT="$ROOT/build/steamdeck"
STAGE="$ROOT/build/stage/project"
VER_WANT="4.3.stable"
TPL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$VER_WANT"
TPL_URL="https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_export_templates.tpz"
TPL_SHA="476366caf0fd45a8f24136cf9cf1dc0bc2b96f7c82d53e5f82200b55aefd07b286d283fd6f1ce29e0de70648c5a51d3b12f96c6d4fafd4e8c4878ecda6406d6a"

say() { printf '\n== %s\n' "$*"; }
die() { printf '\nBUILD FAILED: %s\n' "$*" >&2; exit 1; }

# ---- 1. the engine
if [[ -z "${GODOT:-}" ]]; then
	if [[ -x "$ROOT/linux/godot" ]]; then GODOT="$ROOT/linux/godot"
	elif command -v godot >/dev/null 2>&1; then GODOT="$(command -v godot)"
	elif command -v godot4 >/dev/null 2>&1; then GODOT="$(command -v godot4)"
	else die "no Godot found: set GODOT=/path/to/Godot_v4.3-stable_linux.x86_64 or put it at linux/godot"; fi
fi
VER="$("$GODOT" --headless --version 2>/dev/null | tail -n1)"
say "Godot: $GODOT ($VER)"
[[ "$VER" == "$VER_WANT"* ]] || die "this project needs Godot $VER_WANT, found $VER"

# ---- 2. the export templates
if [[ "${1:-}" == "--get-templates" && ! -f "$TPL_DIR/linux_release.x86_64" ]]; then
	say "Downloading the $VER_WANT export templates (about 1 GB)"
	tmp="$(mktemp -d)"
	curl -fSL -o "$tmp/tpl.tpz" "$TPL_URL"
	echo "$TPL_SHA  $tmp/tpl.tpz" | sha512sum -c - || die "template download failed its checksum"
	mkdir -p "$TPL_DIR"
	unzip -qjo "$tmp/tpl.tpz" 'templates/linux_*.x86_64' 'templates/version.txt' -d "$TPL_DIR"
	rm -rf "$tmp"
fi
[[ -f "$TPL_DIR/linux_release.x86_64" ]] || die "missing export template: $TPL_DIR/linux_release.x86_64 (run with --get-templates, or install 4.3 templates from the editor)"
say "Templates: $TPL_DIR"

# the file list the in-game updater reads; commit it with the release
command -v python3 >/dev/null && [[ -d "$ROOT/.git" ]] && python3 -I "$ROOT/tools/make_manifest.py" "$ROOT"

# ---- 3. a staged copy of the project (raw assets marked keep)
say "Staging project/ -> build/stage/project"
rm -rf "$ROOT/build/stage"
mkdir -p "$STAGE"
tar -C "$ROOT/project" --exclude='./.godot' --exclude='./shot*.png' --exclude='./layout.png' -cf - . | tar -C "$STAGE" -xf -
n=0
while IFS= read -r -d '' f; do
	printf '[remap]\n\nimporter="keep"\n' > "$f.import"
	n=$((n + 1))
done < <(find "$STAGE" -type f \( -name '*.png' -o -name '*.webp' -o -name '*.ogg' -o -name '*.wav' -o -name '*.woff2' -o -name '*.ttf' \) -print0)
echo "   $n raw asset files packed as-is"

# ---- 4. import, then export
mkdir -p "$OUT"
rm -f "$OUT/$NAME.x86_64" "$OUT/$NAME.pck"
say "Importing (first scan of the staged project)"
"$GODOT" --headless --path "$STAGE" --import >"$ROOT/build/import.log" 2>&1 || true
say "Exporting release build"
set +e
"$GODOT" --headless --path "$STAGE" --export-release "Linux" "$OUT/$NAME.x86_64" 2>&1 | tee "$ROOT/build/export.log"
rc=${PIPESTATUS[0]}
set -e
[[ $rc -eq 0 ]] || die "export exited with $rc (see build/export.log)"
[[ -s "$OUT/$NAME.x86_64" ]] || die "export produced no binary"
grep -q "ERROR" "$ROOT/build/export.log" && die "export logged errors (see build/export.log)"
chmod +x "$OUT/$NAME.x86_64"

# a launcher Steam can point at, and the credits beside the game
cat > "$OUT/run.sh" <<'RUN'
#!/bin/bash
cd "$(dirname "$0")"
exec ./SummonforgeDescent.x86_64 "$@"
RUN
chmod +x "$OUT/run.sh"
cp "$ROOT/project/credits.txt" "$OUT/credits.txt"

say "Built: $OUT/$NAME.x86_64 ($(du -h "$OUT/$NAME.x86_64" | cut -f1))"
rm -rf "$ROOT/build/stage"
