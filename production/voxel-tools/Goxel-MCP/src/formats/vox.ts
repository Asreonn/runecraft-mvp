// MagicaVoxel .vox reader / writer (version 150), compatible with Goxel's
// src/formats/vox.c importer and with MagicaVoxel / Blender importers.
//
// Writing: each layer becomes one or more models (max 256^3 each) placed with a
// scene graph (nTRN/nGRP/nSHP) so that positions and layer names survive the
// round trip. A shared 255-colour RGBA palette is generated (quantised if the
// scene has more than 255 distinct colours).
import { Scene, key, unkey } from "../scene.js";
import { VOX_DEFAULT_PALETTE } from "./voxPalette.js";

const MAX_DIM = 256;

class W {
  parts: Buffer[] = [];
  u32(v: number) { const b = Buffer.alloc(4); b.writeUInt32LE(v >>> 0, 0); this.parts.push(b); }
  i32(v: number) { const b = Buffer.alloc(4); b.writeInt32LE(v, 0); this.parts.push(b); }
  u8(...vs: number[]) { this.parts.push(Buffer.from(vs)); }
  str(s: string) { const b = Buffer.from(s, "utf8"); this.i32(b.length); this.parts.push(b); }
  dict(d: Record<string, string>) {
    const e = Object.entries(d);
    this.i32(e.length);
    for (const [k, v] of e) { this.str(k); this.str(v); }
  }
  buf() { return Buffer.concat(this.parts); }
}

function chunk(id: string, content: Buffer, children: Buffer = Buffer.alloc(0)): Buffer {
  const h = Buffer.alloc(12);
  h.write(id, 0, "latin1");
  h.writeUInt32LE(content.length, 4);
  h.writeUInt32LE(children.length, 8);
  return Buffer.concat([h, content, children]);
}

export interface VoxWriteOptions {
  /** Merge all visible layers into a single model (like Goxel's own exporter). */
  mergeLayers?: boolean;
  /** Include hidden layers (default false, like Goxel). */
  includeHidden?: boolean;
}

export interface VoxWriteResult {
  data: Buffer;
  models: number;
  voxels: number;
  colors: number;
  quantized: boolean;
}

/** Build a <=255 colour palette. Returns palette (packed RGBA, alpha 255) and a lookup. */
export function buildPalette(colors: Set<number>): { palette: number[]; lookup: (c: number) => number; quantized: boolean } {
  const rgb = [...new Set([...colors].map((c) => (c >>> 8) & 0xffffff))];
  if (rgb.length <= 255) {
    const idx = new Map(rgb.map((c, i) => [c, i + 1]));
    return {
      palette: rgb.map((c) => ((c << 8) | 255) >>> 0),
      lookup: (c) => idx.get((c >>> 8) & 0xffffff)!,
      quantized: false,
    };
  }
  // Reduce precision until the number of buckets fits, then average each bucket.
  for (let bits = 7; bits >= 1; bits--) {
    const sh = 8 - bits;
    const bk = (c: number) => (((c >> 16) & 255) >> sh) << (2 * bits) | ((((c >> 8) & 255) >> sh) << bits) | ((c & 255) >> sh);
    const buckets = new Map<number, number[]>();
    for (const c of rgb) {
      const b = bk(c);
      const acc = buckets.get(b) ?? [0, 0, 0, 0];
      acc[0] += (c >> 16) & 255; acc[1] += (c >> 8) & 255; acc[2] += c & 255; acc[3]++;
      buckets.set(b, acc);
    }
    if (buckets.size > 255) continue;
    const keys = [...buckets.keys()];
    const idx = new Map(keys.map((b, i) => [b, i + 1]));
    const palette = keys.map((b) => {
      const a = buckets.get(b)!;
      return ((Math.round(a[0] / a[3]) << 24) | (Math.round(a[1] / a[3]) << 16) | (Math.round(a[2] / a[3]) << 8) | 255) >>> 0;
    });
    return { palette, lookup: (c) => idx.get(bk((c >>> 8) & 0xffffff))!, quantized: true };
  }
  throw new Error("Cannot build the palette");
}

