#!/usr/bin/env node
// goxel-mcp: Model Context Protocol server (stdio) to create and edit Goxel
// voxel models, either as files or live in a running Goxel editor.
import { existsSync, readFileSync, rmSync, statSync } from "node:fs";
import path from "node:path";
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { z } from "zod";
import { BridgeClient } from "./bridge.js";
import { NAMED_COLORS } from "./color.js";
import {
  ALL_EXPORTS, GOXEL_EXPORTS, NATIVE_EXPORTS, READ_EXTS, encodeGox, exportScene, formatFromPath, loadFile, validateFile,
} from "./fileio.js";
import { SOCKET_PATH, appBundle, bridgeBinary, launchLiveGoxel, openWithApp, sourceVersion } from "./goxelApp.js";
import { log } from "./log.js";
import { addVoxels, draw, erase, layerSummary, moveVoxels, recolor, sceneSummary } from "./operations.js";
import { VIEW_NAMES, View, renderVoxels } from "./render.js";
import { Scene, validateLayerName } from "./scene.js";
import { Session } from "./session.js";
import { clipPlaneSchema, shapeSchema } from "./shapes.js";
import { STATE_DIR, WORKSPACE_ROOT, backupFile, ensureDir, rel, resolvePath, safeWrite, writeBackup } from "./workspace.js";

const VERSION = "0.1.0";
const session = new Session();

// ------------------------------------------------------------------ schemas
// Fixed-length array instead of z.tuple (see shapes.ts vec3).
const ivec3 = z.array(z.number().int()).length(3) as unknown as z.ZodType<[number, number, number]>;
const color = z
  .union([z.string(), z.array(z.number().min(0).max(255)).min(3).max(4)])
  .describe(`Color: "#rrggbb", "#rrggbbaa", [r,g,b] / [r,g,b,a] (0-255) or a name (${NAMED_COLORS.join(", ")})`);
const layerRef = z.union([z.string(), z.number().int()]).describe("Layer name or id (default: the active layer)");
const mirror = z.object({
  axis: z.enum(["x", "y", "z"]),
  center: z.number().describe("Mirror plane: v -> 2*center - v. For example center=-0.5 mirrors y>=0 onto y<=-1"),
});
const region = z
  .object({
    min: ivec3.optional().describe("Minimum corner (inclusive)"),
    max: ivec3.optional().describe("Maximum corner (inclusive)"),
    shape: shapeSchema.optional().describe("Shape limiting the region (instead of, or in addition to, min/max)"),
  })
  .describe("Region: a min/max box and/or a shape");

// ------------------------------------------------------------------ helpers
type Content = { type: "text"; text: string } | { type: "image"; data: string; mimeType: string };

function ok(data: unknown, extra: Content[] = []) {
  const text = typeof data === "string" ? data : JSON.stringify(data, null, 2);
  return { content: [{ type: "text" as const, text }, ...extra] };
}

function fail(e: unknown) {
  const msg = e instanceof Error ? e.message : String(e);
  log.warn(`Tool error: ${msg}`);
  return { content: [{ type: "text" as const, text: `Error: ${msg}` }], isError: true };
}

function wrap<A>(fn: (args: A) => Promise<ReturnType<typeof ok>>) {
  return async (args: A) => {
    try {
      return await fn(args);
    } catch (e) {
      return fail(e);
    }
  };
}

function preview(scene: Scene, view: View = "iso", size = 384): Content {
  return { type: "image", data: renderVoxels(scene.merged(), { width: size, height: size, view }).toString("base64"), mimeType: "image/png" };
}

/** Back up the current in-memory scene if it has unsaved voxels. */
function autosaveIfDirty(): string | null {
  const s = session.scene;
  if (!s.dirty || !s.voxelCount()) return null;
  return rel(writeBackup("autosave-unsaved.gox", encodeGox(s)));
}

async function tryAutoConnect(): Promise<void> {
  if (!existsSync(SOCKET_PATH)) return;
  const b = new BridgeClient(SOCKET_PATH);
  try {
    await b.connect(1000);
    await b.info();
    session.attachBridge(b);
    await session.pullLive();
    log.info("Connected to a running Goxel (live mode).");
  } catch {
    b.close();
  }
}

