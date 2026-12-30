// The part of CHANGELOG.md for one version, for a release.  node tools/notes.js 0.4.0
const s = require('fs').readFileSync(require('path').join(__dirname, '../CHANGELOG.md'), 'utf8').replace(/\r/g, ''), v = process.argv[2];
const part = s.split(/^## /m).find(p => p.startsWith(v + ' '));
if (!part) { console.error(`CHANGELOG.md has nothing about ${v}`); process.exit(1); }
console.log(part.split('\n').slice(1).join('\n').trim());
