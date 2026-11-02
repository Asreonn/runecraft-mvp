// Live bridge test: launches the compiled Goxel (with the MCP bridge) and edits
// the scene open in the editor through the MCP tools. Opens a real Goxel window,
// so it only runs with GOXEL_LIVE_TEST=1.
import assert from "node:assert/strict";
import { existsSync, mkdtempSync, realpathSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StdioClientTransport } from "@modelcontextprotocol/sdk/client/stdio.js";

const pkg = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "..");
const goxelBin = process.env.GOXEL_MCP_GOXEL_BIN ?? path.join(pkg, "goxel-build", "goxel");
const enabled = process.env.GOXEL_LIVE_TEST === "1" && existsSync(goxelBin);

type R = { content: { type: string; text?: string }[]; isError?: boolean };
const json = (r: R) => {
  const t = r.content.find((c) => c.type === "text")!.text!;
  if (r.isError) throw new Error(t);
  return JSON.parse(t);
};

test("live bridge: edit the scene open in Goxel", { skip: !enabled && "set GOXEL_LIVE_TEST=1", timeout: 180_000 }, async () => {
  // Short path: Unix socket paths are limited to 104 bytes on macOS.
  const ws = realpathSync(mkdtempSync(path.join(os.tmpdir(), "gxl-")));
  const client = new Client({ name: "goxel-live-test", version: "1.0.0" });
  await client.connect(new StdioClientTransport({
    command: process.execPath,
    args: [path.join(pkg, "dist", "index.js")],
    env: { ...process.env, GOXEL_MCP_WORKSPACE: ws } as Record<string, string>,
    stderr: "inherit",
  }));
  const call = async (name: string, args: Record<string, unknown> = {}) => json((await client.callTool({ name, arguments: args })) as R);
  let pid: number | null = null;
  try {
    const opened = await call("goxel_open_in_app", { live: true, timeout_s: 60 });
    pid = opened.launched_pid;
    assert.equal(opened.mode, "live");
    assert.match(opened.goxel.goxel_version, /^0\.15/);

    const d = await call("goxel_draw_primitive", {
      operations: [
        { shape: { type: "box", min: [-5, -3, 0], max: [5, 3, 3] }, color: "red", layer: "body" },
        { shape: { type: "sphere", center: [0, 0, 6], radius: 2 }, color: "#2050d0", layer: "head" },
      ],
    });
    assert.equal(d.mode, "live");

    // The editor itself must now contain the layers and voxels.
    const live = await call("goxel_live", { action: "status" });
    const names = live.goxel.layers.map((l: { name: string }) => l.name);
    assert.ok(names.includes("body") && names.includes("head"), names.join(","));
    const body = live.goxel.layers.find((l: { name: string }) => l.name === "body");
    assert.equal(body.voxels, 11 * 7 * 4);

    const rc = await call("goxel_recolor_region", { to_color: "black", layer: "body", region: { min: [-5, -3, 0], max: [5, 3, 0] } });
    assert.equal(rc.recolored, 77);
    const er = await call("goxel_erase_region", { layer: "head", region: { min: [-10, -10, 6], max: [10, 10, 10] } });
    assert.ok(er.removed > 0);
    const und = await call("goxel_undo");
    assert.equal(und.mode, "live");
    const after = await call("goxel_get_voxels");
    const cab = after.layers.find((l: { name: string }) => l.name === "head");
    assert.ok(cab.voxels > 30, "Goxel undo restored the sphere");

    await call("goxel_layers", { action: "rename", layer: "body", name: "bodywork" });
    await call("goxel_layers", { action: "set_visible", layer: "head", visible: false });
    const st = await call("goxel_live", { action: "status" });
    assert.ok(st.goxel.layers.some((l: { name: string; visible: boolean }) => l.name === "head" && !l.visible));

    // Save through Goxel itself, then validate with our reader + Goxel CLI.
    const saved = await call("goxel_save_scene", { path: "out/live.gox" });
    assert.equal(saved.validation.compatible, true, JSON.stringify(saved.validation));
    const st2 = await call("goxel_live", { action: "status" });
    assert.equal(st2.goxel.path, path.join(ws, "out", "live.gox"));
    assert.equal(st2.goxel.modified, false);

    const exp = await call("goxel_export", { path: "out/live.vox" });
    assert.equal(exp.validation.compatible, true);

    // Open a file in the editor through the bridge.
    const op = await call("goxel_open_scene", { path: "out/live.vox" });
    assert.equal(op.mode, "live");
  } finally {
    await client.close();
    if (pid && pid > 0) {
      try { process.kill(pid, "SIGTERM"); } catch { /* already closed */ }
    }
  }
});
