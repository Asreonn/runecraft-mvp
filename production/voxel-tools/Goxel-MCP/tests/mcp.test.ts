// End-to-end test: start the real server over stdio with the official MCP
// client, list the tools and call them.
import assert from "node:assert/strict";
import { existsSync, mkdtempSync, realpathSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StdioClientTransport } from "@modelcontextprotocol/sdk/client/stdio.js";

const pkg = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "..");
const serverJs = path.join(pkg, "dist", "index.js");
const goxelBin = process.env.GOXEL_MCP_GOXEL_BIN ?? path.join(pkg, "goxel-build", "goxel");
const hasGoxel = existsSync(goxelBin) && process.env.GOXEL_MCP_SKIP_GOXEL !== "1";

type R = { content: { type: string; text?: string; data?: string }[]; isError?: boolean };
const text = (r: R) => r.content.find((c) => c.type === "text")!.text!;
const json = (r: R) => JSON.parse(text(r));

test("MCP server: tools are listed and real calls work", { timeout: 180_000 }, async () => {
  const ws = realpathSync(mkdtempSync(path.join(os.tmpdir(), "goxel-mcp-e2e-")));
  const transport = new StdioClientTransport({
    command: process.execPath,
    args: [serverJs],
    env: { ...process.env, GOXEL_MCP_WORKSPACE: ws, GOXEL_MCP_LOG_LEVEL: "warn" } as Record<string, string>,
    stderr: "pipe",
  });
  const client = new Client({ name: "goxel-mcp-test", version: "1.0.0" });
  await client.connect(transport);
  try {
    const { tools } = await client.listTools();
    const names = tools.map((t) => t.name).sort();
    for (const n of [
      "goxel_info", "goxel_new_scene", "goxel_open_scene", "goxel_add_voxels", "goxel_draw_primitive", "goxel_erase_region",
      "goxel_recolor_region", "goxel_layers", "goxel_save_scene", "goxel_export", "goxel_open_in_app", "goxel_validate_scene",
      "goxel_render_preview", "goxel_undo", "goxel_live", "goxel_get_voxels", "goxel_transform",
    ]) assert.ok(names.includes(n), `falta ${n}`);

    const call = (name: string, args: Record<string, unknown> = {}) => client.callTool({ name, arguments: args }) as Promise<R>;

    const info = json(await call("goxel_info"));
    assert.equal(info.mode, "file");

    await call("goxel_new_scene", { layer_name: "base" });
    const d = await call("goxel_draw_primitive", {
      operations: [
        { shape: { type: "box", min: [0, 0, 0], max: [9, 4, 2] }, color: "red", layer: "car" },
        { shape: { type: "cylinder", center: [2, 5, 1], radius: 2, length: 1, axis: "y" }, color: "black", layer: "wheels", mirror: [{ axis: "y", center: 2 }] },
      ],
      preview: true,
    });
    assert.ok(!d.isError, text(d));
    assert.ok(d.content.some((c) => c.type === "image"));
    assert.equal(json(d).added > 150, true);

    const bad = await call("goxel_draw_primitive", { operations: [{ shape: { type: "box", min: [0, 0, 0], max: [1, 1, 1] }, color: "xyz" }] });
    assert.equal(bad.isError, true);

    const rc = json(await call("goxel_recolor_region", { to_color: "#222222", from_color: "black", layer: "wheels" }));
    assert.ok(rc.recolored > 0);

    const layers = json(await call("goxel_layers", { action: "list" }));
    assert.deepEqual(layers.layers.map((l: { name: string }) => l.name), ["base", "car", "wheels"]);

    const er = json(await call("goxel_erase_region", { region: { min: [0, 0, 2], max: [9, 4, 2] }, layer: "car" }));
    assert.equal(er.removed, 50);
    json(await call("goxel_undo"));
    assert.equal(json(await call("goxel_get_voxels")).layers[1].voxels, 150);

    const escape = await call("goxel_save_scene", { path: "../escape.gox" });
    assert.equal(escape.isError, true);

    const saved = json(await call("goxel_save_scene", { path: "output/t/teste.gox", validate: true }));
    assert.equal(saved.validation.compatible, true);
    if (hasGoxel) assert.equal(saved.validation.goxel_check.ok, true, JSON.stringify(saved.validation));

    const again = await call("goxel_save_scene", { path: "output/t/outro.gox" });
    assert.ok(!again.isError);
    const clash = await call("goxel_export", { path: "output/t/outro.gox" });
    assert.equal(clash.isError, true);

    const vox = json(await call("goxel_export", { path: "output/t/teste.vox" }));
    assert.equal(vox.validation.compatible, true);
    const obj = json(await call("goxel_export", { path: "output/t/teste.obj" }));
    assert.equal(obj.files.length, 2);

    const opened = json(await call("goxel_open_scene", { path: "output/t/teste.vox" }));
    assert.deepEqual(opened.scene.layers.map((l: { name: string }) => l.name), ["car", "wheels"]); // the empty "base" layer produces no model

    const val = json(await call("goxel_validate_scene", { path: "output/t/teste.gox" }));
    assert.equal(val.compatible, true);

    const pv = await call("goxel_render_preview", { view: "front", size: 128, save_to: "output/t/p.png" });
    assert.ok(pv.content.some((c) => c.type === "image"));

    if (hasGoxel) {
      const g = json(await call("goxel_export", { path: "output/t/teste.gltf" }));
      assert.equal(g.files.length, 1);
    }
  } finally {
    await client.close();
  }
});
