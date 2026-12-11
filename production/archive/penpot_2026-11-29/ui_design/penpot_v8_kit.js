// RuneCraft UI v8 kit — run INSIDE Penpot (MCP execute_code) after penpot_stone_v4.js (storage.S4).
// Loaded with a same-origin fetch (see production/ui_design/load_penpot_kit.sh), so a crash never loses it:
//   new Function('storage', 'penpot', 'penpotUtils', src)(storage, penpot, penpotUtils)
// Decisions it encodes (TODO AG, docs/ui_overhaul):
// - dark-faced light-stone panels;
// - rarity shown only by colour (gem, rim, brackets kept INSIDE the card);
// - price seat on every card;
// - no helper subtitles;
// - selection = border highlight (Overlay / Selected), never a separate yellow frame;
// - the craft arena is engraved magic (aged-gold ink, no glow halo) in separate animatable layers;
// - key runes face the centre; 32-letter rune alphabet.
const S4 = storage.S4;
const P = (a) => a.map(p => p.map(v => v.toFixed(1)).join(',')).join(' ');
S4.P2 = P;
S4.V8 = {FACE: '#3B3842', DEEP: '#2B2930', INK: '#ECE6D6', GOLD: '#F2C14E'};
S4.RAR = {common: '#8B909C', uncommon: '#58C153', rare: '#3B95EA', epic: '#A35EE9', legendary: '#E9A12B'};
S4.RANK = {common: 1, uncommon: 2, rare: 3, epic: 4, legendary: 5};
S4.Q = ['common', 'uncommon', 'rare', 'epic', 'legendary'];

