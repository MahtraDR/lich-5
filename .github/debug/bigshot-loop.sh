#!/usr/bin/env bash
# DEBUG: repeats the corrected-bigshot Chrome example ROUNDS times while the rest
# of browser shard 1 runs in a loop beside it, as the second RSpec worker does in
# CI. Prints the wire log of every failed bigshot run.
set -u
rounds=${ROUNDS:-15}
load_files="spec/lib/common/script_scope_scheduling_acceptance_spec.rb spec/lib/common/script_scope_header_bar_spec.rb
  spec/lib/common/script_scope_tpick_setup_spec.rb spec/lib/common/script_scope_content_spec.rb
  spec/lib/common/script_scope_canvas_spec.rb spec/lib/common/webui_launcher_presentation_browser_spec.rb"
( while true; do bundle exec rspec --tag browser $load_files > /dev/null 2>&1; done ) &
load_pid=$!
failures=0
for round in $(seq 1 "$rounds"); do
  log="/tmp/bigshot-r${round}"
  if WEBUI_DEBUG_WIRE="$log.wire" bundle exec rspec spec/lib/common/script_scope_builder_remaining_spec.rb \
       --tag browser -e 'runs the corrected bigshot candidate' > "$log.out" 2>&1; then
    echo "round $round: pass"
  else
    failures=$((failures + 1))
    echo "::group::FAIL round $round"
    grep -E 'Failure/Error|^ *> [0-9]+ [|]' "$log.out" | head -10
    grep -E 'DEBUGLOG [0-9.]+ (overflow|abort|ws-loop)' "$log.out" | head -40
    grep -A25 -E '^ +Error: ' "$log.out" | head -60
    echo "---- wire log ----"
    cat "$log.wire" 2>/dev/null || echo "(no wire log)"
    echo "::endgroup::"
  fi
done
kill "$load_pid" 2>/dev/null
pkill -f 'rspec --tag browser' 2>/dev/null
echo "overflow lines in all rounds: $(cat /tmp/bigshot-r*.out | grep -c "DEBUGLOG [0-9.]* overflow")"
echo "rounds with an overflow: $(grep -l "DEBUGLOG [0-9.]* overflow" /tmp/bigshot-r*.out | wc -l)"
echo "failures: $failures of $rounds"
exit 0
