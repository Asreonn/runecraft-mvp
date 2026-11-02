#!/usr/bin/env node
// Red GT supercar recreated from orthographic references (front / side / rear
// / top). Geometry is computed voxel by voxel and sent through goxel_add_voxels
// (one call per layer). Draws live in "Goxel MCP.app" if it is open.
//
//   node examples/supercar.mjs [--overwrite] [--no-send]
//
// Frame: Z up, +X = front, Y = width (symmetric), ground at z = 0.
// Size ~100 (x -50..49) x 50 (y -25..24) x 31 voxels.
import { writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StdioClientTransport } from "@modelcontextprotocol/sdk/client/stdio.js";

const here = path.dirname(fileURLToPath(import.meta.url));
const workspace = process.env.GOXEL_MCP_WORKSPACE ?? process.cwd();
const OUT = "output/supercar";
const overwrite = process.argv.includes("--overwrite");

const C = {
  red: ["#f01c16", "#e8180f", "#f42a1f"], black: "#1d1d1d", black2: "#2b2b2b", slat: "#121212",
  glass: "#22252c", glassHi: "#4a4f5a", glassMid: "#33373f",
  tire: "#252525", rimDark: "#151515", spoke: "#353535", lip: "#2f2f2f", cap: "#a3a3a3", caliper: "#b81010",
  led: "#f6f9ff", ledGlow: "#cfd8ea", tailCore: "#ffb0a6", tail: "#ff1a10",
  exhaust: "#3e3e3e", hole: "#0b0b0b",
};

// ------------------------------------------------------------------ voxel store
const V = new Map(); // "x,y,z" -> [layer, color]
const k = (x, y, z) => `${x},${y},${z}`;
const set = (l, x, y, z, c) => V.set(k(x, y, z), [l, c]);
const get = (x, y, z) => V.get(k(x, y, z));
const del = (x, y, z) => V.delete(k(x, y, z));
const setSym = (l, x, y, z, c) => { set(l, x, y, z, c); set(l, x, -1 - y, z, c); };
const hash = (x, y, z) => ((x * 73856093) ^ (y * 19349663) ^ (z * 83492791)) >>> 0;
const red = (x, y, z) => C.red[hash(x, y, z) % 3];
const ys = (fn) => { for (let y = 0; y <= 26; y++) { fn(y); } }; // half: y >= 0, mirrored to -1-y

// Mirror helper: apply f(y) for y and its mirror.
function both(y, f) { f(y); f(-1 - y); }

// ------------------------------------------------------------------ body profiles
const X0 = -50, X1 = 49, FLOOR = 3;
const W0 = (x) => (x >= 40 ? 25 - (x - 40) * 0.35 : x <= -44 ? 25 - (-44 - x) * 0.45 : 25);
const fend = (x) => Math.max(Math.sqrt(Math.max(0, 1 - ((x - 25) / 16) ** 2)), Math.sqrt(Math.max(0, 1 - ((x + 32) / 17) ** 2)));
const W = (x) => Math.min(W0(x), 23 + 2 * fend(x));
const Zh = (x) => (x >= 24 ? 11 + ((49 - x) * 9) / 25 : x >= -40 ? 20 : 21 - (-40 - x) * 0.2);
const Zf = (x) => {
  const base = x >= 40 ? 13 + ((49 - x) * 6) / 9 : x >= -45 ? 19 : 19 - (-45 - x) * 0.3;
  const f = 14 + 8 * Math.sqrt(Math.max(0, 1 - ((x - 25) / 13) ** 2));
  const r = 15 + 9 * Math.sqrt(Math.max(0, 1 - ((x + 32) / 16) ** 2));
  return Math.max(base, f, r);
};
const Zc = (x) => (x > 24 || x < -38 ? -1 : x >= 4 ? 20 + (24 - x) * 0.5 : x >= -12 ? 30 : 30 - ((-12 - x) * 8) / 26);
const CW = (x) => { const z = Zc(x); return z < 0 ? 0 : 13 - (3 * (z - 20)) / 10; };

