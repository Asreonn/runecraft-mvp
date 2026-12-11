// Voxel tower build timing (Claude 2026-11-26, user: "kule inşa animasyonu istiyorum, voxel by voxel"; quality pass
// 2026-11-27 contract §3: "çok daha büyük küpler" — 6³-voxel macro blocks instead of 2³ "snow").
// Shared by shaders/tower_body.gdshader (the real model reveals each block when it lands) and
// shaders/vfx/voxel_build.gdshader (the falling blocks): both hash the SAME integer block cell, so a block vanishes
// on the frame its cells appear on the model. Keep VB_* in sync with scripts/vfx/voxel_build.gd UNIT / DURATION.
const float VB_VOXEL = 0.04;   // model units per voxel (production/specs/voxel_scale.json)
const float VB_UNIT = 6.0;     // voxels per macro block edge (a block is ~15-20 px at game zoom: readable, not noise)
const float VB_FALL = 0.26;    // s a block falls before it lands
const float VB_SPAN = 0.92;    // s from the bottom layer to the top layer (base → body → top)
const float VB_JIT = 0.12;     // s random spread inside a layer (lively, not a scanline)
const float VB_RUNE = 0.10;    // s after the top layer: the rune (GLOW) blocks settle into the socket last
const float VB_DROP = 0.95;    // model units a block falls

float vb_hash(vec3 c) {
	return fract(sin(dot(c, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

// the block (VB_UNIT³ voxels) holding the voxel behind a face at mesh-space point `p` with mesh normal `n`
vec3 vb_brick(vec3 p, vec3 n) {
	return floor(floor(p / VB_VOXEL - n * 0.5) / VB_UNIT);
}

// landing time of a block: `layer` = its centre height in voxels in the tower's model space, `layers` = model height
float vb_land(vec3 cell, float layer, float layers) {
	return VB_FALL + clamp(layer / max(layers, 1.0), 0.0, 1.0) * VB_SPAN + vb_hash(cell) * VB_JIT;
}

// landing time of a rune (GLOW) block: after every stone block
float vb_land_rune(vec3 cell) {
	return VB_FALL + VB_SPAN + VB_JIT + VB_RUNE + vb_hash(cell) * 0.06;
}