async function waitForBridge(timeoutMs: number): Promise<BridgeClient> {
  const end = Date.now() + timeoutMs;
  let last: Error | null = null;
  while (Date.now() < end) {
    const b = new BridgeClient(SOCKET_PATH);
    try {
      await b.connect(1000);
      await b.info();
      return b;
    } catch (e) {
      last = e as Error;
      b.close();
      await new Promise((r) => setTimeout(r, 500));
    }
  }
  throw new Error(
    `Goxel did not answer on the bridge within ${timeoutMs / 1000}s (${last?.message}). ` +
      "On the first run, macOS may be showing a security prompt that has to be accepted.",
  );
}

// ------------------------------------------------------------------ server
const server = new McpServer(
  { name: "goxel-mcp", version: VERSION },
  {
    instructions:
      "Tools to create and edit Goxel voxel models. Integer coordinates, Z is up " +
      "(suggested convention: X = length / front, Y = width, Z = height). Use goxel_draw_primitive with many " +
      "operations per call, or goxel_add_voxels for computed geometry; goxel_render_preview to look at the result; " +
      "goxel_save_scene / goxel_export to write files; goxel_open_in_app to open and control Goxel live.",
  },
);

server.registerTool(
  "goxel_info",
  {
    title: "Goxel / server information",
    description: "Server version, Goxel versions (sources, app, bridge binary), mode (file / live), supported formats and a summary of the current scene.",
    inputSchema: {},
    annotations: { readOnlyHint: true },
  },
  wrap(async () => {
    let live: unknown = null;
    if (session.mode === "live") live = await session.bridge!.info();
    const scene = await session.read((s) => sceneSummary(s));
    return ok({
      mcp: { name: "goxel-mcp", version: VERSION, workspace: WORKSPACE_ROOT },
      goxel: {
        source_version: sourceVersion(),
        app_bundle: appBundle(),
        bridge_binary: bridgeBinary(),
        live_connected: session.mode === "live",
        live_info: live,
      },
      mode: session.mode,
      capabilities: {
        read_formats: READ_EXTS,
        export_native: NATIVE_EXPORTS,
        export_via_goxel: bridgeBinary() ? Object.keys(GOXEL_EXPORTS) : [],
        primitives: ["box", "sphere", "cylinder", "cone", "line", "points"],
        draw_modes: ["add", "remove", "paint"],
        layers: true,
        live_editing: !!bridgeBinary(),
        views: VIEW_NAMES,
      },
      scene,
    });
  }),
);

server.registerTool(
  "goxel_new_scene",
  {
    title: "New scene",
    description: "Create an empty voxel scene. If the current scene has unsaved changes, an autosave is written to .goxel-mcp/backups/ first.",
    inputSchema: { layer_name: z.string().optional().describe("Name of the first layer (default: 'Layer 1')") },
  },
  wrap(async ({ layer_name }) => {
    const autosave = autosaveIfDirty();
    if (session.mode === "live") {
      await session.pullLive();
      const backup = session.scene.voxelCount() ? rel(writeBackup("autosave-live.gox", encodeGox(session.scene))) : null;
      await session.bridge!.request("new_scene");
      const s = await session.pullLive();
      if (layer_name) await session.mutate((sc) => { sc.activeLayer.name = validateLayerName(layer_name); });
      return ok({ mode: "live", autosave: backup, scene: sceneSummary(s) });
    }
    const s = new Scene(false);
    s.addLayer(layer_name ?? "Layer 1");
    s.dirty = false;
    session.replace(s);
    return ok({ mode: "file", autosave, scene: sceneSummary(s) });
  }),
);

