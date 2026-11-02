// Tiny software renderer: orthographic view of the exposed voxel faces with a
// z-buffer and simple directional shading. Used for MCP image previews and for
// the PREV thumbnail stored in .gox files. Independent from OpenGL / Goxel.
import { encodePNG } from "./formats/png.js";
import { key, unkey } from "./scene.js";

export type View = "iso" | "iso_back" | "front" | "back" | "left" | "right" | "top" | "game";

const VIEWS: Record<View, [number, number]> = {
  // [azimuth (deg, from +X toward +Y), elevation (deg)]
  iso: [-35, 30],
  iso_back: [145, 30],
  front: [0, 0],
  back: [180, 0],
  right: [-90, 0],
  left: [90, 0],
  top: [0, 89.9],
  // RuneCraft game camera: orthographic, 65 deg downward, diagonal yaw.
  game: [-45, 65],
};

export const VIEW_NAMES = Object.keys(VIEWS) as View[];

const NORMALS: [number, number, number][] = [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]];
const CORNERS: Record<string, [number, number, number][]> = {
  "1,0,0": [[1, 0, 0], [1, 1, 0], [1, 1, 1], [1, 0, 1]],
  "-1,0,0": [[0, 0, 0], [0, 1, 0], [0, 1, 1], [0, 0, 1]],
  "0,1,0": [[0, 1, 0], [1, 1, 0], [1, 1, 1], [0, 1, 1]],
  "0,-1,0": [[0, 0, 0], [1, 0, 0], [1, 0, 1], [0, 0, 1]],
  "0,0,1": [[0, 0, 1], [1, 0, 1], [1, 1, 1], [0, 1, 1]],
  "0,0,-1": [[0, 0, 0], [1, 0, 0], [1, 1, 0], [0, 1, 0]],
};

export interface RenderOptions {
  width?: number;
  height?: number;
  view?: View;
  background?: [number, number, number, number];
  outline?: boolean;
}

export function renderVoxels(voxels: Map<number, number>, opts: RenderOptions = {}): Buffer {
  const W = opts.width ?? 512, H = opts.height ?? 512;
  const [azd, eld] = VIEWS[opts.view ?? "iso"];
  const az = (azd * Math.PI) / 180, el = (eld * Math.PI) / 180;
  const d = [Math.cos(el) * Math.cos(az), Math.cos(el) * Math.sin(az), Math.sin(el)]; // toward camera
  const f = d.map((v) => -v);
  const up = [0, 0, 1];
  let r = [f[1] * up[2] - f[2] * up[1], f[2] * up[0] - f[0] * up[2], f[0] * up[1] - f[1] * up[0]];
  const rl = Math.hypot(...r) || 1;
  r = r.map((v) => v / rl);
  const u = [r[1] * f[2] - r[2] * f[1], r[2] * f[0] - r[0] * f[2], r[0] * f[1] - r[1] * f[0]];
  const light = normalize([d[0] * 0.6 + 0.3, d[1] * 0.6 - 0.3, 0.9]);

  const bg = opts.background ?? [236, 238, 242, 255];
  const img = new Uint8Array(W * H * 4);
  for (let i = 0; i < W * H; i++) img.set(bg, i * 4);
  const zbuf = new Float32Array(W * H).fill(-Infinity);
  if (!voxels.size) return encodePNG(W, H, img);

  // Fit: project the bounding box corners.
  let minX = Infinity, maxX = -Infinity, minY = Infinity, maxY = -Infinity;
  const pts: number[][] = [];
  for (const k of voxels.keys()) pts.push(unkey(k));
  const lo = [0, 1, 2].map((i) => pts.reduce((a, p) => Math.min(a, p[i]), Infinity));
  const hi = [0, 1, 2].map((i) => pts.reduce((a, p) => Math.max(a, p[i] + 1), -Infinity));
  for (const cx of [lo[0], hi[0]]) for (const cy of [lo[1], hi[1]]) for (const cz of [lo[2], hi[2]]) {
    const sx = cx * r[0] + cy * r[1] + cz * r[2];
    const sy = cx * u[0] + cy * u[1] + cz * u[2];
    minX = Math.min(minX, sx); maxX = Math.max(maxX, sx); minY = Math.min(minY, sy); maxY = Math.max(maxY, sy);
  }
  const scale = Math.min((W * 0.9) / (maxX - minX || 1), (H * 0.9) / (maxY - minY || 1));
  const ox = W / 2 - ((minX + maxX) / 2) * scale;
  const oy = H / 2 + ((minY + maxY) / 2) * scale;

  const visibleNormals = NORMALS.filter((n) => n[0] * d[0] + n[1] * d[1] + n[2] * d[2] > 1e-6);
  for (let idx = 0; idx < pts.length; idx++) {
    const p = pts[idx];
    const c = voxels.get(key(p[0], p[1], p[2]))!;
    if ((c & 255) < 20) continue;
    for (const n of visibleNormals) {
      if (voxels.has(key(p[0] + n[0], p[1] + n[1], p[2] + n[2]))) continue;
      const shade = 0.45 + 0.55 * Math.max(0, n[0] * light[0] + n[1] * light[1] + n[2] * light[2]);
      const col = [((c >>> 24) & 255) * shade, ((c >>> 16) & 255) * shade, ((c >>> 8) & 255) * shade];
      const quad = CORNERS[n.join(",")].map((o) => {
        const X = p[0] + o[0], Y = p[1] + o[1], Z = p[2] + o[2];
        return [
          ox + (X * r[0] + Y * r[1] + Z * r[2]) * scale,
          oy - (X * u[0] + Y * u[1] + Z * u[2]) * scale,
          X * d[0] + Y * d[1] + Z * d[2],
        ];
      });
      fillQuad(quad, col, img, zbuf, W, H, opts.outline ?? scale >= 6);
    }
  }
  return encodePNG(W, H, img);
}

