// RuneCraft v13: passive cards that come out of packs + moss variants for the thin frames.
// User, 2026-11-04: "the packs are nice now; now handle the passive rune cards that come out of them. This black design
// is nice but a bit detached from the game — make the cards a bit more from the game"; "make a few moss alternatives —
// on the sides, below, top variants".
// Run INSIDE Penpot after penpot_stone_v4.js, penpot_v8_kit.js, penpot_repair9.js and penpot_thin13.js.
const S4 = storage.S4, T13 = storage.T13;
const P = S4.P2;

// ---- moss: top tufts (S4.moss), side clumps and bottom grass, irregular -----------------------------------------
T13.mossSide = (x, y, h, r, side) => { // a vertical clump hugging a side band; grows inward a little
  const M = S4.MOSS; let o = '';
  const n = 1 + Math.floor(r() * 2);
  for (let i = 0; i < n; i++) {
    const my = y + r() * Math.max(1, h - 18), mh = 10 + r() * 12, mx = side === 'left' ? x - 1 : x - 6;
    o += `<rect x="${mx.toFixed(0)}" y="${my.toFixed(0)}" width="7" height="${mh.toFixed(0)}" fill="${M[2]}"/><rect x="${(mx + 1).toFixed(0)}" y="${(my + 2).toFixed(0)}" width="5" height="${(mh - 4).toFixed(0)}" fill="${M[1]}"/>`;
    o += `<rect x="${mx.toFixed(0)}" y="${my.toFixed(0)}" width="7" height="${mh.toFixed(0)}" fill="none" stroke="${S4.OUT}" stroke-opacity="0.35" stroke-width="0.8"/>`;
  }
  return o;
};
T13.mossBottom = (x, y, w, r) => { // short grass blades growing up from the bottom band
  const M = S4.MOSS; let o = '';
  for (let i = 0; i < Math.max(2, Math.floor(w / 6)); i++) {
    const gx = x + r() * w, gh = 3 + r() * 6;
    o += `<rect x="${gx.toFixed(0)}" y="${(y - gh).toFixed(1)}" width="2" height="${gh.toFixed(1)}" fill="${M[r() < 0.5 ? 1 : 2]}"/>`;
  }
  return o + `<rect x="${x.toFixed(0)}" y="${(y - 2).toFixed(0)}" width="${w.toFixed(0)}" height="3" fill="${M[2]}"/>`;
};
// Moss only on the corners: the nine-slice corners are drawn once, the edges repeat — moss on an edge tile repeats as a
// visible pattern on long panels. Every tuft stays inside the 32 px corner zones of the 144 slab (= 40 px of the 160
// board with its 8 px air; the game uses nine-slice margins 40 for these variants). Variant a / b / c: different corners.
T13.tuft = (x, y, w) => { // a fixed-size moss tuft on a top band (x .. x + w), with one drip
  const M = S4.MOSS;
  return `<rect x="${x}" y="${y - 2}" width="${w}" height="7" fill="${M[2]}"/><rect x="${x + 2}" y="${y - 5}" width="${w - 5}" height="5" fill="${M[1]}"/><rect x="${x + 3}" y="${y - 5}" width="${Math.max(2, w - 10)}" height="2" fill="${M[0]}"/><rect x="${x + Math.round(w * 0.6)}" y="${y + 5}" width="2" height="5" fill="${M[3]}"/><rect x="${x}" y="${y - 2}" width="${w}" height="7" fill="none" stroke="${S4.OUT}" stroke-opacity="0.35" stroke-width="0.8"/>`;
};
T13.clump = (x, y, h) => { // a vertical clump on a side band (y .. y + h)
  const M = S4.MOSS;
  return `<rect x="${x}" y="${y}" width="7" height="${h}" fill="${M[2]}"/><rect x="${x + 1}" y="${y + 2}" width="5" height="${h - 4}" fill="${M[1]}"/><rect x="${x}" y="${y}" width="7" height="${h}" fill="none" stroke="${S4.OUT}" stroke-opacity="0.35" stroke-width="0.8"/>`;
};
T13.grass = (x, y, w, r) => { // short blades growing up from the bottom band (x .. x + w)
  const M = S4.MOSS; let o = `<rect x="${x}" y="${y - 2}" width="${w}" height="3" fill="${M[2]}"/>`;
  for (let i = 0; i < Math.floor(w / 4); i++) { const gx = x + 1 + i * 4 + Math.floor(r() * 2), gh = 3 + Math.floor(r() * 5); o += `<rect x="${gx}" y="${y - 2 - gh}" width="2" height="${gh}" fill="${M[i % 2 ? 1 : 2]}"/>`; }
  return o;
};
T13.MOSS_VARIANTS = {
  a: (w, h, r) => T13.tuft(14, 1, 16) + T13.clump(w - 7, 15, 14),
  b: (w, h, r) => T13.tuft(w - 30, 1, 16) + T13.grass(14, h - 6, 16, r),
  c: (w, h, r) => T13.clump(0, h - 30, 14) + T13.tuft(16, 1, 12) + T13.grass(w - 30, h - 6, 16, r),
};
T13.panelVariant = (v) => {
  const svg = T13.slab(144, 144, 'thin13-panel-' + v, {moss: false});
  const r = S4.mul(S4.fnv('thin13-moss-' + v));
  return storage.R9.wrap(svg.replace('</svg>', T13.MOSS_VARIANTS[v](144, 144, r) + '</svg>'), 160, 160, 8);
};