export function writeVox(scene: Scene, opts: VoxWriteOptions = {}): VoxWriteResult {
  const groups: { name: string; hidden: boolean; voxels: Map<number, number> }[] = [];
  if (opts.mergeLayers) {
    groups.push({ name: "merged", hidden: false, voxels: scene.merged(opts.includeHidden) });
  } else {
    for (const l of scene.layers) {
      if (!l.visible && !opts.includeHidden) continue;
      groups.push({ name: l.name, hidden: !l.visible, voxels: l.voxels });
    }
  }

  // Only opaque-enough voxels are exported (Goxel skips alpha < 127).
  const colors = new Set<number>();
  for (const g of groups) for (const c of g.voxels.values()) if ((c & 255) >= 127) colors.add(c);
  if (!colors.size) throw new Error("The scene is empty: nothing to export to .vox.");
  const pal = buildPalette(colors);

  type Model = { name: string; hidden: boolean; min: number[]; size: number[]; xyzi: Buffer; n: number };
  const models: Model[] = [];
  for (const g of groups) {
    // Split into 256^3 cells.
    const cells = new Map<string, { origin: number[]; vox: [number, number, number, number][] }>();
    let gmin: number[] | null = null;
    for (const k of g.voxels.keys()) {
      const p = unkey(k);
      gmin = gmin ? gmin.map((v, i) => Math.min(v, p[i])) : [...p];
    }
    if (!gmin) continue;
    for (const [k, c] of g.voxels) {
      if ((c & 255) < 127) continue;
      const p = unkey(k);
      const cell = p.map((v, i) => Math.floor((v - gmin![i]) / MAX_DIM));
      const ck = cell.join(",");
      let e = cells.get(ck);
      if (!e) {
        e = { origin: cell.map((v, i) => gmin![i] + v * MAX_DIM), vox: [] };
        cells.set(ck, e);
      }
      e.vox.push([p[0], p[1], p[2], pal.lookup(c)]);
    }
    let part = 0;
    for (const e of cells.values()) {
      const min = [Infinity, Infinity, Infinity];
      const max = [-Infinity, -Infinity, -Infinity];
      for (const v of e.vox) {
        for (let i = 0; i < 3; i++) {
          if (v[i] < min[i]) min[i] = v[i];
          if (v[i] > max[i]) max[i] = v[i];
        }
      }
      const size = [0, 1, 2].map((i) => max[i] - min[i] + 1);
      e.vox.sort((a, b) => a[2] - b[2] || a[1] - b[1] || a[0] - b[0]);
      const xyzi = Buffer.alloc(4 + e.vox.length * 4);
      xyzi.writeUInt32LE(e.vox.length, 0);
      e.vox.forEach((v, i) => {
        xyzi[4 + i * 4] = v[0] - min[0];
        xyzi[5 + i * 4] = v[1] - min[1];
        xyzi[6 + i * 4] = v[2] - min[2];
        xyzi[7 + i * 4] = v[3];
      });
      models.push({
        name: cells.size > 1 ? `${g.name} ${++part}` : g.name,
        hidden: g.hidden, min, size, xyzi, n: e.vox.length,
      });
    }
  }

  const body: Buffer[] = [];
  for (const m of models) {
    const s = new W();
    s.u32(m.size[0]); s.u32(m.size[1]); s.u32(m.size[2]);
    body.push(chunk("SIZE", s.buf()), chunk("XYZI", m.xyzi));
  }
  // Scene graph: root nTRN(0) -> nGRP(1) -> [nTRN(2+2i) -> nSHP(3+2i)].
  const root = new W();
  root.i32(0); root.dict({}); root.i32(1); root.i32(-1); root.i32(-1); root.i32(1); root.dict({});
  body.push(chunk("nTRN", root.buf()));
  const grp = new W();
  grp.i32(1); grp.dict({}); grp.i32(models.length);
  models.forEach((_, i) => grp.i32(2 + 2 * i));
  body.push(chunk("nGRP", grp.buf()));
  models.forEach((m, i) => {
    const t = m.min.map((v, j) => v + Math.floor(m.size[j] / 2));
    const trn = new W();
    trn.i32(2 + 2 * i);
    trn.dict(m.hidden ? { _name: m.name, _hidden: "1" } : { _name: m.name });
    trn.i32(3 + 2 * i); trn.i32(-1); trn.i32(0); trn.i32(1);
    trn.dict({ _t: t.join(" ") });
    body.push(chunk("nTRN", trn.buf()));
    const shp = new W();
    shp.i32(3 + 2 * i); shp.dict({}); shp.i32(1); shp.i32(i); shp.dict({});
    body.push(chunk("nSHP", shp.buf()));
  });
  const rgba = new W();
  for (let i = 0; i < 256; i++) {
    const c = pal.palette[i] ?? 0;
    rgba.u8(c >>> 24, (c >>> 16) & 255, (c >>> 8) & 255, i < pal.palette.length ? 255 : 0);
  }
  body.push(chunk("RGBA", rgba.buf()));

  const children = Buffer.concat(body);
  const head = Buffer.alloc(8);
  head.write("VOX ", 0, "latin1");
  head.writeUInt32LE(150, 4);
  return {
    data: Buffer.concat([head, chunk("MAIN", Buffer.alloc(0), children)]),
    models: models.length,
    voxels: models.reduce((a, m) => a + m.n, 0),
    colors: pal.palette.length,
    quantized: pal.quantized,
  };
}

