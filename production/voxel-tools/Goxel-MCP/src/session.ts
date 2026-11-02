// Session state: the current scene, and whether it lives in memory ("file"
// mode) or inside a running Goxel editor reached through the bridge ("live").
//
// Live mode works by pull -> edit -> push-diff: before each operation the scene
// is read from Goxel (so manual edits made in the editor are respected), the
// operation runs on the in-memory copy, and only the differences are sent
// back in a single 'apply' request (= one undo step in Goxel).
import { BridgeClient, BridgeOp } from "./bridge.js";
import { log } from "./log.js";
import { Scene, key } from "./scene.js";

const MAX_HISTORY = 30;
const CHUNK = 4 * 100_000; // numbers per set_voxels op

export type Mode = "file" | "live";

export class Session {
  scene = new Scene();
  bridge: BridgeClient | null = null;
  private history: Scene[] = [];
  private redoStack: Scene[] = [];

  get mode(): Mode {
    return this.bridge?.connected ? "live" : "file";
  }

  attachBridge(b: BridgeClient): void {
    this.bridge = b;
    b.onClose = () => {
      log.warn("Connection to Goxel closed; back to file mode with the last copy of the scene.");
      this.bridge = null;
    };
  }

  detachBridge(): void {
    if (this.bridge) {
      this.bridge.onClose = null;
      this.bridge.close();
    }
    this.bridge = null;
  }

  /** Read the scene currently open in Goxel. */
  async pullLive(): Promise<Scene> {
    const b = this.bridge!;
    const [info, sc] = await Promise.all([b.info(), b.getScene()]);
    const s = new Scene(false);
    for (const l of sc.layers) {
      const layer = s.addLayer(l.name || `Layer ${l.id}`, { id: l.id, visible: l.visible });
      const d = l.data ?? [];
      for (let i = 0; i + 3 < d.length; i += 4) layer.voxels.set(key(d[i], d[i + 1], d[i + 2]), d[i + 3] >>> 0);
    }
    if (!s.layers.length) s.addLayer("Layer 1");
    const active = sc.layers.find((l) => l.active);
    s.activeLayerId = active ? active.id : s.layers[s.layers.length - 1].id;
    s.bumpIds();
    s.path = info.path;
    s.dirty = info.modified;
    this.scene = s;
    return s;
  }

  /** Run a read-only function on the up-to-date scene. */
  async read<T>(fn: (s: Scene) => T | Promise<T>): Promise<T> {
    if (this.mode === "live") await this.pullLive();
    return fn(this.scene);
  }

  /** Run a modifying function and propagate the result (undo history / Goxel). */
  async mutate<T>(fn: (s: Scene) => T | Promise<T>): Promise<T> {
    if (this.mode === "live") {
      const before = (await this.pullLive()).clone();
      const after = this.scene;
      const result = await fn(after);
      await this.pushDiff(before, after);
      after.dirty = true;
      return result;
    }
    const snapshot = this.scene.clone();
    const result = await fn(this.scene);
    this.history.push(snapshot);
    if (this.history.length > MAX_HISTORY) this.history.shift();
    this.redoStack = [];
    this.scene.dirty = true;
    return result;
  }

  /** Replace the whole scene (new/open). */
  replace(scene: Scene): void {
    this.history.push(this.scene);
    if (this.history.length > MAX_HISTORY) this.history.shift();
    this.redoStack = [];
    this.scene = scene;
  }

  async undo(steps: number): Promise<number> {
    if (this.mode === "live") {
      for (let i = 0; i < steps; i++) await this.bridge!.request("undo");
      await this.pullLive();
      return steps;
    }
    let n = 0;
    while (n < steps && this.history.length) {
      this.redoStack.push(this.scene);
      this.scene = this.history.pop()!;
      n++;
    }
    return n;
  }

  async redo(steps: number): Promise<number> {
    if (this.mode === "live") {
      for (let i = 0; i < steps; i++) await this.bridge!.request("redo");
      await this.pullLive();
      return steps;
    }
    let n = 0;
    while (n < steps && this.redoStack.length) {
      this.history.push(this.scene);
      this.scene = this.redoStack.pop()!;
      n++;
    }
    return n;
  }

  /** Send the difference between two scene states to Goxel in one request. */
  async pushDiff(before: Scene, after: Scene): Promise<void> {
    const ops: BridgeOp[] = [];
    const beforeById = new Map(before.layers.map((l) => [l.id, l]));
    const afterIds = new Set(after.layers.map((l) => l.id));
    const created: number[] = []; // after-layer ids, in creation order

    for (const l of after.layers) {
      if (!beforeById.has(l.id)) {
        ops.push({ op: "add_layer", name: l.name });
        created.push(l.id);
      }
    }
    const target = (id: number): { id: number } | { new_index: number } => {
      const i = created.indexOf(id);
      return i >= 0 ? { new_index: i } : { id };
    };
    for (const l of before.layers) if (!afterIds.has(l.id)) ops.push({ op: "delete_layer", id: l.id });

    for (const l of after.layers) {
      const prev = beforeById.get(l.id);
      const t = target(l.id);
      if (prev && prev.name !== l.name) ops.push({ op: "rename_layer", ...t, name: l.name } as BridgeOp);
      if (!prev || prev.visible !== l.visible) {
        if (!(prev === undefined && l.visible)) ops.push({ op: "set_visible", ...t, visible: l.visible } as BridgeOp);
      }
      const data: number[] = [];
      const old = prev?.voxels ?? new Map<number, number>();
      for (const [k, v] of l.voxels) {
        if (old.get(k) !== v) pushVoxel(data, k, v);
      }
      for (const k of old.keys()) if (!l.voxels.has(k)) pushVoxel(data, k, 0);
      for (let i = 0; i < data.length; i += CHUNK) {
        ops.push({ op: "set_voxels", ...t, data: data.slice(i, i + CHUNK) } as BridgeOp);
      }
    }
    if (ops.length || before.activeLayerId !== after.activeLayerId) {
      if (after.layers.some((l) => l.id === after.activeLayerId)) {
        ops.push({ op: "set_active", ...target(after.activeLayerId) } as BridgeOp);
      }
    }
    if (!ops.length) return;
    const res = await this.bridge!.apply(ops);
    // Adopt the ids assigned by Goxel for the created layers.
    let ci = 0;
    res.results.forEach((r, i) => {
      if (ops[i].op === "add_layer" && r.id !== undefined) {
        const l = after.layers.find((x) => x.id === created[ci]);
        if (l) {
          if (after.activeLayerId === l.id) after.activeLayerId = r.id;
          l.id = r.id;
        }
        ci++;
      }
    });
    after.bumpIds();
  }
}

function pushVoxel(out: number[], k: number, v: number) {
  // Inline unkey for speed.
  const OFF = 32768, SPAN = 65536;
  const z = (k % SPAN) - OFF;
  const r = Math.floor(k / SPAN);
  out.push(Math.floor(r / SPAN) - OFF, (r % SPAN) - OFF, z, v >>> 0);
}