// ---- passive card v13 (150 × 228): the tower cards' light stone, one airy dark interior -------------------------
// User, 2026-11-04: "still feels cramped" -> one continuous interior instead of two boxes, smaller sigil, even gaps.
// Layout contract (1x px): full rectangle silhouette (nothing sticks out; no empty transparent corners)
//   frame t 8 (S4.blockFrame, the tower cards' stone) · interior y 8–194 · sigil centre (75, 50): stone ring r 23–32
//   with runes in the tier colour, dark centre r 21 (passive icon 30 × 30 by code at (60, 35)) · tier gem (75, 84)
//   stats straight on the interior: three rows at y 102 + 16 i (x 22, width 106) · faint divider y 152
//   name plaque y 160–182 · seat (45, 198) 60 × 22 on the bottom stone
S4.passive13 = (w, h, tier) => {
  const q = S4.Q[tier - 1], col = S4.RAR[q], n = tier, r = S4.mul(S4.fnv('passive13-' + tier)), t = 8, cx = w / 2, cy = 50;
  let b = `<defs><radialGradient id="c13g${tier}" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="${col}" stop-opacity="${(0.09 + 0.045 * n).toFixed(3)}"/><stop offset="1" stop-color="${col}" stop-opacity="0"/></radialGradient></defs>`;
  b += `<polygon points="${P(S4.ch(0, 0, w, h, 8))}" fill="#B3AEB9" stroke="#100F14" stroke-width="2"/>`;
  b += T13.frame(0, 0, w, h - 30 + t, t, r) + T13.wall(0, h - 30, w, 30, r);   // small bricks (AN2 / AN6)
  b += S4.darkWell(P(S4.ch(t, t, w - 2 * t, h - 30 - t, 6)), 'c13w' + tier);
  b += `<ellipse cx="${cx}" cy="${cy}" rx="52" ry="40" fill="url(#c13g${tier})"/>`;
  // light stone sigil ring with carved runes (game stone, not black), dark centre for the icon
  b += `<circle cx="${cx}" cy="${cy}" r="32" fill="#A9A5AF" stroke="#100F14" stroke-width="1.6"/>`;
  b += `<circle cx="${cx}" cy="${cy}" r="32" fill="none" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="1" stroke-dasharray="30 200" transform="rotate(200 ${cx} ${cy})"/>`;
  for (let i = 0; i < 10; i++) {
    const a = (i * 36 - 90) * Math.PI / 180, x = cx + Math.cos(a) * 27, y = cy + Math.sin(a) * 27;
    b += S4.glyphK(x, y, (cx - x) / 27, (cy - y) / 27, 2.3, (i * 5 + n * 7) % S4.RUNES, 0.85).split(`stroke="${S4.INK}"`).join(`stroke="${S4.shade(col, 0.75)}"`);
  }
  b += `<circle cx="${cx}" cy="${cy}" r="21" fill="#15141B" stroke="#08080B" stroke-width="1.5"/>`;
  b += `<circle cx="${cx}" cy="${cy}" r="18.5" fill="none" stroke="${col}" stroke-opacity="${(0.4 + 0.08 * n).toFixed(2)}" stroke-width="1.1"/>`;
  if (n >= 4) for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2, x = cx + Math.cos(a) * 32, y = cy + Math.sin(a) * 32; b += `<polygon points="${P(S4.dia(x, y, 3.2, cx, cy))}" fill="${col}" stroke="#100F14" stroke-width="0.9"/>`; }
  b += `<polygon points="${P(S4.poly(cx, 84, 8, 7, 22.5))}" fill="#A9A5AF" stroke="#100F14" stroke-width="1.2"/>` + S4.gemCut(cx, 84, 4.4, col, false);
  // a faint divider between the stats and the name; the plaque carries the tier line
  b += `<rect x="30" y="152" width="${w - 60}" height="1" fill="#FFFFFF" fill-opacity="0.07"/>`;
  b += `<polygon points="${P(S4.ch(14, 160, w - 28, 22, 4))}" fill="#121117" stroke="#08080B" stroke-width="1.2"/><rect x="22" y="160" width="${w - 44}" height="1.6" fill="${col}" fill-opacity="0.85"/>`;
  b += S4.seat(45, 202, 60, 22)   /* centred in the 30 px bottom band (198–228), clear of the interior */;
  b += S4.moss(16, 3, 26, r, 0.6);
  return S4.svg(w, h, b);
};
// Preview / export boards "rcui / card13_passive_<tier>" on the current page at (x, y).
S4.passive13Boards = async (x0, y0, upload = false) => {
  const out = [];
  for (let tier = 1; tier <= 5; tier++) {
    const key = 'card13_passive_' + tier;
    const old = penpot.currentPage.root.children.find(s => s.name === 'rcui / ' + key);
    if (old) old.remove();
    const b = S4.frameBoard(S4.passive13(150, 228, tier), 'rcui / ' + key, 150, 228);
    b.x = x0 + (tier - 1) * 162; b.y = y0;
    if (upload) await penpot.uploadMediaData('rcui__' + key, await b.export({type: 'png', scale: 2}), 'image/png');
    out.push({key, id: b.id});
  }
  return out;
};

