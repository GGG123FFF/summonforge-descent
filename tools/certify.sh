#!/bin/bash
# The release gate (v1.8). Runs everything a build has to pass, against the project and against the Deck build, and
# prints PASS or FAIL for each. Exit code 0 only if every line passes.
#   GODOT=<engine> tools/certify.sh [project|deck|all] [fuzz steps per seed]
R="$(cd "$(dirname "$0")/.." && pwd)"; WHAT=${1:-all}; STEPS=${2:-6000}; GD=${GODOT:-godot}; EXE="$R/build/steamdeck/SummonforgeDescent.x86_64"
L=$(mktemp -d); export HOME="$L/home"; mkdir -p "$HOME"; BAD=0
say() { [ "$1" = 0 ] && echo "PASS  $2" || { echo "FAIL  $2"; BAD=1; }; }
run() { if [ "$1" = deck ]; then shift; ( cd "$R/build/steamdeck" && timeout 280 "$EXE" --headless "$@" ); else shift; timeout 280 "$GD" --headless --path "$R/project" "$@"; fi; }
gate() {
	local T=$1 s q
	for s in "world 60 2000" "combat 60 170" "hub 30 150" "cards 200000 150"; do set -- $s
		run $T res://$1.tscn --quit-after $2 -- --selftest > "$L/$T-$1.log" 2>&1
		local p=$(grep -c '^PASS' "$L/$T-$1.log") f=$(grep -c '^FAIL' "$L/$T-$1.log") e=$(grep -c 'SCRIPT ERROR' "$L/$T-$1.log")
		say $(( f > 0 || e > 0 || p < $3 )) "$T: $1, $p passed, $f failed, $e script errors"; grep '^FAIL' "$L/$T-$1.log"
	done
	grep '^BALANCE farming year' "$L/$T-world.log"
	run $T res://world.tscn -- --savecheck="$R/tools/testsaves" > "$L/$T-saves.log" 2>&1
	q=$(grep '^SAVES' "$L/$T-saves.log"); grep -q ' 0 bad' <<<"$q"; say $(( $? || $(grep -c 'SCRIPT ERROR' "$L/$T-saves.log") > 0 )) "$T: old saves, ${q:-never finished}"; grep '^SAVE BAD' "$L/$T-saves.log"
}
[ "$WHAT" != deck ] && gate project
if [ "$WHAT" != project ]; then
	V=$(grep -oE 'VERSION := "[0-9.]+"' "$R/project/g.gd" | grep -oE '[0-9.]+'); run deck -- --bootok 2>/dev/null | grep -q "BOOTOK $V"; say $? "deck: starts, and says it's $V"
	gate deck
fi
N=0
for s in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16; do
	T=project; [ "$WHAT" = deck ] && T=deck; run $T res://world.tscn -- --fuzz --seed=$s --steps=$STEPS > "$L/fuzz-$s.log" 2>&1
	grep -q 'FUZZ DONE' "$L/fuzz-$s.log" && ! grep -q 'FUZZ BAD\|SCRIPT ERROR' "$L/fuzz-$s.log"; r=$?; N=$((N + STEPS)); [ $r = 0 ] || { say 1 "soak seed $s"; grep 'FUZZ BAD\|SCRIPT ERROR' "$L/fuzz-$s.log" | sort | uniq -c | head -5; }
done
say $(( $(grep -L 'FUZZ DONE' "$L"/fuzz-*.log | wc -l) > 0 || $(grep -l 'FUZZ BAD\|SCRIPT ERROR' "$L"/fuzz-*.log | wc -l) > 0 )) "soak: $N random actions over 16 games"
grep -h 'FUZZ memory' "$L"/fuzz-*.log | tail -4
[ $BAD = 0 ] && echo "CERTIFIED" || echo "NOT CERTIFIED (logs in $L)"; exit $BAD