// ---- panels / buttons / small parts
S4.slab = (w, h, name, o = {}) => {
  const F = o.frame || 14, C = o.corner || 22, r = S4.mul(S4.fnv(name)), id = 'sl' + S4.fnv(name);
  let b = `<defs><linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${S4.V8.FACE}"/><stop offset="1" stop-color="${S4.V8.DEEP}"/></linearGradient></defs>`;
  b += `<polygon points="${P(S4.ch(F * 0.5, F * 0.5, w - F, h - F, C * 0.4))}" fill="url(#${id})"/>`;
  for (let i = 0; i < Math.floor(w * h / 90); i++) b += `<rect x="${(F + r() * (w - 2 * F)).toFixed(0)}" y="${(F + r() * (h - 2 * F)).toFixed(0)}" width="${(1 + r()).toFixed(1)}" height="${(1 + r()).toFixed(1)}" fill="${r() < 0.5 ? '#FFFFFF' : '#000000'}" fill-opacity="${(0.06 + r() * 0.08).toFixed(2)}"/>`;
  b += `<rect x="${F}" y="${F}" width="${w - 2 * F}" height="4" fill="#000000" fill-opacity="0.25"/>`;
  b += S4.run(C - 2, 0, w - 2 * C + 4, F, r, true, 'top') + S4.run(C - 2, h - F, w - 2 * C + 4, F, r, true, 'bottom');
  b += S4.run(0, C - 2, h - 2 * C + 4, F, r, false, 'left') + S4.run(w - F, C - 2, h - 2 * C + 4, F, r, false, 'right');
  if (o.moss !== false) b += S4.moss(C + 6, 1, Math.max(40, w - 2 * C - 12), r, o.mossAmount || 0.5);
  for (const [cx, cy] of [[C / 2, C / 2], [w - C / 2, C / 2], [w - C / 2, h - C / 2], [C / 2, h - C / 2]]) b += S4.block(cx - C / 2, cy - C / 2, C, C, r, S4.ROCK[1], 3);
  return S4.svg(w, h, b);
};
S4.btn8 = (w, h, name, kind = 'stone', state = 'normal') => {
  const r = S4.mul(S4.fnv(name)), lip = {normal: 5, hover: 6, pressed: 2, disabled: 3}[state];
  const faces = {gold: ['#F6CB5E', '#F9D878', '#D9A43A'], stone: [S4.ROCK[0], '#D6D2D8', S4.ROCK[2]], danger: [S4.ROCK[0], '#D6D2D8', S4.ROCK[2]]}[kind];
  const face = state === 'disabled' ? '#9A96A0' : faces[{normal: 0, hover: 1, pressed: 2}[state]];
  const top = state === 'pressed' ? 4 : 1, fh = h - top - 1 - lip;
  let b = `<polygon points="${P(S4.ch(1, top, w - 2, h - top - 1, 7))}" fill="${kind === 'gold' ? '#8A6420' : S4.LIP}" stroke="${S4.OUT}" stroke-width="1.5"/>`;
  b += S4.block(1, top, w - 2, fh, r, face, 0, true);
  if (kind === 'danger' && state !== 'disabled') b += `<rect x="12" y="${top + fh - 6}" width="${w - 24}" height="2" fill="#E4505E" fill-opacity="0.9"/>`;
  return S4.svg(w, h, b);
};
S4.badge8 = (w, h) => S4.svg(w, h, `<polygon points="${P(S4.ch(1, 1, w - 2, h - 2, 6))}" fill="#2A2830" stroke="${S4.OUT}" stroke-width="1.4"/><polyline points="${P([[2, h - 6], [2, 6], [6, 2], [w - 6, 2]])}" fill="none" stroke="#FFFFFF" stroke-opacity="0.18" stroke-width="1"/>`);
S4.seat = (x, y, w, h) => `<polygon points="${P(S4.ch(x, y, w, h, 5))}" fill="#14131A" stroke="#08080B" stroke-width="1.4"/><rect x="${x + 4}" y="${y + 2}" width="${w - 8}" height="3" fill="#000" fill-opacity="0.5"/><rect x="${x + 6}" y="${y + h - 2}" width="${w - 12}" height="1" fill="#FFFFFF" fill-opacity="0.12"/>`;
S4.darkWell = (pts, id) => `<defs><linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2C2A33"/><stop offset="1" stop-color="#16151A"/></linearGradient></defs><polygon points="${pts}" fill="url(#${id})" stroke="#08080B" stroke-width="1.6"/>`;
S4.blockFrame = (x, y, w, h, t, r) => S4.run(x, y, w, t, r, true, 'top') + S4.run(x, y + h - t, w, t, r, true, 'bottom') + S4.run(x, y + t, h - 2 * t, t, r, false, 'left') + S4.run(x + w - t, y + t, h - 2 * t, t, r, false, 'right');
S4.gemCut = (cx, cy, s, col, setting = true) => {
  const pts = [0, 60, 120, 180, 240, 300].map(a => [cx + Math.cos((a - 90) * Math.PI / 180) * s, cy + Math.sin((a - 90) * Math.PI / 180) * s]);
  const inner = pts.map(([x, y]) => [cx + (x - cx) * 0.5, cy + (y - cy) * 0.5]), sh = [1.35, 1.1, 0.8, 0.6, 0.75, 1.15];
  let o = setting ? `<polygon points="${P(S4.ch(cx - s - 5, cy - s - 5, 2 * s + 10, 2 * s + 10, s * 0.6))}" fill="#9D97A8" stroke="#100F14" stroke-width="1.4"/><polygon points="${P(S4.ch(cx - s - 2, cy - s - 2, 2 * s + 4, 2 * s + 4, s * 0.5))}" fill="#2A2830"/>` : '';
  for (let i = 0; i < 6; i++) { const j = (i + 1) % 6; o += `<polygon points="${P([pts[i], pts[j], inner[j], inner[i]])}" fill="${S4.shade(col, sh[i])}"/>`; }
  return o + `<polygon points="${P(inner)}" fill="${S4.shade(col, 1.2)}"/><polygon points="${P(pts)}" fill="none" stroke="#100F14" stroke-width="1.3"/><polygon points="${P([inner[5], inner[0], [cx, cy]])}" fill="#FFFFFF" fill-opacity="0.55"/>`;
};
// metal corner plates for epic / legendary, set INSIDE the sill (never past the card outline)
S4.brackets = (w, h, col, inset = 9) => {
  const B = (x, y, sx, sy) => `<path d="M${x},${y + sy * 13} V${y} H${x + sx * 13}" fill="none" stroke="#100F14" stroke-width="4.4" stroke-linecap="square"/><path d="M${x},${y + sy * 13} V${y} H${x + sx * 13}" fill="none" stroke="${col}" stroke-width="2.2" stroke-linecap="square"/>`;
  return B(inset, h - inset, 1, -1) + B(w - inset, h - inset, -1, -1);
};