// ---- card VFX sprites (user, 2026-11-04: "add back light vfx, selected, hover to the cards") ---------------------
// Selected = the card's own rim lights up (decision: border highlight, never a separate yellow frame). Drawn INSIDE
// the silhouette so it never leaks past the card; the game shows it full for selected and faint for hover.
S4.rim13 = (w, h, c) => {
  const sh = (i) => P(S4.ch(i, i, w - 2 * i, h - 2 * i, Math.max(2, c - i * 0.6)));
  return S4.svg(w, h,
    `<polygon points="${sh(1.2)}" fill="none" stroke="#FFF4D2" stroke-opacity="0.95" stroke-width="2.4"/>`
    + `<polygon points="${sh(4)}" fill="none" stroke="#F2C14E" stroke-opacity="0.45" stroke-width="3"/>`
    + `<polygon points="${sh(7.5)}" fill="none" stroke="#F2C14E" stroke-opacity="0.18" stroke-width="4"/>`);
};
// Back light: one soft white glow the game tints with the rarity colour (additive), placed 1.5× behind the card.
S4.backlight13 = (s = 256) => {
  const c = s / 2;
  return S4.svg(s, s, `<defs><radialGradient id="bl13" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.85"/><stop offset="0.45" stop-color="#FFFFFF" stop-opacity="0.32"/><stop offset="0.75" stop-color="#FFFFFF" stop-opacity="0.08"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></radialGradient></defs><ellipse cx="${c}" cy="${c}" rx="${c}" ry="${c}" fill="url(#bl13)"/>`);
};
S4.vfx13Boards = async (x0, y0, upload = false) => {
  const items = [['card13_rim_passive', S4.rim13(150, 228, 8), 150, 228], ['card13_rim_pack', S4.rim13(129, 196, 12), 129, 196], ['card13_backlight', S4.backlight13(256), 256, 256]];
  const out = [];
  for (let i = 0; i < items.length; i++) {
    const [key, svg, w, h] = items[i];
    const old = penpot.currentPage.root.children.find(s => s.name === 'rcui / ' + key);
    if (old) old.remove();
    const b = S4.frameBoard(svg, 'rcui / ' + key, w, h);
    b.x = x0 + i * 280; b.y = y0;
    if (upload) await penpot.uploadMediaData('rcui__' + key, await b.export({type: 'png', scale: 2}), 'image/png');
    out.push({key, id: b.id});
  }
  return out;
};

