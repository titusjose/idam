// Puts the larger pictures of win/app.ico, which are PNGs, into a Mac icon.  node mac/icns.js OUT.icns
const fs = require('fs'), path = require('path'), ico = fs.readFileSync(path.join(__dirname, '../win/app.ico'));
const png = {};
for (let i = 0; i < ico.readUInt16LE(4); i++) { const o = 6 + 16 * i, at = ico.readUInt32LE(o + 12), b = ico.subarray(at, at + ico.readUInt32LE(o + 8)); if (b.readUInt32BE(0) === 0x89504E47) png[ico[o] || 256] = b; }
// 32 points on a fine screen, 256 points, and 128 points on a fine screen; macOS makes the others
const parts = [['ic12', 64], ['ic08', 256], ['ic13', 256]].map(([kind, size]) => { const h = Buffer.alloc(8); h.write(kind); h.writeUInt32BE(png[size].length + 8, 4); return Buffer.concat([h, png[size]]); });
const head = Buffer.alloc(8); head.write('icns'); head.writeUInt32BE(8 + parts.reduce((n, p) => n + p.length, 0), 4);
fs.writeFileSync(process.argv[2], Buffer.concat([head, ...parts]));
