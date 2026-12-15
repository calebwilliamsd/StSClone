#!/usr/bin/env bash
# Runs every Godot test suite headless and fails if any suite fails, stalls or
# reports a script error. Usage: tools/run_godot_tests.sh /path/to/godot
set -u
GODOT="${1:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LIMIT="${SUITE_TIMEOUT:-900}"
cd "$ROOT/godot"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
failed=0
for suite in tests/test_*.gd; do
	name="$(basename "$suite" .gd)"
	log="$(mktemp)"
	start=$(date +%s)
	timeout "$LIMIT" "$GODOT" --headless --path . --script "res://$suite" >"$log" 2>&1
	code=$?
	took=$(( $(date +%s) - start ))
	summary="$(grep -i -E 'checks|passed' "$log" | tail -1)"
	if [ "$code" -ne 0 ] || grep -q -E 'SCRIPT ERROR|Parse Error|FAIL:' "$log"; then
		failed=1
		echo "FAILED $name (exit $code, ${took}s)"
		grep -E 'SCRIPT ERROR|Parse Error|FAIL:|ERROR' "$log" | head -20
	else
		echo "ok     $name (${took}s) $summary"
	fi
	rm -f "$log"
done
exit $failed
