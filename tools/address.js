// The addresses of the repository and the home page, everywhere they are used: About, the README and the pages.
//   node tools/address.js OWNER/REPO [HOME PAGE]      sets them; the home page is GitHub Pages' own unless given
//   node tools/address.js                             shows them; ends with 1 while they are placeholders
const fs = require('fs'), path = require('path'), at = p => path.join(__dirname, '..', p);
const files = ['core/about.blood', 'README.md', 'docs/index.html', 'docs/guide.html', 'docs/faq.html', ...['mac', 'android'].flatMap(k => ['', '-guide', '-faq'].map(p => `docs/${k}${p}.html`))], read = f => fs.readFileSync(at(f), 'utf8');
const home = read('core/about.blood').match(/HOME: str = "([^"]+)"/)[1], repo = read('docs/index.html').match(/<a href="([^"]+)">Source<\/a>/)[1];
const [to, page] = process.argv.slice(2);
if (!to) { console.log(`repository ${repo}\nhome page  ${home}`); const open = /example\.com/.test(home + repo); if (open) console.log('These are placeholders: node tools/address.js OWNER/REPO'); process.exit(open ? 1 : 0); }
if (!/^[\w.-]+\/[\w.-]+$/.test(to) || page && !/^https:\/\/[^\s"<>]+$/.test(page)) { console.error('use OWNER/REPO, and a home page that starts with https://'); process.exit(1); }
const [owner, name] = to.split('/'), newRepo = `https://github.com/${to}`, newHome = page || (name.toLowerCase() === `${owner}.github.io`.toLowerCase() ? `https://${owner.toLowerCase()}.github.io/` : `https://${owner.toLowerCase()}.github.io/${name}/`);
// the longer one first: one address can be the start of the other
const swap = [[repo, newRepo], [home, newHome]].sort((a, b) => b[0].length - a[0].length);
for (const f of files) { const s = read(f), t = s.split(new RegExp(`(${swap.map(p => p[0].replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('|')})`)).map(x => (swap.find(p => p[0] === x) || [0, x])[1]).join(''); if (t !== s) { fs.writeFileSync(at(f), t); console.log('changed', f); } }
console.log(`repository ${newRepo}\nhome page  ${newHome}\nBuild again: About has the address in it.`);
