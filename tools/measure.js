/* Start time, memory and idle processor use of a window that prints "painted" after its first drawing.
     node tools/measure.js path/to/window.exe [ARGUMENTS]
   Start: median of 5 after one warm-up. Memory and idle use: after 7 s, which includes a scan if a
   drive is given, over 5 s of rest. Copied from the perfboard planner and shortened. */
const { spawn, execFileSync } = require('child_process'), fs = require('fs'), path = require('path');
const sleep = ms => new Promise(r => setTimeout(r, ms)), median = a => a.slice().sort((x, y) => x - y)[a.length >> 1];
const [what, ...rest] = process.argv.slice(2);
const sample = pid => JSON.parse(execFileSync('powershell', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path.join(__dirname, 'sample.ps1'), '-RootPid', String(pid), '-Seconds', '5'], { encoding: 'utf8' }));
const run = args => new Promise((res, rej) => { const t0 = performance.now(), p = spawn(what, args, { stdio: ['ignore', 'pipe', 'inherit'] }); let s = ''; p.stdout.on('data', d => { s += d; if (/painted/.test(s)) res({ p, ms: performance.now() - t0 }); }); p.on('error', rej); p.on('exit', c => rej(new Error('ended early with code ' + c))); });
const stop = async r => { const gone = new Promise(k => r.p.on('exit', k)); r.p.kill(); await gone; await sleep(200); };
(async () => {
  const starts = [], plain = rest.filter(a => a.startsWith('--')); await stop(await run(plain));
  for (let i = 0; i < 5; i++) { const r = await run(plain); starts.push(r.ms); await stop(r); }
  const r = await run(rest); await sleep(+process.env.REST_MS || 7000); const use = sample(r.p.pid); await stop(r);
  console.log(JSON.stringify(Object.assign({ what: path.basename(what), arguments: rest.join(' '), startMs: Math.round(median(starts)), starts: starts.map(Math.round) }, use, { exeKB: Math.round(fs.statSync(what).size / 1024) })));
})().catch(e => { console.error(e); process.exit(1); });