server.registerTool(
  "goxel_open_scene",
  {
    title: "Open scene",
    description: `Open an existing voxel file (${READ_EXTS.join(", ")}) from the workspace. In live mode the file is opened in the Goxel editor.`,
    inputSchema: { path: z.string().describe("Path relative to the workspace") },
    annotations: { readOnlyHint: false },
  },
  wrap(async ({ path: p }) => {
    const file = resolvePath(p, { exts: READ_EXTS, mustExist: true });
    const autosave = autosaveIfDirty();
    const loaded = loadFile(file); // always validate locally first
    if (session.mode === "live") {
      await session.bridge!.request("open", { path: file });
      const s = await session.pullLive();
      return ok({ mode: "live", file: rel(file), autosave, warnings: loaded.warnings, scene: sceneSummary(s) }, [preview(s)]);
    }
    session.replace(loaded.scene);
    return ok({ mode: "file", file: rel(file), autosave, warnings: loaded.warnings, scene: sceneSummary(loaded.scene) }, [preview(loaded.scene)]);
  }),
);

server.registerTool(
  "goxel_add_voxels",
  {
    title: "Add voxels",
    description: "Add (or replace) many individual voxels in a single operation. Best for geometry computed by a script. For shapes use goxel_draw_primitive.",
    inputSchema: {
      voxels: z
        .array(z.object({ x: z.number().int(), y: z.number().int(), z: z.number().int(), color: color.optional() }))
        .min(1)
        .max(200_000),
      color: color.optional().describe("Default color for voxels without a color"),
      layer: layerRef.optional().describe("Layer (created if the name does not exist)"),
    },
  },
  wrap(async ({ voxels, color: c, layer }) => {
    const n = await session.mutate((s) => addVoxels(s, voxels, layer, c));
    return ok({ mode: session.mode, voxels_set: n, total_voxels: session.scene.voxelCount() });
  }),
);

server.registerTool(
  "goxel_draw_primitive",
  {
    title: "Draw primitives",
    description:
      "Apply a list of up to 500 shape operations: box, sphere (or ellipsoid), cylinder (inner_radius for tires and tubes), " +
      "cone, line (with a thickness) and points. Each operation has a mode: add (create / overwrite), remove (erase) or paint " +
      "(recolor existing voxels only), an optional layer (created if missing), clip planes (for slopes and bevels) and " +
      "mirror copies. Operations are applied in order; everything is validated before the scene is modified.",
    inputSchema: {
      operations: z
        .array(
          z.object({
            shape: shapeSchema,
            color: color.optional(),
            mode: z.enum(["add", "remove", "paint"]).default("add"),
            layer: layerRef.optional(),
            clip: z.array(clipPlaneSchema).max(16).optional().describe("Remove the voxels on the side each normal points to"),
            mirror: z.array(mirror).max(3).optional(),
            label: z.string().optional().describe("Free description (for example 'front left wheel')"),
          }),
        )
        .min(1)
        .max(500),
      default_color: color.optional(),
      preview: z.boolean().default(false).describe("Also return a preview image"),
    },
  },
  wrap(async ({ operations, default_color, preview: wantPreview }) => {
    const stats = await session.mutate((s) => draw(s, operations, default_color));
    const extra = wantPreview ? [preview(session.scene)] : [];
    return ok({ mode: session.mode, operations: operations.length, ...stats, total_voxels: session.scene.voxelCount() }, extra);
  }),
);

server.registerTool(
  "goxel_erase_region",
  {
    title: "Erase region",
    description: "Remove the voxels in a region (min/max box and/or shape), optionally only the ones of a given color. Can be undone with goxel_undo.",
    inputSchema: {
      region: region.optional(),
      color_filter: color.optional().describe("Only erase voxels of this color"),
      tolerance: z.number().min(0).max(765).default(0).describe("RGB tolerance (sum of the channel differences)"),
      layer: layerRef.optional(),
      all_layers: z.boolean().default(false),
    },
    annotations: { destructiveHint: true },
  },
  wrap(async ({ region: r, color_filter, tolerance, layer, all_layers }) => {
    const n = await session.mutate((s) => erase(s, r, { color: color_filter, tolerance }, layer, all_layers));
    return ok({ mode: session.mode, removed: n, total_voxels: session.scene.voxelCount(), undo: "goxel_undo reverts this operation" });
  }),
);

