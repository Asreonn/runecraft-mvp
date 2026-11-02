// In-memory voxel scene, mirroring Goxel's image -> layers -> volume model.
//
// Coordinates follow Goxel: integer voxel positions, Z is up.
// Each layer stores a sparse map packedPosition -> packed RGBA (0xRRGGBBAA).

export const COORD_LIMIT = 32767; // Positions must be in [-32767, 32767].
const OFF = 32768;
const SPAN = 65536;

export function key(x: number, y: number, z: number): number {
  return ((x + OFF) * SPAN + (y + OFF)) * SPAN + (z + OFF);
}

export function unkey(k: number): [number, number, number] {
  const z = (k % SPAN) - OFF;
  const r = Math.floor(k / SPAN);
  const y = (r % SPAN) - OFF;
  const x = Math.floor(r / SPAN) - OFF;
  return [x, y, z];
}

export function checkCoord(x: number, y: number, z: number): void {
  for (const v of [x, y, z]) {
    if (!Number.isInteger(v) || Math.abs(v) > COORD_LIMIT) {
      throw new Error(`Invalid coordinate (${x}, ${y}, ${z}): must be integers within ±${COORD_LIMIT}.`);
    }
  }
}

/** Extra .gox layer attributes kept only so that files round-trip unchanged. */
export interface GoxLayerExtra {
  mat?: Buffer;        // float[4][4] (64 bytes)
  mode?: number;
  baseId?: number;     // clone layers (not supported: imported as empty).
  shape?: string;      // shape layers (not supported: imported as empty).
  material?: number;
}

export interface Layer {
  id: number;
  name: string;
  visible: boolean;
  voxels: Map<number, number>;
  gox?: GoxLayerExtra;
}

export type BBox = { min: [number, number, number]; max: [number, number, number] } | null;

export class Scene {
  layers: Layer[] = [];
  activeLayerId = 0;
  private nextId = 1;
  /** Path of the .gox/.vox file the scene was loaded from or last saved to. */
  path: string | null = null;
  dirty = false;

  constructor(createDefaultLayer = true) {
    if (createDefaultLayer) this.addLayer("Layer 1");
  }

  addLayer(name?: string, opts: { id?: number; visible?: boolean } = {}): Layer {
    const id = opts.id && !this.layers.some((l) => l.id === opts.id) ? opts.id : this.nextId;
    this.nextId = Math.max(this.nextId, id) + 1;
    const layer: Layer = {
      id,
      name: validateLayerName(name ?? `Layer ${this.layers.length + 1}`),
      visible: opts.visible ?? true,
      voxels: new Map(),
    };
    this.layers.push(layer);
    this.activeLayerId = layer.id;
    this.dirty = true;
    return layer;
  }

  get activeLayer(): Layer {
    const l = this.layers.find((x) => x.id === this.activeLayerId) ?? this.layers[this.layers.length - 1];
    if (!l) throw new Error("The scene has no layers.");
    return l;
  }

  /** Find a layer by id or (case-insensitive) name. Undefined -> active layer. */
  findLayer(ref?: string | number): Layer | undefined {
    if (ref === undefined || ref === null || ref === "") return this.activeLayer;
    if (typeof ref === "number") return this.layers.find((l) => l.id === ref);
    const lower = ref.toLowerCase();
    return this.layers.find((l) => l.name.toLowerCase() === lower);
  }

  getLayer(ref?: string | number): Layer {
    const l = this.findLayer(ref);
    if (!l) {
      throw new Error(
        `Layer "${ref}" not found. Existing layers: ${this.layers.map((x) => `${x.id}:"${x.name}"`).join(", ")}.`,
      );
    }
    return l;
  }

  /** Get layer by name, creating it (and making it active) if it does not exist. */
  getOrCreateLayer(ref?: string | number): Layer {
    if (typeof ref === "string" && ref && !this.findLayer(ref)) return this.addLayer(ref);
    return this.getLayer(ref);
  }

  removeLayer(ref: string | number): Layer {
    const l = this.getLayer(ref);
    this.layers = this.layers.filter((x) => x !== l);
    if (this.activeLayerId === l.id && this.layers.length) {
      this.activeLayerId = this.layers[this.layers.length - 1].id;
    }
    this.dirty = true;
    return l;
  }

  /** Merge visible layers in order (later layers on top), like goxel_get_layers_volume. */
  merged(includeHidden = false): Map<number, number> {
    const out = new Map<number, number>();
    for (const l of this.layers) {
      if (!l.visible && !includeHidden) continue;
      for (const [k, v] of l.voxels) out.set(k, v);
    }
    return out;
  }

  clone(): Scene {
    const s = new Scene(false);
    s.layers = this.layers.map((l) => ({ ...l, voxels: new Map(l.voxels), gox: l.gox ? { ...l.gox } : undefined }));
    s.activeLayerId = this.activeLayerId;
    s.nextId = this.nextId;
    s.path = this.path;
    s.dirty = this.dirty;
    return s;
  }

  /** Make sure future ids do not collide with externally assigned ones. */
  bumpIds(): void {
    for (const l of this.layers) this.nextId = Math.max(this.nextId, l.id + 1);
  }

  voxelCount(): number {
    let n = 0;
    for (const l of this.layers) n += l.voxels.size;
    return n;
  }
}

export function validateLayerName(name: string): string {
  const n = name.trim();
  if (!n) throw new Error("The layer name cannot be empty.");
  if (Buffer.byteLength(n, "utf8") > 127) throw new Error("Layer name too long (max. 127 bytes).");
  return n;
}

export function bboxOf(voxels: Iterable<number>): BBox {
  let min: [number, number, number] | null = null;
  let max: [number, number, number] = [0, 0, 0];
  for (const k of voxels) {
    const p = unkey(k);
    if (!min) {
      min = [...p];
      max = [...p];
      continue;
    }
    for (let i = 0; i < 3; i++) {
      if (p[i] < min[i]) min[i] = p[i];
      if (p[i] > max[i]) max[i] = p[i];
    }
  }
  return min ? { min, max } : null;
}
