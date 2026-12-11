// RuneCraft VFX Uber Particle Shader Body (GL Compatibility & Forward+ safe).
// Supports the full Gatekeeper GL_DissolveParticle* family:
//   - Simple / Advanced: main mask x scrolling dissolve noise, secondary mask, UV distortion
//   - Motion-Vector Flipbook (#define UBER_MV): Flame12_Mask + Flame12_Vel flow-interpolated flames
//   - Random-Frame Flipbook (#define UBER_FB): per-particle / per-tick random atlas frames (lightning/sparks)
//   - Depth Fade (#define UBER_DEPTH): soft intersection with ground/world depth
//   - Vertex Offset Noise: normal displacement on 3D shells (e.g. VFXSphereICO_02 + NoiseICO2_02)
//   - Fresnel Rim Mask: volumetric silhouette boost on 3D spheres/rings/funnels
//   - Additive HDR final_power & Alpha-Blend contrast backing (#define UBER_APB)
//   - Mode 0: mesh particles / pooled 3D shells / GPUParticles3D
//   - Mode 1: stateless GPU MultiMesh ring-buffer (vfx_batch.gd UberBatch: vel/acc/drag/stretch/life)
#ifdef UBER_APB
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#else
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#endif

// Textures
uniform sampler2D main_mask : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D dissolve_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D ramp : source_color, filter_linear, repeat_disable;
uniform sampler2D secondary_mask : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform sampler2D offset_noise : hint_default_white, filter_linear, repeat_enable;
#ifdef UBER_MV
uniform sampler2D mv_velocity : hint_default_white, filter_linear, repeat_disable;
#endif
#ifdef UBER_DEPTH
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
#endif

// Simulation clock (driven by kit.time — never wall-clock TIME, so pause & 3x stay exact)
uniform float vfx_time = 0.0;

// Particle source & billboard controls
// particle_mode: 0 = mesh/standard (progress or INSTANCE_CUSTOM.y), 1 = MultiMesh ring-buffer (vel/acc/life),
//                2 = pooled MultiMesh 3D uber_mesh batch (full 32-bit Transform3D columns, zero per-frame CPU anim)
uniform int particle_mode = 0;
uniform bool use_instance_custom = false;
// billboard_mode: 0 = mesh orientation, 1 = camera billboard, 2 = velocity-stretched billboard (mode 1), 3 = Y-axis upright billboard
uniform int billboard_mode = 0;
uniform float size_mult = 1.0;

// Batched 3D mesh-particle animation uniforms (particle_mode == 2, constant per recipe/material)
// bm_scale_curve: (start_sc, end_sc, height, end_height)
// bm_rot_params: (scale_z, tilt, end_tilt, spin)
// bm_motion_params: (rise, ease_mode [0=lin,1=out,2=in], fade_start, orbit_speed)
// bm_motion_mode: 0 = stationary (+rise), 1 = linear/parabolic arc, 2 = orbit (+rise)
uniform vec4 bm_scale_curve = vec4(0.35, 1.0, 1.0, 1.0);
uniform vec4 bm_rot_params = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 bm_motion_params = vec4(0.0, 1.0, 0.72, 0.0);
uniform int bm_motion_mode = 0;
uniform float bm_ramp_shift = 0.0;

// Colour & HDR
uniform vec4 final_color : source_color = vec4(1.0);
uniform float final_power : hint_range(0.0, 12.0) = 2.0;
uniform float opacity_power : hint_range(0.0, 4.0) = 1.0;
uniform bool keep_hue = true;
uniform float mask_gain : hint_range(0.1, 4.0) = 1.0;

// Channel masks (default R channel)
uniform vec4 main_channel = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 noise_channel = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 secondary_channel = vec4(1.0, 0.0, 0.0, 0.0);
uniform bool use_secondary_mask = false;

// UV scale, scroll & noise-driven UV distortion
uniform vec2 main_uv_scale = vec2(1.0, 1.0);
uniform vec2 main_scroll = vec2(0.0, 0.0);
uniform vec2 noise_scale = vec2(1.0, 1.0);
uniform vec2 noise_scroll = vec2(0.0, -0.35);
uniform float uv_distort_strength : hint_range(0.0, 0.5) = 0.0;