function topAt(x, y) {
  const a = Math.abs(y + 0.5) + 0.5; // symmetric distance from the centre plane (y = -0.5)
  const w = W(x);
  if (a > w) return -1;
  const zh = Zh(x), zf = Zf(x);
  let z = a <= 11 ? zh : a >= 15 ? zf : zh + ((zf - zh) * (a - 11)) / 4;
  if (a <= 6.5 && x >= 26) z = zh + 1; // raised centre nose panel
  const edge = a - (w - 5);
  if (edge > 0) z -= (edge * edge) / 3.5; // rounded shoulders
  const zc = Zc(x);
  if (zc > 0) {
    const cw = CW(x), e = a - (cw - 3);
    const zcab = zc - (e > 0 ? e * 1.4 : 0);
    if (a <= cw + 2) z = Math.max(z, zcab);
  }
  return Math.round(z);
}

const BODY = "body";
const TOP = new Map(); // "x,y" -> top z of the body column
for (let x = X0; x <= X1; x++) {
  for (let y = -26; y <= 25; y++) {
    const t = topAt(x, y);
    if (t < FLOOR) continue;
    TOP.set(`${x},${y}`, t);
    for (let z = FLOOR; z <= t; z++) set(BODY, x, y, z, red(x, y, z));
  }
}
const top = (x, y) => TOP.get(`${x},${y}`) ?? -1;

// Surface helpers ---------------------------------------------------
const isBody = (x, y, z) => get(x, y, z)?.[0] === BODY;
function frontX(y, z) { for (let x = X1 + 3; x >= X0; x--) if (get(x, y, z)) return x; return null; }
function rearX(y, z) { for (let x = X0 - 3; x <= X1; x++) if (get(x, y, z)) return x; return null; }
function sideY(x, z, sign) { // outermost y on one side
  if (sign > 0) { for (let y = 27; y >= 0; y--) if (get(x, y, z)) return y; }
  else { for (let y = -28; y <= -1; y++) if (get(x, y, z)) return y; }
  return null;
}
const paint = (l, x, y, z, c) => { if (get(x, y, z)) set(l, x, y, z, c); };
function paintFront(l, y, z, c, depth = 1, recess = 0) {
  const x = frontX(y, z); if (x === null) return;
  for (let i = 0; i < recess; i++) del(x - i, y, z);
  for (let i = recess; i < recess + depth; i++) paint(l, x - i, y, z, c);
}
function paintRear(l, y, z, c, depth = 1, recess = 0) {
  const x = rearX(y, z); if (x === null) return;
  for (let i = 0; i < recess; i++) del(x + i, y, z);
  for (let i = recess; i < recess + depth; i++) paint(l, x + i, y, z, c);
}
function paintSide(l, x, z, c, depth = 1, recess = 0) {
  for (const s of [1, -1]) {
    const y = sideY(x, z, s); if (y === null) continue;
    for (let i = 0; i < recess; i++) del(x, y - s * i, z);
    for (let i = recess; i < recess + depth; i++) paint(l, x, y - s * i, z, c);
  }
}
function paintTop(l, x, y, c) { const t = top(x, y); if (t > 0 && get(x, y, t)) set(l, x, y, t, c); }

// ------------------------------------------------------------------ wheels & arches
const AXLES = [25, -32], AZ = 9, R_TIRE = 9, R_ARCH = 10.6;
for (const ax of AXLES) {
  for (let x = ax - 12; x <= ax + 12; x++) for (let z = 0; z <= 22; z++) {
    if ((x - ax) ** 2 + (z - AZ) ** 2 > R_ARCH ** 2) continue;
    for (let y = 16; y <= 26; y++) { del(x, y, z); del(x, -1 - y, z); }
  }
}
for (const ax of AXLES) {
  for (let x = ax - 10; x <= ax + 10; x++) for (let z = 0; z <= 19; z++) {
    const dx = x - ax, dz = z - AZ, r = Math.hypot(dx, dz);
    if (r > R_TIRE + 0.5) continue;
    for (let y = 18; y <= 25; y++) {
      let layer = "tires", c = C.tire;
      if (y >= 24 && r <= 6.8) {
        layer = "rims";
        const ang = Math.atan2(dz, dx);
        let spoke = false;
        for (let s = 0; s < 5; s++) {
          const a = Math.PI / 2 + (s * 2 * Math.PI) / 5;
          const d = Math.abs(Math.atan2(Math.sin(ang - a), Math.cos(ang - a)));
          if (d * r < 0.9 && r > 1) spoke = true;
        }
        if (y === 25) {
          if (r <= 1.3) c = C.cap;
          else if (r >= 6) c = C.lip;
          else if (spoke) c = C.spoke;
          else c = null; // open between spokes
        } else {
          c = dx < -1 && dx > -5 && dz > 0 && dz < 4 && r > 2.5 ? C.caliper : C.rimDark;
        }
      }
      if (c) setSym(layer, x, y, z, c);
    }
  }
}