server.registerTool(
  "goxel_recolor_region",
  {
    title: "Recolor",
    description: "Change the color of existing voxels in a region and/or of a given color (for example: gray rims -> black).",
    inputSchema: {
      to_color: color,
      region: region.optional().describe("Default: the whole layer"),
      from_color: color.optional().describe("Only recolor voxels of this color"),
      tolerance: z.number().min(0).max(765).default(0),
      layer: layerRef.optional(),
      all_layers: z.boolean().default(false),
    },
  },
  wrap(async ({ to_color, region: r, from_color, tolerance, layer, all_layers }) => {
    const n = await session.mutate((s) => recolor(s, to_color, r, { color: from_color, tolerance }, layer, all_layers));
    return ok({ mode: session.mode, recolored: n });
  }),
);

server.registerTool(
  "goxel_transform",
  {
    title: "Move voxels",
    description: "Translate the voxels of a layer (or of a region of it) by an integer offset.",
    inputSchema: { offset: ivec3, region: region.optional(), layer: layerRef.optional() },
  },
  wrap(async ({ offset, region: r, layer }) => {
    const n = await session.mutate((s) => moveVoxels(s, offset, r, layer));
    return ok({ mode: session.mode, moved: n });
  }),
);

server.registerTool(
  "goxel_layers",
  {
    title: "Layers",
    description: "Manage layers: list, create, delete, rename, set_visible, set_active, duplicate, clear, merge_into (copy the voxels of the layer into 'target' and delete it).",
    inputSchema: {
      action: z.enum(["list", "create", "delete", "rename", "set_visible", "set_active", "duplicate", "clear", "merge_into"]),
      layer: layerRef.optional(),
      name: z.string().optional().describe("New name (create / rename / duplicate)"),
      visible: z.boolean().optional(),
      target: layerRef.optional().describe("Target layer (merge_into)"),
    },
  },
  wrap(async ({ action, layer, name, visible, target }) => {
    if (action === "list") {
      const s = await session.read((sc) => sc.layers.map(layerSummary));
      return ok({ mode: session.mode, active: session.scene.activeLayer.name, layers: s });
    }
    const result = await session.mutate((s) => {
      switch (action) {
        case "create":
          return layerSummary(s.addLayer(name));
        case "delete": {
          if (layer === undefined) throw new Error("Give the 'layer' to delete.");
          if (s.layers.length === 1) throw new Error("The only layer cannot be deleted.");
          const l = s.removeLayer(layer);
          return { deleted: l.name, voxels: l.voxels.size };
        }
        case "rename": {
          if (!name) throw new Error("Give the new 'name'.");
          const l = s.getLayer(layer);
          l.name = validateLayerName(name);
          return layerSummary(l);
        }
        case "set_visible": {
          if (visible === undefined) throw new Error("Give 'visible'.");
          const l = s.getLayer(layer);
          l.visible = visible;
          return layerSummary(l);
        }
        case "set_active": {
          const l = s.getLayer(layer);
          s.activeLayerId = l.id;
          return layerSummary(l);
        }
        case "duplicate": {
          const l = s.getLayer(layer);
          const d = s.addLayer(name ?? `${l.name} copy`);
          d.voxels = new Map(l.voxels);
          return layerSummary(d);
        }
        case "clear": {
          const l = s.getLayer(layer);
          const n = l.voxels.size;
          l.voxels.clear();
          return { cleared: l.name, removed: n };
        }
        case "merge_into": {
          const l = s.getLayer(layer);
          const t = s.getLayer(target);
          if (l === t) throw new Error("The layer and the target are the same.");
          for (const [k, c] of l.voxels) t.voxels.set(k, c);
          s.removeLayer(l.id);
          return layerSummary(t);
        }
      }
    });
    return ok({ mode: session.mode, action, result });
  }),
);