// ---- cards (all art stays inside 0..w, 0..h)
S4.cardTower = (w, h, q) => {
  const col = S4.RAR[q], n = S4.RANK[q], r = S4.mul(S4.fnv('tower4' + q)), t = 13, mh = 16, sill = 62, top = mh;
  let b = '';
  const mw = Math.round((w - 4 * 10) / 5);
  for (let i = 0; i < 5; i++) b += S4.block(i * (mw + 10), 0, mw, mh + 3, r, S4.ROCK[(i + 1) % 4], 3);
  b += S4.run(0, top, w, t, r, true, 'top') + S4.run(0, top + t, h - top - t - sill, t, r, false, 'left') + S4.run(w - t, top + t, h - top - t - sill, t, r, false, 'right') + S4.run(0, h - sill, w, sill, r, true, 'bottom');
  const win = S4.ch(t, top + t, w - 2 * t, h - top - t - sill, 4);
  b += S4.darkWell(P(win), 'tw' + q) + `<polygon points="${P(S4.ch(t + 3, top + t + 3, w - 2 * t - 6, h - top - t - sill - 6, 3))}" fill="none" stroke="${col}" stroke-opacity="0.6" stroke-width="1.3"/>`;
  b += `<polygon points="${P(S4.ch(12, h - sill + 6, w - 24, 22, 4))}" fill="#1C1B21" stroke="#08080B" stroke-width="1.3"/><rect x="18" y="${h - sill + 6}" width="${w - 36}" height="2" fill="${col}" fill-opacity="0.9"/>`;
  b += S4.seat(w / 2 - 34, h - 30, 68, 22) + S4.gemCut(w / 2, 10, 7, col);
  if (n >= 4) b += S4.brackets(w, h, col);
  return S4.svg(w, h, b);
};
S4.cardPassive = (w, h, tier) => {
  const q = S4.Q[tier - 1], col = S4.RAR[q], r = S4.mul(S4.fnv('pas4' + tier)), t = 13, top = 44, sill = 62;
  let b = S4.run(0, top, w, t, r, true, 'top') + S4.run(0, top + t, h - top - t - sill, t, r, false, 'left') + S4.run(w - t, top + t, h - top - t - sill, t, r, false, 'right') + S4.run(0, h - sill, w, sill, r, true, 'bottom');
  const win = S4.ch(t, top + t, w - 2 * t, h - top - t - sill, 4);
  b += S4.darkWell(P(win), 'pw' + tier) + `<polygon points="${P(win)}" fill="none" stroke="${col}" stroke-opacity="0.6" stroke-width="1.3"/>`;
  b += `<polygon points="${P(S4.ch(12, h - sill + 6, w - 24, 22, 4))}" fill="#1C1B21" stroke="#08080B" stroke-width="1.3"/><rect x="18" y="${h - sill + 6}" width="${w - 36}" height="2" fill="${col}" fill-opacity="0.9"/>`;
  b += S4.seat(w / 2 - 30, h - 30, 60, 22);
  const m = 76, mx = w / 2 - m / 2, my = 4, oct = S4.ch(mx, my, m, m, m * 0.29), well = S4.ch(mx + 10, my + 10, m - 20, m - 20, (m - 20) * 0.29);
  b += `<defs><linearGradient id="pm${tier}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#C9C4CE"/><stop offset="1" stop-color="#9690A2"/></linearGradient></defs><polygon points="${P(oct)}" fill="url(#pm${tier})" stroke="#100F14" stroke-width="2"/>`;
  for (let i = 0; i < 8; i++) b += `<line x1="${oct[i][0]}" y1="${oct[i][1]}" x2="${well[i][0]}" y2="${well[i][1]}" stroke="#100F14" stroke-opacity="0.65" stroke-width="1.4"/>`;
  b += S4.darkWell(P(well), 'pmw' + tier) + `<polygon points="${P(S4.ch(mx + 13, my + 13, m - 26, m - 26, (m - 26) * 0.29))}" fill="none" stroke="${col}" stroke-opacity="0.6" stroke-width="1.2"/>`;
  b += S4.gemCut(w / 2, my + m - 2, 6, col);
  if (tier >= 4) b += S4.brackets(w, h, col);
  return S4.svg(w, h, b);
};
S4.pack = (w, h, q) => {
  const col = S4.RAR[q], n = S4.RANK[q], r = S4.mul(S4.fnv('pack11' + q)), t = 12;
  let b = `<defs><linearGradient id="pf${q}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#BDB8C3"/><stop offset="1" stop-color="#99939F"/></linearGradient></defs><polygon points="${P(S4.ch(0, 0, w, h, 10))}" fill="url(#pf${q})" stroke="#100F14" stroke-width="2"/>`;
  b += S4.blockFrame(0, 0, w, h, t, r);
  const icy = 50, oc = S4.ch(w / 2 - 32, icy - 32, 64, 64, 18);
  b += S4.darkWell(P(oc), 'pkw' + q) + `<polygon points="${P(S4.ch(w / 2 - 28, icy - 28, 56, 56, 16))}" fill="none" stroke="${col}" stroke-opacity="0.6" stroke-width="1.3"/>`;
  const by = 92;
  b += `<rect x="${t - 2}" y="${by}" width="${w - 2 * t + 4}" height="20" fill="#4A4752" stroke="#100F14" stroke-width="1.5"/><rect x="${t - 2}" y="${by}" width="${w - 2 * t + 4}" height="3" fill="#FFFFFF" fill-opacity="0.25"/>` + S4.gemCut(w / 2, by + 10, 12, col);
  b += `<polygon points="${P(S4.ch(t + 2, h - 64, w - 2 * t - 4, 22, 4))}" fill="#1C1B21" stroke="#08080B" stroke-width="1.3"/><rect x="${t + 8}" y="${h - 64}" width="${w - 2 * t - 16}" height="2" fill="${col}" fill-opacity="0.9"/>`;
  b += S4.seat(w / 2 - 30, h - 38, 60, 22) + S4.moss(t + 8, 4, w - 2 * t - 16, r, 0.6);
  if (n >= 4) b += S4.brackets(w, h, col, 10);
  return S4.svg(w, h, b);
};
S4.runeTile = (w, h) => S4.svg(w, h, `<polygon points="${P(S4.ch(0, 0, w, h, 9))}" fill="#B3AEB9" stroke="#100F14" stroke-width="1.8"/><polyline points="${P([[2, h - 12], [2, 10], [10, 2], [w - 10, 2]])}" fill="none" stroke="#FFFFFF" stroke-opacity="0.45" stroke-width="1.2"/>` + S4.darkWell(P(S4.ch(6, 6, w - 12, w - 12, 6)), 'rtw') + S4.seat(6, h - 24, w - 12, 18));
// SOLD stamp: the rotated plate is fitted into its own box (no clipping)
S4.stamp = (w = 156, h = 64) => { const pw = 128, ph = 28, cx = w / 2, cy = h / 2; return S4.svg(w, h, `<g transform="rotate(-12 ${cx} ${cy})"><polygon points="${P(S4.ch(cx - pw / 2, cy - ph / 2, pw, ph, 6))}" fill="#B9B5BD" stroke="#100F14" stroke-width="2"/><polygon points="${P(S4.ch(cx - pw / 2 + 5, cy - ph / 2 + 4, pw - 10, ph - 8, 4))}" fill="none" stroke="#7A2A30" stroke-width="1.6"/></g>`); };
// selection = border highlight following the card outline (bone rim + faint inner light), no extra frame
S4.highlight = (w, h, kind = 'rect') => {
  const shape = kind === 'rect' ? `<polygon points="${P(S4.ch(1.5, 1.5, w - 3, h - 3, 6))}"/>` : '';
  return S4.svg(w, h, shape.replace('/>', ` fill="none" stroke="#ECE6D6" stroke-opacity="0.95" stroke-width="2.4"/>`) + shape.replace('/>', ` fill="none" stroke="#FFFFFF" stroke-opacity="0.25" stroke-width="6"/>`));
};
// legendary light: few soft wedges that fade outward (radial gradient), rendered as a sprite the game rotates slowly
S4.raysSprite = (s = 512, col = '#E9A12B') => {
  const c = s / 2; let b = `<defs><radialGradient id="rf" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="${col}" stop-opacity="0.32"/><stop offset="0.55" stop-color="${col}" stop-opacity="0.08"/><stop offset="1" stop-color="${col}" stop-opacity="0"/></radialGradient></defs>`;
  for (let i = 0; i < 9; i++) { const a = i * 40 * Math.PI / 180, a2 = a + 0.13; b += `<polygon points="${c},${c} ${c + Math.cos(a) * c},${c + Math.sin(a) * c} ${c + Math.cos(a2) * c},${c + Math.sin(a2) * c}" fill="url(#rf)"/>`; }
  return S4.svg(s, s, b + `<circle cx="${c}" cy="${c}" r="${c * 0.45}" fill="url(#rf)"/>`);
};

