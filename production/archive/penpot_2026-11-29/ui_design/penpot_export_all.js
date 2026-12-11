// Paste into Claude Penpot MCP execute_code (async body, content:read + content:write).
// Optional before this script: storage.penpotExportOptions = {page: 'HUD v3 · Stone', names: ['gem15_common']};
// Default: all rcui boards on the current page. No artwork, clipping or geometry is modified.
// API: https://doc.plugins.penpot.app/interfaces/Board#export
// https://doc.plugins.penpot.app/interfaces/Penpot#uploadMediaData
const options = storage.penpotExportOptions || {};
const pages = penpot.currentFile.pages;
const matchingPages = options.page ? pages.filter(p => p.id === options.page || p.name === options.page) : [penpot.currentPage];
if (matchingPages.length !== 1 || !matchingPages[0]) throw new Error('Tek bir geçerli sayfa seçilmeli');
const page = matchingPages[0];
const normalize = name => name.replace(/^rcui\s*\/\s*/, '').replace(/^rcui__/, '');
const requested = options.names ? new Set(options.names.map(normalize)) : null;
if (requested && requested.size === 0) throw new Error('names boş olamaz');
const boards = page.findShapes({type: 'board'}).filter(s => /^rcui\s*\/\s*\S/.test(s.name) && (!requested || requested.has(normalize(s.name))));
const seen = new Set();
for (const board of boards) {
  const name = normalize(board.name);
  if (!/^[A-Za-z0-9][A-Za-z0-9_-]*$/.test(name)) throw new Error('Geçersiz çıktı adı: ' + name);
  if (seen.has(name)) throw new Error('Aynı adlı iki pano: ' + name);
  seen.add(name);
}
if (!boards.length || (requested && [...requested].some(n => !seen.has(n)))) throw new Error('İstenen rcui panosu bulunamadı');
const warnings = [], exports = [], errors = [];
const bounds = shape => {
  const b = shape.bounds;
  // Bounds is the API axis-aligned page-space rectangle; rotated children remain conservative warnings.
  if (!b || ![b.x, b.y, b.width, b.height].every(Number.isFinite)) throw new Error('Geçersiz bounds: ' + shape.name);
  return {x: b.x, y: b.y, width: b.width, height: b.height};
};
const outside = (child, parent) => child.x < parent.x - 0.01 || child.y < parent.y - 0.01 || child.x + child.width > parent.x + parent.width + 0.01 || child.y + child.height > parent.y + parent.height + 0.01;
for (const board of boards.sort((a, b) => a.name.localeCompare(b.name))) {
  const name = normalize(board.name);
  try {
    const frame = bounds(board);
    const walk = (shape, clips) => {
      if (shape.hidden || shape.visible === false) return;
      const child = bounds(shape);
      const exceeded = clips.filter(c => outside(child, c.bounds));
      if (outside(child, frame) || exceeded.length) warnings.push({board: name, child_id: shape.id, child: shape.name,
        code: exceeded.length ? 'outside_clip' : 'outside_board', bounds: child, board_bounds: frame,
        clip_ancestors: exceeded.map(c => c.id), board_clips: board.clipContent});
      const nextClips = shape.type === 'board' && shape.clipContent ? [...clips, {id: shape.id, bounds: child}] : clips;
      for (const nested of shape.children || []) walk(nested, nextClips);
    };
    for (const child of board.children) walk(child, board.clipContent ? [{id: board.id, bounds: frame}] : []);
    const bytes = await board.export({type: 'png', scale: 2});
    if (!bytes || !bytes.length) throw new Error('Boş export');
    const media = await penpot.uploadMediaData('rcui__' + name, bytes, 'image/png');
    exports.push({name, source_media_name: 'rcui__' + name, image_id: media.id, board_id: board.id,
      design_size: [board.width, board.height], expected_size: [board.width * 2, board.height * 2], scale: 2, bytes: bytes.length});
  } catch (error) {
    errors.push({name, error: String(error)});
  }
}
const result = {schema: 1, page: page.name, page_id: page.id, exported_at: new Date().toISOString(), exports, warnings, errors,
  note: 'Bounds denetimi gölge/blur taşmalarını kanıtlamaz; pipeline audit ve kontak incelemesi gerekir.'};
storage.penpotExportLastResult = result;
return result;