function normalize(v: number[]): number[] {
  const l = Math.hypot(...v) || 1;
  return v.map((x) => x / l);
}

function fillQuad(q: number[][], col: number[], img: Uint8Array, zb: Float32Array, W: number, H: number, outline: boolean) {
  const x0 = Math.max(0, Math.floor(Math.min(...q.map((v) => v[0])))), x1 = Math.min(W - 1, Math.ceil(Math.max(...q.map((v) => v[0]))));
  const y0 = Math.max(0, Math.floor(Math.min(...q.map((v) => v[1])))), y1 = Math.min(H - 1, Math.ceil(Math.max(...q.map((v) => v[1]))));
  const depth = (q[0][2] + q[1][2] + q[2][2] + q[3][2]) / 4;
  // Signed area to know winding.
  let area = 0;
  for (let i = 0; i < 4; i++) { const a = q[i], b = q[(i + 1) % 4]; area += a[0] * b[1] - b[0] * a[1]; }
  const sgn = area >= 0 ? 1 : -1;
  for (let y = y0; y <= y1; y++) {
    for (let x = x0; x <= x1; x++) {
      const px = x + 0.5, py = y + 0.5;
      let ins = true, minEdge = Infinity;
      for (let i = 0; i < 4; i++) {
        const a = q[i], b = q[(i + 1) % 4];
        const e = ((b[0] - a[0]) * (py - a[1]) - (b[1] - a[1]) * (px - a[0])) * sgn;
        if (e < -1e-6) { ins = false; break; }
        const len = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1;
        minEdge = Math.min(minEdge, e / len);
      }
      if (!ins) continue;
      const i = y * W + x;
      if (depth <= zb[i]) continue;
      zb[i] = depth;
      const k = outline && minEdge < 0.6 ? 0.8 : 1;
      img[i * 4] = Math.min(255, col[0] * k);
      img[i * 4 + 1] = Math.min(255, col[1] * k);
      img[i * 4 + 2] = Math.min(255, col[2] * k);
      img[i * 4 + 3] = 255;
    }
  }
}
