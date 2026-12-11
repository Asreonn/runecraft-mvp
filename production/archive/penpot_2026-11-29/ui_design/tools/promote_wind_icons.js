// Promote the visually reviewed A candidates into the five existing boards.
// The board IDs, names, 24x24 size and y=792 placement stay stable.
if (penpot.currentPage.name !== '02 Icons') throw new Error('Open 02 Icons first');
const ids=['wind_hit','confluence','countercurrent','wind_tunnel','vortex'];
const root=penpot.currentPage.root;
const plan=ids.map(id=>{
  const targets=root.children.filter(b=>b.name===`icon / ability / ${id}`);
  const studies=root.children.filter(b=>b.name===`wind-study / ${id} / A`);
  if(targets.length!==1||studies.length!==1) throw new Error(`Ambiguous or missing ${id}`);
  const target=targets[0], study=studies[0];
  if(target.width!==24||target.height!==24||target.flex||target.grid||target.component?.())
    throw new Error(`Unexpected target layout/component: ${id}`);
  return {id,target,study};
});
for(const {target,study} of plan){
  const source=study.children.find(s=>s.name==='glyph');
  if(!source) throw new Error('Missing glyph');
  const glyph=source.clone();
  for(const old of [...target.children]) old.remove();
  target.appendChild(glyph); glyph.name='glyph'; glyph.x=target.x; glyph.y=target.y;
}
// Only the ten scratch boards made by wind_icon_candidates.js are disposable.
for(const id of ids) for(const v of ['A','B']){
  const b=root.children.find(s=>s.name===`wind-study / ${id} / ${v}`);
  if(b) b.remove();
}
storage.windStudy={selected:Object.fromEntries(ids.map(id=>[id,'A'])),scratchRemoved:true};
return plan.map(({id,target})=>({id,boardId:target.id,name:target.name,x:target.x,y:target.y,
  width:target.width,height:target.height,children:target.children.map(s=>s.name)}));
