#!/usr/bin/env node
// Demo: recreation of Goxel's showcase scene (stilt house on the water) through
// the goxel-mcp tools. Geometry is computed here voxel by voxel and sent with
// goxel_add_voxels (one call per layer). If "Goxel MCP.app" is open the scene
// is drawn live in the editor, otherwise in file mode.
//
//   node examples/stilt-house.mjs [--overwrite]
//
// Frame: Z up. Ridge along Y. Front gable + porch face -Y, boat side is +X,
// grass hill with reeds behind (+Y), small grass islet on the left (-X).
import path from "node:path";
import { fileURLToPath } from "node:url";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StdioClientTransport } from "@modelcontextprotocol/sdk/client/stdio.js";

const here = path.dirname(fileURLToPath(import.meta.url));
const workspace = process.env.GOXEL_MCP_WORKSPACE ?? process.cwd();
const OUT = "output/stilt-house";
const overwrite = process.argv.includes("--overwrite");

let seed = 20251017;
const rnd = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
const pick = (a) => a[Math.floor(rnd() * a.length)];

// ------------------------------------------------------------------ builder
class Builder {
  constructor() { this.layers = new Map(); }
  m(l) { if (!this.layers.has(l)) this.layers.set(l, new Map()); return this.layers.get(l); }
  set(l, x, y, z, c) { if (c) this.m(l).set(`${x},${y},${z}`, c); }
  has(l, x, y, z) { return this.m(l).has(`${x},${y},${z}`); }
  get(l, x, y, z) { return this.m(l).get(`${x},${y},${z}`); }
  del(l, x, y, z) { this.m(l).delete(`${x},${y},${z}`); }
  /** Fill a box; `c` is a colour or a function (x,y,z) -> colour|null. */
  box(l, x0, y0, z0, x1, y1, z1, c) {
    for (let x = Math.min(x0, x1); x <= Math.max(x0, x1); x++)
      for (let y = Math.min(y0, y1); y <= Math.max(y0, y1); y++)
        for (let z = Math.min(z0, z1); z <= Math.max(z0, z1); z++)
          this.set(l, x, y, z, typeof c === "function" ? c(x, y, z) : c);
  }
  line(l, a, b, c) {
    const n = Math.max(...a.map((v, i) => Math.abs(b[i] - v)), 1);
    for (let i = 0; i <= n; i++) this.set(l, ...a.map((v, j) => Math.round(v + ((b[j] - v) * i) / n)), c);
  }
  voxels(l) {
    return [...this.m(l)].map(([k, color]) => {
      const [x, y, z] = k.split(",").map(Number);
      return { x, y, z, color };
    });
  }
}

const C = {
  // sea
  seaRim: "#d6f1e3", sea: "#a8dbc2", seaDeep: "#9bd2b7", foam: "#e6f8ef",
  // nature
  grassTop: ["#7ccf55", "#86d65c", "#8fdb62", "#78c952"], grassSide: "#55a845", grassLow: "#3f8f3a",
  bush: ["#9be06a", "#6cc957", "#5cb84c"], reeds: ["#4fae45", "#62c150", "#7fd65a", "#9be06a", "#3d9440"], pad: ["#6cc957", "#58b24a"],
  // house
  post: "#3d2817", beam: "#4a3020", rail: "#5a3a20", floor: "#8a6a3e",
  plankA: "#b48d57", plankB: "#a57f4b", joint: "#8f6a3c", plate: "#7a5532", corner: "#6b4a2b",
  frame: "#5a3a20", glass: "#24190f", sill: "#c9a670", deckA: "#a07c4a", deckB: "#8c6a3c",
  gable: "#6e4b2c", trim: "#d9c79a",
  tile: "#36507f", tileLight: "#4566a0", tileJoint: "#1f2c4d", tileUnder: "#24345a", tileEave: "#5b7cb8",
  ridge: "#d8c59a", chigi: "#e3d3a6", shide: "#f4f0e2", rope: "#c9b27c",
  stair: "#cdb58a", stairDark: "#a88f62",
  // assets
  hull: "#c4a573", hullIn: "#9a7d52", hullRim: "#dcc495", bench: "#b0915f", bucket: "#2c3f6b", barrel: "#7a5230", hoop: "#3a2a1c", crate: "#b48a52",
};

const B = new Builder();
const inEllipses = (list, x, y) => {
  let best = Infinity;
  for (const [cx, cy, rx, ry] of list) best = Math.min(best, ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2);
  return best; // < 1 inside
};

