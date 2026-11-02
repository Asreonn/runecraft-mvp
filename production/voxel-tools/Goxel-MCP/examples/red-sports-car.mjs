#!/usr/bin/env node
// Demo: builds a red GT sports car through the goxel-mcp tools, using the
// official MCP client over stdio (the same calls any MCP client makes).
//
//   node examples/red-sports-car.mjs [--overwrite]
//
// Convention: Z up, X = length (front at +X), Y = width. Everything is
// modelled for y >= 0 and mirrored with {axis:"y", center:-0.5} (y -> -1-y).
import path from "node:path";
import { fileURLToPath } from "node:url";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StdioClientTransport } from "@modelcontextprotocol/sdk/client/stdio.js";

const here = path.dirname(fileURLToPath(import.meta.url));
const workspace = process.env.GOXEL_MCP_WORKSPACE ?? process.cwd();
const OUT = "output/red-sports-car";
const overwrite = process.argv.includes("--overwrite");

const C = {
  body: "#c8102e", glass: "#10151d", tire: "#151515", rimBase: "#34373c", rim: "#c9cdd2",
  head: "#fff2b8", tail: "#ff3b30", amber: "#ff9a00", intake: "#0b0b0b", carbon: "#1e1f22", chrome: "#a8adb5",
};
const M = [{ axis: "y", center: -0.5 }];
const box = (min, max) => ({ type: "box", min, max });
const plane = (point, normal) => ({ point, normal });

// Body clip planes.
const HOOD = plane([22, 0, 9.5], [3, 0, 9]);         // hood slopes down to the nose
const NOSE_LOW = plane([28, 0, 3], [2, 0, -3]);      // rounded front bottom
const TAIL_LOW = plane([-28, 0, 3], [-2, 0, -3]);    // rounded rear bottom
const SIDE_TOP = plane([0, 11, 8.4], [0, 1, 1]);     // chamfer top-outer edge
const SIDE_LOW = plane([0, 11, 3.6], [0, 1, -1]);    // chamfer bottom-outer edge
const BODY_CLIPS = [HOOD, NOSE_LOW, TAIL_LOW, SIDE_TOP, SIDE_LOW];
// Cabin (greenhouse).
const WS = plane([9, 0, 10], [6, 0, 8]);             // windshield
const RW = plane([-13, 0, 10], [-6, 0, 7]);          // rear window
const CSIDE = plane([0, 8, 13], [0, 1, 1]);          // tumblehome
const CAB = box([-13, 0, 10], [9, 8, 16]);
const CAB_CLIPS = [WS, RW, CSIDE];

const WHEELS_X = [19, -19];
const WZ = 5; // axle height (wheel radius 5 -> touches z=0)

/** Replace part of an existing layer: remove from `from`, add to `to`. */
const replace = (shape, color, from, to, clip = [], label) => [
  { shape, mode: "remove", layer: from, clip, mirror: M },
  { shape, color, layer: to, clip, mirror: M, label },
];

