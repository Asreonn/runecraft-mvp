import assert from "node:assert/strict";
import { test } from "node:test";
import { decodePNG, encodePNG } from "../src/formats/png.js";
import { readGox, writeGox } from "../src/formats/gox.js";
import { buildPalette, readVox, writeVox } from "../src/formats/vox.js";
import { writeObj } from "../src/formats/obj.js";
import { Scene, key, unkey } from "../src/scene.js";
import { renderVoxels } from "../src/render.js";

function sampleScene(): Scene {
  const s = new Scene();
  s.activeLayer.name = "body";
  for (let x = -20; x < 21; x++) for (let y = -6; y < 6; y++) for (let z = 0; z < 5; z++) s.activeLayer.voxels.set(key(x, y, z), 0xd01010ff);
  const w = s.addLayer("wheels");
  for (let x = -3; x < 3; x++) for (let z = -17; z < -10; z++) w.voxels.set(key(x, 7, z), 0x111111ff);
  const h = s.addLayer("hidden");
  h.visible = false;
  h.voxels.set(key(100, 100, 100), 0x00ff00ff);
  return s;
}

function sameLayers(a: Scene, b: Scene) {
  assert.equal(a.layers.length, b.layers.length);
  a.layers.forEach((l, i) => {
    const m = b.layers[i];
    assert.equal(m.name, l.name);
    assert.equal(m.visible, l.visible);
    assert.equal(m.voxels.size, l.voxels.size);
    for (const [k, c] of l.voxels) assert.equal(m.voxels.get(k), c, `voxel ${unkey(k)}`);
  });
}

test("key/unkey handles negative and extreme coordinates", () => {
  for (const p of [[0, 0, 0], [-1, -1, -1], [32767, -32767, 5], [-300, 12, 40000 - 40000]] as [number, number, number][]) {
    assert.deepEqual(unkey(key(...p)), p);
  }
});

test("PNG: encode and decode RGBA", () => {
  const data = new Uint8Array(64 * 64 * 4).map((_, i) => (i * 37) & 255);
  const png = encodePNG(64, 64, data);
  const d = decodePNG(png);
  assert.equal(d.width, 64);
  assert.deepEqual(Buffer.from(d.data), Buffer.from(data));
});

test(".gox: round trip keeps layers, names, visibility and voxels", () => {
  const s = sampleScene();
  const r = readGox(writeGox(s));
  assert.equal(r.version, 2);
  assert.deepEqual(r.warnings, []);
  sameLayers(s, r.scene);
});

test(".gox: identical blocks are deduplicated", () => {
  const s = new Scene();
  for (let t = 0; t < 4; t++)
    for (let x = 0; x < 16; x++) for (let y = 0; y < 16; y++) for (let z = 0; z < 16; z++) s.activeLayer.voxels.set(key(t * 16 + x, y, z), 0xff0000ff);
  const buf = writeGox(s);
  const count = buf.toString("latin1").split("BL16").length - 1;
  assert.equal(count, 1);
  assert.equal(readGox(buf).scene.voxelCount(), 4 * 4096);
});

test(".gox: invalid files are rejected", () => {
  assert.throws(() => readGox(Buffer.from("not a gox file")), /GOX/);
  const bad = writeGox(sampleScene()).subarray(0, 40);
  assert.throws(() => readGox(Buffer.from(bad)));
});

test(".vox: round trip keeps positions, colors and layer names", () => {
  const s = sampleScene();
  const w = writeVox(s);
  assert.equal(w.models, 2); // hidden layer skipped
  const r = readVox(w.data);
  const visible = new Scene(false);
  for (const l of s.layers.filter((l) => l.visible)) {
    const n = visible.addLayer(l.name);
    n.voxels = l.voxels;
  }
  sameLayers(visible, r.scene);
});

test(".vox: merge_layers produces a single model", () => {
  const w = writeVox(sampleScene(), { mergeLayers: true });
  assert.equal(w.models, 1);
  assert.equal(readVox(w.data).scene.voxelCount(), 41 * 12 * 5 + 6 * 7);
});

test(".vox: models larger than 256 are split", () => {
  const s = new Scene();
  for (let x = 0; x < 600; x++) s.activeLayer.voxels.set(key(x, 0, 0), 0x2050d0ff);
  const w = writeVox(s);
  assert.equal(w.models, 3);
  const r = readVox(w.data);
  assert.deepEqual([...r.scene.merged().keys()].sort(), [...s.activeLayer.voxels.keys()].sort());
});

test(".vox: palette is quantized above 255 colors", () => {
  const colors = new Set<number>();
  for (let i = 0; i < 2000; i++) colors.add((((i * 7919) & 0xffffff) << 8 | 255) >>> 0);
  const p = buildPalette(colors);
  assert.ok(p.quantized);
  assert.ok(p.palette.length <= 255);
  for (const c of colors) {
    const idx = p.lookup(c);
    assert.ok(idx >= 1 && idx <= 255);
  }
});

test(".obj: only visible faces are exported", () => {
  const s = new Scene();
  for (let x = 0; x < 2; x++) s.activeLayer.voxels.set(key(x, 0, 0), 0xff0000ff);
  const r = writeObj(s, "a.mtl");
  assert.equal(r.faces, 10); // 2 cubes share one face pair
  assert.match(r.obj, /mtllib a\.mtl/);
  assert.match(r.mtl, /newmtl c_ff0000/);
});

test("render: produces a PNG of the requested size", () => {
  const png = renderVoxels(sampleScene().merged(), { width: 200, height: 100, view: "iso" });
  const d = decodePNG(png);
  assert.equal(d.width, 200);
  assert.equal(d.height, 100);
  // Some red pixels must be present.
  let red = 0;
  for (let i = 0; i < d.data.length; i += 4) if (d.data[i] > 100 && d.data[i + 1] < 40) red++;
  assert.ok(red > 100);
});