// ---- tower card v13 (176 × 202) and rune tile v13 (64 × 88): the same airy stone language -----------------------
// User, 2026-11-04: "shouldn't we add the new stone style to the tower cards and rune cards too?" Battlements stay
// (the user's favourite part); frame 8; one interior; price centred in the bottom stone band; no corner brackets.
// Tower layout contract (1x px): merlons y 0–18 (gem on the middle one, (88, 12), housing 1.5–22.5) · top band y 18–26 · interior
//   y 26–172: emblem 36 × 36 at (70, 36), stats rows at y 84 / 100 / 116 (x 22, width 132), divider y 132, name plaque
//   y 140–162 · bottom band y 172–202 · seat (54, 176) 68 × 22
S4.TOWER13 = {mh: 18, t: 8, band: 30};   // merlons 18 tall: clearly crenellated, never read as a cut wall row
S4.tower13Shape = (w, h) => { // battlement silhouette as a point list (for the frame fill and the rim)
  const {mh} = S4.TOWER13, mw = (w - 40) / 5, pts = [[0, h], [0, 0]];
  for (let i = 0; i < 5; i++) { const x0 = i * (mw + 10), x1 = x0 + mw; if (i > 0) pts.push([x0, mh], [x0, 0]); pts.push([x1, 0]); if (i < 4) pts.push([x1, mh]); }
  pts.push([w, 0], [w, h]);
  return pts;
};
S4.tower13 = (w, h, q) => {
  const col = S4.RAR[q], n = S4.RANK[q], r = S4.mul(S4.fnv('tower13' + q)), {mh, t, band} = S4.TOWER13, cx = w / 2;
  const mw = (w - 40) / 5;
  let b = `<defs><radialGradient id="t13g${q}" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="${col}" stop-opacity="${(0.12 + 0.05 * n).toFixed(2)}"/><stop offset="1" stop-color="${col}" stop-opacity="0"/></radialGradient></defs>`;
  for (let i = 0; i < 5; i++) b += T13.block(i * (mw + 10), 0, mw, mh + 1, r, T13.LIGHT[(i + 1) % 4], false);   // each merlon ONE whole stone (user: "they look cut in half")
  b += T13.run(0, mh, w, t, r, true, T13.LIGHT) + T13.run(0, mh + t, h - mh - t - band, t, r, false, T13.LIGHT) + T13.run(w - t, mh + t, h - mh - t - band, t, r, false, T13.LIGHT) + T13.wall(0, h - band, w, band, r);
  b += S4.darkWell(P(S4.ch(t, mh + t, w - 2 * t, h - mh - t - band, 5)), 't13w' + q);
  b += `<ellipse cx="${cx}" cy="54" rx="58" ry="34" fill="url(#t13g${q})"/>`;
  b += `<polygon points="${P(S4.ch(t + 3, mh + t + 3, w - 2 * t - 6, h - mh - t - band - 6, 4))}" fill="none" stroke="${col}" stroke-opacity="0.45" stroke-width="1.1"/>`;
  b += `<rect x="34" y="132" width="${w - 68}" height="1" fill="#FFFFFF" fill-opacity="0.07"/>`;
  b += `<polygon points="${P(S4.ch(16, 140, w - 32, 22, 4))}" fill="#121117" stroke="#08080B" stroke-width="1.2"/><rect x="24" y="140" width="${w - 48}" height="1.6" fill="${col}" fill-opacity="0.85"/>`;
  b += S4.seat(54, 176, 68, 22) + S4.gemCut(cx, 12, 5.5, col);   // housing top at y 1.5: never clipped by the card edge
  b += S4.moss(6, 2, 24, r, 0.5);
  return S4.svg(w, h, b);
};
// Rune tile layout contract: frame 5 · interior (5, 5) 54 × 57 (grade light 46 at (9, 10), rune 42 at (11, 12)) ·
//   bottom band y 64–88 · seat (6, 67) 52 × 18
S4.rune13 = (w = 64, h = 88) => {
  const r = S4.mul(S4.fnv('rune13')), t = 5, band = 24;
  let b = `<polygon points="${P(S4.ch(0, 0, w, h, 7))}" fill="#B3AEB9" stroke="#100F14" stroke-width="1.6"/>`;
  b += T13.run(0, 0, w, t, r, true, T13.LIGHT) + T13.run(0, t, h - t - band, t, r, false, T13.LIGHT) + T13.run(w - t, t, h - t - band, t, r, false, T13.LIGHT) + T13.wall(0, h - band, w, band, r, T13.LIGHT, 12);
  b += S4.darkWell(P(S4.ch(t, t, w - 2 * t, h - t - band - 2, 5)), 'r13w');
  b += S4.seat(6, 67, 52, 18);
  return S4.svg(w, h, b);
};
S4.rimTower13 = (w, h) => {
  const pts = S4.tower13Shape(w, h).map(([x, y]) => [Math.min(Math.max(x, 1.2), w - 1.2), Math.min(Math.max(y, 1.2), h - 1.2)]);
  return S4.svg(w, h, `<polygon points="${P(pts)}" fill="none" stroke="#FFF4D2" stroke-opacity="0.95" stroke-width="2.4" stroke-linejoin="round"/>`
    + `<polygon points="${P(pts)}" fill="none" stroke="#F2C14E" stroke-opacity="0.35" stroke-width="7" stroke-linejoin="round"/>`);
};
S4.towerRune13Boards = async (x0, y0, upload = false) => {
  const items = S4.Q.map((q, i) => ['card13_tower_' + q, S4.tower13(176, 202, q), 176, 202]);
  items.push(['rune13_tile', S4.rune13(64, 88), 64, 88], ['card13_rim_tower', S4.rimTower13(176, 202), 176, 202], ['card13_rim_rune', S4.rim13(64, 88, 7), 64, 88]);
  const out = [];
  for (let i = 0; i < items.length; i++) {
    const [key, svg, w, h] = items[i];
    const old = penpot.currentPage.root.children.find(s => s.name === 'rcui / ' + key);
    if (old) old.remove();
    const bd = S4.frameBoard(svg, 'rcui / ' + key, w, h);
    bd.x = x0 + i * 190; bd.y = y0;
    if (upload) await penpot.uploadMediaData('rcui__' + key, await bd.export({type: 'png', scale: 2}), 'image/png');
    out.push({key, id: bd.id});
  }
  return out;
};

