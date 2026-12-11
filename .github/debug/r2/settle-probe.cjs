// DEBUG ONLY (not for merge): runs settle() from browser.spec.cjs, as written,
// against simulated websocket frames, for the current and the previous version.
// Usage: node settle-probe.cjs <current browser.spec.cjs> <previous browser.spec.cjs>
const fs = require('node:fs');
const vm = require('node:vm');

function load(file) {
  const src = fs.readFileSync(file, 'utf8');
  const state = src.slice(src.indexOf('const wire = [];'), src.indexOf('test.afterEach('));
  const start = src.indexOf('async function settle(');
  const end = src.indexOf('\ntest(`WebUI', start);
  if (start < 0 || end < 0 || !state) throw new Error(`could not find record/settle in ${file}`);
  return vm.runInNewContext(`${state}\n${src.slice(start, end)}\n({ record, settle });`, { Date, setTimeout, String, JSON, console });
}

const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));
// Stands in for the page: evaluate() resolves after about one animation frame.
const page = { evaluate: () => sleep(16) };

async function run(file, replies) {
  const mod = load(file);
  await sleep(300); // the last frame is long past
  const t0 = Date.now();
  mod.record('->', JSON.stringify({ type: 'event', request: 1 }));
  const arrived = [];
  for (const after of replies) {
    setTimeout(() => { arrived.push(Date.now() - t0); mod.record('<-', JSON.stringify({ type: 'render' })); }, after);
  }
  await mod.settle(page);
  const done = Date.now() - t0;
  const seen = arrived.length; // frames that had arrived when settle() resolved
  await sleep(Math.max(0, ...replies) + 50 - done);
  return { done, early: seen < replies.length };
}

(async () => {
  const [current, previous] = process.argv.slice(2);
  const cases = [
    ['reply after 60 ms', [60]],
    ['reply after 250 ms', [250]],
    ['reply after 600 ms', [600]],
    ['reply at 100 ms, trailing render at 200 ms', [100, 200]],
    ['no reply', []],
  ];
  let failed = false;
  for (const [label, file] of [['current', current], ['previous', previous]]) {
    for (const [name, replies] of cases) {
      const results = [];
      for (let i = 0; i < 10; i += 1) results.push(await run(file, replies));
      const early = results.filter(result => result.early).length;
      const times = results.map(result => result.done);
      console.log(`${label.padEnd(8)} ${name.padEnd(44)} resolved before the last frame: ${early}/10; resolved at ${Math.min(...times)}-${Math.max(...times)} ms`);
      if (label === 'current' && early > 0) failed = true;
    }
  }
  if (failed) { console.log('FAIL: the current settle() resolved before a reply'); process.exit(1); }
  console.log('OK: the current settle() never resolved before a reply');
})();
