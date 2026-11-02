// Client for the Goxel MCP bridge (bridge/mcp_bridge.c): newline-delimited
// JSON over a Unix domain socket.
import net from "node:net";
import { log } from "./log.js";

export interface BridgeLayerInfo {
  id: number;
  name: string;
  visible: boolean;
  active: boolean;
  editable: boolean;
  voxels?: number;
  data?: number[];
}

export interface BridgeInfo {
  goxel_version: string;
  bridge_version: number;
  path: string | null;
  modified: boolean;
  layers: BridgeLayerInfo[];
}

export type BridgeOp =
  | { op: "add_layer"; name?: string }
  | { op: "delete_layer"; id: number }
  | { op: "rename_layer"; id: number; name: string }
  | { op: "set_visible"; id: number; visible: boolean }
  | { op: "set_active"; id: number }
  | { op: "clear_layer"; id: number }
  | { op: "set_voxels"; id: number; data: number[] };

export class BridgeClient {
  private sock: net.Socket | null = null;
  private buf = "";
  private nextId = 1;
  private pending = new Map<number, { resolve: (v: unknown) => void; reject: (e: Error) => void; timer: NodeJS.Timeout }>();
  onClose: (() => void) | null = null;

  constructor(readonly socketPath: string) {}

  get connected(): boolean {
    return !!this.sock && !this.sock.destroyed;
  }

  connect(timeoutMs = 3000): Promise<void> {
    return new Promise((resolve, reject) => {
      const s = net.createConnection(this.socketPath);
      const t = setTimeout(() => {
        s.destroy();
        reject(new Error("Timeout while connecting to the Goxel bridge."));
      }, timeoutMs);
      s.once("connect", () => {
        clearTimeout(t);
        this.sock = s;
        s.setEncoding("utf8");
        s.on("data", (d: string) => this.onData(d));
        s.on("close", () => this.handleClose());
        s.on("error", (e) => log.warn("Bridge socket error", e.message));
        resolve();
      });
      s.once("error", (e) => {
        clearTimeout(t);
        reject(new Error(`Cannot connect to the Goxel bridge (${this.socketPath}): ${e.message}`));
      });
    });
  }

  close(): void {
    this.sock?.end();
    this.sock?.destroy();
    this.sock = null;
  }

  private handleClose() {
    this.sock = null;
    for (const [, p] of this.pending) {
      clearTimeout(p.timer);
      p.reject(new Error("The connection to Goxel was closed."));
    }
    this.pending.clear();
    this.onClose?.();
  }

  private onData(d: string) {
    this.buf += d;
    let nl: number;
    while ((nl = this.buf.indexOf("\n")) >= 0) {
      const line = this.buf.slice(0, nl);
      this.buf = this.buf.slice(nl + 1);
      if (!line.trim()) continue;
      let msg: { id: number | null; ok: boolean; result?: unknown; error?: string };
      try {
        msg = JSON.parse(line);
      } catch {
        log.error("Invalid bridge response", line.slice(0, 200));
        continue;
      }
      const p = msg.id != null ? this.pending.get(msg.id) : undefined;
      if (!p) continue;
      this.pending.delete(msg.id!);
      clearTimeout(p.timer);
      if (msg.ok) p.resolve(msg.result);
      else p.reject(new Error(`Goxel: ${msg.error}`));
    }
  }

  request<T = unknown>(cmd: string, args: Record<string, unknown> = {}, timeoutMs = 60000): Promise<T> {
    if (!this.sock) return Promise.reject(new Error("Not connected to Goxel."));
    const id = this.nextId++;
    return new Promise<T>((resolve, reject) => {
      const timer = setTimeout(() => {
        this.pending.delete(id);
        reject(new Error(`Timeout on command '${cmd}' (is a dialog open in Goxel, or is another client connected?).`));
      }, timeoutMs);
      this.pending.set(id, { resolve: resolve as (v: unknown) => void, reject, timer });
      this.sock!.write(JSON.stringify({ id, cmd, args }) + "\n");
    });
  }

  info() {
    return this.request<BridgeInfo>("info");
  }
  getScene() {
    return this.request<{ layers: BridgeLayerInfo[] }>("get_scene");
  }
  apply(ops: BridgeOp[]) {
    return this.request<{ results: { id?: number; set?: number }[] }>("apply", { ops });
  }
}