// ---- buttons v13 (user, 2026-11-04: "bring this solidity to the buttons; make their width adjustable — the current
// ones are not, so Codex broke them and used different buttons"). 148 × 52 exports (2 px air) for a nine-slice with
// margins 14: a thin small-brick frame (6) around a FLAT face, so the centre repeats seamlessly at any width.
// kinds stone / gold / danger; states normal / hover / pressed; plus disabled.
S4.btn13 = (kind, state) => {
  // ONE stone brick (user, 2026-11-04: "no lots of borders on the buttons; the button itself should be like a brick"):
  // a single block with a dark outline, a lit top edge, a bottom lip (bevel) and chipped corners. The face only varies
  // vertically, so the nine-slice centre repeats seamlessly at any width; chips and grain stay in the 14 px corners.
  const w = 144, h = 48, dis = kind === 'disabled';
  const tones = {stone: ['#C9C5CD', '#D6D2DA', '#BDB9C2'], gold: ['#EDBE52', '#F5CD6C', '#D9A63E'], danger: ['#C9C5CD', '#D6D2DA', '#BDB9C2']};
  const si = {normal: 0, hover: 1, pressed: 2}[state] ?? 0, face = dis ? '#A29EA8' : tones[kind][si];
  const lip = dis ? 3 : (state === 'pressed' ? 2 : 5), top = state === 'pressed' ? 3 : 0, id = 'b13' + kind + state;
  const body = [[4, top], [w - 4, top], [w, top + 4], [w, h - 4], [w - 4, h], [4, h], [0, h - 4], [0, top + 4]];
  let b = `<defs><linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${S4.shade(face, 1.08)}"/><stop offset="1" stop-color="${S4.shade(face, 0.9)}"/></linearGradient></defs>`;
  b += `<polygon points="${P(body)}" fill="url(#${id})"/>`;
  b += `<rect x="3" y="${h - lip}" width="${w - 6}" height="${lip}" fill="${S4.shade(face, 0.62)}"/>`;                // bottom lip
  b += `<polyline points="${P([[1.2, h - lip - 3], [1.2, top + 4], [4, top + 1.2], [w - 4, top + 1.2]])}" fill="none" stroke="#FFFFFF" stroke-opacity="${state === 'pressed' ? 0.15 : 0.45}" stroke-width="1.4"/>`;
  // chipped corners and a few pits, kept inside the 14 px nine-slice corners
  const r = S4.mul(S4.fnv('b13' + kind));
  for (const [cx, cy] of [[6, top + 5], [w - 7, top + 6], [8, h - lip - 6], [w - 9, h - lip - 5]]) b += `<rect x="${(cx + r() * 3 - 1.5).toFixed(1)}" y="${(cy + r() * 2 - 1).toFixed(1)}" width="1.6" height="1.6" fill="#000000" fill-opacity="0.22"/>`;
  b += `<polygon points="${P([[w - 4, top], [w - 10, top], [w, top + 7], [w, top + 4]])}" fill="#000000" fill-opacity="0.12"/>`;
  for (let i = 0; i < 46; i++) { const gx = 3 + r() * (w - 6), gy = top + 3 + r() * (h - top - lip - 6), sz = 1 + r() * 1.2; b += `<rect x="${gx.toFixed(1)}" y="${gy.toFixed(1)}" width="${sz.toFixed(1)}" height="${sz.toFixed(1)}" fill="${r() < 0.6 ? '#000000' : '#FFFFFF'}" fill-opacity="${(0.07 + r() * 0.06).toFixed(2)}"/>`; }
  b += `<polyline points="${P([[w - 13, top + 1], [w - 11, top + 6], [w - 14, top + 10]])}" fill="none" stroke="${S4.OUT}" stroke-opacity="0.45" stroke-width="1"/>`;   // a corner crack
  if (kind === 'danger' && !dis) b += `<rect x="12" y="${h - lip - 5}" width="${w - 24}" height="2" fill="#E4505E"/>`;
  b += `<polygon points="${P(body)}" fill="none" stroke="${S4.OUT}" stroke-width="1.8" stroke-linejoin="round"/>`;
  return storage.R9.wrap(S4.svg(w, h, b), 148, 52, 2);
};
S4.btn13Boards = async (x0, y0, upload = false) => {
  const keys = [];
  for (const k of ['stone', 'gold', 'danger']) for (const s of ['normal', 'hover', 'pressed']) keys.push([`btn13_${k}_${s}`, k, s]);
  keys.push(['btn13_disabled', 'disabled', 'normal']);
  const out = [];
  for (let i = 0; i < keys.length; i++) {
    const [key, k, s] = keys[i];
    const old = penpot.currentPage.root.children.find(sh => sh.name === 'rcui / ' + key);
    if (old) old.remove();
    const bd = S4.frameBoard(S4.btn13(k, s), 'rcui / ' + key, 148, 52);
    bd.x = x0 + (i % 5) * 160; bd.y = y0 + Math.floor(i / 5) * 64;
    if (upload) await penpot.uploadMediaData('rcui__' + key, await bd.export({type: 'png', scale: 2}), 'image/png');
    out.push({key, id: bd.id});
  }
  return out;
};
// Moss decals for big panels: placed by the game along the edges (positions seeded per panel), never tiled.
S4.mossDecals = () => [['moss13_tuft_s', T13.tuft(2, 6, 14), 18, 18], ['moss13_tuft_l', T13.tuft(2, 6, 24), 28, 18], ['moss13_clump', T13.clump(2, 2, 16), 11, 20], ['moss13_grass', T13.grass(2, 12, 18, S4.mul(7)), 22, 14]];
S4.mossBoards = async (x0, y0, upload = false) => {
  const out = [];
  for (const [i, [key, body, w, h]] of S4.mossDecals().entries()) {
    const old = penpot.currentPage.root.children.find(sh => sh.name === 'rcui / ' + key);
    if (old) old.remove();
    const bd = S4.frameBoard(S4.svg(w, h, body), 'rcui / ' + key, w, h);
    bd.x = x0 + i * 40; bd.y = y0;
    if (upload) await penpot.uploadMediaData('rcui__' + key, await bd.export({type: 'png', scale: 2}), 'image/png');
    out.push({key, id: bd.id});
  }
  return out;
};
// Rune tile (the user prefers the earlier rune8 tile in the merchant): a TOP layer of the same tile with a transparent
// window, so the grade light sits behind the frame (AN4 / AN5). Same 64 × 88 geometry as S4.runeTile.
S4.runeTileTop = (w = 64, h = 88) => {
  const outer = P(S4.ch(0, 0, w, h, 9)), win = P(S4.ch(6, 6, w - 12, w - 12, 6));
  return S4.svg(w, h, `<path d="M${outer.split(' ').join(' L')} Z M${win.split(' ').join(' L')} Z" fill="#B3AEB9" fill-rule="evenodd" stroke="#100F14" stroke-width="1.8"/>`
    + `<polyline points="${P([[2, h - 12], [2, 10], [10, 2], [w - 10, 2]])}" fill="none" stroke="#FFFFFF" stroke-opacity="0.45" stroke-width="1.2"/>`
    + `<polygon points="${win}" fill="none" stroke="#08080B" stroke-width="1.6"/>` + S4.seat(6, h - 24, w - 12, 18));
};

