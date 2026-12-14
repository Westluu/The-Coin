#!/bin/sh
# Every self-play scenario, then the same-result check. Exits 1 if any fails.
#   tests/selfplay/run_all.sh [seed]
cd "$(dirname "$0")/../.." || exit 1
seed=${1:-1}
failed=0
# A scenario may carry its own options after a colon, comma-separated: name:--speed=4,--busy
for entry in boot swing smash order economy scrap_load sweep sweep_load conveyor mint mint_load fence \
		loop:--speed=4 loop:--speed=4,--busy pacing:--speed=4 game_over bot_attack bot_attack:--bot=wander_bot \
		bot_load bot_smash neglect; do
	scenario=${entry%%:*}
	extra=$(echo "$entry" | sed -n 's/^[^:]*://p' | tr ',' ' ')
	for try in 1 2 3; do
		out=$(godot --always-on-top --path . -- --selfplay="$scenario" --seed="$seed" $extra 2>&1)
		code=$?
		echo "$out" | grep -q "was the window hidden" || break
		echo "[$scenario] window hidden, retrying"
	done
	line=$(echo "$out" | grep "SELFPLAY")
	echo "[$scenario] $line"
	echo "$out" | grep "^  - "
	case "$line" in "SELFPLAY PASS"*) [ $code -eq 0 ] || failed=1 ;; *) failed=1 ;; esac
done
same=$(tests/selfplay/same_result.sh "$seed")
echo "[same_result] $(echo "$same" | tail -1)"
echo "$same" | grep -q "^SAME RESULT" || failed=1
[ $failed -eq 0 ] && echo "ALL PASS" || echo "SOMETHING FAILED"
exit $failed
