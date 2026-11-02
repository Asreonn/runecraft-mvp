// Reader / writer for Goxel's native .gox format (version 2), implemented from
// Goxel's src/formats/gox.c. Layout (all integers little-endian int32):
//
//   "GOX " | version=2 | chunks...
//   chunk  = type[4] | length | data[length] | crc (Goxel writes 0 and never checks)
//   IMG    : dict (optional "box")
//   PREV   : PNG preview (optional)
//   BL16   : one 16x16x16 block as a 64x64 RGBA PNG; voxel (x,y,z) at linear
//            index x + 16*y + 256*z
//   MATE   : dict (name, color float[4], metallic, roughness, emission float[3])
//   LAYR   : nbBlocks | nbBlocks * (blockIndex, x, y, z, 0) | dict
//   dict   = repeated (keyLen | key | valueLen | value) until the end of the chunk
import { createHash } from "node:crypto";
import { decodePNG, encodePNG } from "./png.js";
import { Scene, bboxOf, key, unkey } from "../scene.js";

const N = 16;
const IDENTITY = (() => {
  const b = Buffer.alloc(64);
  for (let i = 0; i < 4; i++) b.writeFloatLE(1, (i * 4 + i) * 4);
  return b;
})();

class Writer {
  parts: Buffer[] = [];
  int32(v: number) {
    const b = Buffer.alloc(4);
    b.writeInt32LE(v, 0);
    this.parts.push(b);
  }
  raw(b: Buffer | string) {
    this.parts.push(typeof b === "string" ? Buffer.from(b, "latin1") : b);
  }
  dict(name: string, value: Buffer | string) {
    const k = Buffer.from(name, "utf8");
    const v = typeof value === "string" ? Buffer.from(value, "utf8") : value;
    if (v.length > 255) throw new Error(`.gox value too large for key ${name}`);
    this.int32(k.length);
    this.raw(k);
    this.int32(v.length);
    this.raw(v);
  }
  concat() {
    return Buffer.concat(this.parts);
  }
}

function int32Buf(v: number): Buffer {
  const b = Buffer.alloc(4);
  b.writeInt32LE(v, 0);
  return b;
}
function floatsBuf(vs: number[]): Buffer {
  const b = Buffer.alloc(vs.length * 4);
  vs.forEach((v, i) => b.writeFloatLE(v, i * 4));
  return b;
}

function writeChunk(out: Writer, type: string, data: Buffer) {
  out.raw(type);
  out.int32(data.length);
  out.raw(data);
  out.int32(0); // CRC: Goxel writes 0 and does not verify it.
}

export interface GoxWriteOptions {
  /** Optional 128x128 PNG preview stored in the PREV chunk. */
  previewPng?: Buffer;
}