server.registerTool(
  "goxel_get_voxels",
  {
    title: "Read voxels / summary",
    description: "Scene summary (layers, bounding boxes, most used colors) and, optionally, the list of voxels of a region.",
    inputSchema: {
      layer: layerRef.optional(),
      region: region.optional(),
      list: z.boolean().default(false).describe("Include the voxel list [x, y, z, '#rrggbbaa']"),
      limit: z.number().int().min(1).max(20000).default(2000),
    },
    annotations: { readOnlyHint: true },
  },
  wrap(async ({ layer, region: r, list, limit }) => {
    return session.read((s) => {
      const summary = sceneSummary(s);
      if (!list) return ok(summary);
      const l = s.getLayer(layer);
      const out: [number, number, number, string][] = [];
      const lo = r?.min ?? [-Infinity, -Infinity, -Infinity], hi = r?.max ?? [Infinity, Infinity, Infinity];
      for (const [k, c] of l.voxels) {
        const p = [Math.floor(k / 65536 / 65536) - 32768, Math.floor(k / 65536) % 65536 - 32768, (k % 65536) - 32768];
        if (p.every((v, i) => v >= lo[i] && v <= hi[i])) out.push([p[0], p[1], p[2], "#" + c.toString(16).padStart(8, "0")]);
        if (out.length >= limit) break;
      }
      return ok({ ...summary, layer: l.name, voxels: out, truncated: out.length >= limit });
    });
  }),
);

server.registerTool(
  "goxel_render_preview",
  {
    title: "Preview",
    description: "Render a PNG image of the scene to check the model visually, and optionally save it. The internal renderer is orthographic and needs no OpenGL; engine='goxel' asks the running Goxel editor (live mode) to render its current view.",
    inputSchema: {
      view: z.enum(VIEW_NAMES as [View, ...View[]]).default("iso"),
      size: z.number().int().min(64).max(1024).default(512),
      save_to: z.string().optional().describe("Also save the image as a .png file in the workspace"),
      overwrite: z.boolean().default(false),
      engine: z.enum(["internal", "goxel"]).default("internal")
        .describe("internal = built-in orthographic renderer; goxel = the Goxel editor itself (live mode) renders its current view"),
    },
    annotations: { readOnlyHint: true },
  },
  wrap(async ({ view, size, save_to, overwrite, engine }) => {
    if (engine === "goxel") {
      if (session.mode !== "live") throw new Error("engine=goxel needs the live mode (goxel_open_in_app).");
      ensureDir(STATE_DIR);
      const tmp = path.join(STATE_DIR, `goxel-render-${Date.now()}.png`);
      await session.bridge!.request("export", { path: tmp, format: "png" });
      if (!existsSync(tmp)) throw new Error("Goxel did not produce the image.");
      const png = readFileSync(tmp);
      rmSync(tmp, { force: true });
      let saved: string | null = null;
      if (save_to) saved = rel(safeWrite(resolvePath(save_to, { exts: [".png"], forWrite: true }), png, overwrite).path);
      return ok({ engine, saved, note: "Image rendered by Goxel (current view of the editor)." }, [{ type: "image", data: png.toString("base64"), mimeType: "image/png" }]);
    }
    return session.read((s) => {
      const png = renderVoxels(s.merged(), { width: size, height: size, view });
      let saved: string | null = null;
      if (save_to) saved = rel(safeWrite(resolvePath(save_to, { exts: [".png"], forWrite: true }), png, overwrite).path);
      return ok({ view, voxels: s.voxelCount(), saved }, [{ type: "image", data: png.toString("base64"), mimeType: "image/png" }]);
    });
  }),
);