// ---- engraved rune alphabet (32 letters), runes face the arena centre
S4.INK = '#D6C9A0';
S4.RUNES = 32;
const BR = (s) => [[0, -s * 0.6, s * 0.6, -s * 0.1], [0, -s * 0.2, s * 0.6, -s * 0.8], [0, s * 0.2, s * 0.6, s * 0.8], [0, -s, s * 0.6, -s * 0.4], [s * 0.6, -s * 0.4, 0, s * 0.2], [-s * 0.5, -s * 0.5, s * 0.5, s * 0.5], [0, 0, -s * 0.6, -s * 0.6], [0, -s * 0.5, -s * 0.55, 0], [-s * 0.55, 0, 0, s * 0.5], [0, s * 0.4, -s * 0.5, s * 0.9], [-s * 0.45, -s * 0.2, s * 0.45, -s * 0.2], [0, s, s * 0.5, s * 0.55]];
S4.runeShape = (k, s) => { const r = S4.mul(1000 + k * 7919), set = BR(s), b = [[0, -s, 0, s]], n = 1 + (k % 3), used = new Set(); while (used.size < n) used.add(Math.floor(r() * set.length)); for (const i of used) b.push(set[i]); if (k % 7 === 3) b.push([s * 0.5, -s, s * 0.5, s]); return b; };
S4.glyphK = (x, y, ux, uy, s, k, op = 0.85) => {
  const th = Math.atan2(ux, -uy) * 180 / Math.PI, b = S4.runeShape(k % S4.RUNES, s);
  const seg = (dx, dy, c, o, wd) => b.map(([x1, y1, x2, y2]) => `<line x1="${(x1 + dx).toFixed(1)}" y1="${(y1 + dy).toFixed(1)}" x2="${(x2 + dx).toFixed(1)}" y2="${(y2 + dy).toFixed(1)}" stroke="${c}" stroke-opacity="${o}" stroke-width="${wd}" stroke-linecap="round"/>`).join('');
  return `<g transform="translate(${x.toFixed(1)} ${y.toFixed(1)}) rotate(${th.toFixed(1)})">${seg(0.7, 1, '#000', 0.7, 2.8)}${seg(0, 0, S4.INK, op, 1.4)}</g>`;
};
S4.carve = (shape, wd = 1.1, op = 0.6, col = S4.INK) => `${shape.replace('/>', ` fill="none" stroke="#000" stroke-opacity="0.65" stroke-width="${wd + 2.2}" stroke-linejoin="round" transform="translate(0.7 1)"/>`)}${shape.replace('/>', ` fill="none" stroke="${col}" stroke-opacity="${op}" stroke-width="${wd}" stroke-linejoin="round"/>`)}`;
S4.poly = (cx, cy, n, rad, rot = 0) => Array.from({length: n}, (_, i) => [cx + Math.cos((rot + i * 360 / n) * Math.PI / 180) * rad, cy + Math.sin((rot + i * 360 / n) * Math.PI / 180) * rad]);
S4.dia = (x, y, d, tx, ty) => { const a = Math.atan2(ty - y, tx - x); return [0, 1, 2, 3].map(i => [x + Math.cos(a + i * Math.PI / 2) * d, y + Math.sin(a + i * Math.PI / 2) * d]); };

