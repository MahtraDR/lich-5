#!/usr/bin/env bash
# DEBUG: runs the corrected-bigshot Chrome example ROUNDS times, two copies at
# once (CI runs two RSpec workers per browser shard), and prints the wire log of
# every failed copy.
set -u
rounds=${ROUNDS:-8}
failures=0
for round in $(seq 1 "$rounds"); do
  pids=()
  for copy in 1 2; do
    log="/tmp/bigshot-r${round}-c${copy}"
    WEBUI_DEBUG_WIRE="$log.wire" bundle exec rspec spec/lib/common/script_scope_builder_remaining_spec.rb \
      --tag browser -e 'runs the corrected bigshot candidate' > "$log.out" 2>&1 &
    pids+=("$!:$log")
  done
  for entry in "${pids[@]}"; do
    pid=${entry%%:*}; log=${entry#*:}
    if wait "$pid"; then
      echo "round $round $(basename "$log"): pass"
    else
      failures=$((failures + 1))
      echo "::group::FAIL round $round $(basename "$log")"
      grep -E 'Failure/Error|expected|Diff|^\s+[-+]"wander_wait' "$log.out" | head -20
      echo "---- wire log ----"
      cat "$log.wire" 2>/dev/null || echo "(no wire log)"
      echo "::endgroup::"
    fi
  done
done
echo "failures: $failures of $((rounds * 2))"
exit 0
