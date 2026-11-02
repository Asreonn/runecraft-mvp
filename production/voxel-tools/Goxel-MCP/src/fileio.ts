// Loading, saving, exporting and validating voxel files.
import { mkdtempSync, readFileSync, rmSync, existsSync } from "node:fs";
import path from "node:path";
import { toHex } from "./color.js";
import { readGox, writeGox } from "./formats/gox.js";
import { writeObj } from "./formats/obj.js";
import { readVox, writeVox } from "./formats/vox.js";
import { bridgeBinary, runGoxelCli } from "./goxelApp.js";
import { log } from "./log.js";
import { View, renderVoxels } from "./render.js";
import { Scene, key, unkey } from "./scene.js";
import { STATE_DIR, ensureDir, rel, safeWrite, SafeWriteResult } from "./workspace.js";

export const READ_EXTS = [".gox", ".vox", ".txt"];
export const NATIVE_EXPORTS = ["gox", "vox", "obj", "txt", "png"] as const;
/** Formats exported by running Goxel's own exporters (needs the compiled Goxel). */
export const GOXEL_EXPORTS: Record<string, string> = {
  gltf: ".gltf", glb: ".glb", ply: ".ply", qubicle: ".qb", kv6: ".kv6", kvx: ".kvx", vxl: ".vxl", povray: ".pov",
};
export const ALL_EXPORTS = [...NATIVE_EXPORTS, ...Object.keys(GOXEL_EXPORTS)];

export function formatFromPath(p: string): string {
  const ext = path.extname(p).toLowerCase();
  if (ext === ".qb") return "qubicle";
  if (ext === ".pov") return "povray";
  return ext.slice(1);
}

export interface LoadResult { scene: Scene; warnings: string[]; format: string }

export function loadFile(file: string): LoadResult {
  const buf = readFileSync(file);
  const ext = path.extname(file).toLowerCase();
  let r: { scene: Scene; warnings: string[] };
  if (ext === ".gox") r = readGox(buf);
  else if (ext === ".vox") r = readVox(buf);
  else if (ext === ".txt") r = readTxt(buf.toString("utf8"));
  else throw new Error(`Unsupported input format: ${ext}`);
  r.scene.path = file;
  r.scene.dirty = false;
  return { ...r, format: ext.slice(1) };
}

/** Goxel's text format: one "X Y Z RRGGBB" line per voxel. */
export function readTxt(text: string): { scene: Scene; warnings: string[] } {
  const scene = new Scene();
  const warnings: string[] = [];
  const l = scene.activeLayer;
  text.split(/\r?\n/).forEach((line, i) => {
    const t = line.trim();
    if (!t || t.startsWith("#")) return;
    const m = /^(-?\d+)\s+(-?\d+)\s+(-?\d+)\s+([0-9a-fA-F]{6})$/.exec(t);
    if (!m) {
      if (warnings.length < 20) warnings.push(`Line ${i + 1} ignored: ${t.slice(0, 40)}`);
      return;
    }
    l.voxels.set(key(+m[1], +m[2], +m[3]), ((parseInt(m[4], 16) << 8) | 255) >>> 0);
  });
  return { scene, warnings };
}

export function writeTxt(scene: Scene): string {
  const lines = ["# Goxel-compatible text export (goxel-mcp)", "# One line per voxel", "# X Y Z RRGGBB"];
  for (const [k, c] of scene.merged()) {
    if ((c & 255) < 127) continue;
    const [x, y, z] = unkey(k);
    lines.push(`${x} ${y} ${z} ${((c >>> 8) & 0xffffff).toString(16).padStart(6, "0")}`);
  }
  return lines.join("\n") + "\n";
}

export function encodeGox(scene: Scene): Buffer {
  return writeGox(scene, { previewPng: renderVoxels(scene.merged(), { width: 128, height: 128, view: "iso" }) });
}

export interface ExportOptions {
  overwrite: boolean;
  mergeLayers?: boolean;
  scale?: number;
  view?: View;
  size?: number;
}

export interface ExportResult { format: string; files: SafeWriteResult[]; details: Record<string, unknown> }

export async function exportScene(scene: Scene, file: string, format: string, opts: ExportOptions): Promise<ExportResult> {
  if (!scene.voxelCount()) throw new Error("The scene is empty; nothing to export.");
  const files: SafeWriteResult[] = [];
  const details: Record<string, unknown> = {};
  switch (format) {
    case "gox":
      files.push(safeWrite(file, encodeGox(scene), opts.overwrite));
      break;
    case "vox": {
      const r = writeVox(scene, { mergeLayers: opts.mergeLayers });
      Object.assign(details, { models: r.models, voxels: r.voxels, palette_colors: r.colors, quantized: r.quantized });
      files.push(safeWrite(file, r.data, opts.overwrite));
      break;
    }
    case "obj": {
      const mtlPath = file.replace(/\.obj$/i, "") + ".mtl";
      if (existsSync(mtlPath) && !opts.overwrite) throw new Error(`The file already exists: ${rel(mtlPath)}. Use overwrite=true.`);
      const r = writeObj(scene, path.basename(mtlPath), opts.scale ?? 1);
      Object.assign(details, { faces: r.faces, materials: r.materials, up_axis: "Y (OBJ convention; Blender converts it to Z up)" });
      files.push(safeWrite(file, r.obj, opts.overwrite), safeWrite(mtlPath, r.mtl, opts.overwrite));
      break;
    }
    case "txt":
      files.push(safeWrite(file, writeTxt(scene), opts.overwrite));
      break;
    case "png":
      files.push(safeWrite(file, renderVoxels(scene.merged(), { width: opts.size ?? 768, height: opts.size ?? 768, view: opts.view ?? "iso" }), opts.overwrite));
      break;
    default: {
      if (!GOXEL_EXPORTS[format]) throw new Error(`Unknown export format: ${format}. Supported: ${ALL_EXPORTS.join(", ")}`);
      if (existsSync(file) && !opts.overwrite) throw new Error(`The file already exists: ${rel(file)}. Use overwrite=true.`);
      const out = await convertWithGoxel(scene, format, GOXEL_EXPORTS[format]);
      try {
        files.push(safeWrite(file, readFileSync(out.file), opts.overwrite));
        details.exporter = "Goxel (its own exporter, through the command line of the Goxel build)";
      } finally {
        rmSync(out.dir, { recursive: true, force: true });
      }
    }
  }
  return { format, files, details };
}

