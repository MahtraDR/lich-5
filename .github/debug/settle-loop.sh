#!/usr/bin/env bash
# DEBUG ONLY (#2609, not for merge): repeats every Chrome example whose scenario
# called settle(), now without it, ROUNDS times per frame-delay mode, beside a
# browser load loop that writes to its own test-results directories.
set -u
rounds=${ROUNDS:-10}
modes=${DELAY_MODES:-"0 250"}
mkdir -p /tmp/fails
load_files="spec/lib/common/script_scope_drawing_spec.rb spec/lib/common/script_scope_canvas_spec.rb spec/lib/common/script_scope_content_spec.rb"
( while true; do WEBUI_DEBUG_OUTPUT_SUFFIX=-load TEST_ENV_NUMBER=9 bundle exec rspec --tag browser $load_files > /dev/null 2>&1; done ) &
load_pid=$!
examples=(
  "ewaggle|spec/lib/common/script_scope_builder_spec.rb|preserves ewaggle search"
  "builder|spec/lib/common/script_scope_builder_spec.rb|runs unchanged ecleanse setup"
  "ebounty|spec/lib/common/script_scope_builder_spec.rb|validates ebounty original interactions"
  "eloot|spec/lib/common/script_scope_builder_spec.rb|runs the corrected eloot candidate"
  "repository|spec/lib/common/script_scope_builder_remaining_spec.rb|runs original repository GS setup"
  "go2-gs|spec/lib/common/script_scope_builder_remaining_spec.rb|runs original go2 GS setup"
  "go2-dr|spec/lib/common/script_scope_builder_remaining_spec.rb|runs original go2 DR setup"
  "tpick-info|spec/lib/common/script_scope_tpick_setup_spec.rb|opens complete information for live browser"
  "tpick-settings|spec/lib/common/script_scope_tpick_setup_spec.rb|opens complete settings for live browser"
  "controls|spec/lib/common/script_scope_widgets_spec.rb|submits shim controls"
  "launcher|spec/lib/common/webui_launcher_presentation_browser_spec.rb|preserves saved layouts"
  "models|spec/lib/webui/browser_integration_spec.rb|round-trips model selection"
)
declare -A fails runs skips
for round in $(seq 1 "$rounds"); do
  for delay in $modes; do
    for entry in "${examples[@]}"; do
      IFS='|' read -r name file pattern <<< "$entry"
      key="${name}@${delay}"
      log="/tmp/${name}-d${delay}-r${round}"
      runs[$key]=$(( ${runs[$key]:-0} + 1 ))
      WEBUI_DEBUG_DELAY_MS=$delay bundle exec rspec "$file" --tag browser -e "$pattern" > "$log.out" 2>&1
      if grep -qE '^0 examples|pending' "$log.out"; then
        skips[$key]=$(( ${skips[$key]:-0} + 1 ))
        echo "round $round $key: SKIPPED/EMPTY: $(grep -E 'examples?, ' "$log.out" | tail -1)"
      elif grep -qE '^1 example, 0 failures' "$log.out"; then
        echo "round $round $key: pass"
      else
        fails[$key]=$(( ${fails[$key]:-0} + 1 ))
        cp "$log.out" /tmp/fails/
        echo "::group::FAIL round $round $key"
        grep -E 'Error:|Failure/Error|^ *> *[0-9]+ [|]|Expected|Received|examples?, |at .*scenarios/' "$log.out" | head -20
        grep -E '^ +[0-9]+ms (<-|->)' "$log.out" | grep -v scrolled | tail -15
        echo "::endgroup::"
      fi
    done
  done
done
kill "$load_pid" 2>/dev/null
pkill -f 'rspec --tag browser' 2>/dev/null
echo "=== SUMMARY"
for delay in $modes; do
  for entry in "${examples[@]}"; do
    IFS='|' read -r name _ _ <<< "$entry"
    key="${name}@${delay}"
    echo "RESULT $key: ${fails[$key]:-0} of ${runs[$key]:-0} failed, ${skips[$key]:-0} skipped"
  done
done
exit 0