// Crack decals for the stone buttons (user, 2026-11-04: "add varied cracks to the buttons, like the moss"): the game
// scatters 1–2 of these per button at seeded spots, so every button breaks differently without per-button exports.
S4.crackDecals = () => {
  const O = S4.OUT, L = (pts, op = 0.55, wd = 1) => `<polyline points="${P(pts)}" fill="none" stroke="${O}" stroke-opacity="${op}" stroke-width="${wd}" stroke-linejoin="round"/>`;
  const hi = (pts) => `<polyline points="${P(pts.map(([x, y]) => [x + 0.8, y + 0.8]))}" fill="none" stroke="#FFFFFF" stroke-opacity="0.22" stroke-width="0.8"/>`;
  const a = [[1, 1], [4, 5], [3, 9], [6, 13]], b = [[1, 2], [6, 4], [9, 3], [12, 6]], c = [[2, 1], [4, 4], [3, 7], [7, 9], [6, 12]], d = [[1, 6], [4, 5], [6, 2], [9, 3]];
  return [['crack13_a', L(a) + hi(a) + L([[4, 5], [7, 6]], 0.4, 0.8), 10, 15], ['crack13_b', L(b) + hi(b), 14, 8], ['crack13_c', L(c) + hi(c) + L([[3, 7], [1, 9]], 0.4, 0.8), 9, 14], ['crack13_d', L(d) + hi(d) + `<rect x="9.5" y="5" width="1.4" height="1.4" fill="${O}" fill-opacity="0.3"/>`, 12, 8]];
};
S4.decalBoards = async (x0, y0, upload = false) => {
  const out = [];
  for (const [i, [key, body, w, h]] of [...S4.mossDecals(), ...S4.crackDecals()].entries()) {
    const old = penpot.currentPage.root.children.find(sh => sh.name === 'rcui / ' + key);
    if (old) old.remove();
    const bd = S4.frameBoard(S4.svg(w, h, body), 'rcui / ' + key, w, h);
    bd.x = x0 + i * 40; bd.y = y0;
    if (upload) await penpot.uploadMediaData('rcui__' + key, await bd.export({type: 'png', scale: 2}), 'image/png');
    out.push(key);
  }
  return out;
};
S4.runeTopBoard = async (x, y, upload = false) => {
  const old = penpot.currentPage.root.children.find(sh => sh.name === 'rcui / rune8_tile_top'); if (old) old.remove();
  const bd = S4.frameBoard(S4.runeTileTop(64, 88), 'rcui / rune8_tile_top', 64, 88); bd.x = x; bd.y = y;
  if (upload) await penpot.uploadMediaData('rcui__rune8_tile_top', await bd.export({type: 'png', scale: 2}), 'image/png');
  return bd.id;
};