// ---- craft arena layers (each animatable on its own): well (static), band (slow spin), star (counter), inner (spin), plinth (static)
S4.L_well = (w, h) => { const r = S4.mul(S4.fnv('well')); let b = `<defs><radialGradient id="wbg" cx="50%" cy="46%" r="70%"><stop offset="0" stop-color="#211F2B"/><stop offset="1" stop-color="#0F0E15"/></radialGradient></defs><rect x="0" y="0" width="${w}" height="${h}" rx="10" fill="url(#wbg)" stroke="#06060A" stroke-width="2"/>`; for (let i = 0; i < 140; i++) b += `<rect x="${(r() * w).toFixed(0)}" y="${(r() * h).toFixed(0)}" width="1.5" height="1.5" fill="${r() < 0.5 ? '#FFFFFF' : '#000000'}" fill-opacity="0.05"/>`; for (const [sx, sy] of [[22, 22], [w - 22, 22], [22, h - 22], [w - 22, h - 22]]) b += S4.carve(`<polygon points="${P(S4.dia(sx, sy, 8, w / 2, h / 2))}"/>`, 1, 0.45); return S4.svg(w, h, b); };
S4.L_band = (R) => { const S = 2 * (R + 40), c = S / 2, r = S4.mul(S4.fnv('band')), RO = R + 36, RI = R + 14, outer = S4.poly(c, c, 8, RO, 22.5), inner = S4.poly(c, c, 8, RI, 22.5), mid = S4.poly(c, c, 8, (RO + RI) / 2, 22.5);
  let b = `<polygon points="${P(outer)}" fill="#14121B" fill-opacity="0.75"/>` + S4.carve(`<polygon points="${P(outer)}"/>`, 1.4, 0.7) + S4.carve(`<polygon points="${P(inner)}"/>`, 1.1, 0.55), k = 0;
  for (let e = 0; e < 8; e++) { const [x0, y0] = mid[e], [x1, y1] = mid[(e + 1) % 8]; for (let i = 1; i <= 5; i++) { const tt = i / 6, x = x0 + (x1 - x0) * tt, y = y0 + (y1 - y0) * tt, d = Math.hypot(c - x, c - y); b += S4.glyphK(x, y, (c - x) / d, (c - y) / d, 5.4, (k++ * 11 + Math.floor(r() * 5)) % S4.RUNES); } }
  for (const [x, y] of mid) { const D = S4.dia(x, y, 10.5, c, c); b += `<polygon points="${P(D)}" fill="#1A1722"/>` + S4.carve(`<polygon points="${P(D)}"/>`, 1.1, 0.75); }
  return S4.svg(S, S, b); };