// ------------------------------------------------------------------ nature (terrain first: sea and foam depend on it)
const HILL = [[-8, 27, 17, 10], [10, 28, 14, 11], [-24, 22, 9, 8], [2, 20, 14, 5]];
const ISLET = [[-31, -4, 7, 9], [-29, 6, 6, 5]];
const terrain = new Map(); // "x,y" -> top z
for (let x = -40; x <= 30; x++) {
  for (let y = -15; y <= 42; y++) {
    const jitter = (rnd() - 0.5) * 0.12;
    const h = inEllipses(HILL, x, y) + jitter;
    if (y >= 15 && h < 1) terrain.set(`${x},${y}`, h < 0.55 ? 10 : h < 0.8 ? 8 : 5);
    const i = inEllipses(ISLET, x, y) + jitter;
    if (i < 1 && !terrain.has(`${x},${y}`)) terrain.set(`${x},${y}`, i < 0.6 ? 4 : 3);
  }
}
for (const [k, top] of terrain) {
  const [x, y] = k.split(",").map(Number);
  for (let z = 1; z <= top; z++) B.set("nature", x, y, z, z === top ? pick(C.grassTop) : z >= top - 1 ? C.grassSide : C.grassLow);
}
// Dense reeds on the hill (right/back), a few on the left of the hill.
for (let i = 0; i < 170; i++) {
  const x = Math.round(5 + rnd() * 20), y = Math.round(20 + rnd() * 18);
  const top = terrain.get(`${x},${y}`);
  if (!top || rnd() < 0.1) continue;
  const h = 4 + Math.floor(rnd() * 9), c = pick(C.reeds);
  for (let z = top + 1; z <= top + h; z++) B.set("nature", x, y, z, c);
  if (rnd() < 0.5) B.set("nature", x + (rnd() < 0.5 ? 1 : -1), y, top + h - 1, c); // leaf
}
for (let i = 0; i < 40; i++) {
  const x = Math.round(-28 + rnd() * 30), y = Math.round(17 + rnd() * 18);
  const top = terrain.get(`${x},${y}`);
  if (!top) continue;
  const h = 1 + Math.floor(rnd() * 2), c = pick(C.bush);
  for (let z = top + 1; z <= top + h; z++) B.set("nature", x, y, z, c);
}
// Bushes on the left islet.
for (const [x, y] of [[-32, -6], [-29, 1], [-33, 3], [-27, 7], [-30, -10]]) {
  const top = terrain.get(`${x},${y}`) ?? 3;
  const c = pick(C.bush);
  B.box("nature", x, y, top + 1, x + 1, y + 1, top + 2, c);
  B.set("nature", x, y, top + 3, pick(C.bush));
}
// Lily pads / floating grass on the water.
for (const [x, y, r] of [[27, -2, 1.6], [29, 8, 2], [25, 12, 1.4], [-18, -26, 1.6], [12, -40, 1.4], [-34, 16, 1.4], [30, -16, 1.2]]) {
  for (let dx = -2; dx <= 2; dx++) for (let dy = -2; dy <= 2; dy++)
    if (dx * dx + dy * dy <= r * r) B.set("nature", x + dx, y + dy, 1, pick(C.pad));
}

// ------------------------------------------------------------------ sea
const SEA = [[0, -6, 38, 44], [-16, 12, 26, 28], [14, 16, 22, 24], [0, -38, 26, 16], [-26, -14, 18, 18], [24, -10, 14, 22]];
for (let x = -50; x <= 46; x++) {
  for (let y = -58; y <= 48; y++) {
    const v = inEllipses(SEA, x, y);
    if (v >= 1.08) continue;
    if (terrain.has(`${x},${y}`)) continue;
    B.set("sea", x, y, 0, v > 0.95 ? C.seaRim : v < 0.45 ? C.seaDeep : C.sea);
  }
}
const foamRing = (cx, cy, r0, r1) => {
  for (let x = Math.floor(cx - r1); x <= Math.ceil(cx + r1); x++)
    for (let y = Math.floor(cy - r1); y <= Math.ceil(cy + r1); y++) {
      const d = Math.hypot(x - cx, y - cy);
      if (d >= r0 && d <= r1 && B.has("sea", x, y, 0) && rnd() < 0.8) B.set("sea", x, y, 0, C.foam);
    }
};
// Foam along the shore of the terrain.
for (const k of terrain.keys()) {
  const [x, y] = k.split(",").map(Number);
  for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1], [2, 0], [-2, 0], [0, -2]]) {
    if (B.has("sea", x + dx, y + dy, 0) && !terrain.has(`${x + dx},${y + dy}`) && rnd() < 0.75) B.set("sea", x + dx, y + dy, 0, C.foam);
  }
}