// ------------------------------------------------------------------ glass
const glassColor = (x, y) => { const v = (((x * 2 + Math.abs(y + 0.5) * 1.5) % 13) + 13) % 13; return v < 2 ? C.glassHi : v < 4 ? C.glassMid : C.glass; };
for (let x = -24; x <= 23; x++) {
  const zc = Zc(x); if (zc < 0) continue;
  const cw = CW(x);
  for (let y = -14; y <= 13; y++) {
    const a = Math.abs(y + 0.5) + 0.5;
    const isWind = x >= -3 && x <= 23, isRear = false;
    if (!isWind && !isRear) continue;
    if (a > cw - 1) continue;
    const t = top(x, y);
    const l = a > cw - 2 ? "air_intakes" : "glass";
    const c = a > cw - 2 ? C.black : glassColor(x, y);
    paint(l, x, y, t, c);
    paint(l, x, y, t - 1, c);
  }
}
// Side windows: on the cabin flanks, framed in black.
for (let x = -14; x <= 13; x++) {
  const zc = Zc(x); if (zc < 0) continue;
  const lim = Math.floor(24 - 2 * (22 - 20) - 1);
  for (let z = 22; z <= zc - 2; z++) {
    const xmax = 24 - 2 * (z - 20) - 1;
    if (x > xmax) continue;
    for (const s of [1, -1]) {
      const y = sideY(x, z, s); if (y === null) continue;
      const a = Math.abs(y + 0.5) + 0.5;
      if (a > CW(x) + 3) continue;
      const frame = z === 22 || z === Math.floor(zc - 2) || x === -14 || x >= xmax - 0.5;
      set(frame ? "air_intakes" : "glass", x, y, z, frame ? C.black : glassColor(x, z));
    }
  }
  void lim;
}
// Roof marks.
for (let x = -4; x <= 0; x++) for (const y of [5, 6]) both(y, (yy) => paintTop("air_intakes", x, yy, C.black));

// ------------------------------------------------------------------ hood details
for (let x = 26; x <= 27; x++) for (let y = 0; y <= 3; y++) both(y, (yy) => paintTop("air_intakes", x, yy, C.slat));
for (let x = 19; x <= 23; x++) for (const y of [8, 9]) both(y, (yy) => paintTop("air_intakes", x, yy, C.black));

// ------------------------------------------------------------------ front face
// LED strips (a = distance from centre, z): upper short bar, lower long bar, slanted inwards.
const LEDS = [[22, 13], [21, 13], [20, 13], [19, 13], [18, 12], [21, 11], [20, 11], [19, 11], [18, 11], [17, 10], [16, 10]];
for (let y = 0; y <= 25; y++) both(y, (yy) => {
  const a = y + 1;
  // Headlight sockets with two LED strips.
  for (const [la, lz] of LEDS) if (Math.abs(la - a) <= 1) for (let dz = -1; dz <= 1; dz++) paintFront("headlights", yy, lz + dz, C.black);
  for (const [la, lz] of LEDS) if (la === a) paintFront("headlights", yy, lz, la <= 17 ? C.ledGlow : C.led);
  // Lower side intakes (recessed, slatted).
  if (a >= 13 && a <= 21) for (let z = 5; z <= 9; z++) paintFront("air_intakes", yy, z, z % 2 ? C.slat : C.black2, 1, 1);
  // Centre grille.
  if (a <= 9) for (let z = 3; z <= 7; z++) paintFront("air_intakes", yy, z, z % 2 ? C.slat : C.black2, 1, 1);
  // Black lower corners.
  if (a >= 20) for (let z = 3; z <= 7; z++) paintFront("aero", yy, z, C.black);
});
// Splitter.
for (let x = 44; x <= 51; x++) for (let y = 0; y <= 23; y++) both(y, (yy) => set("aero", x, yy, 2, x >= 50 ? C.black2 : C.black));

