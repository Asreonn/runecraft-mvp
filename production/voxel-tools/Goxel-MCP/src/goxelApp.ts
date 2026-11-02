// Locating and running Goxel binaries.
//
// Two kinds of Goxel may be present:
//  - the official macOS app (goxel.app, Xcode build): it can only open files
//    and ignores command line options.
//  - a Goxel build with the command bridge (scripts/build-goxel.sh, or any
//    Goxel version that includes src/mcp_bridge.c): it supports the command
//    line (--export, used for validation and conversions) and live editing
//    through the bridge socket.
import { spawn, execFile } from "node:child_process";
import { existsSync, openSync, readFileSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { log } from "./log.js";
import { PACKAGE_DIR, STATE_DIR, WORKSPACE_ROOT, ensureDir } from "./workspace.js";

export function bridgeBinary(): string | null {
  const cands = [
    process.env.GOXEL_MCP_GOXEL_BIN,
    path.join(PACKAGE_DIR, "goxel-build", "goxel"),
    path.join(PACKAGE_DIR, "Goxel MCP.app", "Contents", "MacOS", "goxel"),
  ];
  return cands.find((p) => p && existsSync(p)) ?? null;
}

export function appBundle(): string | null {
  const cands = [
    process.env.GOXEL_APP,
    "/Applications/goxel.app",
    "/Applications/Goxel.app",
    path.join(os.homedir(), "Applications", "goxel.app"),
    path.join(os.homedir(), "Downloads", "goxel.app"),
  ];
  return cands.find((p) => p && existsSync(p)) ?? null;
}

/** Version of the Goxel sources used for the build, if they can be found. */
export function sourceVersion(): string | null {
  const dirs = [process.env.GOXEL_SRC, path.join(PACKAGE_DIR, "goxel-src"), path.join(WORKSPACE_ROOT, "goxel")];
  for (const dir of dirs) {
    if (!dir) continue;
    const h = path.join(dir, "src", "goxel.h");
    if (existsSync(h)) {
      const m = /GOXEL_VERSION_STR\s+"([^"]+)"/.exec(readFileSync(h, "utf8"));
      if (m) return m[1];
    }
  }
  return null;
}

export const SOCKET_PATH = path.join(STATE_DIR, "goxel.sock");

export interface CliResult { code: number | null; stdout: string; stderr: string; timedOut: boolean }

/** Run the Goxel build in command line mode (it briefly opens a window). */
export function runGoxelCli(args: string[], timeoutMs = 60000): Promise<CliResult> {
  const bin = bridgeBinary();
  if (!bin) return Promise.reject(new Error("Goxel build not found (run scripts/build-goxel.sh, or set GOXEL_MCP_GOXEL_BIN)."));
  ensureDir(STATE_DIR);
  return new Promise((resolve) => {
    const child = execFile(bin, args, { cwd: STATE_DIR, timeout: timeoutMs, maxBuffer: 64 * 1024 * 1024, env: { ...process.env, GOXEL_MCP_SOCKET: "" } },
      (err, stdout, stderr) => {
        const timedOut = !!err && (err as NodeJS.ErrnoException & { killed?: boolean }).killed === true;
        resolve({ code: err ? ((err as { code?: number }).code ?? null) : 0, stdout: String(stdout), stderr: String(stderr), timedOut });
      });
    child.on("error", (e) => log.error("Cannot run Goxel", e.message));
  });
}

/** Start the Goxel build with the bridge enabled (detached). */
export function launchLiveGoxel(file?: string): number {
  const bin = bridgeBinary();
  if (!bin) throw new Error("Goxel build with the bridge not found. Build it first (see README: 'Build Goxel with the bridge').");
  ensureDir(STATE_DIR);
  const logFd = openSync(path.join(STATE_DIR, "goxel-live.log"), "a");
  const child = spawn(bin, file ? [file] : [], {
    cwd: STATE_DIR,
    detached: true,
    stdio: ["ignore", logFd, logFd],
    env: { ...process.env, GOXEL_MCP_SOCKET: SOCKET_PATH },
  });
  child.unref();
  log.info(`Goxel started with the bridge, pid ${child.pid}`);
  return child.pid ?? -1;
}

/** Open a file with the official Goxel app (no live control). */
export function openWithApp(file: string): Promise<string> {
  if (process.platform !== "darwin") {
    // Linux / BSD: start the 'goxel' found in the PATH with the file.
    const child = spawn("goxel", [file], { detached: true, stdio: "ignore" });
    return new Promise((resolve, reject) => {
      child.once("error", (e) => reject(new Error(`Cannot start goxel: ${e.message}`)));
      child.once("spawn", () => { child.unref(); resolve("goxel"); });
    });
  }
  const app = appBundle();
  return new Promise((resolve, reject) => {
    const args = app ? ["-a", app, file] : ["-a", "goxel", file];
    execFile("/usr/bin/open", args, (err, _o, stderr) => {
      if (err) reject(new Error(`Cannot open the file with the Goxel app: ${stderr || err.message}`));
      else resolve(app ?? "goxel");
    });
  });
}