export function writeGox(scene: Scene, opts: GoxWriteOptions = {}): Buffer {
  const out = new Writer();
  out.raw("GOX ");
  out.int32(2);

  // IMG box (float[4][4], see bbox_from_aabb in goxel's utils/box.c): Goxel
  // fits the default camera to this box when loading, so always provide it.
  const img = new Writer();
  const bb = bboxOf(scene.merged(true).keys());
  if (bb) {
    const box = new Float32Array(16);
    box[15] = 1;
    for (let i = 0; i < 3; i++) {
      box[i * 4 + i] = (bb.max[i] + 1 - bb.min[i]) / 2; // half extents
      box[12 + i] = (bb.max[i] + 1 + bb.min[i]) / 2;    // center
    }
    img.dict("box", Buffer.from(box.buffer));
  }
  writeChunk(out, "IMG ", img.concat());
  if (opts.previewPng) writeChunk(out, "PREV", opts.previewPng);

  // Split every layer into 16^3 tiles, de-duplicating identical tiles like Goxel.
  const blockIndex = new Map<string, number>();
  const blocks: Buffer[] = [];
  const layerTiles: { index: number; x: number; y: number; z: number }[][] = [];
  for (const layer of scene.layers) {
    const tiles = new Map<string, { x: number; y: number; z: number; data: Uint8Array }>();
    for (const [k, c] of layer.voxels) {
      if ((c & 255) === 0) continue;
      const [x, y, z] = unkey(k);
      const tx = x & ~(N - 1), ty = y & ~(N - 1), tz = z & ~(N - 1);
      const tk = `${tx},${ty},${tz}`;
      let t = tiles.get(tk);
      if (!t) {
        t = { x: tx, y: ty, z: tz, data: new Uint8Array(N * N * N * 4) };
        tiles.set(tk, t);
      }
      const i = ((x - tx) + (y - ty) * N + (z - tz) * N * N) * 4;
      t.data[i] = c >>> 24;
      t.data[i + 1] = (c >>> 16) & 255;
      t.data[i + 2] = (c >>> 8) & 255;
      t.data[i + 3] = c & 255;
    }
    const refs: { index: number; x: number; y: number; z: number }[] = [];
    const sorted = [...tiles.values()].sort((a, b) => a.z - b.z || a.y - b.y || a.x - b.x);
    for (const t of sorted) {
      const h = createHash("sha1").update(t.data).digest("hex");
      let idx = blockIndex.get(h);
      if (idx === undefined) {
        idx = blocks.length;
        blockIndex.set(h, idx);
        blocks.push(encodePNG(64, 64, t.data));
      }
      refs.push({ index: idx, x: t.x, y: t.y, z: t.z });
    }
    layerTiles.push(refs);
  }
  for (const png of blocks) writeChunk(out, "BL16", png);

  // One default material (same values as Goxel's MATERIAL_DEFAULT).
  const mate = new Writer();
  mate.dict("name", "Material 1");
  mate.dict("color", floatsBuf([1, 1, 1, 1]));
  mate.dict("metallic", floatsBuf([0.2]));
  mate.dict("roughness", floatsBuf([0.5]));
  mate.dict("emission", floatsBuf([0, 0, 0]));
  writeChunk(out, "MATE", mate.concat());

  scene.layers.forEach((layer, li) => {
    const w = new Writer();
    const refs = layerTiles[li];
    w.int32(refs.length);
    for (const r of refs) {
      w.int32(r.index);
      w.int32(r.x);
      w.int32(r.y);
      w.int32(r.z);
      w.int32(0);
    }
    w.dict("name", layer.name);
    w.dict("mat", layer.gox?.mat ?? IDENTITY);
    w.dict("id", int32Buf(layer.id));
    w.dict("base_id", int32Buf(0));
    w.dict("material", int32Buf(0));
    w.dict("mode", int32Buf(layer.gox?.mode ?? 0));
    w.dict("visible", Buffer.from([layer.visible ? 1 : 0]));
    writeChunk(out, "LAYR", w.concat());
  });

  return out.concat();
}

export interface GoxReadResult {
  scene: Scene;
  warnings: string[];
  version: number;
  hasPreview: boolean;
}