// ------------------------------------------------------------------ rear face
for (let y = 0; y <= 25; y++) both(y, (yy) => {
  const a = y + 1;
  // Tail lights (L shaped LED bars with glow).
  if (a >= 15 && a <= 21) paintRear("taillights", yy, 18, C.tailCore);
  if (a >= 10 && a <= 20) paintRear("taillights", yy, 16, C.tailCore);
  if (a >= 9 && a <= 22) for (const z of [15, 17, 19]) { const p = rearX(yy, z); if (p !== null && get(p, yy, z)?.[0] === BODY) paintRear("taillights", yy, z, C.tail); }
  if (a >= 21 && a <= 22) for (let z = 15; z <= 19; z++) paintRear("taillights", yy, z, C.tailCore);
  // Centre vent.
  if (a <= 4) for (let z = 19; z <= 21; z++) paintRear("air_intakes", yy, z, z % 2 ? C.slat : C.black2, 1, 1);
  // Rear intakes.
  if (a >= 13 && a <= 21) for (let z = 9; z <= 12; z++) paintRear("air_intakes", yy, z, z % 2 ? C.slat : C.black2, 1, 1);
  // Diffuser and black lower corners.
  if (a <= 12) for (let z = 3; z <= 7; z++) paintRear("aero", yy, z, C.black, 2);
  if (a >= 20) for (let z = 3; z <= 9; z++) paintRear("aero", yy, z, C.black);
});
for (const y of [3, 8, 12]) both(y, (yy) => { for (let z = 2; z <= 7; z++) for (const x of [-50, -51, -52]) set("aero", x, yy, z, C.black2); });
for (let x = -50; x <= -44; x++) for (let y = 0; y <= 12; y++) both(y, (yy) => set("aero", x, yy, 2, C.black));
// Square exhausts.
for (let y = 14; y <= 19; y++) both(y, (yy) => {
  for (let z = 3; z <= 7; z++) {
    const ring = y === 14 || y === 19 || z === 3 || z === 7;
    for (const x of [-52, -51, -50]) {
      if (ring) set("aero", x, yy, z, C.exhaust);
      else if (x === -50) set("aero", x, yy, z, C.hole);
      else del(x, yy, z);
    }
  }
});

// ------------------------------------------------------------------ sides
// Side skirts and lower aero pieces.
for (let x = -21; x <= 15; x++) for (let z = 2; z <= 4; z++) for (let y = 22; y <= 25; y++) both(y, (yy) => { if (z === 2 || get(x, yy, z)) set("aero", x, yy, z, C.black); });
for (let x = 35; x <= 39; x++) for (let z = 2; z <= 6; z++) for (let y = 21; y <= 24; y++) both(y, (yy) => { if (get(x, yy, z) || z === 2) set("aero", x, yy, z, C.black); });
for (let x = -49; x <= -43; x++) for (let z = 2; z <= 9; z++) for (let y = 20; y <= 24; y++) both(y, (yy) => { if (get(x, yy, z)) set("aero", x, yy, z, C.black); });
for (let x = 13; x <= 16; x++) for (let z = 2; z <= 5; z++) for (let y = 21; y <= 25; y++) both(y, (yy) => { if (get(x, yy, z) || z === 2) set("aero", x, yy, z, C.black); });
// Diagonal side intake behind the doors (recessed slats).
for (let z = 7; z <= 20; z++) {
  const xc = -12.6 - (z - 7) * 0.45;
  for (let x = Math.round(xc - 2.5); x <= Math.round(xc + 1.5); x++) paintSide("air_intakes", x, z, z % 2 ? C.slat : C.black2, 2, 1);
}
// Mirrors.
for (const y of [18, 19, 20, 21]) both(y, (yy) => { for (let x = 13; x <= 16; x++) for (let z = 21; z <= 23; z++) set("mirrors", x, yy, z, C.black); });
for (let y = 13; y <= 17; y++) both(y, (yy) => { set("mirrors", 14, yy, 21, C.black); set("mirrors", 15, yy, 21, C.black); });