server.registerTool(
  "goxel_save_scene",
  {
    title: "Save project (.gox)",
    description:
      "Save the scene in Goxel's native format (.gox). Without 'path', the current file of the scene is used. Existing files are not replaced " +
      "without overwrite=true (except the scene's own file); the previous version is always copied to .goxel-mcp/backups/. In live mode Goxel itself writes the file.",
    inputSchema: {
      path: z.string().optional().describe(".gox destination relative to the workspace (for example output/car/car.gox)"),
      overwrite: z.boolean().default(false),
      validate: z.boolean().default(true).describe("Validate the saved file (with Goxel's own parser when available)"),
    },
  },
  wrap(async ({ path: p, overwrite, validate }) => {
    const scene = await session.read((s) => s);
    const target = p ?? scene.path;
    if (!target) throw new Error("The scene has no file yet: give a 'path' (for example output/model.gox).");
    const file = resolvePath(target, { exts: [".gox"], forWrite: true });
    const own = scene.path !== null && path.resolve(scene.path) === file;
    let backup: string | null = null;
    if (session.mode === "live") {
      if (existsSync(file) && !overwrite && !own) throw new Error(`The file already exists: ${rel(file)}. Use overwrite=true.`);
      backup = backupFile(file);
      ensureDir(path.dirname(file));
      const before = existsSync(file) ? statSync(file).mtimeMs : -1;
      await session.bridge!.request("save", { path: file });
      if (!existsSync(file) || statSync(file).mtimeMs === before) {
        throw new Error(`Goxel could not save ${rel(file)} (see .goxel-mcp/goxel-live.log).`);
      }
      await session.pullLive();
    } else {
      backup = safeWrite(file, encodeGox(scene), overwrite || own).backup;
      scene.path = file;
      scene.dirty = false;
    }
    const report = validate ? await validateFile(file) : null;
    return ok({ mode: session.mode, saved: rel(file), backup: backup && rel(backup), validation: report });
  }),
);

server.registerTool(
  "goxel_export",
  {
    title: "Export",
    description:
      `Export the scene. Native formats: ${NATIVE_EXPORTS.join(", ")} (obj + mtl is the simplest choice for Blender; vox for MagicaVoxel). ` +
      `With Goxel's own exporters (needs the Goxel build with the bridge): ${Object.keys(GOXEL_EXPORTS).join(", ")} (gltf / glb also open in Blender). ` +
      "The format is deduced from the file extension when omitted.",
    inputSchema: {
      path: z.string().describe("Destination file relative to the workspace"),
      format: z.enum(ALL_EXPORTS as [string, ...string[]]).optional(),
      overwrite: z.boolean().default(false),
      merge_layers: z.boolean().default(false).describe(".vox: merge all layers into one model (default: one model per layer)"),
      scale: z.number().positive().default(1).describe(".obj: size of one voxel in output units"),
      validate: z.boolean().default(true),
    },
  },
  wrap(async ({ path: p, format, overwrite, merge_layers, scale, validate }) => {
    const fmt = format ?? formatFromPath(p);
    if (!ALL_EXPORTS.includes(fmt)) throw new Error(`Unsupported format '${fmt}'. Supported: ${ALL_EXPORTS.join(", ")}`);
    const allowedExt = fmt === "qubicle" ? ".qb" : fmt === "povray" ? ".pov" : "." + fmt;
    const file = resolvePath(p, { exts: [allowedExt], forWrite: true });
    const scene = await session.read((s) => s);
    const r = await exportScene(scene, file, fmt, { overwrite, mergeLayers: merge_layers, scale });
    const validation = validate && (fmt === "vox" || fmt === "gox") ? await validateFile(file) : null;
    return ok({
      format: fmt,
      files: r.files.map((f) => ({ path: rel(f.path), backup: f.backup && rel(f.backup) })),
      ...r.details,
      validation,
    });
  }),
);

server.registerTool(
  "goxel_validate_scene",
  {
    title: "Validate file / scene",
    description:
      "Check the integrity of a .gox / .vox / .txt file (structure, voxels, colors). When the Goxel build is available, the file is also loaded with Goxel's own parser and compared voxel by voxel. Without 'path', the scene in memory is validated (through a temporary copy).",
    inputSchema: { path: z.string().optional(), use_goxel: z.boolean().default(true) },
    annotations: { readOnlyHint: true },
  },
  wrap(async ({ path: p, use_goxel }) => {
    if (p) return ok(await validateFile(resolvePath(p, { exts: READ_EXTS, mustExist: true }), use_goxel));
    const scene = await session.read((s) => s);
    const tmp = path.join(STATE_DIR, `validate-${process.pid}.gox`);
    safeWrite(tmp, encodeGox(scene), true);
    try {
      return ok({ scene: sceneSummary(scene), gox_roundtrip: await validateFile(tmp, use_goxel) });
    } finally {
      rmSync(tmp, { force: true });
    }
  }),
);

