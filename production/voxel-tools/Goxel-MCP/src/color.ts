// Color parsing / packing helpers. Colors are stored packed as 0xRRGGBBAA (uint32).

export type RGBA = [number, number, number, number];

const NAMED: Record<string, string> = {
  black: "#000000", white: "#ffffff", red: "#d01010", darkred: "#7a0a0a",
  green: "#20a020", darkgreen: "#0b5d1e", blue: "#2050d0", darkblue: "#0b1f6b",
  lightblue: "#8ec5ff", yellow: "#ffd200", orange: "#ff7a00", amber: "#ffb000",
  purple: "#7a2fbf", pink: "#ff6fb0", brown: "#6b3e1f", gray: "#808080",
  grey: "#808080", darkgray: "#3a3a3a", darkgrey: "#3a3a3a", lightgray: "#c8c8c8",
  lightgrey: "#c8c8c8", silver: "#c0c0c8", chrome: "#d8dce0", gold: "#d4af37",
  cyan: "#00c8e0", magenta: "#e000c8", glass: "#1a2230", tinted: "#141a24",
};

export const NAMED_COLORS = Object.keys(NAMED);

export type ColorInput = string | number[];

export function parseColor(input: ColorInput): RGBA {
  if (Array.isArray(input)) {
    if (input.length !== 3 && input.length !== 4) {
      throw new Error(`Invalid color ${JSON.stringify(input)}: use [r,g,b] or [r,g,b,a] (0-255).`);
    }
    const out = input.map((v) => {
      if (!Number.isFinite(v) || v < 0 || v > 255) {
        throw new Error(`Color component out of 0-255 in ${JSON.stringify(input)}.`);
      }
      return Math.round(v);
    });
    if (out.length === 3) out.push(255);
    return out as RGBA;
  }
  let s = input.trim().toLowerCase();
  if (NAMED[s]) s = NAMED[s];
  const m = /^#?([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$/.exec(s);
  if (!m) {
    throw new Error(
      `Invalid color "${input}". Use "#rrggbb", "#rrggbbaa", [r,g,b(,a)] or a name: ${NAMED_COLORS.join(", ")}.`,
    );
  }
  let hex = m[1];
  if (hex.length === 3) hex = hex.split("").map((c) => c + c).join("");
  if (hex.length === 6) hex += "ff";
  return [0, 2, 4, 6].map((i) => parseInt(hex.slice(i, i + 2), 16)) as RGBA;
}

export function pack(c: RGBA): number {
  return ((c[0] << 24) | (c[1] << 16) | (c[2] << 8) | c[3]) >>> 0;
}

export function unpack(v: number): RGBA {
  return [(v >>> 24) & 255, (v >>> 16) & 255, (v >>> 8) & 255, v & 255];
}

export function toHex(v: number): string {
  return "#" + (v >>> 0).toString(16).padStart(8, "0");
}

/** Manhattan RGB distance between two packed colors. */
export function colorDistance(a: number, b: number): number {
  const x = unpack(a);
  const y = unpack(b);
  return Math.abs(x[0] - y[0]) + Math.abs(x[1] - y[1]) + Math.abs(x[2] - y[2]);
}