// Dissolve
uniform float dissolve_amount : hint_range(0.0, 2.0) = 1.0;
uniform float dissolve_exp : hint_range(0.2, 4.0) = 1.0;
uniform float dissolve_softness : hint_range(0.005, 0.5) = 0.08;
uniform float dissolve_noise_weight : hint_range(0.0, 1.0) = 0.85;
uniform bool dissolve_reversed = false;
uniform float edge_glow : hint_range(0.0, 3.0) = 0.35;
uniform bool loop_life = false;

// Vertex offset noise (3D shell displacement along NORMAL, e.g. VFXSphereICO_02 + NoiseICO2_02)
uniform float vertex_offset_power : hint_range(0.0, 1.0) = 0.0;
uniform vec2 offset_scale = vec2(1.0, 1.0);
uniform vec2 offset_scroll = vec2(0.0, -0.35);

// Fresnel / rim emphasis for volumetric 3D shells
uniform float rim_mask_exp : hint_range(0.2, 8.0) = 2.0;
uniform float rim_mask_strength : hint_range(0.0, 2.0) = 0.0;
uniform bool rim_invert = false;

// 1D Ramp mapping
uniform float ramp_offset : hint_range(-1.0, 1.0) = 0.0;
uniform float ramp_offset_exp : hint_range(0.2, 4.0) = 1.0;
uniform float ramp_age_shift : hint_range(-1.0, 1.0) = 0.35;
uniform bool ramp_affected_by_dynamics = true;
uniform float toon_band_sharpness : hint_range(0.0, 1.0) = 0.35;

// Flipbook (cols x rows; set > 1 to enable)
uniform float flipbook_cols : hint_range(1.0, 16.0) = 1.0;
uniform float flipbook_rows : hint_range(1.0, 16.0) = 1.0;
uniform float flipbook_fps : hint_range(0.0, 60.0) = 0.0;
uniform bool flipbook_random_frame = false;

#ifdef UBER_MV
// Motion-vector flipbook controls (Gatekeeper GL_DissolveParticleMV)
uniform float mv_distortion : hint_range(0.0, 2.0) = 0.25;
uniform bool mv_srgb_decode = true;
uniform bool mv_flip_y = false;
#endif

// Depth fade (soft particles; 0.0 disables)
uniform float depth_fade_distance : hint_range(0.0, 4.0) = 0.0;
uniform bool depth_fade_flip = false;

// Per-node instance uniforms (<= 4 floats; GL Compatibility safe)
instance uniform float progress = 0.0;
instance uniform float fade = 1.0;
instance uniform float seed_offset = 0.0;
instance uniform float ramp_shift = 0.0;

varying float v_age;
varying float v_seed;
varying float v_ramp_dyn;
varying float v_fade;
varying float v_power;
varying vec4 v_col;

vec3 uber_keep_hue(vec3 c) {
	float m = max(max(c.r, c.g), c.b);
	return m > 1.0 ? mix(c / m, c, 0.22) : c;
}

vec2 uber_rot(vec2 p, float a) {
	float ca = cos(a);
	float sa = sin(a);
	return vec2(ca * p.x - sa * p.y, sa * p.x + ca * p.y);
}

