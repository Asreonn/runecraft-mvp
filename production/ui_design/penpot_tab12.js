// RuneCraft top tab face v12 — light stone that REPEATS across instead of stretching (user, 2026-11-03: "the light
// parts of the panels are broken by the nine-slice; keep the same pattern without stretching").
// 156×46 design px, nine-slice margin 14: end caps carry the bevel, crack and corner shading; the centre
// (x 14–142) has only a vertical gradient and grain that sits fully inside one period, so copies join without seams.
// Run INSIDE Penpot after penpot_stone_v4.js + penpot_v8_kit.js (storage.S4); served by load_penpot_kit.sh.
const S4 = storage.S4;
const P = S4.P2;
S4.tab12 = (state) => {
  const w = 156, h = 46, on = state === 'on', r = S4.mul(S4.fnv('tab12')), M = 14;
  const face = [S4.ROCK[0], S4.ROCK[2]];
  let b = `<defs><linearGradient id="t12${state}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${S4.shade(face[0], 1.04)}"/><stop offset="1" stop-color="${S4.shade(face[1], 0.96)}"/></linearGradient></defs>`;
  // lip under the face, then the face itself (chamfered), outlined
  b += `<polygon points="${P(S4.ch(4, 8, w - 8, h - 9, 6))}" fill="#6E6A76" stroke="#100F14" stroke-width="1.6"/>`;
  b += `<polygon points="${P(S4.ch(1, 1, w - 2, h - 8, 6))}" fill="url(#t12${state})" stroke="#100F14" stroke-width="1.8"/>`;
  b += `<rect x="3" y="2.5" width="${w - 6}" height="1.4" fill="#FFFFFF" fill-opacity="0.45"/>`;
  // grain: same pattern in every centre period; caps get their own
  const speck = (x0, x1, n, seed) => { const q = S4.mul(seed); let o = ''; for (let i = 0; i < n; i++) { const s = 1 + Math.floor(q() * 2), x = x0 + 1 + q() * (x1 - x0 - 2 - s), y = 6 + q() * (h - 18); o += `<rect x="${x.toFixed(1)}" y="${y.toFixed(1)}" width="${s}" height="${s}" fill="#000000" fill-opacity="${(0.1 + q() * 0.12).toFixed(2)}"/>`; } return o; };
  b += speck(M, w - M, 26, 77) + speck(3, M, 3, 11) + speck(w - M, w - 3, 3, 13);
  // top-edge chips: two in the centre period (repeat cleanly), one per cap
  for (const x of [40, 98]) b += `<polygon points="${x},1 ${x + 3},1 ${x + 1.5},3.4" fill="#100F14" fill-opacity="0.75"/>`;
  // caps only: corner shade and a hairline crack on the right cap
  b += `<polygon points="${P([[w - M, 2], [w - 7, 2], [w - 2, 7], [w - 2, h - 13], [w - M, h - 9]])}" fill="#000000" fill-opacity="0.07"/>`;
  b += `<polyline points="${w - 9},3 ${w - 10.5},9 ${w - 9.5},15" fill="none" stroke="#100F14" stroke-opacity="0.55" stroke-width="1"/>`;
  if (on) b += `<rect x="9" y="${h - 14}" width="${w - 18}" height="3" rx="1.5" fill="${S4.GOLD}"/>`;
  return S4.svg(w, h, b);
};
S4.tab12Boards = (x0, y0) => ['off', 'on'].map((st, i) => {
  const key = 'tab12_' + st, old = penpot.currentPage.root.children.find(s => s.name === 'rcui / ' + key);
  if (old) old.remove();
  const b = S4.frameBoard(S4.tab12(st), 'rcui / ' + key, 156, 46);
  b.x = x0 + i * 170; b.y = y0;
  return {key, id: b.id};
});
