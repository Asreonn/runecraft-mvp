import assert from "node:assert/strict";
import { mkdtempSync, readdirSync, readFileSync, realpathSync, writeFileSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";
import { parseColor, pack } from "../src/color.js";
import { addVoxels, draw, erase, recolor, moveVoxels } from "../src/operations.js";
import { Scene, key } from "../src/scene.js";
import { rasterize } from "../src/shapes.js";

test("colors: hex, arrays and names", () => {
  assert.deepEqual(parseColor("#ff0000"), [255, 0, 0, 255]);
  assert.deepEqual(parseColor("#f00"), [255, 0, 0, 255]);
  assert.deepEqual(parseColor([1, 2, 3]), [1, 2, 3, 255]);
  assert.deepEqual(parseColor("black"), [0, 0, 0, 255]);
  assert.throws(() => parseColor("vermelhoo"), /Invalid color/);
  assert.throws(() => parseColor([300, 0, 0]), /0-255/);
});

test("shapes: box, sphere, cylinder, cone, line", () => {
  assert.equal(rasterize({ type: "box", min: [0, 0, 0], max: [3, 2, 1] }).length, 4 * 3 * 2);
  assert.equal(rasterize({ type: "box", min: [0, 0, 0], max: [4, 4, 4], hollow: 1 }).length, 125 - 27);
  const sph = rasterize({ type: "sphere", center: [0, 0, 0], radius: 3 });
  assert.ok(sph.length > 100 && sph.length < 200);
  const cyl = rasterize({ type: "cylinder", center: [0, 0, 0], radius: 4, length: 3, axis: "y" });
  assert.ok(cyl.every(([, y]) => y >= -1 && y <= 1));
  const tube = rasterize({ type: "cylinder", center: [0, 0, 0], radius: 4, length: 1, axis: "z", inner_radius: 2 });
  assert.ok(!tube.some(([x, y]) => x === 0 && y === 0));
  assert.ok(rasterize({ type: "cone", base_center: [0, 0, 0], radius: 3, height: 5, axis: "z" }).length > 20);
  assert.equal(rasterize({ type: "line", from: [0, 0, 0], to: [9, 0, 0], radius: 0 }).length, 10);
});

test("shapes: clip planes and mirroring", () => {
  const clipped = rasterize({ type: "box", min: [0, 0, 0], max: [9, 0, 9] }, [{ point: [0, 0, 0], normal: [1, 0, 1] }]);
  assert.ok(clipped.every(([x, , z]) => x + z <= 0));
  const m = rasterize({ type: "box", min: [0, 2, 0], max: [0, 3, 0] }, [], [{ axis: "y", center: -0.5 }]);
  assert.deepEqual(m.map((p) => p[1]).sort((a, b) => a - b), [-4, -3, 2, 3]);
});

test("draw: add, paint and remove; layers created automatically", () => {
  const s = new Scene();
  const st = draw(s, [
    { shape: { type: "box", min: [0, 0, 0], max: [9, 9, 9] }, color: "red", layer: "body" },
    { shape: { type: "box", min: [0, 0, 0], max: [4, 4, 4] }, color: "#0000ff", mode: "paint", layer: "body" },
    { shape: { type: "box", min: [0, 0, 9], max: [9, 9, 9] }, mode: "remove", layer: "body" },
  ]);
  assert.equal(st.added, 1000);
  assert.equal(st.painted, 125);
  assert.equal(st.removed, 100);
  const l = s.getLayer("body");
  assert.equal(l.voxels.size, 900);
  assert.equal(l.voxels.get(key(0, 0, 0)), pack(parseColor("#0000ff")));
});

test("draw: an invalid operation leaves the scene unchanged", () => {
  const s = new Scene();
  assert.throws(() =>
    draw(s, [
      { shape: { type: "box", min: [0, 0, 0], max: [3, 3, 3] }, color: "red" },
      { shape: { type: "box", min: [0, 0, 0], max: [3, 3, 3] }, color: "nope" },
    ]),
  );
  assert.equal(s.voxelCount(), 0);
});

test("erase / recolor / move with filters", () => {
  const s = new Scene();
  addVoxels(s, [{ x: 0, y: 0, z: 0, color: "red" }, { x: 1, y: 0, z: 0, color: "black" }, { x: 2, y: 0, z: 0, color: "black" }]);
  assert.equal(recolor(s, "white", undefined, { color: "black" }), 2);
  assert.equal(erase(s, { min: [2, 0, 0], max: [5, 5, 5] }, undefined), 1);
  assert.throws(() => erase(s, undefined, undefined), /region/);
  assert.equal(moveVoxels(s, [0, 0, 10]), 2);
  assert.ok(s.activeLayer.voxels.has(key(0, 0, 10)));
});

test("workspace: refuses paths outside of it, protected folders and overwrites", async () => {
  const ws = realpathSync(mkdtempSync(path.join(os.tmpdir(), "goxel-mcp-ws-")));
  process.env.GOXEL_MCP_WORKSPACE = ws;
  const w = await import("../src/workspace.js?ws=" + Date.now());
  assert.throws(() => w.resolvePath("../outside.gox", { forWrite: true }), /outside of the allowed workspace/);
  assert.throws(() => w.resolvePath("/etc/passwd"), /outside of the allowed workspace/);
  assert.throws(() => w.resolvePath(".git/x.gox", { forWrite: true }), /protected/);
  assert.throws(() => w.resolvePath("out/a.exe", { exts: [".gox"] }), /Unsupported extension/);
  const f = w.resolvePath("out/a.gox", { exts: [".gox"], forWrite: true });
  w.safeWrite(f, "v1", false);
  assert.throws(() => w.safeWrite(f, "v2", false), /already exists/);
  const r = w.safeWrite(f, "v2", true);
  assert.ok(r.backup);
  assert.equal(readFileSync(r.backup!, "utf8"), "v1");
  assert.equal(readFileSync(f, "utf8"), "v2");
  assert.ok(readdirSync(path.join(ws, ".goxel-mcp", "backups")).length >= 1);
  writeFileSync(path.join(ws, "x.txt"), "");
});
