// Existing v8 stone kit, exported with a full SVG box and an inset safe area.
// Keeps moss, outline and the bottom bevel INSIDE the export. No restyling.
// Run in Penpot after penpot_stone_v4.js and penpot_v8_kit.js.
const R9 = {};
R9.wrap = (svg, w, h, pad) => {
  const body = svg.replace(/^<svg[^>]*>/, '').replace(/<\/svg>$/, '');
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}"><rect x="0" y="0" width="${w}" height="${h}" fill="#000000" fill-opacity="0"/><g transform="translate(${pad},${pad})">${body}</g></svg>`;
};
R9.panel = () => {
  const svg = storage.S4.slab(144, 144, 'repair9-panel');
  // Flat stretchable centre; stone, moss and grain remain in the preserved/tiled border.
  const flat = svg.replace('</svg>', `<rect x="24" y="24" width="96" height="96" fill="${storage.S4.V8.FACE}"/></svg>`);
  return R9.wrap(flat, 160, 160, 8);
};
R9.button = (kind, state) => {
  let svg = storage.S4.btn8(144, 48, 'repair9-'+kind+'-'+state, kind, state === 'focus' ? 'hover' : state);
  if (state === 'focus') svg = svg.replace('</svg>', `<polygon points="${storage.S4.P(storage.S4.ch(3,3,138,42,6))}" fill="none" stroke="${storage.S4.GOLD}" stroke-width="1.5"/></svg>`);
  return R9.wrap(svg, 148, 52, 2);
};
R9.export = async (key, svg, w, h, x, y) => {
  const existing = penpot.currentPage.root.children.find(s => s.name === 'rcui / ' + key);
  if (existing) return {key, id:existing.id, exists:true};
  const b = storage.S4.frameBoard(svg, 'rcui / ' + key, w, h);
  b.x = x; b.y = y;
  const bytes = await b.export({type:'png',scale:2});
  await penpot.uploadMediaData('rcui__' + key, bytes, 'image/png');
  return {key,id:b.id,art:b.children[0].bounds,board:b.bounds};
};
storage.R9 = R9;
// Stretch-safe menu rows: keep authored end caps/bevels, remove oblique middle shadows and grain.
// The central nine-slice region is a continuous vertical material gradient, so width never repeats motifs.
storage.R9.stretchButton = (kind, state) => {
  const S = storage.S4, sourceState = state === 'focus' ? 'hover' : state;
  const tones = {gold:['#F6CB5E','#F9D878','#D9A43A'],stone:[S.ROCK[0],'#D6D2D8',S.ROCK[2]],danger:[S.ROCK[0],'#D6D2D8',S.ROCK[2]]}[kind];
  const face = sourceState === 'disabled' ? '#9A96A0' : tones[{normal:0,hover:1,pressed:2}[sourceState]];
  const top = sourceState === 'pressed' ? 4 : 1;
  const lip = {normal:5,hover:6,pressed:2,disabled:3}[sourceState], bottom = 48-1-lip;
  let svg = S.btn8(144,48,'stretch10-'+kind+'-'+state,kind,sourceState);
  const safe = `<defs><linearGradient id="safe10" x1="0" y1="${top}" x2="0" y2="${bottom}" gradientUnits="userSpaceOnUse"><stop stop-color="${S.shade(face,1.10)}"/><stop offset="1" stop-color="${S.shade(face,0.86)}"/></linearGradient></defs><rect x="14" y="${top+1}" width="116" height="${bottom-top-2}" fill="url(#safe10)"/>`;
  svg = svg.replace('</svg>',safe+(kind==='danger'&&sourceState!=='disabled'?`<rect x="14" y="${bottom-6}" width="116" height="2" fill="#E4505E"/>`:'')+'</svg>');
  if(state==='focus')svg=svg.replace('</svg>',`<polygon points="${S.P(S.ch(3,3,138,42,6))}" fill="none" stroke="${S.GOLD}" stroke-width="1.5"/></svg>`);
  return storage.R9.wrap(svg,148,52,2);
};
