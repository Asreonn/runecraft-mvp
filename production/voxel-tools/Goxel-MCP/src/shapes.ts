// Voxel primitive rasterisation. All shapes are evaluated on integer voxel
// coordinates (Goxel convention, Z up) and return the list of covered positions.
import { z } from "zod";
import { COORD_LIMIT, checkCoord } from "./scene.js";

export const MAX_SHAPE_VOXELS = 4_000_000;

// Fixed-length array instead of z.tuple: OpenAI/Codex reject tuple-form "items" and drop the tool.
const vec3 = z.array(z.number()).length(3) as unknown as z.ZodType<[number, number, number]>;
const axis = z.enum(["x", "y", "z"]);

export const clipPlaneSchema = z.object({
  point: vec3.describe("A point of the plane"),
  normal: vec3.describe("Plane normal; the voxels on the side the normal points to are removed"),
});

export const shapeSchema = z.discriminatedUnion("type", [
  z.object({
    type: z.literal("box"),
    min: vec3.describe("Minimum corner (inclusive)"),
    max: vec3.describe("Maximum corner (inclusive)"),
    hollow: z.number().int().min(1).optional().describe("If set, only a shell of this thickness"),
  }),
  z.object({
    type: z.literal("sphere"),
    center: vec3,
    radius: z.union([z.number().positive(), vec3]).describe("Radius, or [rx,ry,rz] for an ellipsoid"),
    hollow: z.number().int().min(1).optional(),
  }),
  z.object({
    type: z.literal("cylinder"),
    center: vec3.describe("Center of the cylinder (middle of its length)"),
    radius: z.number().positive(),
    length: z.number().positive().describe("Length along the axis"),
    axis: axis.default("z"),
    inner_radius: z.number().min(0).optional().describe("Inner radius (tube / tire)"),
  }),
  z.object({
    type: z.literal("cone"),
    base_center: vec3,
    radius: z.number().positive(),
    height: z.number().describe("Height along the axis (negative = opposite direction)"),
    axis: axis.default("z"),
  }),
  z.object({
    type: z.literal("line"),
    from: vec3,
    to: vec3,
    radius: z.number().min(0).default(0).describe("Thickness (0 = one voxel wide line)"),
  }),
  z.object({
    type: z.literal("points"),
    points: z.array(vec3).min(1).max(200_000),
  }),
]);

export type Shape = z.infer<typeof shapeSchema>;
export type ClipPlane = z.infer<typeof clipPlaneSchema>;

export interface MirrorSpec {
  axis: "x" | "y" | "z";
  /** Mirror plane coordinate: v -> 2*center - v (use -0.5 to mirror y>=0 onto y<=-1). */
  center: number;
}

const AX = { x: 0, y: 1, z: 2 } as const;

function* boxIter(min: number[], max: number[]): Generator<[number, number, number]> {
  const lo = min.map((v) => Math.ceil(v - 1e-9));
  const hi = max.map((v) => Math.floor(v + 1e-9));
  const count = (hi[0] - lo[0] + 1) * (hi[1] - lo[1] + 1) * (hi[2] - lo[2] + 1);
  if (count > MAX_SHAPE_VOXELS * 4) {
    throw new Error(`Shape too large (${count} voxels in its bounding box; max. ${MAX_SHAPE_VOXELS * 4}).`);
  }
  for (let z = lo[2]; z <= hi[2]; z++)
    for (let y = lo[1]; y <= hi[1]; y++)
      for (let x = lo[0]; x <= hi[0]; x++) yield [x, y, z];
}

