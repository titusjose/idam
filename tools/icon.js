// Draws win/app.ico: a ring that is three quarters full. node tools/icon.js
const fs = require('fs'), path = require('path'), sizes = [16, 20, 24, 32, 48];
const picture = n => { const px = Buffer.alloc(n * n * 4), S = 8;
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { let on = 0, off = 0;
    for (let j = 0; j < S; j++) for (let i = 0; i < S; i++) { const dx = (x + (i + .5) / S) / n - .5, dy = (y + (j + .5) / S) / n - .5, d = Math.hypot(dx, dy); if (d > .47 || d < .25) continue; const a = (Math.atan2(dx, -dy) / Math.PI / 2 + 1) % 1; a < .75 ? on++ : off++; }
    const t = on + off, at = ((n - 1 - y) * n + x) * 4; if (!t) continue; const c = [0, 1, 2].map(k => Math.round(([0xD4, 0x78, 0x00][k] * on + [0xB8, 0xB0, 0xA8][k] * off) / t)); px.set([...c, Math.round(t / S / S * 255)], at); }
  const h = Buffer.alloc(40); h.writeUInt32LE(40, 0); h.writeInt32LE(n, 4); h.writeInt32LE(n * 2, 8); h.writeUInt16LE(1, 12); h.writeUInt16LE(32, 14); return Buffer.concat([h, px, Buffer.alloc(Math.ceil(n / 32) * 4 * n)]); };
const all = sizes.map(picture), head = Buffer.alloc(6 + 16 * all.length); head.writeUInt16LE(1, 2); head.writeUInt16LE(all.length, 4); let at = head.length;
all.forEach((b, i) => { const o = 6 + 16 * i; head[o] = head[o + 1] = sizes[i]; head.writeUInt16LE(1, o + 4); head.writeUInt16LE(32, o + 6); head.writeUInt32LE(b.length, o + 8); head.writeUInt32LE(at, o + 12); at += b.length; });
fs.writeFileSync(path.join(__dirname, '../win/app.ico'), Buffer.concat([head, ...all]));
