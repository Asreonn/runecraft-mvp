// All logging goes to stderr: stdout is reserved for the MCP JSON-RPC stream.

type Level = "debug" | "info" | "warn" | "error";
const ORDER: Record<Level, number> = { debug: 10, info: 20, warn: 30, error: 40 };
const threshold = ORDER[(process.env.GOXEL_MCP_LOG_LEVEL as Level) ?? "info"] ?? ORDER.info;

function write(level: Level, msg: string, extra?: unknown): void {
  if (ORDER[level] < threshold) return;
  const line = `[goxel-mcp ${new Date().toISOString()} ${level.toUpperCase()}] ${msg}`;
  process.stderr.write(extra === undefined ? line + "\n" : `${line} ${safeJson(extra)}\n`);
}

function safeJson(v: unknown): string {
  if (v instanceof Error) return v.stack ?? v.message;
  try {
    return JSON.stringify(v);
  } catch {
    return String(v);
  }
}

export const log = {
  debug: (m: string, e?: unknown) => write("debug", m, e),
  info: (m: string, e?: unknown) => write("info", m, e),
  warn: (m: string, e?: unknown) => write("warn", m, e),
  error: (m: string, e?: unknown) => write("error", m, e),
};
