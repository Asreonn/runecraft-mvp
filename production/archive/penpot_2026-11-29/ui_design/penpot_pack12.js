// RuneCraft pack face v12 — a sealed, rune-bound reliquary (user, 2026-11-03: "packs feel overflowing; the tower
// cards are great because they are castle-like — give packs a magical sealed-pack feel").
// Run INSIDE Penpot after penpot_stone_v4.js + penpot_v8_kit.js (storage.S4); served by load_penpot_kit.sh.
// Size stays 129×196 so the merchant grid, highlight and ritual layout keep working. Layout contract (1x px):
//   stone frame t=11 · dark reliquary well y 11–126 · kind medallion centre (64.5, 50) r 27 (icon 40×40 by code)
//   iron binding strap x 59–70 above the band · binding band y 86–100 · wax seal + quality gem (64.5, 93)
//   "pick" line y 104–120 (code, centred, on the well) · name plaque y 132–154 · price seat (34,158) 60×22
// Quality reads from colour only: halo, glyph ring, seal gem, plaque line; rare+ corner sparks, epic+ brackets,
// legendary gold filigree on the medallion. Everything stays inside 0..w × 0..h.
const S4 = storage.S4;
const P = S4.P2;
S4.pack12 = (w, h, q) => {
  const col = S4.RAR[q], n = S4.RANK[q], r = S4.mul(S4.fnv('pack12' + q)), t = 11, cx = w / 2, cy = 50;
  let b = `<defs><linearGradient id="p12f${q}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#BDB8C3"/><stop offset="1" stop-color="#99939F"/></linearGradient>`
    + `<radialGradient id="p12h${q}" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="${col}" stop-opacity="${(0.14 + 0.07 * n).toFixed(2)}"/><stop offset="0.65" stop-color="${col}" stop-opacity="${(0.05 + 0.025 * n).toFixed(2)}"/><stop offset="1" stop-color="${col}" stop-opacity="0"/></radialGradient>`
    + `<linearGradient id="p12i${q}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5A5663"/><stop offset="0.5" stop-color="#46434E"/><stop offset="1" stop-color="#34313B"/></linearGradient></defs>`;
  b += `<polygon points="${P(S4.ch(0, 0, w, h, 10))}" fill="url(#p12f${q})" stroke="#100F14" stroke-width="2"/>`;
  b += S4.blockFrame(0, 0, w, h, t, r);
  // reliquary well
  const well = S4.ch(t, t, w - 2 * t, 126 - t, 6);
  b += S4.darkWell(P(well), 'p12w' + q);
  b += `<ellipse cx="${cx}" cy="${cy}" rx="50" ry="46" fill="url(#p12h${q})"/>`;
  // rune band around the medallion: soft light, two carved rings and glyphs between them (never across a line)
  b += `<circle cx="${cx}" cy="${cy}" r="39" fill="none" stroke="${col}" stroke-opacity="${(0.07 + 0.035 * n).toFixed(3)}" stroke-width="11"/>`;
  b += S4.carve(`<circle cx="${cx}" cy="${cy}" r="33.5"/>`, 0.9, 0.4) + S4.carve(`<circle cx="${cx}" cy="${cy}" r="44.5"/>`, 0.9, 0.4);
  for (let i = 0; i < 16; i++) {
    const a = (i * 22.5 + 11.25) * Math.PI / 180, x = cx + Math.cos(a) * 39, y = cy + Math.sin(a) * 39;
    if (y > 80 || Math.abs(x - cx) < 8 && y < cy) continue; // under the band / the ribbon
    b += S4.glyphK(x, y, (cx - x) / 39, (cy - y) / 39, 2.9, (i * 7 + n) % S4.RUNES, 0.6 + 0.08 * n).split(`stroke="${S4.INK}"`).join(`stroke="${col}"`);
  }
  // ribbon in the quality colour from the top of the well down to the seal: the pack is tied shut
  const rb = S4.shade(col, 0.42), re = S4.shade(col, 0.8);
  b += `<rect x="${cx - 6}" y="${t}" width="12" height="${86 - t}" fill="${rb}" stroke="#100F14" stroke-width="1.3"/>`;
  b += `<line x1="${cx - 3.5}" y1="${t + 2}" x2="${cx - 3.5}" y2="84" stroke="${re}" stroke-opacity="0.7" stroke-width="0.8" stroke-dasharray="2 2"/><line x1="${cx + 3.5}" y1="${t + 2}" x2="${cx + 3.5}" y2="84" stroke="${re}" stroke-opacity="0.7" stroke-width="0.8" stroke-dasharray="2 2"/>`;
  // kind medallion: octagonal stone ring, dark window (the kind icon is laid on it by the game)
  const mo = S4.poly(cx, cy, 8, 29, 22.5), mi = S4.poly(cx, cy, 8, 23, 22.5);
  b += `<polygon points="${P(mo)}" fill="#A7A1B0" stroke="#100F14" stroke-width="1.8"/>`;
  for (let i = 0; i < 8; i++) b += `<line x1="${mo[i][0].toFixed(1)}" y1="${mo[i][1].toFixed(1)}" x2="${mi[i][0].toFixed(1)}" y2="${mi[i][1].toFixed(1)}" stroke="#100F14" stroke-opacity="0.55" stroke-width="1.1"/>`;
  b += `<polygon points="${P(mi)}" fill="#15141B" stroke="#08080B" stroke-width="1.4"/>`;
  b += `<polygon points="${P(S4.poly(cx, cy, 8, 20.5, 22.5))}" fill="none" stroke="${col}" stroke-opacity="${(0.45 + 0.1 * n).toFixed(2)}" stroke-width="1.2"/>`;
  if (n >= 5) for (let i = 0; i < 8; i += 2) { const [x, y] = mo[i]; b += `<polygon points="${P(S4.dia(x, y, 4.2, cx, cy))}" fill="${col}" stroke="#100F14" stroke-width="1"/>`; }
  // binding band wrapped across the well, iron with rivets; the wax seal carries the quality gem
  b += `<rect x="${t - 1}" y="86" width="${w - 2 * t + 2}" height="14" fill="url(#p12i${q})" stroke="#100F14" stroke-width="1.4"/>`;
  b += `<rect x="${t - 1}" y="86" width="${w - 2 * t + 2}" height="2" fill="#FFFFFF" fill-opacity="0.2"/><rect x="${t - 1}" y="98" width="${w - 2 * t + 2}" height="2" fill="#000000" fill-opacity="0.35"/>`;
  for (const x of [t + 6, w - t - 6, cx - 24, cx + 24]) b += `<circle cx="${x}" cy="93" r="1.9" fill="#C9C4CE" stroke="#100F14" stroke-width="0.9"/>`;
  const seal = S4.poly(cx, 93, 10, 14, 0);
  b += `<polygon points="${P(seal)}" fill="${S4.shade(col, 0.55)}" stroke="#100F14" stroke-width="1.5"/>`;
  b += `<polygon points="${P(S4.poly(cx, 93, 10, 11, 18))}" fill="none" stroke="${S4.shade(col, 0.9)}" stroke-opacity="0.8" stroke-width="1"/>`;
  b += S4.gemCut(cx, 93, 6.5, col, false);
  // carved pick slot under the band (the game writes "pick 1 of 4" here, centred)
  b += `<polygon points="${P(S4.ch(22, 105, w - 44, 16, 5))}" fill="#111017" stroke="#08080B" stroke-width="1.2"/><polyline points="${P([[23, 120], [w - 27, 120], [w - 23, 116]])}" fill="none" stroke="#FFFFFF" stroke-opacity="0.12" stroke-width="1"/>`;
  // rare and up: small sparks in the well corners (static art; motion is the game's job)
  if (n >= 3) for (const [x, y] of [[t + 9, t + 9], [w - t - 9, t + 9]]) b += `<polygon points="${P([[x, y - 5], [x + 1.4, y - 1.4], [x + 5, y], [x + 1.4, y + 1.4], [x, y + 5], [x - 1.4, y + 1.4], [x - 5, y], [x - 1.4, y - 1.4]])}" fill="${col}" fill-opacity="0.85"/>`;
  // name plaque with the quality line, and the price seat
  b += `<polygon points="${P(S4.ch(t - 2, 132, w - 2 * t + 4, 22, 4))}" fill="#1C1B21" stroke="#08080B" stroke-width="1.3"/><rect x="${t + 6}" y="132" width="${w - 2 * t - 12}" height="2" fill="${col}" fill-opacity="0.9"/>`;
  b += S4.seat(34, 158, 60, 22) + S4.moss(14, 4, 30, r, 0.5);
  if (n >= 4) b += S4.brackets(w, h, col, 10);
  return S4.svg(w, h, b);
};
// Preview / export boards "rcui / pack12_<quality>" on the current page at (x, y).
S4.pack12Boards = async (x0, y0, upload = false) => {
  const out = [];
  for (let i = 0; i < S4.Q.length; i++) {
    const q = S4.Q[i], key = 'pack12_' + q;
    const old = penpot.currentPage.root.children.find(s => s.name === 'rcui / ' + key);
    if (old) old.remove();
    const b = S4.frameBoard(S4.pack12(129, 196, q), 'rcui / ' + key, 129, 196);
    b.x = x0 + i * 141; b.y = y0;
    if (upload) await penpot.uploadMediaData('rcui__' + key, await b.export({type: 'png', scale: 2}), 'image/png');
    out.push({key, id: b.id});
  }
  return out;
};
