#!/bin/bash
# DEBUG ONLY (not for merge): the Windows workflow policy test against mutated
# workflows, current test vs previous test (each against its own workflow).
set -u
root=$(pwd)
wf=.github/workflows/windows_webui.yaml
cp "$wf" /tmp/wf.current
run() { (cd spec/webui && node --test "$1" >/tmp/n5.out 2>&1) && echo pass || echo FAIL; }
drop_renderer() { ruby -e 's = File.read(ARGV[0]); i = s.index("windows_webui_renderer:"); s[i..] = s[i..].sub(ARGV[1], ""); File.write(ARGV[0], s)' "$wf" "$1"; }
for side in current previous; do
  if [ "$side" = current ]; then test=webui_windows_workflow_test.cjs; src=/tmp/wf.current
  else cp .github/debug/r2/webui_windows_workflow_test.old.cjs spec/webui/old_windows_workflow_test.cjs; test=old_windows_workflow_test.cjs; src=.github/debug/r2/windows_webui.old.yaml; fi
  cp "$src" "$wf"; echo "$side test, its workflow as is: $(run $test)"
  cp "$src" "$wf"; drop_renderer $'    timeout-minutes: 45\n'; echo "$side test, renderer job timeout removed: $(run $test)"
  cp "$src" "$wf"; drop_renderer $'        with:\n          persist-credentials: false\n'; echo "$side test, renderer checkout persist-credentials removed: $(run $test)"
done
cp /tmp/wf.current "$wf"
cd "$root"