// ------------------------------------------------------------------ house
const H = "house";
const WX = 10, YF = -14, YB = 12, Z0 = 13, ZT = 26; // walls: x = ±WX, y in [YF, YB], z in [Z0, ZT]
// Stilts (also used for foam rings).
const POSTS = [];
for (const x of [-WX, WX - 1]) for (const y of [YF, -2, YB - 1]) POSTS.push([x, y]);
for (const x of [-11, 8]) for (const y of [-27, -21]) POSTS.push([x, y]);
for (const [x, y] of POSTS) {
  B.box(H, x, y, 1, x + 1, y + 1, 11, C.post);
  foamRing(x + 0.5, y + 0.5, 1.6, 2.6);
}
// Floor platform.
B.box(H, -11, -15, 11, 11, 13, 12, (x, y, z) => (z === 11 && (Math.abs(x) === 11 || y === -15 || y === 13) ? C.beam : C.floor));
// Walls with planks, staggered joints, corner and middle posts, sill beam and top plate.
const wallColor = (u, z) => {
  if (z === ZT) return C.plate;
  if (z === Z0) return C.corner;
  const row = z - Z0;
  if ((u + (row % 2) * 3) % 6 === 0) return C.joint;
  return row % 2 ? C.plankA : C.plankB;
};
for (let z = Z0; z <= ZT; z++) {
  for (let y = YF; y <= YB; y++) for (const x of [-WX, WX]) B.set(H, x, y, z, wallColor(y, z));
  for (let x = -WX; x <= WX; x++) for (const y of [YF, YB]) B.set(H, x, y, z, wallColor(x, z));
  for (const x of [-WX, WX]) for (const y of [YF, YB, -1]) B.set(H, x, y, z, C.corner);
}
B.box(H, -WX + 1, YF + 1, ZT, WX - 1, YB - 1, ZT, C.plate); // ceiling
// Windows: frame, dark glass, cross mullion and a protruding sill.
function windowX(x, y0, y1, z0, z1) {
  const out = x > 0 ? 1 : -1;
  for (let y = y0; y <= y1; y++) for (let z = z0; z <= z1; z++) {
    const edge = y === y0 || y === y1 || z === z0 || z === z1;
    const cross = y === Math.round((y0 + y1) / 2) || z === Math.round((z0 + z1) / 2);
    B.set(H, x, y, z, edge || cross ? C.frame : C.glass);
  }
  for (let y = y0 - 1; y <= y1 + 1; y++) B.set(H, x + out, y, z0 - 1, C.sill);
  for (let y = y0; y <= y1; y++) B.set(H, x + out, y, z1 + 1, C.frame);
}
function windowY(y, x0, x1, z0, z1, door = false) {
  const out = y > 0 ? 1 : -1;
  for (let x = x0; x <= x1; x++) for (let z = z0; z <= z1; z++) {
    const edge = x === x0 || x === x1 || z === z1 || (!door && z === z0);
    const cross = !door && (x === Math.round((x0 + x1) / 2) || z === Math.round((z0 + z1) / 2));
    B.set(H, x, y, z, edge || cross ? C.frame : C.glass);
  }
  if (!door) for (let x = x0 - 1; x <= x1 + 1; x++) B.set(H, x, y + out, z0 - 1, C.sill);
  for (let x = x0; x <= x1; x++) B.set(H, x, y + out, z1 + 1, C.frame);
}
windowX(WX, -11, -5, 15, 22);
windowX(WX, 2, 8, 15, 22);
windowX(-WX, -11, -5, 15, 22);
windowX(-WX, 2, 8, 15, 22);
windowY(YF, -7, -2, Z0, 22, true); // front door
windowY(YF, 2, 8, 16, 22);         // front window
windowY(YB, -3, 3, 16, 22);        // back window
// Roof: gable along Y, slope 1, two voxels thick, staggered tiles.
const RX = 15, RY0 = -19, RY1 = 17, RIDGE = 42;
for (let x = -RX; x <= RX; x++) {
  const zt = RIDGE - Math.abs(x), ax = Math.abs(x);
  for (let y = RY0; y <= RY1; y++) {
    let top;
    if (ax === RX) top = C.tileEave;
    else if (y === RY0 || y === RY1) top = C.tileJoint;
    else if ((y + (ax % 2) * 2) % 4 === 0) top = C.tileJoint;
    else top = ax % 2 ? C.tile : C.tileLight;
    B.set(H, x, y, zt, top);
    B.set(H, x, y, zt - 1, C.tileUnder);
  }
}
// Gable walls (front and back) under the roof, with light framing beams and a vent.
for (const y of [YF, YB]) {
  for (let x = -WX; x <= WX; x++) for (let z = ZT + 1; z <= RIDGE - Math.abs(x) - 2; z++) {
    const beam = x === 0 || z === ZT + 4 || z === ZT + 1 || Math.abs(x) === Math.max(0, RIDGE - 2 - z);
    B.set(H, x, y, z, beam ? C.trim : C.gable);
  }
  B.box(H, -2, y, 33, -1, y, 35, C.glass);
  B.box(H, 1, y, 33, 2, y, 35, C.glass);
}
// Ridge cap, katsuogi logs on the ridge and crossed chigi beams at both gable ends.
B.box(H, -1, RY0 - 1, RIDGE + 1, 1, RY1 + 1, RIDGE + 1, C.ridge);
for (const y of [RY0 - 1, RY1 + 1]) {
  B.line(H, [-7, y, RIDGE - 6], [4, y, RIDGE + 5], C.chigi);
  B.line(H, [7, y, RIDGE - 6], [-4, y, RIDGE + 5], C.chigi);
  B.line(H, [-7, y, RIDGE - 7], [4, y, RIDGE + 4], C.chigi);
  B.line(H, [7, y, RIDGE - 7], [-4, y, RIDGE + 4], C.chigi);
}
// Shide: rope with white paper strips under the +X eave.
for (let y = -6; y <= 10; y++) B.set(H, RX, y, RIDGE - RX - 1, C.rope);
for (let y = -5; y <= 9; y += 2) B.box(H, RX, y, RIDGE - RX - 2 - (y % 4 === 1 ? 4 : 3), RX, y, RIDGE - RX - 2, C.shide);

