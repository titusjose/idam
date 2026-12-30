// Draws win/app.ico and the logo pictures in docs/img from blocks.  node tools/icon.js [FOLDER for a look at the sizes]
// The logo's rows are in core/about.blood. The icon is its first letter with a bar of its own.
const fs = require('fs'), path = require('path'), zlib = require('zlib'), at = p => path.join(__dirname, '..', p);
const logo = [...fs.readFileSync(at('core/about.blood'), 'utf8').matchAll(/"([.MEF]{29})"/g)].map(m => m[1]);
const icon = ['.MM.E.MM.', 'M..M.M..M', 'MMM.E...M', 'M.M.E...M', 'MMM.E...M', '....E..M.', '.MMMEMM..', 'M........', '.MMMMMFFF'];
if (logo.length !== 9) throw new Error('core/about.blood: the logo should have 9 rows');
const LIGHT = { M: '#1F6BFF', E: '#10204A', F: '#35C8F5' }, DARK = { M: '#8FC3FF', E: '#FFFFFF', F: '#7FE3FF' }, TILE = { M: '#9CCBFF', E: '#FFFFFF', F: '#7FE3FF' };
const n2 = v => +v.toFixed(2);

// SVG
const blocks = (rows, ink, x, y, step, size, r) => Object.keys(ink).map(k => `<path fill="${ink[k]}" d="${rows.map((l, j) => [...l].map((c, i) => c !== k ? '' : `M${n2(x + i * step + r)} ${n2(y + j * step)}h${n2(size - 2 * r)}a${r} ${r} 0 0 1 ${r} ${r}v${n2(size - 2 * r)}a${r} ${r} 0 0 1-${r} ${r}h-${n2(size - 2 * r)}a${r} ${r} 0 0 1-${r}-${r}v-${n2(size - 2 * r)}a${r} ${r} 0 0 1 ${r}-${r}z`).join('')).join('')}"/>`).join('');
fs.mkdirSync(at('docs/img'), { recursive: true });
for (const [name, ink] of [['idam-light', LIGHT], ['idam-dark', DARK]]) fs.writeFileSync(at(`docs/img/${name}.svg`), `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 577.4 177.4" role="img" aria-label="Idam">${blocks(logo, ink, 0, 0, 20, 17.4, 2.6)}</svg>\n`);
fs.writeFileSync(at('docs/img/icon.svg'), `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" role="img" aria-label="Idam"><defs><linearGradient id="g" x1="0" y1="0" x2=".6" y2="1"><stop stop-color="#2F8CFF"/><stop offset="1" stop-color="#0B3FB8"/></linearGradient></defs><rect x="8" y="8" width="240" height="240" rx="54" fill="url(#g)"/>${blocks(icon, TILE, 51.9, 51.9, 17, 16.2, 2.4)}</svg>\n`);

// The icon in pixels. Small ones get whole pixels for each block, so that the strokes stay sharp:
// [size, pixels for a block, margin around the tile]
const SIZES = [[16, 1, 0], [20, 2, 0], [24, 2, 0], [32, 2, 0], [40, 3, 1], [48, 3, 1], [64, 5, 2], [256, 0, 8]];
const rgb = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)), S = 8;
function picture([n, step, margin]) {
  const px = Buffer.alloc(n * n * 4), w = n - 2 * margin, r = w * 54 / 240, A = rgb('#2F8CFF'), B = rgb('#0B3FB8'), left = step ? Math.floor((n - 9 * step) / 2) : 51.9, st = step || 17, size = step || 16.2;
  const inTile = (x, y) => { const dx = Math.max(margin + r - x, x - (n - margin - r), 0), dy = Math.max(margin + r - y, y - (n - margin - r), 0); return x >= margin && y >= margin && x <= n - margin && y <= n - margin && dx * dx + dy * dy <= r * r; };
  const block = (x, y) => { const i = Math.floor((x - left) / st), j = Math.floor((y - left) / st), c = (icon[j] || '')[i]; if (!c || c === '.') return null; const u = x - left - i * st, v = y - left - j * st; if (u > size || v > size) return null;
    if (!step) { const q = 2.4, dx = Math.max(q - u, u - size + q, 0), dy = Math.max(q - v, v - size + q, 0); if (dx * dx + dy * dy > q * q) return null; } return rgb(TILE[c]); };
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const sum = [0, 0, 0]; let on = 0;
    for (let j = 0; j < S; j++) for (let i = 0; i < S; i++) { const X = x + (i + .5) / S, Y = y + (j + .5) / S; if (!inTile(X, Y)) continue; on++;
      const t = Math.min(1, Math.max(0, ((X - margin) / w * .6 + (Y - margin) / w) / 1.36)), c = block(X, Y) || A.map((a, k) => a + (B[k] - a) * t); c.forEach((v, k) => sum[k] += v); }
    if (on) px.set([...sum.map(v => Math.round(v / on)), Math.round(on / S / S * 255)], (y * n + x) * 4); }
  return px; }
const crc = b => { let c = -1; for (const v of b) { c ^= v; for (let k = 0; k < 8; k++) c = c >>> 1 ^ (c & 1 ? 0xEDB88320 : 0); } return ~c >>> 0; };
function png(n, px) { const part = (t, d) => { const b = Buffer.concat([Buffer.from(t), d]), l = Buffer.alloc(4), e = Buffer.alloc(4); l.writeUInt32BE(d.length); e.writeUInt32BE(crc(b)); return Buffer.concat([l, b, e]); };
  const h = Buffer.alloc(13); h.writeUInt32BE(n, 0); h.writeUInt32BE(n, 4); h[8] = 8; h[9] = 6; const raw = Buffer.alloc(n * (n * 4 + 1)); for (let y = 0; y < n; y++) px.copy(raw, y * (n * 4 + 1) + 1, y * n * 4, (y + 1) * n * 4);
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), part('IHDR', h), part('IDAT', zlib.deflateSync(raw, { level: 9 })), part('IEND', Buffer.alloc(0))]); }
function bmp(n, px) { const h = Buffer.alloc(40), d = Buffer.alloc(n * n * 4); h.writeUInt32LE(40, 0); h.writeInt32LE(n, 4); h.writeInt32LE(n * 2, 8); h.writeUInt16LE(1, 12); h.writeUInt16LE(32, 14);
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const s = (y * n + x) * 4, t = ((n - 1 - y) * n + x) * 4; d[t] = px[s + 2]; d[t + 1] = px[s + 1]; d[t + 2] = px[s]; d[t + 3] = px[s + 3]; } return Buffer.concat([h, d, Buffer.alloc(Math.ceil(n / 32) * 4 * n)]); }
const all = SIZES.map(s => { const px = picture(s); if (process.argv[2]) fs.writeFileSync(path.join(process.argv[2], `icon-${s[0]}.png`), png(s[0], px)); return [s[0], s[0] < 40 ? bmp(s[0], px) : png(s[0], px)]; });
const head = Buffer.alloc(6 + 16 * all.length); head.writeUInt16LE(1, 2); head.writeUInt16LE(all.length, 4); let pos = head.length;
all.forEach(([n, b], i) => { const o = 6 + 16 * i; head[o] = head[o + 1] = n & 255; head.writeUInt16LE(1, o + 4); head.writeUInt16LE(32, o + 6); head.writeUInt32LE(b.length, o + 8); head.writeUInt32LE(pos, o + 12); pos += b.length; });
fs.writeFileSync(at('win/app.ico'), Buffer.concat([head, ...all.map(a => a[1])]));