float uber_hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void vertex() {
	v_col = COLOR;
	v_fade = fade;
	v_power = 1.0;
	if (particle_mode == 1) {
		// Stateless GPU MultiMesh ring-buffer particle:
		// MODEL_MATRIX[1].xyz stores full-precision birth time, vertical acceleration and power.
		// INSTANCE_CUSTOM.yzw are short-lived parameters that fit Compatibility's half floats.
		vec4 cu = INSTANCE_CUSTOM;
		float life = max(cu.y, 1e-4);
		float t_alive = vfx_time - MODEL_MATRIX[1].x;
		float k = t_alive / life;
		v_age = clamp(k, 0.0, 1.0);
		v_seed = fract(cu.w);
		v_ramp_dyn = 0.0;
		v_power = MODEL_MATRIX[1].z;
		if (k < 0.0 || k > 1.0 || cu.z <= 0.0) {
			VERTEX = vec3(0.0);
			MODELVIEW_MATRIX = VIEW_MATRIX;
			v_fade = 0.0;
		} else {
			vec3 vel = MODEL_MATRIX[0].xyz;
			vec3 acc = vec3(0.0, MODEL_MATRIX[1].y, 0.0);
			vec3 prm = MODEL_MATRIX[2].xyz;
			vec3 org = MODEL_MATRIX[3].xyz;
			float drag = prm.x;
			float stretch = prm.y;
			float end_ratio = prm.z;
			float decay = exp(-drag * t_alive);
			vec3 world_pos = org + (drag > 1e-3 ? vel * (1.0 - decay) / drag : vel * t_alive) + 0.5 * acc * t_alive * t_alive;
			vec3 cur_vel = vel * decay + acc * t_alive;
			float grow = smoothstep(0.0, 0.1, v_age);
			float sz = cu.z * size_mult * mix(1.0, end_ratio, v_age) * mix(0.4, 1.0, grow);

			vec3 cam_right = INV_VIEW_MATRIX[0].xyz;
			vec3 cam_up = INV_VIEW_MATRIX[1].xyz;
			vec2 corner = VERTEX.xy; // QuadMesh 1x1 (-0.5..0.5)
			vec3 world_off;
			if (billboard_mode == 2) {
				vec2 sv = (mat3(VIEW_MATRIX) * cur_vel).xy;
				float sl = length(sv);
				if (sl > 1e-3) {
					vec2 d2 = sv / sl;
					vec2 n2 = vec2(-d2.y, d2.x);
					vec3 dir_w = cam_right * d2.x + cam_up * d2.y;
					vec3 nrm_w = cam_right * n2.x + cam_up * n2.y;
					float len = sz * (1.0 + stretch) + sl * 0.04 * max(stretch, 0.25);
					world_off = dir_w * (corner.y * len) + nrm_w * (corner.x * sz * 0.55);
				} else {
					world_off = (cam_right * corner.x + cam_up * corner.y) * sz;
				}
			} else {
				vec2 rc = uber_rot(corner, v_seed * 6.283185 + t_alive * 0.6 * (v_seed > 0.5 ? 1.0 : -1.0));
				world_off = (cam_right * rc.x + cam_up * rc.y) * sz;
			}
			VERTEX = world_pos + world_off;
			MODELVIEW_MATRIX = VIEW_MATRIX;
			v_fade = 1.0;
		}
	} else if (particle_mode == 2) {
		// Pooled MultiMesh 3D uber_mesh batch (GL Compatibility 32-bit Transform3D columns only):
		//   MODEL_MATRIX[0].xyz = move_end (mode 1) or (orbit_r, orbit_angle, 0.0) (mode 2)
		//   MODEL_MATRIX[1].xyz = (t0, life, size)
		//   MODEL_MATRIX[2].xyz = (yaw0, arc_h, seed)
		//   MODEL_MATRIX[3].xyz = start_pos / orbit_center
		float t0 = MODEL_MATRIX[1].x;
		float life = MODEL_MATRIX[1].y;
		float ci_size = MODEL_MATRIX[1].z;
		float age = vfx_time - t0;
		if (life <= 0.0 || age < 0.0 || age >= life || ci_size <= 0.0) {
			VERTEX = vec3(0.0);
			MODELVIEW_MATRIX = mat4(
				vec4(0.0, 0.0, 0.0, 0.0),
				vec4(0.0, 0.0, 0.0, 0.0),
				vec4(0.0, 0.0, 0.0, 0.0),
				vec4(0.0, 0.0, 10.0, 1.0)
			);
			v_age = 0.0;
			v_seed = 0.0;
			v_ramp_dyn = 0.0;
			v_fade = 0.0;
		} else {
			float k = clamp(age / life, 0.0, 1.0);
			v_age = k;
			v_seed = MODEL_MATRIX[2].z;
			v_ramp_dyn = bm_ramp_shift;
			v_fade = 1.0 - smoothstep(bm_motion_params.z, 1.0, k);

			float em = bm_motion_params.y;
			float ek = (em > 0.5 && em < 1.5)
				? (1.0 - pow(max(1.0 - k, 0.00001), 2.5))
				: ((em >= 1.5) ? (k * k) : k);

			float sc = max(ci_size * mix(bm_scale_curve.x, bm_scale_curve.y, ek), 0.001);
			float cur_h = mix(bm_scale_curve.z, bm_scale_curve.w, ek);
			vec3 scl = vec3(sc, max(sc * cur_h, 0.001), max(sc * bm_rot_params.x, 0.001));

			vec3 start_pos = MODEL_MATRIX[3].xyz;
			vec3 world_pos = start_pos;
			if (bm_motion_mode == 2) {
				float oa = MODEL_MATRIX[0].y + bm_motion_params.w * age;
				float orad = MODEL_MATRIX[0].x;
				world_pos = vec3(start_pos.x + cos(oa) * orad, start_pos.y + bm_motion_params.x * age, start_pos.z + sin(oa) * orad);
			} else if (bm_motion_mode == 1) {
				float mk = (em >= 1.5) ? (k * k) : k;
				world_pos = mix(start_pos, MODEL_MATRIX[0].xyz, mk);
				float ah = MODEL_MATRIX[2].y;
				if (ah != 0.0) {
					world_pos.y += sin(k * 3.14159265) * ah;
				}
			} else if (bm_motion_params.x != 0.0) {
				world_pos.y += bm_motion_params.x * age;
			}

			if (vertex_offset_power > 0.0001) {
				vec2 o_uv = UV * offset_scale + offset_scroll * vfx_time + vec2(v_seed * 0.73, v_seed * 1.19);
				float disp = textureLod(offset_noise, o_uv, 0.0).r * 2.0 - 1.0;
				float amp = loop_life ? 1.0 : (0.35 + 0.65 * sin(v_age * 3.14159265));
				VERTEX += NORMAL * (disp * vertex_offset_power * amp);
			}

			if (billboard_mode == 1) {
				MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
					INV_VIEW_MATRIX[0] * scl.x,
					INV_VIEW_MATRIX[1] * scl.y,
					INV_VIEW_MATRIX[2] * scl.z,
					vec4(world_pos, 1.0)
				);
				MODELVIEW_NORMAL_MATRIX = mat3(
					vec3(1.0 / scl.x, 0.0, 0.0),
					vec3(0.0, 1.0 / scl.y, 0.0),
					vec3(0.0, 0.0, 1.0 / scl.z)
				);
			} else if (billboard_mode == 3) {
				vec3 cam_r = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
				vec3 up_w = vec3(0.0, 1.0, 0.0);
				vec3 fwd_w = normalize(cross(cam_r, up_w));
				MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
					vec4(cam_r * scl.x, 0.0),
					vec4(up_w * scl.y, 0.0),
					vec4(fwd_w * scl.z, 0.0),
					vec4(world_pos, 1.0)
				);
				MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX) * mat3(
					cam_r / scl.x,
					up_w / scl.y,
					fwd_w / scl.z
				);
			} else {
				float cur_tilt = mix(bm_rot_params.y, bm_rot_params.z, ek);
				float cur_yaw = MODEL_MATRIX[2].x + bm_rot_params.w * age;
				float cx = cos(cur_tilt);
				float sx = sin(cur_tilt);
				float cy = cos(cur_yaw);
				float sy = sin(cur_yaw);
				vec3 c0 = vec3(cy, 0.0, -sy);
				vec3 c1 = vec3(sy * sx, cx, cy * sx);
				vec3 c2 = vec3(sy * cx, -sx, cy * cx);
				MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
					vec4(c0 * scl.x, 0.0),
					vec4(c1 * scl.y, 0.0),
					vec4(c2 * scl.z, 0.0),
					vec4(world_pos, 1.0)
				);
				MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX) * mat3(
					c0 / scl.x,
					c1 / scl.y,
					c2 / scl.z
				);
			}
		}
	} else {
		// Mesh-particle or GPUParticles3D mode
		if (use_instance_custom) {
			v_age = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
			v_seed = INSTANCE_CUSTOM.x;
			v_ramp_dyn = INSTANCE_CUSTOM.z;
			v_fade = 1.0;
		} else {
			v_age = clamp(progress, 0.0, 1.0);
			v_seed = seed_offset;
			v_ramp_dyn = ramp_shift;
			v_fade = fade;
		}
		if (vertex_offset_power > 0.0001) {
			vec2 o_uv = UV * offset_scale + offset_scroll * vfx_time + vec2(v_seed * 0.73, v_seed * 1.19);
			float disp = textureLod(offset_noise, o_uv, 0.0).r * 2.0 - 1.0;
			float amp = loop_life ? 1.0 : (0.35 + 0.65 * sin(v_age * 3.14159265));
			VERTEX += NORMAL * (disp * vertex_offset_power * amp);
		}
		if (billboard_mode == 1) {
			vec3 sx = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
			MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
				INV_VIEW_MATRIX[0] * sx.x,
				INV_VIEW_MATRIX[1] * sx.y,
				INV_VIEW_MATRIX[2] * sx.z,
				MODEL_MATRIX[3]
			);
		} else if (billboard_mode == 3) {
			// Y-axis upright billboard: flame tongues stand tall vertically while facing the camera horizontally.
			vec3 sx = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
			vec3 cam_r = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
			vec3 up_w = vec3(0.0, 1.0, 0.0);
			vec3 fwd_w = normalize(cross(cam_r, up_w));
			MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
				vec4(cam_r * sx.x, 0.0),
				vec4(up_w * sx.y, 0.0),
				vec4(fwd_w * sx.z, 0.0),
				MODEL_MATRIX[3]
			);
		}
	}
}