// Porch (front, -Y) with plank deck, railings and wide stairs into the water.
B.box(H, -11, -28, 11, 9, -16, 12, (x, y, z) => (z === 11 ? (x === -11 || x === 9 || y === -28 ? C.beam : null) : Math.floor((y + 28) / 2) % 2 ? C.deckA : C.deckB));
const SX0 = -6, SX1 = 4;
const railPost = (x, y, z0, z1) => B.box(H, x, y, z0, x, y, z1, C.post);
for (let y = -28; y <= -16; y += 4) { railPost(-11, y, 13, 17); railPost(9, y, 13, 17); }
for (const x of [-11, -8, SX0 - 1, SX1 + 1, 8, 9]) railPost(x, -28, 13, 17);
for (const z of [15, 17]) {
  B.line(H, [-11, -28, z], [-11, -16, z], C.rail);
  B.line(H, [9, -28, z], [9, -16, z], C.rail);
  B.line(H, [-11, -28, z], [SX0 - 1, -28, z], C.rail);
  B.line(H, [SX1 + 1, -28, z], [9, -28, z], C.rail);
}
const STEPS = 10;
for (let k = 0; k < STEPS; k++) {
  const y0 = -29 - 2 * k, z = 11 - k;
  B.box(H, SX0, y0 - 1, z, SX1, y0, z, (x, y) => (y === y0 - 1 ? C.deckB : C.deckA));
}
for (const x of [SX0 - 1, SX1 + 1]) {
  B.line(H, [x, -29, 11], [x, -29 - 2 * STEPS, 11 - STEPS], C.beam);
  B.line(H, [x, -29, 10], [x, -29 - 2 * STEPS, 10 - STEPS], C.beam);
  B.line(H, [x, -28, 17], [x, -29 - 2 * STEPS, 16 - STEPS], C.rail);
  for (const k of [0, 5, STEPS - 1]) railPost(x, -29 - 2 * k, Math.max(1, 1), 16 - k);
  foamRing(x, -29 - 2 * (STEPS - 1), 1.5, 2.6);
}

