// Wavefront OBJ + MTL export with hidden-face culling (one material per colour).
// Written in the usual OBJ Y-up convention: (x, y, z)_goxel -> (x, z, -y), so
// Blender's default OBJ importer (Y up / -Z forward) shows the model upright.
import { Scene, key, unkey } from "../scene.js";

const FACES: { n: [number, number, number]; v: [number, number, number][] }[] = [
  { n: [1, 0, 0], v: [[1, 0, 0], [1, 1, 0], [1, 1, 1], [1, 0, 1]] },
  { n: [-1, 0, 0], v: [[0, 1, 0], [0, 0, 0], [0, 0, 1], [0, 1, 1]] },
  { n: [0, 1, 0], v: [[1, 1, 0], [0, 1, 0], [0, 1, 1], [1, 1, 1]] },
  { n: [0, -1, 0], v: [[0, 0, 0], [1, 0, 0], [1, 0, 1], [0, 0, 1]] },
  { n: [0, 0, 1], v: [[0, 0, 1], [1, 0, 1], [1, 1, 1], [0, 1, 1]] },
  { n: [0, 0, -1], v: [[0, 1, 0], [1, 1, 0], [1, 0, 0], [0, 0, 0]] },
];

export interface ObjResult { obj: string; mtl: string; faces: number; materials: number }

export function writeObj(scene: Scene, mtlFileName: string, scale = 1, includeHidden = false): ObjResult {
  const lines: string[] = ["# Exported by goxel-mcp", `mtllib ${mtlFileName}`];
  const mtl: string[] = ["# Exported by goxel-mcp"];
  const vIndex = new Map<string, number>();
  const verts: string[] = [];
  const byColor = new Map<number, string[]>();
  let faces = 0;
  const vert = (x: number, y: number, z: number) => {
    const k = `${x},${y},${z}`;
    let i = vIndex.get(k);
    if (i === undefined) {
      verts.push(`v ${fmt(x * scale)} ${fmt(z * scale)} ${fmt(-y * scale)}`);
      i = verts.length;
      vIndex.set(k, i);
    }
    return i;
  };
  for (const layer of scene.layers) {
    if (!layer.visible && !includeHidden) continue;
    lines.push(`o ${layer.name.replace(/\s+/g, "_")}`);
    for (const [k, c] of layer.voxels) {
      if ((c & 255) < 127) continue;
      const [x, y, z] = unkey(k);
      for (const f of FACES) {
        const nb = layer.voxels.get(key(x + f.n[0], y + f.n[1], z + f.n[2]));
        if (nb !== undefined && (nb & 255) >= 127) continue;
        const ids = f.v.map((o) => vert(x + o[0], y + o[1], z + o[2]));
        const rgb = (c >>> 8) & 0xffffff;
        let list = byColor.get(rgb);
        if (!list) byColor.set(rgb, (list = []));
        list.push(`f ${ids.join(" ")}`);
        faces++;
      }
    }
    // Emit faces of this layer grouped by material.
    for (const [rgb, fl] of byColor) {
      if (!fl.length) continue;
      lines.push(`usemtl c_${rgb.toString(16).padStart(6, "0")}`);
      lines.push(...fl);
      fl.length = 0;
    }
  }
  for (const rgb of byColor.keys()) {
    const r = ((rgb >> 16) & 255) / 255, g = ((rgb >> 8) & 255) / 255, b = (rgb & 255) / 255;
    mtl.push(`newmtl c_${rgb.toString(16).padStart(6, "0")}`, `Kd ${fmt(r)} ${fmt(g)} ${fmt(b)}`, "Ka 0 0 0", "Ks 0.1 0.1 0.1", "d 1", "illum 2", "");
  }
  const obj = [lines[0], lines[1], ...verts, ...lines.slice(2)].join("\n") + "\n";
  return { obj, mtl: mtl.join("\n") + "\n", faces, materials: byColor.size };
}

function fmt(v: number): string {
  return Number.isInteger(v) ? String(v) : v.toFixed(5).replace(/0+$/, "").replace(/\.$/, "");
}