function inside(shape: Shape, p: number[]): boolean {
  switch (shape.type) {
    case "box": {
      if (!shape.hollow) return true;
      const t = shape.hollow;
      return [0, 1, 2].some((i) => p[i] < Math.min(shape.min[i], shape.max[i]) + t || p[i] > Math.max(shape.min[i], shape.max[i]) - t);
    }
    case "sphere": {
      const r = typeof shape.radius === "number" ? [shape.radius, shape.radius, shape.radius] : shape.radius;
      const d = (rr: number[]) => p.reduce((a, v, i) => a + ((v - shape.center[i]) / rr[i]) ** 2, 0);
      if (d(r.map((v) => v + 0.5)) > 1) return false;
      if (!shape.hollow) return true;
      const ri = r.map((v) => v + 0.5 - shape.hollow!);
      return ri.some((v) => v <= 0) || d(ri) > 1;
    }
    case "cylinder": {
      const a = AX[shape.axis];
      if (Math.abs(p[a] - shape.center[a]) > shape.length / 2 - 0.5 + 1e-9) return false;
      let r2 = 0;
      for (let i = 0; i < 3; i++) if (i !== a) r2 += (p[i] - shape.center[i]) ** 2;
      const ro = shape.radius + 0.5;
      if (r2 > ro * ro) return false;
      if (shape.inner_radius && shape.inner_radius > 0) {
        const ri = shape.inner_radius + 0.5;
        if (r2 < ri * ri) return false;
      }
      return true;
    }
    case "cone": {
      const a = AX[shape.axis];
      const t = (p[a] - shape.base_center[a]) / shape.height;
      if (t < 0 || t > 1) return false;
      let r2 = 0;
      for (let i = 0; i < 3; i++) if (i !== a) r2 += (p[i] - shape.base_center[i]) ** 2;
      const r = shape.radius * (1 - t) + 0.5;
      return r2 <= r * r;
    }
    case "line": {
      const d = shape.to.map((v, i) => v - shape.from[i]);
      const len2 = d.reduce((s, v) => s + v * v, 0);
      const t = len2 ? Math.max(0, Math.min(1, p.reduce((s, v, i) => s + (v - shape.from[i]) * d[i], 0) / len2)) : 0;
      const dist2 = p.reduce((s, v, i) => s + (v - (shape.from[i] + t * d[i])) ** 2, 0);
      const r = shape.radius + 0.5;
      return dist2 <= r * r;
    }
    case "points":
      return true;
  }
}

function bounds(shape: Shape): [number[], number[]] {
  switch (shape.type) {
    case "box":
      return [shape.min.map((v, i) => Math.min(v, shape.max[i])), shape.max.map((v, i) => Math.max(v, shape.min[i]))];
    case "sphere": {
      const r = typeof shape.radius === "number" ? [shape.radius, shape.radius, shape.radius] : shape.radius;
      return [shape.center.map((c, i) => c - r[i] - 1), shape.center.map((c, i) => c + r[i] + 1)];
    }
    case "cylinder": {
      const a = AX[shape.axis];
      const ext = [0, 1, 2].map((i) => (i === a ? shape.length / 2 : shape.radius + 1));
      return [shape.center.map((c, i) => c - ext[i]), shape.center.map((c, i) => c + ext[i])];
    }
    case "cone": {
      const a = AX[shape.axis];
      const lo = shape.base_center.map((c, i) => (i === a ? Math.min(c, c + shape.height) : c - shape.radius - 1));
      const hi = shape.base_center.map((c, i) => (i === a ? Math.max(c, c + shape.height) : c + shape.radius + 1));
      return [lo, hi];
    }
    case "line": {
      const r = shape.radius + 1;
      return [shape.from.map((v, i) => Math.min(v, shape.to[i]) - r), shape.from.map((v, i) => Math.max(v, shape.to[i]) + r)];
    }
    case "points":
      return [[0, 0, 0], [0, 0, 0]];
  }
}

/** Rasterise a shape (with optional clip planes and mirror copies) to voxel positions. */
export function rasterize(shape: Shape, clip: ClipPlane[] = [], mirror: MirrorSpec[] = []): [number, number, number][] {
  const out: [number, number, number][] = [];
  const keep = (p: number[]) =>
    clip.every((c) => (p[0] - c.point[0]) * c.normal[0] + (p[1] - c.point[1]) * c.normal[1] + (p[2] - c.point[2]) * c.normal[2] <= 1e-9);
  if (shape.type === "points") {
    for (const p of shape.points) {
      const q = p.map(Math.round) as [number, number, number];
      if (keep(q)) out.push(q);
    }
  } else {
    const [lo, hi] = bounds(shape);
    for (const p of boxIter(lo, hi)) {
      if (inside(shape, p) && keep(p)) {
        out.push(p);
        if (out.length > MAX_SHAPE_VOXELS) throw new Error(`Shape exceeds ${MAX_SHAPE_VOXELS} voxels.`);
      }
    }
  }
  let all = out;
  for (const m of mirror) {
    const a = AX[m.axis];
    const copy = all.map((p) => {
      const q = [...p] as [number, number, number];
      q[a] = Math.round(2 * m.center - p[a]);
      return q;
    });
    all = all.concat(copy);
  }
  for (const p of all) {
    if (Math.abs(p[0]) > COORD_LIMIT || Math.abs(p[1]) > COORD_LIMIT || Math.abs(p[2]) > COORD_LIMIT) checkCoord(p[0], p[1], p[2]);
  }
  return all;
}