// ---------------------------------------------------------------- reading

interface Node { id: number; type: string; attrs: Record<string, string>; children: number[]; frame?: Record<string, string>; model?: number }

export interface VoxReadResult { scene: Scene; warnings: string[]; models: number }

export function readVox(buf: Buffer): VoxReadResult {
  const warnings: string[] = [];
  if (buf.length < 20 || buf.toString("latin1", 0, 4) !== "VOX ") throw new Error("Not a .vox file (missing 'VOX ' header).");
  if (buf.toString("latin1", 8, 12) !== "MAIN") throw new Error("Invalid .vox: no MAIN chunk.");
  let p = 8;
  const mainContent = buf.readUInt32LE(p + 4);
  const mainChildren = buf.readUInt32LE(p + 8);
  p += 12 + mainContent;
  const end = Math.min(buf.length, p + mainChildren);

  const sizes: number[][] = [];
  const xyzis: Buffer[] = [];
  let palette: number[] | null = null;
  const nodes = new Map<number, Node>();

  const rd = (o: { p: number }, data: Buffer) => { const v = data.readInt32LE(o.p); o.p += 4; return v; };
  const rs = (o: { p: number }, data: Buffer) => { const n = rd(o, data); const s = data.toString("utf8", o.p, o.p + n); o.p += n; return s; };
  const rdict = (o: { p: number }, data: Buffer) => {
    const d: Record<string, string> = {};
    const n = rd(o, data);
    for (let i = 0; i < n; i++) { const k = rs(o, data); d[k] = rs(o, data); }
    return d;
  };

  while (p + 12 <= end) {
    const id = buf.toString("latin1", p, p + 4);
    const n = buf.readUInt32LE(p + 4);
    const m = buf.readUInt32LE(p + 8);
    const data = buf.subarray(p + 12, p + 12 + n);
    if (p + 12 + n > buf.length) throw new Error(`Truncated chunk ${id}.`);
    p += 12 + n + m;
    const o = { p: 0 };
    switch (id) {
      case "SIZE": sizes.push([data.readUInt32LE(0), data.readUInt32LE(4), data.readUInt32LE(8)]); break;
      case "XYZI": xyzis.push(data); break;
      case "RGBA": {
        palette = [0];
        for (let i = 0; i < 255; i++) palette.push(data.readUInt32BE(i * 4));
        break;
      }
      case "nTRN": {
        const nid = rd(o, data); const attrs = rdict(o, data); const child = rd(o, data);
        rd(o, data); rd(o, data); const frames = rd(o, data);
        const frame = frames > 0 ? rdict(o, data) : {};
        nodes.set(nid, { id: nid, type: id, attrs, children: [child], frame });
        break;
      }
      case "nGRP": {
        const nid = rd(o, data); const attrs = rdict(o, data); const nc = rd(o, data);
        const ch: number[] = [];
        for (let i = 0; i < nc; i++) ch.push(rd(o, data));
        nodes.set(nid, { id: nid, type: id, attrs, children: ch });
        break;
      }
      case "nSHP": {
        const nid = rd(o, data); const attrs = rdict(o, data); rd(o, data);
        nodes.set(nid, { id: nid, type: id, attrs, children: [], model: rd(o, data) });
        break;
      }
      default: break; // PACK, MATL, LAYR, rOBJ, rCAM, NOTE, IMAP...: not needed.
    }
  }
  if (sizes.length !== xyzis.length) throw new Error("Invalid .vox: different number of SIZE and XYZI chunks.");

  const colorOf = (c: number) => (palette ? palette[c] : VOX_DEFAULT_PALETTE[c]) >>> 0;
  const scene = new Scene(false);

  // Resolve transforms by walking the scene graph from node 0.
  const placements: { model: number; t: number[]; name?: string; hidden: boolean }[] = [];
  const walk = (nid: number, t: number[], name: string | undefined, hidden: boolean, depth: number) => {
    const nd = nodes.get(nid);
    if (!nd || depth > 64) return;
    if (nd.type === "nTRN") {
      const tt = nd.frame?._t ? nd.frame._t.split(/\s+/).map(Number) : [0, 0, 0];
      if (nd.frame?._r && nd.frame._r !== "4") warnings.push(`Rotation of node ${nid} ignored.`);
      walk(nd.children[0], t.map((v, i) => v + (tt[i] || 0)), nd.attrs._name || name, hidden || nd.attrs._hidden === "1", depth + 1);
    } else if (nd.type === "nGRP") {
      for (const c of nd.children) walk(c, t, name, hidden, depth + 1);
    } else if (nd.type === "nSHP" && nd.model !== undefined) {
      placements.push({ model: nd.model, t, name, hidden });
    }
  };
  if (nodes.size) walk(0, [0, 0, 0], undefined, false, 0);
  if (!placements.length) sizes.forEach((_, i) => placements.push({ model: i, t: [0, 0, 0], hidden: false }));

  for (const pl of placements) {
    const size = sizes[pl.model], data = xyzis[pl.model];
    if (!size || !data) { warnings.push(`Missing model ${pl.model}.`); continue; }
    const layer = scene.addLayer((pl.name || `Model ${pl.model}`).slice(0, 127), { visible: !pl.hidden });
    const nb = data.readUInt32LE(0);
    for (let i = 0; i < nb; i++) {
      const c = data[7 + i * 4];
      if (!c) continue;
      const x = data[4 + i * 4] - Math.floor(size[0] / 2) + pl.t[0];
      const y = data[5 + i * 4] - Math.floor(size[1] / 2) + pl.t[1];
      const z = data[6 + i * 4] - Math.floor(size[2] / 2) + pl.t[2];
      layer.voxels.set(key(x, y, z), (colorOf(c) | 255) >>> 0);
    }
  }
  if (!scene.layers.length) scene.addLayer("Layer 1");
  scene.dirty = false;
  return { scene, warnings, models: sizes.length };
}