// ---- organic moss v2 (user, 2026-11-04: "the moss on the right panel looks very bad; the top ones should vary") ----
// A clump of overlapping round blobs hugging a stone edge: one dark outline under the whole clump (outline pass),
// three greens, a few highlight specks and short drips. `seed` varies the shape; w sets the width.
T13.mossClump = (w, seed, edge = 'top') => {
  // blocky voxel moss (user, 2026-11-04: "I didn't like the round moss — straighter, like the game, blocky"):
  // a stepped skyline of square-edged columns (2–4 px) in three greens, a dark outline pass under the whole clump,
  // lighter top cubes, and straight 2 px drips. No curves.
  const M = S4.MOSS, O = S4.OUT, r = S4.mul(9000 + seed * 131), h = 16, base = 9;
  const cols = []; let x = 1;
  while (x < w - 1) { const cw = Math.min(2 + Math.floor(r() * 3), w - 1 - x); const top = base - 2 - Math.floor(r() * 5); cols.push([x, top, cw]); x += cw; }
  const rect = (x0, y0, ww, hh, fill, op = 1) => `<rect x="${x0}" y="${y0}" width="${ww}" height="${hh}" fill="${fill}" fill-opacity="${op}"/>`;
  let o = cols.map(([cx, top, cw]) => rect(cx - 1, top - 1, cw + 2, base + 3 - top, O, 0.55)).join('');           // outline pass
  o += cols.map(([cx, top, cw]) => rect(cx, top, cw, base + 1 - top, M[2])).join('');                            // body
  o += cols.map(([cx, top, cw]) => rect(cx, top, cw, 2, M[1])).join('');                                         // lit top row
  o += cols.filter(() => r() < 0.4).map(([cx, top, cw]) => rect(cx, top, Math.min(2, cw), 1, M[0])).join('');   // highlight cubes
  o += rect(1, base, w - 2, 2, M[3]);                                                                            // shaded base on the stone
  for (let k = 0; k < 1 + Math.floor(r() * 2); k++) { const dx = 2 + Math.floor(r() * (w - 4)), dh = 2 + Math.floor(r() * 4); o += rect(dx, base + 2, 2, dh, M[3]) + rect(dx, base + 2 + dh, 2, 1, O, 0.4); }
  const svg = S4.svg(w, h + 4, o);
  if (edge === 'top') return svg;
  const rot = edge === 'left' ? 90 : edge === 'right' ? -90 : 180;
  return S4.svg(h + 4, w, `<g transform="translate(${(h + 4) / 2} ${w / 2}) rotate(${rot}) translate(${-w / 2} ${-(h + 4) / 2})">${o}</g>`);
};
// six top variants (14–30 px wide) + one side clump, for ui/stone_decor.gd; the corner variants use them as well
S4.mossV2 = () => [[14, 1], [18, 2], [22, 3], [26, 4], [30, 5], [20, 6]].map(([w, s], i) => ['moss13_top_' + (i + 1), T13.mossClump(w, s), w, 20])
  .concat([['moss13_side_1', T13.mossClump(18, 7, 'left'), 20, 18]]);