export function readGox(buf: Buffer): GoxReadResult {
  const warnings: string[] = [];
  if (buf.length < 8 || buf.toString("latin1", 0, 4) !== "GOX ") {
    throw new Error("Not a .gox file (missing 'GOX ' header).");
  }
  const version = buf.readInt32LE(4);
  if (version < 1 || version > 2) throw new Error(`Unsupported .gox version ${version} (Goxel supports 1-2).`);
  const scene = new Scene(false);
  const blocks: Uint8Array[] = [];
  let hasPreview = false;
  let pos = 8;
  while (pos < buf.length) {
    if (pos + 8 > buf.length) throw new Error(`Truncated chunk at offset ${pos}.`);
    const type = buf.toString("latin1", pos, pos + 4);
    const len = buf.readInt32LE(pos + 4);
    if (len < 0 || pos + 8 + len + 4 > buf.length) {
      throw new Error(`Chunk ${JSON.stringify(type)} with invalid size (${len}) at offset ${pos}.`);
    }
    const data = buf.subarray(pos + 8, pos + 8 + len);
    pos += 8 + len + 4;
    switch (type) {
      case "BL16": {
        const png = decodePNG(data);
        if (png.width !== 64 || png.height !== 64) throw new Error("BL16 block with invalid dimensions.");
        blocks.push(png.data);
        break;
      }
      case "PREV":
        hasPreview = true;
        break;
      case "LAYR": {
        const nb = data.readInt32LE(0);
        let p = 4;
        const placements: { idx: number; x: number; y: number; z: number }[] = [];
        for (let i = 0; i < nb; i++) {
          const idx = data.readInt32LE(p);
          let x = data.readInt32LE(p + 4), y = data.readInt32LE(p + 8), z = data.readInt32LE(p + 12);
          if (version === 1) { x -= 8; y -= 8; z -= 8; }
          placements.push({ idx, x, y, z });
          p += 20;
        }
        const dict = readDict(data, p);
        const name = dict.get("name")?.toString("utf8") || `Layer ${scene.layers.length + 1}`;
        const idBuf = dict.get("id");
        const visible = dict.get("visible");
        const layer = scene.addLayer(name.slice(0, 127), {
          id: idBuf && idBuf.length === 4 && idBuf.readInt32LE(0) > 0 ? idBuf.readInt32LE(0) : undefined,
          visible: visible ? visible[0] !== 0 : true,
        });
        layer.gox = {
          mat: dict.get("mat")?.length === 64 ? Buffer.from(dict.get("mat")!) : undefined,
          mode: dict.get("mode")?.length === 4 ? dict.get("mode")!.readInt32LE(0) : undefined,
        };
        const baseId = dict.get("base_id");
        if (baseId && baseId.length === 4 && baseId.readInt32LE(0) !== 0) {
          warnings.push(`Layer "${name}" is a clone (base_id); clones are not supported and were imported empty.`);
        }
        if (dict.has("shape")) {
          warnings.push(`Layer "${name}" is a shape layer; it was imported empty.`);
        }
        if (dict.has("img-path")) warnings.push(`Layer "${name}" references an image; ignored.`);
        for (const pl of placements) {
          const b = blocks[pl.idx];
          if (!b) throw new Error(`Layer "${name}" references the missing block ${pl.idx}.`);
          for (let i = 0; i < N * N * N; i++) {
            const a = b[i * 4 + 3];
            if (!a) continue;
            const lx = i % N, ly = Math.floor(i / N) % N, lz = Math.floor(i / (N * N));
            const c = ((b[i * 4] << 24) | (b[i * 4 + 1] << 16) | (b[i * 4 + 2] << 8) | a) >>> 0;
            layer.voxels.set(key(pl.x + lx, pl.y + ly, pl.z + lz), c);
          }
        }
        break;
      }
      default:
        // IMG, MATE, CAMR, LIGH and unknown chunks: not needed for voxel data.
        break;
    }
  }
  if (!scene.layers.length) scene.addLayer("Layer 1");
  scene.activeLayerId = scene.layers[scene.layers.length - 1].id;
  scene.dirty = false;
  return { scene, warnings, version, hasPreview };
}

function readDict(data: Buffer, p: number): Map<string, Buffer> {
  const d = new Map<string, Buffer>();
  while (p + 4 <= data.length) {
    const kl = data.readInt32LE(p);
    p += 4;
    if (kl === 0) break;
    if (kl < 0 || p + kl + 4 > data.length) throw new Error("Corrupted .gox dictionary.");
    const k = data.toString("utf8", p, p + kl);
    p += kl;
    const vl = data.readInt32LE(p);
    p += 4;
    if (vl < 0 || p + vl > data.length) throw new Error("Corrupted .gox dictionary.");
    d.set(k, data.subarray(p, p + vl));
    p += vl;
  }
  return d;
}
