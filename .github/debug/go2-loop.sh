#!/usr/bin/env bash
# DEBUG: repeats the ewaggle Chrome example ROUNDS times with the rest of browser
# shard 2 running beside it, and prints the wire log of every failed run.
set -u
rounds=${ROUNDS:-15}
load_files="spec/lib/common/script_scope_widgets_spec.rb spec/lib/common/script_scope_models_spec.rb spec/lib/common/script_scope_drawing_spec.rb"
( while true; do bundle exec rspec --tag browser $load_files > /dev/null 2>&1; done ) &
load_pid=$!
failures=0
for round in $(seq 1 "$rounds"); do
  log="/tmp/go2-r${round}"
  if WEBUI_DEBUG_WIRE="$log.wire" bundle exec rspec spec/lib/common/script_scope_builder_remaining_spec.rb --tag browser -e 'runs original go2 DR setup interactions' > "$log.out" 2>&1; then
    echo "round $round: pass"
  else
    failures=$((failures + 1))
    echo "::group::FAIL round $round"
    grep -E 'Failure/Error|^ *> [0-9]+ [|]|Expected|Received' "$log.out" | head -10
    grep -E 'ms (<-|->)' "$log.wire" | grep -v scrolled | tail -40
    echo "::endgroup::"
  fi
done
kill "$load_pid" 2>/dev/null
pkill -f 'rspec --tag browser' 2>/dev/null
echo "failures: $failures of $rounds"
exit 0