S4.L_star = (R) => { const S = 2 * R + 12, c = S / 2; return S4.svg(S, S, S4.carve(`<polygon points="${P(S4.poly(c, c, 4, R * 0.98, 0))}"/>`, 1, 0.4) + S4.carve(`<polygon points="${P(S4.poly(c, c, 4, R * 0.98, 45))}"/>`, 1, 0.4)); };
S4.L_inner = (R) => { const S = 2 * (R * 0.62 + 18), c = S / 2; let b = S4.carve(`<polygon points="${P(S4.poly(c, c, 8, R * 0.62, 22.5))}"/>`, 1, 0.45); const io = S4.poly(c, c, 8, R * 0.62 + 9, 22.5); let k = 5; for (let e = 0; e < 8; e += 2) { const [x0, y0] = io[e], [x1, y1] = io[(e + 1) % 8]; for (let i = 1; i <= 3; i++) { const tt = i / 4, x = x0 + (x1 - x0) * tt, y = y0 + (y1 - y0) * tt, d = Math.hypot(c - x, c - y); b += S4.glyphK(x, y, (c - x) / d, (c - y) / d, 3.4, (k++ * 13) % S4.RUNES); } } return S4.svg(S, S, b); };
S4.L_plinth = (fam = '#A6E2F7') => { const c = 60, pd = 54; return S4.svg(120, 120, `<polygon points="${c},${c - pd} ${c + pd},${c} ${c},${c + pd} ${c - pd},${c}" fill="#0E0D15"/>` + S4.carve(`<polygon points="${c},${c - pd} ${c + pd},${c} ${c},${c + pd} ${c - pd},${c}"/>`, 1.6, 0.8) + S4.carve(`<polygon points="${c},${c - pd + 9} ${c + pd - 9},${c} ${c},${c + pd - 9} ${c - pd + 9},${c}"/>`, 1, 0.35, fam)); };
S4.L_key = (k) => S4.svg(24, 24, S4.glyphK(12, 12, 0, -1, 7, k, 0.95));
S4.socket9 = (state) => { const c = 32, d = 30, edge = state === 'valid' ? '#F2C14E' : state === 'locked' ? '#8A5560' : S4.INK; const p = `${c},${c - d} ${c + d},${c} ${c},${c + d} ${c - d},${c}`; return S4.svg(64, 64, `<polygon points="${p}" fill="#100E16"/><polygon points="${p}" fill="none" stroke="#000" stroke-opacity="0.7" stroke-width="4" transform="translate(0.7 1)"/><polygon points="${p}" fill="none" stroke="${edge}" stroke-opacity="${state === 'locked' ? 0.55 : 0.9}" stroke-width="${state === 'valid' ? 2.4 : 1.5}"/><polygon points="${c},${c - d + 7} ${c + d - 7},${c} ${c},${c + d - 7} ${c - d + 7},${c}" fill="none" stroke="${edge}" stroke-opacity="0.3" stroke-width="1"/>`); };
S4.seal9 = () => { const c = 32, sp = (rr) => P(Array.from({length: 8}, (_, i) => [c + Math.cos((22.5 + i * 45) * Math.PI / 180) * rr, c + Math.sin((22.5 + i * 45) * Math.PI / 180) * rr])); return S4.svg(64, 64, `<polygon points="${sp(28)}" fill="#14111A"/><polygon points="${sp(28)}" fill="none" stroke="#000" stroke-opacity="0.7" stroke-width="3.6" transform="translate(0.7 1)"/><polygon points="${sp(28)}" fill="none" stroke="#E2B26A" stroke-opacity="0.9" stroke-width="1.5"/><polygon points="${sp(20)}" fill="none" stroke="#E2B26A" stroke-opacity="0.45" stroke-width="1"/>`); };
S4.V_spark = () => S4.svg(16, 16, `<path d="M8,1 L10,8 L8,15 L6,8 Z M1,8 L8,6 L15,8 L8,10 Z" fill="#F4E3B4" fill-opacity="0.95"/><circle cx="8" cy="8" r="2" fill="#FFFFFF"/>`);
S4.V_trail = () => S4.svg(64, 12, `<defs><linearGradient id="tr" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#F0B865" stop-opacity="0"/><stop offset="1" stop-color="#F6DCA8" stop-opacity="0.9"/></linearGradient></defs><path d="M0,6 Q40,3 62,6 Q40,9 0,6 Z" fill="url(#tr)"/>`);