S4.mossV2Boards = async (x0, y0, upload = false) => {
  const out = [];
  for (const [i, [key, svg, w, h]] of S4.mossV2().entries()) {
    const old = penpot.currentPage.root.children.find(sh => sh.name === 'rcui / ' + key);
    if (old) old.remove();
    const bd = S4.frameBoard(svg, 'rcui / ' + key, w, h);
    bd.x = x0 + i * 40; bd.y = y0;
    if (upload) await penpot.uploadMediaData('rcui__' + key, await bd.export({type: 'png', scale: 2}), 'image/png');
    out.push(key);
  }
  return out;
};
// organic clumps on the panel corners too (replacing the flat tufts): inline a clump svg at (x, y)
T13.inline = (svg, x, y) => `<g transform="translate(${x} ${y})">${svg.replace(/^<svg[^>]*>/, '').replace(/<\/svg>$/, '')}</g>`;
T13.MOSS_VARIANTS = {
  a: (w, h, r) => T13.inline(T13.mossClump(18, 11), 12, -7) + T13.inline(T13.mossClump(16, 12, 'right'), w - 13, 14),
  b: (w, h, r) => T13.inline(T13.mossClump(18, 13), w - 31, -7) + T13.inline(T13.mossClump(16, 14, 'bottom'), 14, h - 10),
  c: (w, h, r) => T13.inline(T13.mossClump(16, 15, 'left'), -7, h - 32) + T13.inline(T13.mossClump(14, 16), 15, -7) + T13.inline(T13.mossClump(16, 17, 'bottom'), w - 30, h - 10),
};


// ---- seam moss v4 (user, 2026-11-04: "too big; smaller, between the bricks; maybe hanging; design the vertical and
// the horizontal separately"). Tiny blocky pieces the game places on real brick joints (ui/panel13_seams.json):
// horizontal = sits on the top band at a joint, sometimes with a hanging drip; vertical = grows along a side joint.
T13.seamMossH = (w, seed, hang) => {
  const M = S4.MOSS, O = S4.OUT, r = S4.mul(7000 + seed * 97), rect = (x, y, ww, hh, f, op = 1) => `<rect x="${x}" y="${y}" width="${ww}" height="${hh}" fill="${f}" fill-opacity="${op}"/>`;
  const cols = []; let x = 1;
  while (x < w - 1) { const cw = Math.min(1 + Math.floor(r() * 2), w - 1 - x); cols.push([x, 4 - Math.floor(r() * 3), cw]); x += cw; }
  let o = cols.map(([cx, top, cw]) => rect(cx - 0.6, top - 0.6, cw + 1.2, 6.2 - top, O, 0.5)).join('');
  o += cols.map(([cx, top, cw]) => rect(cx, top, cw, 5 - top, M[2])).join('') + cols.map(([cx, top, cw]) => rect(cx, top, cw, 1, M[1])).join('');
  o += rect(1, 5, w - 2, 1, M[3]);
  if (hang) { const dx = Math.floor(w / 2 - 1 + (r() - 0.5) * 2); o += rect(dx, 6, 2, hang, M[3]) + rect(dx, 6 + hang, 2, 1, O, 0.4); }
  return S4.svg(w, 7 + (hang || 0), o);
};
T13.seamMossV = (h, seed) => {
  const M = S4.MOSS, O = S4.OUT, r = S4.mul(7500 + seed * 89), rect = (x, y, ww, hh, f, op = 1) => `<rect x="${x}" y="${y}" width="${ww}" height="${hh}" fill="${f}" fill-opacity="${op}"/>`;
  const rows = []; let y = 1;
  while (y < h - 1) { const rh = Math.min(1 + Math.floor(r() * 2), h - 1 - y); rows.push([y, 1 + Math.floor(r() * 2), rh]); y += rh; }
  let o = rows.map(([ry, left, rh]) => rect(left - 0.6, ry - 0.6, 5.2 - left, rh + 1.2, O, 0.5)).join('');
  o += rows.map(([ry, left, rh]) => rect(left, ry, 4 - left, rh, M[2])).join('') + rows.map(([ry, left, rh]) => rect(left, ry, 1, rh, M[1])).join('');
  return S4.svg(6, h, o);
};
S4.seamMoss = () => [
  ['moss14_h_1', T13.seamMossH(6, 1, 0), 6, 7], ['moss14_h_2', T13.seamMossH(8, 2, 0), 8, 7], ['moss14_h_3', T13.seamMossH(10, 3, 3), 10, 10],
  ['moss14_h_4', T13.seamMossH(8, 4, 5), 8, 12], ['moss14_h_5', T13.seamMossH(12, 5, 0), 12, 7],
  ['moss14_v_1', T13.seamMossV(7, 1), 6, 7], ['moss14_v_2', T13.seamMossV(10, 2), 6, 10], ['moss14_v_3', T13.seamMossV(13, 3), 6, 13]];
S4.seamMossBoards = async (x0, y0, upload = false) => {
  const out = [];
  for (const [i, [key, svg, w, h]] of S4.seamMoss().entries()) {
    const old = penpot.currentPage.root.children.find(sh => sh.name === 'rcui / ' + key);
    if (old) old.remove();
    const bd = S4.frameBoard(svg, 'rcui / ' + key, w, h);
    bd.x = x0 + i * 24; bd.y = y0;
    if (upload) await penpot.uploadMediaData('rcui__' + key, await bd.export({type: 'png', scale: 2}), 'image/png');
    out.push(key);
  }
  return out;
};