server.registerTool(
  "goxel_open_in_app",
  {
    title: "Open in Goxel",
    description:
      "Open the scene in the Goxel editor. live=true (the default when the Goxel build with the bridge is available) starts Goxel with the bridge and switches to live " +
      "editing: the following tool calls modify the scene open in the editor. live=false tries to open the file in the official Goxel app (no control; that app may need File > Open).",
    inputSchema: {
      path: z.string().optional().describe(".gox / .vox file to open (default: the current file of the scene)"),
      live: z.boolean().optional(),
      timeout_s: z.number().int().min(5).max(120).default(40),
    },
  },
  wrap(async ({ path: p, live, timeout_s }) => {
    const useLive = live ?? !!bridgeBinary();
    let file: string | null = null;
    if (p) file = resolvePath(p, { exts: [".gox", ".vox", ".txt"], mustExist: true });
    else if (session.scene.path && existsSync(session.scene.path)) file = session.scene.path;

    if (!useLive) {
      if (!file) throw new Error("Save the scene first (goxel_save_scene) or give a 'path'.");
      const app = await openWithApp(file);
      return ok({ mode: session.mode, opened: rel(file), app, note:
          "Official Goxel app: the macOS build does not receive files from Finder / 'open'. " +
          "If the model does not show up, use File > Open and choose " + rel(file) +
          ". This window is not controlled by the server; use live=true for live editing." });
    }

    let launched: number | null = null;
    if (session.mode !== "live") {
      const unsaved = session.scene.dirty && session.scene.voxelCount() > 0 && !p ? session.scene.clone() : null;
      launched = launchLiveGoxel();
      const b = await waitForBridge(timeout_s * 1000);
      session.attachBridge(b);
      if (file) await b.request("open", { path: file });
      await session.pullLive();
      if (!file && unsaved) {
        // Push the in-memory scene into the empty editor.
        const before = session.scene.clone();
        unsaved.layers.forEach((l, i) => (l.id = 100000 + i));
        unsaved.activeLayerId = unsaved.layers[unsaved.layers.length - 1].id;
        await session.pushDiff(before, unsaved);
        await session.pullLive();
      }
    } else if (file) {
      await session.bridge!.request("open", { path: file });
      await session.pullLive();
    }
    const info = await session.bridge!.info();
    return ok({ mode: "live", launched_pid: launched, opened: file && rel(file), goxel: info });
  }),
);

server.registerTool(
  "goxel_live",
  {
    title: "Live connection",
    description: "Status of the connection to a running Goxel: status, connect (to a Goxel already started with the bridge), disconnect (back to file mode, keeping the current scene in memory).",
    inputSchema: { action: z.enum(["status", "connect", "disconnect"]) },
  },
  wrap(async ({ action }) => {
    if (action === "connect" && session.mode !== "live") {
      session.attachBridge(await waitForBridge(5000));
      await session.pullLive();
    } else if (action === "disconnect") {
      if (session.mode === "live") await session.pullLive();
      session.detachBridge();
    }
    return ok({
      mode: session.mode,
      socket: rel(SOCKET_PATH),
      goxel: session.mode === "live" ? await session.bridge!.info() : null,
    });
  }),
);

server.registerTool(
  "goxel_undo",
  {
    title: "Undo / redo",
    description: "Undo (or redo) the last operations. In live mode Goxel's own history is used.",
    inputSchema: { steps: z.number().int().min(1).max(30).default(1), redo: z.boolean().default(false) },
  },
  wrap(async ({ steps, redo }) => {
    const n = redo ? await session.redo(steps) : await session.undo(steps);
    return ok({ mode: session.mode, [redo ? "redone" : "undone"]: n, total_voxels: session.scene.voxelCount() });
  }),
);

// ------------------------------------------------------------------ main
async function main() {
  await tryAutoConnect();
  const transport = new StdioServerTransport();
  await server.connect(transport);
  log.info(`goxel-mcp ${VERSION} ready (workspace: ${WORKSPACE_ROOT}, mode: ${session.mode})`);
}

process.on("unhandledRejection", (e) => log.error("unhandledRejection", e));
main().catch((e) => {
  log.error("Fatal error", e);
  process.exit(1);
});
