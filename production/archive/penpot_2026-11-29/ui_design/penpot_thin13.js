// Thin, calm HUD frames (user, 2026-11-04: "the frames of the top / left bars are still thick; they must not draw
// attention — thin the frames in general"; "the edge's inner colour and the centre's inner colour are not the same";
// "the moss stays"). Run in Penpot after penpot_stone_v4.js, penpot_v8_kit.js and penpot_repair9.js.
//  - stone band 8 px (was 14), corner stones 14 px (was 22), muted stone tones, thin outline, faint highlight;
//  - ONE flat face colour (#3B3842) everywhere inside the band: no gradient and no grain, so a stretched / tiled
//    nine-slice centre reads exactly like the area next to the frame;
//  - the moss tufts on the top band stay (fewer).
const T13 = {};
T13.TONES = ['#A7A3AD', '#9C98A3', '#928E99', '#88848F'];
T13.block = (x, y, w, h, r, tone, vert) => {
  const P = storage.S4.P2, O = storage.S4.OUT, id = 'tb' + (++storage.S4.gid), c = 1.4;
  const face = [[x + c, y], [x + w - c, y], [x + w, y + c], [x + w, y + h - c], [x + w - c, y + h], [x + c, y + h], [x, y + h - c], [x, y + c]];
  let o = `<defs><linearGradient id="${id}" x1="0" y1="0" x2="${vert ? 1 : 0}" y2="${vert ? 0 : 1}"><stop offset="0" stop-color="${storage.S4.shade(tone, 1.05)}"/><stop offset="1" stop-color="${storage.S4.shade(tone, 0.9)}"/></linearGradient></defs>`;
  o += `<polygon points="${P(face)}" fill="url(#${id})"/>`;
  for (let i = 0; i < Math.floor(w * h / 120); i++) o += `<rect x="${(x + 2 + r() * Math.max(1, w - 4)).toFixed(1)}" y="${(y + 1.5 + r() * Math.max(1, h - 3)).toFixed(1)}" width="1" height="1" fill="#000000" fill-opacity="${(0.08 + r() * 0.08).toFixed(2)}"/>`;
  o += `<polyline points="${P([[x + 0.6, y + h - c], [x + 0.6, y + c], [x + c, y + 0.6], [x + w - c, y + 0.6]])}" fill="none" stroke="#FFFFFF" stroke-opacity="0.22" stroke-width="1"/>`;
  return o + `<polygon points="${P(face)}" fill="none" stroke="${O}" stroke-opacity="0.85" stroke-width="1.2" stroke-linejoin="round"/>`;
};
// Smaller stones (user, 2026-11-04: "the stone bricks could be a bit smaller"): 12–26 px runs (were 22–44).
T13.LIGHT = ['#C4C0C8', '#B7B3BC', '#ABA7B1', '#A09CA6'];   // the cards' lighter, game-like stone
T13.run = (x0, y0, len, thick, r, horiz, tones = T13.TONES) => {
  let o = '', pos = 0;
  while (pos < len - 0.5) {
    let seg = 12 + r() * 14; if (len - pos - seg < 8) seg = len - pos;   // no sliver at the end
    const tone = tones[Math.floor(r() * tones.length)];
    o += horiz ? T13.block(x0 + pos, y0, seg, thick, r, tone, false) : T13.block(x0, y0 + pos, thick, seg, r, tone, true);
    pos += seg;
    if (T13._seams && pos < len - 0.5) T13._seams.push({horiz, at: (horiz ? x0 : y0) + pos, band: horiz ? y0 : x0, thick});   // brick joints, for seam moss
  }
  return o;
};
// A small-brick wall (staggered rows), for bands thicker than one stone (card price bands).
T13.wall = (x, y, w, h, r, tones = T13.LIGHT, row = 15) => {
  let o = '', yy = y, k = 0;
  while (yy < y + h - 0.5) { const hh = Math.min(row, y + h - yy); const off = k % 2 ? 7 : 0; if (off) o += T13.block(x, yy, off, hh, r, tones[Math.floor(r() * tones.length)], false); o += T13.run(x + off, yy, w - off, hh, r, true, tones); yy += hh; k++; }
  return o;
};
T13.frame = (x, y, w, h, t, r, tones = T13.LIGHT) => T13.run(x, y, w, t, r, true, tones) + T13.run(x, y + h - t, w, t, r, true, tones) + T13.run(x, y + t, h - 2 * t, t, r, false, tones) + T13.run(x + w - t, y + t, h - 2 * t, t, r, false, tones);
T13.slab = (w, h, name, o = {}) => {
  const S = storage.S4, P = S.P2, F = o.frame || 8, C = o.corner || 14, r = S.mul(S.fnv(name));
  let b = `<polygon points="${P(S.ch(F * 0.5, F * 0.5, w - F, h - F, C * 0.3))}" fill="${S.V8.FACE}"/>`;
  b += T13.run(C - 1, 0, w - 2 * C + 2, F, r, true) + T13.run(C - 1, h - F, w - 2 * C + 2, F, r, true);
  b += T13.run(0, C - 1, h - 2 * C + 2, F, r, false) + T13.run(w - F, C - 1, h - 2 * C + 2, F, r, false);
  if (o.moss !== false) b += S.moss(C + 6, 1, Math.max(40, w - 2 * C - 12), r, o.mossAmount || 0.3);
  for (const [cx, cy] of [[C / 2, C / 2], [w - C / 2, C / 2], [w - C / 2, h - C / 2], [C / 2, h - C / 2]]) b += T13.block(cx - C / 2, cy - C / 2, C, C, r, T13.TONES[1], false);
  return S.svg(w, h, b);
};
// 160 × 160 export (8 px transparent pad) like panel9_v2, so the nine-slice margins stay simple: frame + corner = 22.
T13.panel = () => storage.R9.wrap(T13.slab(144, 144, 'thin13-panel'), 160, 160, 8);
storage.T13 = T13;