// Beige side stairs (+X) up to the grass hill.
for (let k = 0; k <= 10; k++) {
  const y = -8 + 2 * k, z = 1 + k;
  B.box(H, 12, y, z, 14, y + 1, z, (x, yy) => (yy === y ? C.stairDark : C.stair));
  B.box(H, 12, y + 1, 1, 14, y + 1, z - 1, (xx, yy, zz) => (zz === z - 1 ? C.stairDark : null)); // stringer shadow
}
for (const x of [15]) {
  B.line(H, [x, -8, 5], [x, 14, 15], C.stair);
  for (const k of [0, 4, 8, 11]) B.box(H, x, -8 + 2 * k, 1 + k, x, -8 + 2 * k, 5 + k, C.stairDark);
}
B.box(H, 12, 14, 11, 15, 16, 11, C.stair); // landing onto the hill

// ------------------------------------------------------------------ assets
const A = "assets";
// Rowboat along Y on the +X side.
const BX = 19, BY = -14;
for (let x = BX - 4; x <= BX + 4; x++) for (let y = BY - 11; y <= BY + 11; y++) {
  const o = ((x - BX) / 3.6) ** 2 + ((y - BY) / 10) ** 2;
  if (o > 1) continue;
  const inner = ((x - BX) / 2.6) ** 2 + ((y - BY) / 8.8) ** 2 <= 1;
  B.set(A, x, y, 1, C.hull);
  if (inner) B.set(A, x, y, 2, C.hullIn);
  else for (let z = 2; z <= 4; z++) B.set(A, x, y, z, z === 4 ? C.hullRim : C.hull);
}
for (const y of [BY - 4, BY + 3]) B.box(A, BX - 2, y, 3, BX + 2, y + 1, 3, C.bench);
B.box(A, BX - 1, BY - 8, 3, BX, BY - 7, 4, C.bucket);
B.del(A, BX - 1, BY - 8, 4);
B.line(A, [BX + 1, BY - 2, 3], [BX + 2, BY + 7, 3], C.hullIn); // oar
B.line(A, [BX - 1, BY - 10, 4], [12, -8, 2], C.rope);        // mooring rope to the stairs
foamRing(BX, BY, 10.5, 11.5);
// Barrel and crates on the porch.
for (let z = 13; z <= 17; z++) for (let x = 4; x <= 7; x++) for (let y = -26; y <= -23; y++) {
  if ((x === 4 || x === 7) && (y === -26 || y === -23)) continue;
  B.set(A, x, y, z, z === 14 || z === 16 ? C.hoop : C.barrel);
}
B.box(A, -9, -27, 13, -6, -24, 16, (x, y, z) => (x === -9 || x === -6 || z === 16 || z === 13 ? C.deckB : C.crate));
B.box(A, -9, -23, 13, -7, -21, 15, (x, y, z) => (z === 15 ? C.deckB : C.crate));

// ------------------------------------------------------------------ send through MCP
async function main() {
  const client = new Client({ name: "stilt-house-demo", version: "2.0.0" });
  await client.connect(new StdioClientTransport({
    command: process.execPath,
    args: [path.join(here, "..", "dist", "index.js")],
    env: { ...process.env, GOXEL_MCP_WORKSPACE: workspace, GOXEL_MCP_LOG_LEVEL: "warn" },
    stderr: "inherit",
  }));
  const call = async (name, args = {}) => {
    const r = await client.callTool({ name, arguments: args });
    const t = r.content.find((c) => c.type === "text")?.text ?? "";
    if (r.isError) throw new Error(`${name}: ${t}`);
    console.log(`### ${name}: ${t.length > 300 ? t.slice(0, 300).replace(/\s+/g, " ") + " …" : t.replace(/\s+/g, " ")}`);
    return JSON.parse(t);
  };
  try {
    // Goxel lists the newest layer on top: add in reverse to get nature, sea, assets, house.
    await call("goxel_new_scene", { layer_name: "house" });
    for (const layer of ["house", "assets", "sea", "nature"]) {
      await call("goxel_add_voxels", { layer, voxels: B.voxels(layer) });
    }
    await call("goxel_layers", { action: "set_active", layer: "nature" });
    for (const view of ["iso", "iso_back", "front", "top"]) {
      await call("goxel_render_preview", { view, size: 900, save_to: `${OUT}/preview_${view}.png`, overwrite });
    }
    await call("goxel_save_scene", { path: `${OUT}/stilt-house.gox`, overwrite });
    await call("goxel_export", { path: `${OUT}/stilt-house.vox`, overwrite });
  } finally {
    await client.close();
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
