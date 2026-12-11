// Run with tools/agents/penpot_mcp.py js <this file>. Geometry is authored in
// Penpot; runtime PNGs must come from Board.export, never a local SVG renderer.
// Two scratch candidates per ability; promote only after visual inspection.
if (penpot.currentPage.name !== '02 Icons') throw new Error('Open 02 Icons first');
if (penpot.currentPage.root.children.some(s => s.name.startsWith('wind-study / ')))
  throw new Error('Scratch studies already exist; inspect them before rebuilding');
const line = d => `<path d="${d}" fill="none" stroke="#ECE6D6" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>`;
const solid = d => `<path d="${d}" fill="#ECE6D6"/>`;
const dot = (x,y,r) => `<circle cx="${x}" cy="${y}" r="${r}" fill="#ECE6D6"/>`;
const designs = {
  wind_hit: [
    solid('M3 19 C8 8 14 5 22 3 C16 8 13 14 10 21 Z') +
      line('M3 12 Q6 9 9 10 M2 16 L5 15'),
    line('M3 19 Q9 5 21 3 Q14 11 11 20 Z M3 11 L7 8 M2 15 L5 13')
  ],
  confluence: [
    line('M3 5 Q3 10 8 10 M6 7 L9 10 L6 13 M21 19 Q21 14 16 14 M18 11 L15 14 L18 17') +
      solid('M12 9 L15 12 L12 15 L9 12 Z'),
    line('M2 12 H8 M5 9 L8 12 L5 15 M22 12 H16 M19 9 L16 12 L19 15 M12 3 V6 M12 18 V21') +
      dot(12,12,1.8)
  ],
  countercurrent: [
    line('M4 5 H14 C23 5 23 17 15 17 H3 M7 13 L3 17 L7 21 M8 9 H14') ,
    line('M21 7 C17 3 14 11 9 7 H3 M7 3 L3 7 L7 11 M20 14 C16 10 13 18 8 14 M17 20 H11')
  ],
  wind_tunnel: [
    line('M3 7 Q12 1 21 7 M3 17 Q12 23 21 17 M21 12 H3 M7 8 L3 12 L7 16') +
      solid('M14 8 L18 12 L14 16 L10 12 Z'),
    line('M8 3 C2 6 2 18 8 21 M17 3 C11 6 11 18 17 21 M21 12 H5 M8 9 L5 12 L8 15')
  ],
  vortex: [
    line('M20 7 C17 1 8 1 4 7 C0 13 5 21 12 21 C18 21 22 15 19 10 C17 6 10 6 8 10 C6 14 9 17 13 16 C16 15 16 12 14 11') +
      solid('M10 11 L15 10 L14 15 Z'),
    line('M3 5 C8 1 19 2 21 6 C23 10 13 12 7 9 M5 13 Q12 18 19 13 M9 19 Q12 22 15 19') +
      solid('M5 6 L10 10 L4 11 Z')
  ]
};
const ink = penpotUtils.findTokenByName('icon.fg');
const stroke = penpotUtils.findTokenByName('stroke.2');
const created=[];
for (const [i,[id,variants]] of Object.entries(designs).entries()) {
  for (let v=0;v<variants.length;v++) {
    const b=penpot.createBoard(); b.name=`wind-study / ${id} / ${v===0?'A':'B'}`;
    b.resize(24,24); b.x=40+i*56; b.y=904+v*72; b.fills=[];
    const g=penpot.createShapeFromSvg(`<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">${variants[v]}</svg>`);
    if (!g) throw new Error(`SVG import failed: ${id}`);
    g.name='glyph'; b.appendChild(g); g.x=b.x; g.y=b.y;
    for (const s of penpotUtils.findShapes(s=>s.type==='path'||s.type==='ellipse',g)) {
      if (s.fills.some(f=>f.fillColor?.toUpperCase()==='#ECE6D6') && ink) s.applyToken(ink,['fill']);
      if (s.strokes.length && ink) {
        s.applyToken(ink,['strokeColor']);
        if (stroke) s.applyToken(stroke,['strokeWidth']);
      }
    }
    created.push({id:b.id,name:b.name,x:b.x,y:b.y});
  }
}
storage.windStudy={created,selected:null};
return created;