function carOperations() {
  const ops = [];
  // --- Body
  ops.push({ label: "lower body", shape: box([-30, 0, 3], [30, 11, 9]), color: C.body, layer: "body", clip: BODY_CLIPS, mirror: M });
  ops.push({ label: "ducktail", shape: box([-30, 0, 10], [-26, 10, 10]), color: C.body, layer: "body", mirror: M });
  for (const x of WHEELS_X) {
    ops.push({ label: "wide fender", shape: { type: "cylinder", center: [x, 10.5, WZ], radius: 7, length: 4, axis: "y" },
      color: C.body, layer: "body", clip: [plane([0, 0, WZ], [0, 0, -1]), plane([0, 0, 11.6], [0, 0, 1])], mirror: M });
  }
  // --- Glass volume of the cabin, then red pillars / roof over it
  ops.push({ label: "cabin (glass)", shape: CAB, color: C.glass, layer: "glass", clip: CAB_CLIPS, mirror: M });
  const redOverGlass = (label, shape, extraClips) => replace(shape, C.body, "glass", "body", [...CAB_CLIPS, ...extraClips], label);
  ops.push(...redOverGlass("belt line", CAB, [plane([0, 0, 10], [0, 0, 1])]));
  ops.push(...redOverGlass("roof", CAB, [plane([0, 0, 15], [0, 0, -1])]));
  ops.push(...redOverGlass("A pillar", box([2, 6, 10], [9, 8, 16]), [plane([8.04, 0, 8.72], [-6, 0, -8])]));
  ops.push(...redOverGlass("C pillar", box([-13, 6, 10], [-6, 8, 16]), [plane([-11.7, 0, 8.48], [6, 0, -7])]));
  ops.push(...redOverGlass("B pillar", box([-3, 6, 10], [-2, 8, 16]), []));
  ops.push({ label: "side mirror", shape: box([6, 9, 11], [7, 10, 12]), color: C.body, layer: "body", mirror: M });

  // --- Wheel arches
  for (const x of WHEELS_X) {
    ops.push({ label: "wheel arch", shape: { type: "cylinder", center: [x, 10.5, WZ], radius: 5.2, length: 8, axis: "y" }, mode: "remove", layer: "body", mirror: M });
  }
  // --- Black tires + sport rims
  for (const x of WHEELS_X) {
    ops.push({ label: "tire", shape: { type: "cylinder", center: [x, 11.5, WZ], radius: 5, length: 4, axis: "y" }, color: C.tire, layer: "tires", mirror: M });
    const rimDisc = { type: "cylinder", center: [x, 13, WZ], radius: 3.5, length: 1, axis: "y" };
    ops.push({ shape: rimDisc, mode: "remove", layer: "tires", mirror: M });
    ops.push({ label: "rim (base)", shape: rimDisc, color: C.rimBase, layer: "rims", mirror: M });
    ops.push({ label: "rim lip", shape: { type: "cylinder", center: [x, 13, WZ], radius: 3.5, length: 1, axis: "y", inner_radius: 2.6 }, color: C.rim, layer: "rims", mirror: M });
    for (let k = 0; k < 5; k++) {
      const a = Math.PI / 2 + (k * 2 * Math.PI) / 5;
      ops.push({ label: "rim spoke", shape: { type: "line", from: [x, 13, WZ], to: [Math.round(x + 3.4 * Math.cos(a)), 13, Math.round(WZ + 3.4 * Math.sin(a))], radius: 0 }, color: C.rim, layer: "rims", mirror: M });
    }
    ops.push({ label: "center cap", shape: { type: "points", points: [[x, 13, WZ]] }, color: C.body, layer: "rims", mirror: M });
  }
  // --- Headlights
  ops.push(...replace(box([26, 6, 6], [30, 10, 8]), C.head, "body", "headlights", [HOOD, SIDE_TOP], "headlight"));
  // --- Taillights + turn signals
  ops.push(...replace(box([-30, 0, 6], [-30, 10, 8]), C.intake, "body", "taillights", [], "rear panel"));
  ops.push(...replace(box([-30, 4, 7], [-30, 9, 8]), C.tail, "taillights", "taillights", [], "taillight"));
  ops.push(...replace(box([-30, 10, 7], [-30, 10, 8]), C.amber, "taillights", "taillights", [], "turn signal"));
  // --- Air intakes
  ops.push(...replace(box([28, 0, 4], [30, 4, 5]), C.intake, "body", "air_intakes", [NOSE_LOW, HOOD], "center grille"));
  ops.push(...replace(box([28, 6, 4], [30, 9, 5]), C.intake, "body", "air_intakes", [NOSE_LOW, HOOD], "front side intake"));
  ops.push(...replace(box([14, 3, 9], [19, 5, 9]), C.intake, "body", "air_intakes", [], "hood vents"));
  ops.push(...replace(box([-11, 11, 4], [-7, 11, 7]), C.intake, "body", "air_intakes", [SIDE_TOP, SIDE_LOW], "side air intake"));
  // --- Aero: splitter, side skirts, diffuser, exhausts
  ops.push({ label: "splitter", shape: box([27, 0, 2], [31, 11, 2]), color: C.carbon, layer: "aero", mirror: M });
  ops.push(...replace(box([-12, 11, 3], [12, 11, 3]), C.carbon, "body", "aero", [], "side skirt"));
  ops.push({ label: "diffuser", shape: box([-32, 0, 2], [-29, 9, 3]), color: C.carbon, layer: "aero", mirror: M });
  ops.push({ label: "exhaust", shape: { type: "cylinder", center: [-31, 3, 4], radius: 1, length: 3, axis: "x" }, color: C.chrome, layer: "aero", mirror: M });
  ops.push({ label: "exhaust outlet", shape: { type: "points", points: [[-32, 3, 4]] }, color: C.intake, layer: "aero", mirror: M });
  // --- GT rear wing
  ops.push({ label: "wing support", shape: box([-28, 4, 10], [-26, 4, 16]), color: C.carbon, layer: "rear_wing", mirror: M });
  ops.push({ label: "main plane", shape: box([-31, 0, 17], [-24, 12, 17]), color: C.carbon, layer: "rear_wing", mirror: M });
  ops.push({ label: "gurney flap", shape: box([-31, 0, 18], [-30, 12, 18]), color: C.carbon, layer: "rear_wing", mirror: M });
  ops.push({ label: "end plate", shape: box([-32, 13, 15], [-24, 13, 19]), color: C.body, layer: "rear_wing", mirror: M });
  return ops;
}

async function main() {
  const client = new Client({ name: "red-sports-car-demo", version: "1.0.0" });
  await client.connect(new StdioClientTransport({
    command: process.execPath,
    args: [path.join(here, "..", "dist", "index.js")],
    env: { ...process.env, GOXEL_MCP_WORKSPACE: workspace },
    stderr: "inherit",
  }));
  const call = async (name, args = {}) => {
    const r = await client.callTool({ name, arguments: args });
    const t = r.content.find((c) => c.type === "text")?.text ?? "";
    if (r.isError) throw new Error(`${name}: ${t}`);
    console.log(`\n### ${name}\n${t.length > 1500 ? t.slice(0, 1500) + "\n…" : t}`);
    return JSON.parse(t);
  };
  try {
    await call("goxel_new_scene", { layer_name: "body" });
    await call("goxel_draw_primitive", { operations: carOperations() });
    await call("goxel_layers", { action: "list" });
    for (const view of ["iso", "iso_back", "front", "right", "top"]) {
      await call("goxel_render_preview", { view, size: 768, save_to: `${OUT}/preview_${view}.png`, overwrite });
    }
    await call("goxel_save_scene", { path: `${OUT}/red-sports-car.gox`, overwrite });
    await call("goxel_export", { path: `${OUT}/red-sports-car.vox`, overwrite });
    await call("goxel_export", { path: `${OUT}/red-sports-car.obj`, overwrite, scale: 0.1 });
    await call("goxel_export", { path: `${OUT}/red-sports-car.gltf`, overwrite });
    await call("goxel_validate_scene", { path: `${OUT}/red-sports-car.vox` });
  } finally {
    await client.close();
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