// ------------------------------------------------------------------ engine cover slats (top, behind the cabin)
for (let x = -31; x <= -18; x++) for (let y = 0; y <= 8; y++) both(y, (yy) => { paintTop("air_intakes", x, yy, x % 2 ? C.slat : C.black2); const t = top(x, yy); if (x % 2) paint("air_intakes", x, yy, t - 1, C.slat); });

// ------------------------------------------------------------------ rear wing
const WING = "rear_wing";
for (let x = -51; x <= -45; x++) for (let y = 0; y <= 21; y++) both(y, (yy) => set(WING, x, yy, 28, C.black));
for (let x = -51; x <= -48; x++) for (let y = 0; y <= 21; y++) both(y, (yy) => set(WING, x, yy, 30, C.black2));
for (const y of [22, 23]) both(y, (yy) => {
  for (let x = -52; x <= -44; x++) for (let z = 26; z <= 31; z++) set(WING, x, yy, z, z >= 29 ? red(x, yy, z) : C.black);
});
for (const y of [8, 9]) both(y, (yy) => {
  for (let z = top(-43, yy) + 1; z <= 28; z++) for (let x = -44; x <= -42; x++) set(WING, x, yy, z, C.black);
  for (let x = -47; x <= -42; x++) set(WING, x, yy, 27, C.black);
});

// ------------------------------------------------------------------ hollow the body interior
const NB = [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]];
const interior = [];
for (const [key, [l]] of V) {
  if (l !== BODY) continue;
  const [x, y, z] = key.split(",").map(Number);
  if (NB.every(([a, b, c]) => get(x + a, y + b, z + c))) interior.push(key);
}
for (const key of interior) V.delete(key);

// ------------------------------------------------------------------ send through MCP
const byLayer = new Map();
for (const [key, [l, c]] of V) {
  const [x, y, z] = key.split(",").map(Number);
  if (!byLayer.has(l)) byLayer.set(l, []);
  byLayer.get(l).push({ x, y, z, color: c });
}
const ORDER = ["body", "glass", "tires", "rims", "headlights", "taillights", "air_intakes", "aero", "rear_wing", "mirrors"];
console.log("voxels:", [...byLayer].map(([l, v]) => `${l}=${v.length}`).join(" "));
if (process.argv.includes("--no-send")) process.exit(0);

async function main() {
  const client = new Client({ name: "supercar-demo", version: "1.0.0" });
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
    console.log(`### ${name}: ${t.length > 220 ? t.slice(0, 220).replace(/\s+/g, " ") + " …" : t.replace(/\s+/g, " ")}`);
    return JSON.parse(t);
  };
  try {
    await call("goxel_new_scene", { layer_name: "body" });
    for (const l of ORDER) if (byLayer.has(l)) await call("goxel_add_voxels", { layer: l, voxels: byLayer.get(l) });
    for (const view of ["iso", "iso_back", "front", "back", "right", "top"]) {
      await call("goxel_render_preview", { view, size: 900, save_to: `${OUT}/preview_${view}.png`, overwrite });
    }
    await call("goxel_export", { path: `${OUT}/supercar.gox`, overwrite });
    await call("goxel_export", { path: `${OUT}/supercar.vox`, overwrite });
    await call("goxel_export", { path: `${OUT}/supercar.obj`, overwrite, scale: 0.05 });
  } finally {
    await client.close();
  }
}
main().catch((e) => { console.error(e); process.exit(1); });
void writeFileSync; void ys; void isBody;
