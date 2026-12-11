#!/usr/bin/env bash
# DEBUG: repeats every Chrome example whose scenario calls settle(), with
# settle() turned into a no-op, ROUNDS times each beside a browser load loop.
set -u
rounds=${ROUNDS:-10}
load_files="spec/lib/common/script_scope_widgets_spec.rb spec/lib/common/script_scope_models_spec.rb spec/lib/common/script_scope_drawing_spec.rb"
( while true; do bundle exec rspec --tag browser $load_files > /dev/null 2>&1; done ) &
load_pid=$!
examples=(
  "ewaggle|spec/lib/common/script_scope_builder_spec.rb|preserves ewaggle search"
  "ecleanse-builder|spec/lib/common/script_scope_builder_spec.rb|runs unchanged ecleanse setup"
  "ebounty|spec/lib/common/script_scope_builder_spec.rb|validates ebounty original interactions"
  "eloot-corrected|spec/lib/common/script_scope_builder_spec.rb|runs the corrected eloot candidate"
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
  for entry in "${examples[@]}"; do
    IFS='|' read -r name file pattern <<< "$entry"
    log="/tmp/${name}-r${round}"
    runs[$name]=$(( ${runs[$name]:-0} + 1 ))
    bundle exec rspec "$file" --tag browser -e "$pattern" > "$log.out" 2>&1
    if grep -qE '^0 examples|pending' "$log.out"; then
      skips[$name]=$(( ${skips[$name]:-0} + 1 ))
      echo "round $round $name: SKIPPED/EMPTY: $(grep -E 'examples?, ' "$log.out" | tail -1)"
    elif grep -qE '^1 example, 0 failures' "$log.out"; then
      echo "round $round $name: pass"
    else
      fails[$name]=$(( ${fails[$name]:-0} + 1 ))
      echo "::group::FAIL round $round $name"
      grep -E 'Failure/Error|^ *> [0-9]+ [|]|Expected|Received|examples?, ' "$log.out" | head -12
      grep -E '^ +[0-9]+ms (<-|->)' "$log.out" | grep -v scrolled | tail -12
      echo "::endgroup::"
    fi
  done
done
kill "$load_pid" 2>/dev/null
pkill -f 'rspec --tag browser' 2>/dev/null
echo "=== SUMMARY"
for entry in "${examples[@]}"; do
  IFS='|' read -r name _ _ <<< "$entry"
  echo "RESULT $name: ${fails[$name]:-0} of ${runs[$name]:-0} failed, ${skips[$name]:-0} skipped"
done
exit 0
