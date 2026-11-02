// Scene editing operations, independent from MCP and from the storage mode.
import { ColorInput, colorDistance, pack, parseColor, toHex } from "./color.js";
import { ClipPlane, MirrorSpec, Shape, rasterize } from "./shapes.js";
import { Layer, Scene, bboxOf, checkCoord, key, unkey } from "./scene.js";

export type DrawMode = "add" | "remove" | "paint";

export interface DrawOp {
  shape: Shape;
  color?: ColorInput;
  mode?: DrawMode;
  layer?: string | number;
  clip?: ClipPlane[];
  mirror?: MirrorSpec[];
}

export interface DrawStats { added: number; removed: number; painted: number; layers: string[] }

export function draw(scene: Scene, ops: DrawOp[], defaultColor?: ColorInput): DrawStats {
  const stats: DrawStats = { added: 0, removed: 0, painted: 0, layers: [] };
  // Validate everything first so that a bad op does not leave a half-applied batch.
  const prepared = ops.map((op, i) => {
    const mode = op.mode ?? "add";
    const colorIn = op.color ?? defaultColor;
    if (mode !== "remove" && colorIn === undefined) throw new Error(`Operation ${i}: 'color' is missing.`);
    let color = 0;
    try {
      if (mode !== "remove") color = pack(parseColor(colorIn!));
    } catch (e) {
      throw new Error(`Operation ${i}: ${(e as Error).message}`);
    }
    const voxels = rasterize(op.shape, op.clip ?? [], op.mirror ?? []);
    return { mode, color, voxels, layerRef: op.layer };
  });
  for (const p of prepared) {
    const layer = p.mode === "add" ? scene.getOrCreateLayer(p.layerRef) : scene.getLayer(p.layerRef);
    if (!stats.layers.includes(layer.name)) stats.layers.push(layer.name);
    for (const [x, y, z] of p.voxels) {
      const k = key(x, y, z);
      if (p.mode === "add") {
        layer.voxels.set(k, p.color);
        stats.added++;
      } else if (p.mode === "remove") {
        if (layer.voxels.delete(k)) stats.removed++;
      } else if (layer.voxels.has(k)) {
        layer.voxels.set(k, p.color);
        stats.painted++;
      }
    }
  }
  return stats;
}

export interface VoxelInput { x: number; y: number; z: number; color?: ColorInput }

export function addVoxels(scene: Scene, voxels: VoxelInput[], layerRef?: string | number, defaultColor?: ColorInput): number {
  const def = defaultColor !== undefined ? pack(parseColor(defaultColor)) : undefined;
  const prepared = voxels.map((v, i) => {
    checkCoord(v.x, v.y, v.z);
    const c = v.color !== undefined ? pack(parseColor(v.color)) : def;
    if (c === undefined) throw new Error(`Voxel ${i}: no color (set 'color' on the voxel or the default 'color').`);
    return [key(v.x, v.y, v.z), c] as const;
  });
  const layer = scene.getOrCreateLayer(layerRef);
  for (const [k, c] of prepared) layer.voxels.set(k, c);
  return prepared.length;
}

export interface Region { min?: [number, number, number]; max?: [number, number, number]; shape?: Shape }

export interface Filter { color?: ColorInput; tolerance?: number }

function regionTest(region?: Region): (k: number) => boolean {
  if (!region || (!region.min && !region.max && !region.shape)) return () => true;
  if (region.shape) {
    const set = new Set(rasterize(region.shape).map(([x, y, z]) => key(x, y, z)));
    if (region.min || region.max) {
      const box = regionTest({ min: region.min, max: region.max });
      return (k) => set.has(k) && box(k);
    }
    return (k) => set.has(k);
  }
  const lo = region.min ?? [-Infinity, -Infinity, -Infinity];
  const hi = region.max ?? [Infinity, Infinity, Infinity];
  const mn = lo.map((v, i) => Math.min(v, hi[i])), mx = lo.map((v, i) => Math.max(v, hi[i]));
  return (k) => {
    const p = unkey(k);
    return p[0] >= mn[0] && p[0] <= mx[0] && p[1] >= mn[1] && p[1] <= mx[1] && p[2] >= mn[2] && p[2] <= mx[2];
  };
}

function colorTest(f?: Filter): (c: number) => boolean {
  if (!f || f.color === undefined) return () => true;
  const ref = pack(parseColor(f.color));
  const tol = f.tolerance ?? 0;
  return (c) => colorDistance(c, ref) <= tol;
}

function targetLayers(scene: Scene, layerRef: string | number | undefined, allLayers: boolean): Layer[] {
  return allLayers ? scene.layers : [scene.getLayer(layerRef)];
}

export function erase(scene: Scene, region: Region | undefined, filter: Filter | undefined, layerRef?: string | number, allLayers = false): number {
  if (!region?.min && !region?.max && !region?.shape && filter?.color === undefined) {
    throw new Error("Give a region (min/max or shape) and/or a color filter; to clear a whole layer use goxel_layers action=clear.");
  }
  const inRegion = regionTest(region);
  const match = colorTest(filter);
  let n = 0;
  for (const l of targetLayers(scene, layerRef, allLayers)) {
    for (const [k, c] of [...l.voxels]) {
      if (inRegion(k) && match(c)) {
        l.voxels.delete(k);
        n++;
      }
    }
  }
  return n;
}

export function recolor(scene: Scene, to: ColorInput, region: Region | undefined, filter: Filter | undefined, layerRef?: string | number, allLayers = false): number {
  const target = pack(parseColor(to));
  const inRegion = regionTest(region);
  const match = colorTest(filter);
  let n = 0;
  for (const l of targetLayers(scene, layerRef, allLayers)) {
    for (const [k, c] of l.voxels) {
      if (c !== target && inRegion(k) && match(c)) {
        l.voxels.set(k, target);
        n++;
      }
    }
  }
  return n;
}

/** Translate voxels of a layer (or region of it). */
export function moveVoxels(scene: Scene, offset: [number, number, number], region?: Region, layerRef?: string | number): number {
  const l = scene.getLayer(layerRef);
  const inRegion = regionTest(region);
  const moved: [number, number][] = [];
  for (const [k, c] of l.voxels) if (inRegion(k)) moved.push([k, c]);
  for (const [k] of moved) l.voxels.delete(k);
  for (const [k, c] of moved) {
    const [x, y, z] = unkey(k);
    checkCoord(x + offset[0], y + offset[1], z + offset[2]);
    l.voxels.set(key(x + offset[0], y + offset[1], z + offset[2]), c);
  }
  return moved.length;
}

export function layerSummary(l: Layer) {
  const colors = new Map<number, number>();
  for (const c of l.voxels.values()) colors.set(c, (colors.get(c) ?? 0) + 1);
  return {
    id: l.id,
    name: l.name,
    visible: l.visible,
    voxels: l.voxels.size,
    bbox: bboxOf(l.voxels.keys()),
    colors: [...colors.entries()].sort((a, b) => b[1] - a[1]).slice(0, 12).map(([c, n]) => ({ color: toHex(c), count: n })),
  };
}

export function sceneSummary(scene: Scene) {
  const merged = scene.merged(true);
  return {
    path: scene.path,
    unsaved_changes: scene.dirty,
    active_layer: scene.activeLayer.name,
    total_voxels: scene.voxelCount(),
    bbox: bboxOf(merged.keys()),
    layers: scene.layers.map(layerSummary),
  };
}
