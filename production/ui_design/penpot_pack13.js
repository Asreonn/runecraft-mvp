// RuneCraft pack face v13 — a calm rune seal (user, 2026-11-04: "the pack designs are far too cramped and suffocating;
// there are gaps in the lights between the frame and the runes, a white outer frame — mask the corners too; you may
// drop the pack and make something runic instead"). Replaces pack12 (15 layers in 129×196).
// Run INSIDE Penpot after penpot_stone_v4.js + penpot_v8_kit.js (storage.S4); served by load_penpot_kit.sh.
// Layout contract (1x px, 129×196, same size as before so the grid / highlight / ritual keep working):
//   silhouette chamfer 12, everything clipped to it (no corner gaps, no light leaking outside)
//   sigil centre (64.5, 62): dark disc r 34, rune ring r 41–51; kind icon 40×40 by code at (44.5, 42)
//   seal gem (64.5, 110) · "pick K of N" line y 120–136 (code) · name plaque y 140–162 · price seat (34, 167) 60×22
// Quality reads from colour only: inner line, sigil ring + runes, soft glow, seal gem, plaque line; epic+ adds four
// small diamonds on the ring, legendary a second faint ring. Nothing white, nothing bright on the frame.
const S4 = storage.S4;
const P = S4.P2;
S4.pack13 = (w, h, q) => {
  const col = S4.RAR[q], n = S4.RANK[q], cx = w / 2, cy = 62, sil = P(S4.ch(1, 1, w - 2, h - 2, 12)), id = 'p13' + q;
  let b = `<defs><clipPath id="${id}c"><polygon points="${sil}"/></clipPath>`
    + `<linearGradient id="${id}f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#34313C"/><stop offset="1" stop-color="#1E1C24"/></linearGradient>`
    + `<radialGradient id="${id}g" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="${col}" stop-opacity="${(0.10 + 0.05 * n).toFixed(2)}"/><stop offset="0.7" stop-color="${col}" stop-opacity="${(0.03 + 0.015 * n).toFixed(3)}"/><stop offset="1" stop-color="${col}" stop-opacity="0"/></radialGradient></defs>`;
  b += `<g clip-path="url(#${id}c)">`;
  b += `<polygon points="${sil}" fill="url(#${id}f)"/>`;   // the face is the silhouette itself (no corner gaps even without the clip)
  b += `<ellipse cx="${cx}" cy="${cy}" rx="58" ry="56" fill="url(#${id}g)"/>`;
  // faint stone grain, evenly spread (no flat patches)
  const r = S4.mul(S4.fnv('pack13' + q));
  for (let i = 0; i < 70; i++) b += `<rect x="${(12 + r() * (w - 24)).toFixed(0)}" y="${(12 + r() * (h - 24)).toFixed(0)}" width="1.2" height="1.2" fill="${r() < 0.5 ? '#FFFFFF' : '#000000'}" fill-opacity="0.05"/>`;
  // sigil: dark disc, two carved rings, runes between them in the quality colour
  b += `<circle cx="${cx}" cy="${cy}" r="34" fill="#141319" stroke="#08080B" stroke-width="1.5"/>`;
  b += `<circle cx="${cx}" cy="${cy}" r="46" fill="none" stroke="${col}" stroke-opacity="${(0.05 + 0.025 * n).toFixed(3)}" stroke-width="10"/>`;
  b += S4.carve(`<circle cx="${cx}" cy="${cy}" r="40.5"/>`, 0.9, 0.38) + S4.carve(`<circle cx="${cx}" cy="${cy}" r="51.5"/>`, 0.9, 0.38);
  for (let i = 0; i < 14; i++) {
    const a = (i * 360 / 14 - 90) * Math.PI / 180, x = cx + Math.cos(a) * 46, y = cy + Math.sin(a) * 46;
    b += S4.glyphK(x, y, (cx - x) / 46, (cy - y) / 46, 3.1, (i * 5 + n * 3) % S4.RUNES, 0.55 + 0.07 * n).split(`stroke="${S4.INK}"`).join(`stroke="${col}"`);
  }
  b += `<circle cx="${cx}" cy="${cy}" r="30" fill="none" stroke="${col}" stroke-opacity="${(0.35 + 0.08 * n).toFixed(2)}" stroke-width="1.2"/>`;
  if (n >= 4) for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 - Math.PI / 2, x = cx + Math.cos(a) * 51.5, y = cy + Math.sin(a) * 51.5; b += `<polygon points="${P(S4.dia(x, y, 3.6, cx, cy))}" fill="${col}" stroke="#100F14" stroke-width="0.9"/>`; }
  if (n >= 5) b += `<circle cx="${cx}" cy="${cy}" r="56" fill="none" stroke="${col}" stroke-opacity="0.22" stroke-width="1"/>`;
  // the seal: a short carved stem from the sigil to one cut gem
  b += `<line x1="${cx}" y1="${cy + 52}" x2="${cx}" y2="103" stroke="#08080B" stroke-width="3"/><line x1="${cx}" y1="${cy + 52}" x2="${cx}" y2="103" stroke="${col}" stroke-opacity="0.45" stroke-width="1"/>`;
  b += `<polygon points="${P(S4.poly(cx, 110, 8, 8.5, 22.5))}" fill="#15141B" stroke="#08080B" stroke-width="1.3"/>` + S4.gemCut(cx, 110, 5.4, col, false);
  // name plaque with the quality line; price seat
  b += `<polygon points="${P(S4.ch(9, 140, w - 18, 22, 4))}" fill="#121117" stroke="#08080B" stroke-width="1.2"/><rect x="16" y="140" width="${w - 32}" height="1.6" fill="${col}" fill-opacity="0.85"/>`;
  b += S4.seat(34, 167, 60, 22);
  // no moss here: on the dark slate seal a tuft reads as a stray green bar (moss stays on the stone frames)
  b += `</g>`;
  // the frame: thin dark edge + one inner line in the quality colour (drawn last, over the clip edge)
  b += `<polygon points="${sil}" fill="none" stroke="#100F14" stroke-width="2"/>`;
  b += `<polygon points="${P(S4.ch(5, 5, w - 10, h - 10, 9))}" fill="none" stroke="${col}" stroke-opacity="${(0.32 + 0.08 * n).toFixed(2)}" stroke-width="1.1"/>`;
  return S4.svg(w, h, b);
};
// Preview / export boards "rcui / pack13_<quality>" on the current page at (x, y).
S4.pack13Boards = async (x0, y0, upload = false) => {
  const out = [];
  for (let i = 0; i < S4.Q.length; i++) {
    const q = S4.Q[i], key = 'pack13_' + q;
    const old = penpot.currentPage.root.children.find(s => s.name === 'rcui / ' + key);
    if (old) old.remove();
    const b = S4.frameBoard(S4.pack13(129, 196, q), 'rcui / ' + key, 129, 196);
    b.x = x0 + i * 141; b.y = y0;
    if (upload) await penpot.uploadMediaData('rcui__' + key, await b.export({type: 'png', scale: 2}), 'image/png');
    out.push({key, id: b.id});
  }
  return out;
};