/** Use the compiled Goxel to export: write a temporary .gox and run `goxel tmp.gox --export out`. */
async function convertWithGoxel(scene: Scene, format: string, ext: string): Promise<{ dir: string; file: string }> {
  if (!bridgeBinary()) {
    throw new Error(`Exporting to ${format} uses Goxel's own exporter and needs the Goxel build (run scripts/build-goxel.sh). Native formats: ${NATIVE_EXPORTS.join(", ")}.`);
  }
  ensureDir(STATE_DIR);
  const dir = mkdtempSync(path.join(STATE_DIR, "tmp-"));
  const src = path.join(dir, "scene.gox");
  const out = path.join(dir, "out" + ext);
  safeWrite(src, writeGox(scene), false);
  const r = await runGoxelCli([src, "--export", out]);
  if (!existsSync(out)) {
    rmSync(dir, { recursive: true, force: true });
    throw new Error(`Goxel did not produce the file (${format}). code=${r.code} ${r.timedOut ? "(timeout)" : ""} ${r.stderr.slice(-500)}`);
  }
  return { dir, file: out };
}

export interface ValidationReport {
  file: string;
  format: string;
  size_bytes: number;
  parsed: boolean;
  layers?: number;
  voxels?: number;
  colors?: number;
  bbox?: unknown;
  warnings: string[];
  errors: string[];
  goxel_check: { ran: boolean; ok?: boolean; voxels?: number; detail?: string };
  compatible: boolean;
}

export async function validateFile(file: string, withGoxel = true): Promise<ValidationReport> {
  const fmt = path.extname(file).slice(1).toLowerCase();
  const rep: ValidationReport = {
    file: rel(file), format: fmt, size_bytes: readFileSync(file).length, parsed: false,
    warnings: [], errors: [], goxel_check: { ran: false }, compatible: false,
  };
  let scene: Scene | null = null;
  try {
    const r = loadFile(file);
    scene = r.scene;
    rep.parsed = true;
    rep.warnings.push(...r.warnings);
    const merged = scene.merged();
    rep.layers = scene.layers.length;
    rep.voxels = scene.voxelCount();
    rep.colors = new Set([...merged.values()].map((c) => c >>> 8)).size;
    const b = [...merged.keys()].map(unkey);
    if (b.length) {
      rep.bbox = {
        min: [0, 1, 2].map((i) => b.reduce((a, p) => Math.min(a, p[i]), Infinity)),
        max: [0, 1, 2].map((i) => b.reduce((a, p) => Math.max(a, p[i]), -Infinity)),
      };
    } else rep.warnings.push("The file contains no voxels.");
  } catch (e) {
    rep.errors.push(`Read error: ${(e as Error).message}`);
  }

  if (withGoxel && rep.parsed && (fmt === "gox" || fmt === "vox") && bridgeBinary()) {
    // Ask Goxel itself to load the file and dump the voxels as text.
    ensureDir(STATE_DIR);
    const dir = mkdtempSync(path.join(STATE_DIR, "val-"));
    try {
      const out = path.join(dir, "dump.txt");
      const r = await runGoxelCli([file, "--export", out]);
      rep.goxel_check.ran = true;
      if (!existsSync(out)) {
        rep.goxel_check.ok = false;
        rep.goxel_check.detail = `Goxel could not load / export the file (code=${r.code}${r.timedOut ? ", timeout" : ""}).`;
      } else {
        const g = readTxt(readFileSync(out, "utf8")).scene.merged();
        const ours = new Map<number, number>();
        for (const [k, c] of scene!.merged()) if ((c & 255) >= 127) ours.set(k, ((c >>> 8) << 8 | 255) >>> 0);
        let diff = 0;
        for (const [k, c] of ours) if (g.get(k) !== c) diff++;
        for (const k of g.keys()) if (!ours.has(k)) diff++;
        rep.goxel_check.voxels = g.size;
        rep.goxel_check.ok = diff === 0;
        rep.goxel_check.detail = diff === 0
          ? "Goxel's own parser loaded the file and found exactly the same voxels and colors."
          : `Differences between Goxel and this server's reader: ${diff} voxels (for example color ${toHex([...ours.values()][0] ?? 0)}).`;
      }
    } catch (e) {
      rep.goxel_check = { ran: false, detail: (e as Error).message };
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  } else if (!bridgeBinary()) {
    rep.goxel_check.detail = "Goxel build not available: only the structural validation was done.";
  }
  rep.compatible = rep.parsed && rep.errors.length === 0 && (rep.goxel_check.ok ?? true);
  log.info(`Validation ${rep.file}: compatible=${rep.compatible}`);
  return rep;
}
