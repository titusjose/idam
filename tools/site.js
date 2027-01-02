// Makes the site that is published: a copy of docs/ with the version, the exe's size and, if given, new pictures.
//   node tools/site.js EXE [FOLDER WITH PICTURES]      makes build/site
//   node tools/site.js EXE --here                      brings the figures in docs/ itself up to date
// Needs the portable zip beside the exe: tools/pack.ps1 makes it.
// Links to other downloads, such as the Mac trial's, stay: only tags that start with v are versions of the Windows app.
// docs/ alone works too: open docs/index.html.
const fs = require('fs'), path = require('path'), at = p => path.join(__dirname, '..', p);
const [exe, given] = process.argv.slice(2), here = given === '--here', out = here ? at('docs') : at('build/site');
if (!exe) { console.error('which exe?'); process.exit(1); }
const about = fs.readFileSync(at('core/about.blood'), 'utf8'), kb = f => Math.ceil(fs.statSync(f).size / 1024) + ' KB', version = about.match(/VERSION: str = "([^"]+)"/)[1], zip = `idam-${version}-portable-x64.zip`;
const packed = path.join(path.dirname(exe), zip); if (!fs.existsSync(packed)) { console.error(`no ${packed}: run tools/pack.ps1`); process.exit(1); }
const fill = { version, size: kb(exe), zip, zipsize: kb(packed) };
if (!here) { fs.rmSync(out, { recursive: true, force: true }); fs.cpSync(at('docs'), out, { recursive: true }); }
if (given && !here && fs.existsSync(given)) for (const f of fs.readdirSync(given)) if (fs.existsSync(path.join(out, 'img', f))) { fs.copyFileSync(path.join(given, f), path.join(out, 'img', f)); console.log('new picture', f); }
let wrong = 0; const pages = fs.readdirSync(out).filter(f => f.endsWith('.html'));
for (const f of pages) {
  const s = fs.readFileSync(path.join(out, f), 'utf8').replace(/(data-fill="(\w+)">)[^<]*/g, (all, tag, name) => { if (!fill[name]) throw new Error(`${f}: nothing to fill ${name} with`); return tag + fill[name]; })
    .replace(/(\/releases\/download\/)v[^"]*/g, `$1v${version}/${zip}`);
  fs.writeFileSync(path.join(out, f), s);
  for (const [, url] of s.matchAll(/(?:href|src|srcset)="([^"]+)"/g)) { if (/^https?:/.test(url)) continue; const [file, id] = url.split('#'), p = path.join(out, file || f);
    if (!fs.existsSync(p) || id && !fs.readFileSync(p, 'utf8').includes(`id="${id}"`)) { console.error(`${f}: ${url} leads nowhere`); wrong++; } }
}
console.log(`${pages.length} pages, version ${fill.version}, ${fill.size}, ${wrong} wrong links`); process.exit(wrong ? 1 : 0);