void fragment() {
	if (v_fade <= 0.001) {
		discard;
	}

	vec2 n_uv = UV * noise_scale + noise_scroll * vfx_time + vec2(v_seed * 1.37, v_seed * 2.13);
	float n = dot(texture(dissolve_noise, n_uv), noise_channel);

	// Optional noise-driven UV distortion (Gatekeeper GL_DissolveParticleAdvanced / FlipBook)
	vec2 uv_distort = vec2(0.0);
	if (uv_distort_strength > 0.0001) {
		float n2 = dot(texture(dissolve_noise, n_uv * 1.31 + vec2(0.41, 0.73)).rgba, noise_channel);
		uv_distort = (vec2(n, n2) * 2.0 - 1.0) * uv_distort_strength;
	}

	// Main mask sampling: Motion-Vector Flipbook (UBER_MV), Random-Frame Flipbook (UBER_FB), or Standard
	vec2 base_uv = UV * main_uv_scale + main_scroll * vfx_time + uv_distort;
	float total_frames = max(flipbook_cols * flipbook_rows, 1.0);
	float mask = 1.0;

#ifdef UBER_MV
	// Gatekeeper GL_DissolveParticleMV: smoothly morph between adjacent atlas frames using RG motion vectors.
	float f_cont = (flipbook_fps > 0.0)
		? mod(vfx_time * flipbook_fps + v_seed * total_frames, total_frames)
		: clamp(v_age, 0.0, 0.9999) * max(total_frames - 1.0, 1.0);
	float f0 = floor(f_cont);
	float f1 = mod(f0 + 1.0, total_frames);
	float f_blend = fract(f_cont);
	vec2 cell_size = vec2(1.0 / flipbook_cols, 1.0 / flipbook_rows);
	vec2 cell_uv = clamp(base_uv, vec2(0.005), vec2(0.995));
	vec2 org0 = vec2(mod(f0, flipbook_cols), floor(f0 / flipbook_cols));
	vec2 org1 = vec2(mod(f1, flipbook_cols), floor(f1 / flipbook_cols));
	vec2 uv0 = (org0 + cell_uv) * cell_size;
	vec2 uv1 = (org1 + cell_uv) * cell_size;
	vec2 raw_v0 = texture(mv_velocity, uv0).rg;
	vec2 raw_v1 = texture(mv_velocity, uv1).rg;
	vec2 lin_v0 = mv_srgb_decode ? pow(max(raw_v0, vec2(0.0)), vec2(2.2)) : raw_v0;
	vec2 lin_v1 = mv_srgb_decode ? pow(max(raw_v1, vec2(0.0)), vec2(2.2)) : raw_v1;
	vec2 vel0 = (lin_v0 * 2.0 - 1.0) * mv_distortion;
	vec2 vel1 = (lin_v1 * 2.0 - 1.0) * mv_distortion;
	if (mv_flip_y) {
		vel0.y = -vel0.y;
		vel1.y = -vel1.y;
	}
	vec2 w_uv0 = (org0 + clamp(cell_uv - vel0 * f_blend, vec2(0.004), vec2(0.996))) * cell_size;
	vec2 w_uv1 = (org1 + clamp(cell_uv + vel1 * (1.0 - f_blend), vec2(0.004), vec2(0.996))) * cell_size;
	float m0 = dot(texture(main_mask, w_uv0), main_channel);
	float m1 = dot(texture(main_mask, w_uv1), main_channel);
	mask = clamp(mix(m0, m1, f_blend) * mask_gain, 0.0, 1.0);
#elif defined(UBER_FB)
	// Gatekeeper GL_DissolveParticleFlipBook: per-instance / per-step random atlas frame (lightning, sparks).
	float f_idx = 0.0;
	if (total_frames > 1.5) {
		if (flipbook_fps > 0.0) {
			float step_i = floor(vfx_time * flipbook_fps);
			f_idx = flipbook_random_frame
				? floor(uber_hash11(step_i * 17.31 + v_seed * 97.13) * total_frames)
				: floor(mod(step_i + v_seed * total_frames, total_frames));
		} else {
			f_idx = floor(uber_hash11(v_seed * 131.7 + floor(v_age * 4.0) * 19.3) * total_frames);
		}
		f_idx = clamp(f_idx, 0.0, total_frames - 1.0);
		float col_i = mod(f_idx, flipbook_cols);
		float row_i = floor(f_idx / flipbook_cols);
		vec2 cell_uv = clamp(base_uv, vec2(0.004), vec2(0.996));
		base_uv = (vec2(col_i, row_i) + cell_uv) / vec2(flipbook_cols, flipbook_rows);
	}
	mask = clamp(dot(texture(main_mask, base_uv), main_channel) * mask_gain, 0.0, 1.0);
#else
	if (total_frames > 1.5) {
		float f_idx = 0.0;
		if (flipbook_fps > 0.0) {
			f_idx = floor(mod(vfx_time * flipbook_fps + (flipbook_random_frame ? v_seed * total_frames : 0.0), total_frames));
		} else if (flipbook_random_frame) {
			f_idx = floor(mod(v_seed * total_frames + v_age * total_frames, total_frames));
		} else {
			f_idx = min(floor(v_age * total_frames), total_frames - 1.0);
		}
		float col_i = mod(f_idx, flipbook_cols);
		float row_i = floor(f_idx / flipbook_cols);
		vec2 cell_uv = (abs(main_scroll.x) + abs(main_scroll.y) > 1e-4)
			? clamp(fract(base_uv), vec2(0.004), vec2(0.996))
			: clamp(base_uv, vec2(0.004), vec2(0.996));
		base_uv = (vec2(col_i, row_i) + cell_uv) / vec2(flipbook_cols, flipbook_rows);
	}
	mask = clamp(dot(texture(main_mask, base_uv), main_channel) * mask_gain, 0.0, 1.0);
#endif

	if (use_secondary_mask) {
		mask *= dot(texture(secondary_mask, clamp(UV, vec2(0.002), vec2(0.998))), secondary_channel);
	}

	float v = mask * mix(1.0, n, dissolve_noise_weight);

	// Optional Fresnel rim weighting for 3D shells (VFXSphereICO_02, VFXRing_01, funnels)
	if (rim_mask_strength > 0.001) {
		float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
		float rim = pow(clamp(rim_invert ? ndv : (1.0 - ndv), 0.0, 1.0), rim_mask_exp);
		v *= mix(1.0, 0.25 + 1.15 * rim, clamp(rim_mask_strength, 0.0, 1.0));
	}

	// Lifetime-driven dissolve threshold (loop_life keeps constant dissolve threshold)
	float t_dis = loop_life ? 0.22 : (dissolve_reversed ? (1.0 - v_age) : v_age);
	float th = pow(clamp(t_dis, 0.0, 1.0), dissolve_exp) * dissolve_amount;
	float soft = max(dissolve_softness, fwidth(v) * 0.75);
	float alpha = smoothstep(th, th + soft, v);

	// Crisp toon step accent along dissolve edge
	float frontier = smoothstep(th, th + soft * 2.2, v) * (1.0 - smoothstep(th + soft * 1.4, th + soft * 4.0, v));

	// Compile only depth-enabled materials into the scene depth-reading path.
#ifdef UBER_DEPTH
	if (depth_fade_distance > 0.0001) {
		float raw_depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
		vec4 ndc = CLIP_SPACE_FAR < 0.0
			? vec4(vec3(SCREEN_UV, raw_depth) * 2.0 - 1.0, 1.0)
			: vec4(SCREEN_UV * 2.0 - 1.0, raw_depth, 1.0);
		vec4 scene_view = INV_PROJECTION_MATRIX * ndc;
		float inv_w = (scene_view.w >= 0.0 ? 1.0 : -1.0) / max(abs(scene_view.w), 1e-5);
		scene_view.xyz *= inv_w;
		float depth_df = clamp((VERTEX.z - scene_view.z) / max(depth_fade_distance, 0.001), 0.0, 1.0);
		alpha *= depth_fade_flip ? (1.0 - depth_df) : depth_df;
	}
#endif

	// 1D Colour Ramp lookup driven by combined mask*noise + lifetime + dynamics
	float dyn_off = ramp_affected_by_dynamics ? (v_ramp_dyn - (loop_life ? 0.0 : v_age) * ramp_age_shift) : 0.0;
	float r_u = pow(clamp(v, 0.0, 1.0), ramp_offset_exp) + ramp_offset + dyn_off + frontier * edge_glow * 0.25;
	if (toon_band_sharpness > 0.01) {
		float bands = 4.0;
		float q = (floor(clamp(r_u, 0.0, 0.999) * bands) + 0.5) / bands;
		r_u = mix(r_u, q, toon_band_sharpness);
	}
	vec3 ramp_col = texture(ramp, vec2(clamp(r_u, 0.01, 0.99), 0.5)).rgb;

	// Edge life envelope to prevent hard pop at spawn/expiry (disabled in loop_life)
	float life_env = loop_life ? 1.0 : (smoothstep(0.0, 0.06, v_age + 0.02) * (1.0 - smoothstep(0.86, 1.0, v_age)));
	float final_alpha = clamp(alpha * life_env * final_color.a * v_col.a * v_fade * opacity_power, 0.0, 1.0);

#ifdef UBER_APB
	// Alpha-blend contrast variant: dark/saturated backing readable on bright ground
	vec3 col = ramp_col * final_color.rgb * v_col.rgb * final_power;
	ALBEDO = col;
	ALPHA = final_alpha;
#else
	// Additive intensity is independent of the opacity/lifetime envelope.
	vec3 col = ramp_col * final_color.rgb * v_col.rgb * (final_power * v_power + frontier * edge_glow);
	if (keep_hue) {
		col = uber_keep_hue(col);
	}
	ALBEDO = col;
	ALPHA = final_alpha;
#endif
}
