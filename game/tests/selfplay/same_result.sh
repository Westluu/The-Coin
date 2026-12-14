#!/bin/sh
# Juice and speed change no rule: smash ends in the same scrap state with juice on, with
# juice off, and at 8 times speed. Prints each run's line and exits 1 if they differ.
#   tests/selfplay/same_result.sh [seed]
cd "$(dirname "$0")/../.." || exit 1
seed=${1:-1}
states=""
for args in "" "--juice=off" "--speed=8"; do
	line=$(godot --always-on-top --path . -- --selfplay=smash --seed="$seed" $args 2>&1 | grep "SELFPLAY")
	echo "[$args] $line"
	case "$line" in *PASS*) ;; *) echo "FAIL: run did not pass"; exit 1 ;; esac
	states="$states $(echo "$line" | sed -E 's/.*scrap state (-?[0-9]+).*/\1/')"
done
if [ "$(echo $states | tr ' ' '\n' | sort -u | wc -l)" -ne 1 ]; then
	echo "FAIL: scrap states differ:$states"
	exit 1
fi
echo "SAME RESULT: scrap state$states"