// ---- Penpot helpers
const H = {};
H.fonts = {head: penpot.fonts.all.find(f => f.name === 'Cinzel'), body: penpot.fonts.all.find(f => f.name === 'Noto Sans')};
H.variant = (font, weight) => font.variants.find(v => String(v.fontWeight) === String(weight) && (v.fontStyle || 'normal') === 'normal') || font.variants[0];
H.text = (str, o = {}) => { const t = penpot.createText(str); const font = o.head ? H.fonts.head : H.fonts.body; font.applyToText(t, H.variant(font, o.weight || (o.head ? 700 : 400))); t.fontSize = String(o.size || 16); t.fills = [{fillColor: o.color || '#ECE6D6', fillOpacity: o.opacity == null ? 1 : o.opacity}]; if (o.align) t.align = o.align; if (o.w) { t.resize(o.w, t.height); t.growType = 'auto-height'; } else t.growType = 'auto-width'; t.name = o.name || str.slice(0, 24); return t; };
H.flex = (name, dir = 'row', o = {}) => { const b = penpot.createBoard(); b.name = name; b.fills = []; if (o.w || o.h) b.resize(o.w || 100, o.h || 100); const f = b.addFlexLayout(); f.dir = dir; f.rowGap = o.gap ?? 8; f.columnGap = o.gap ?? 8; const p = o.pad ?? 0; const [pt, pr, pb, pl] = Array.isArray(p) ? p : [p, p, p, p]; f.topPadding = pt; f.rightPadding = pr; f.bottomPadding = pb; f.leftPadding = pl; f.alignItems = o.align || 'center'; f.justifyContent = o.justify || 'start'; f.horizontalSizing = o.hs || (o.w ? 'fix' : 'auto'); f.verticalSizing = o.vs || (o.h ? 'fix' : 'auto'); b.clipContent = false; return b; };
H.add = (parent, child, lc = {}) => { parent.appendChild(child); for (const k in lc) child.layoutChild[k] = lc[k]; return child; };
H.image = (img, w, h, name) => { const r = penpot.createRectangle(); r.resize(w, h); r.name = name || 'image'; r.fills = [{fillOpacity: 1, fillImage: img}]; return r; };
storage.artCache = storage.artCache || {};
// render a generator SVG once (small exports only; see feedback-pc-load-caution) and upload it as an image
H.artImg = async (svg, w, h, key, scale = 2) => { if (storage.artCache[key]) return storage.artCache[key]; const tmp = S4.frameBoard(svg, 'tmp ' + key, w, h); tmp.x = -6000; tmp.y = -6000; const bytes = await tmp.export({type: 'png', scale}); tmp.remove(); const img = await penpot.uploadMediaData('v8art ' + key, bytes, 'image/png'); storage.artCache[key] = img; return img; };
H.artRect = async (board, svg, w, h, key) => { const img = await H.artImg(svg, w, h, key); const r = penpot.createRectangle(); r.name = 'art'; r.resize(w, h); r.fills = [{fillOpacity: 1, fillImage: img}]; board.appendChild(r); if (board.flex) r.layoutChild.absolute = true; penpotUtils.setParentXY(r, 0, 0); r.sendToBack(); return r; };
H.iconComp = (id) => penpot.library.local.components.find(c => c.name === id.split('/')[1] && (c.path || '').replace(/\s/g, '') === 'icon/' + id.split('/')[0]);
H.icon = (id, size = 24, color = null) => { const c = H.iconComp(id); const i = c.instance(); H.scaleIcon(i, size); i.name = 'icon ' + id; if (color) H.tint(i, color); return i; };
H.scaleIcon = (ic, s) => { for (const c of ic.children) { c.constraintsHorizontal = 'scale'; c.constraintsVertical = 'scale'; } ic.resize(s, s); for (const c of ic.children) { c.resize(s, s); c.x = ic.x; c.y = ic.y; } };
H.tint = (ic, color) => { for (const s of penpotUtils.findShapes(s => s.type !== 'board' && s.type !== 'group', ic)) { if ((s.fills || []).some(f => f.fillColor && f.fillColor.toUpperCase() !== '#000000')) s.fills = s.fills.map(f => f.fillColor && f.fillColor.toUpperCase() !== '#000000' ? Object.assign({}, f, {fillColor: color}) : f); if ((s.strokes || []).some(f => f.strokeColor && f.strokeColor.toUpperCase() !== '#000000')) s.strokes = s.strokes.map(f => f.strokeColor && f.strokeColor.toUpperCase() !== '#000000' ? Object.assign({}, f, {strokeColor: color}) : f); } };
storage.H = H;
return 'v8 kit loaded';
