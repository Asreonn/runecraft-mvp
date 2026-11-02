// Workspace sandboxing: every path given to a tool is resolved inside the
// configured workspace root; writes into protected folders (the server itself,
// the Goxel sources and build, VCS / client folders) are refused; overwrites
// need an explicit flag and are backed up first.
import { copyFileSync, existsSync, mkdirSync, realpathSync, renameSync, statSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { log } from "./log.js";

/** Package directory: the closest parent folder with a package.json. */
export const PACKAGE_DIR = (() => {
  let dir = path.dirname(fileURLToPath(import.meta.url));
  while (!existsSync(path.join(dir, "package.json")) && path.dirname(dir) !== dir) dir = path.dirname(dir);
  return dir;
})();

/** Root folder for every file operation: GOXEL_MCP_WORKSPACE, or the current directory. */
export const WORKSPACE_ROOT = realpathSync(path.resolve(process.env.GOXEL_MCP_WORKSPACE ?? process.cwd()));

/** Internal state folder (backups, autosaves, bridge socket, logs). */
export const STATE_DIR = path.join(WORKSPACE_ROOT, ".goxel-mcp");
export const BACKUP_DIR = path.join(STATE_DIR, "backups");

const PROTECTED = [
  ...["src", "dist", "dist-tests", "node_modules", "bridge", "scripts", "tests", "goxel-src", "goxel-build", ".tools", "Goxel MCP.app", ".git"].map((p) =>
    path.join(PACKAGE_DIR, p),
  ),
  ...[".git", ".claude", ".gemini", ".codex", ".tools"].map((p) => path.join(WORKSPACE_ROOT, p)),
];

export function ensureDir(dir: string): void {
  mkdirSync(dir, { recursive: true });
}

function isInside(child: string, parent: string): boolean {
  const rel = path.relative(parent, child);
  return rel === "" || (!rel.startsWith("..") && !path.isAbsolute(rel));
}

/** Resolve the deepest existing ancestor with realpath to defeat symlink escapes. */
function realResolve(p: string): string {
  let cur = p;
  const tail: string[] = [];
  while (!existsSync(cur)) {
    tail.unshift(path.basename(cur));
    const parent = path.dirname(cur);
    if (parent === cur) break;
    cur = parent;
  }
  return path.join(realpathSync(cur), ...tail);
}

export interface ResolveOptions {
  /** Allowed extensions, lower case with a dot (for example [".gox", ".vox"]). */
  exts?: string[];
  forWrite?: boolean;
  mustExist?: boolean;
}

export function resolvePath(input: string, opts: ResolveOptions = {}): string {
  if (typeof input !== "string" || !input.trim()) throw new Error("Empty path.");
  if (input.includes("\0")) throw new Error("Invalid path.");
  const abs = path.resolve(WORKSPACE_ROOT, input.trim());
  const real = realResolve(abs);
  if (!isInside(real, WORKSPACE_ROOT)) {
    throw new Error(`Path outside of the allowed workspace (${WORKSPACE_ROOT}): ${input}`);
  }
  if (opts.exts && !opts.exts.includes(path.extname(real).toLowerCase())) {
    throw new Error(`Unsupported extension for "${input}". Allowed: ${opts.exts.join(", ")}`);
  }
  if (opts.forWrite) {
    for (const p of PROTECTED) {
      if (isInside(real, p)) {
        throw new Error(`Refusing to write into a protected folder (${rel(p)}/): ${input}`);
      }
    }
    if (isInside(real, STATE_DIR)) throw new Error("Refusing to write into the internal .goxel-mcp/ folder.");
  }
  if (opts.mustExist && !existsSync(real)) throw new Error(`File not found: ${rel(real)}`);
  if (opts.mustExist && !statSync(real).isFile()) throw new Error(`Not a file: ${rel(real)}`);
  return real;
}

export function rel(p: string): string {
  const r = path.relative(WORKSPACE_ROOT, p);
  return r.startsWith("..") ? p : r || ".";
}

function stamp(): string {
  return new Date().toISOString().replace(/[:.]/g, "-");
}

/** Copy an existing file into .goxel-mcp/backups/ and return the backup path. */
export function backupFile(file: string): string | null {
  if (!existsSync(file)) return null;
  ensureDir(BACKUP_DIR);
  const dest = path.join(BACKUP_DIR, `${path.basename(file)}.${stamp()}.bak`);
  copyFileSync(file, dest);
  log.info(`Backup written: ${dest}`);
  return dest;
}

/** Store in-memory data (for example an unsaved scene) as an autosave backup. */
export function writeBackup(name: string, data: Buffer): string {
  ensureDir(BACKUP_DIR);
  const dest = path.join(BACKUP_DIR, `${stamp()}-${name}`);
  writeFileSync(dest, data);
  log.info(`Autosave written: ${dest}`);
  return dest;
}

export interface SafeWriteResult { path: string; backup: string | null; overwritten: boolean }

/**
 * Atomically write a file. Refuses to replace an existing file unless
 * `overwrite` is true; when replacing, the previous version is backed up first.
 */
export function safeWrite(file: string, data: Buffer | string, overwrite: boolean): SafeWriteResult {
  const exists = existsSync(file);
  if (exists && !overwrite) {
    throw new Error(`The file already exists: ${rel(file)}. Use overwrite=true to replace it (a backup is made).`);
  }
  ensureDir(path.dirname(file));
  const backup = exists ? backupFile(file) : null;
  const tmp = `${file}.tmp-${process.pid}`;
  writeFileSync(tmp, data);
  renameSync(tmp, file);
  return { path: file, backup, overwritten: exists };
}
