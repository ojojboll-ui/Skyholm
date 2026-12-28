shader_type spatial;
render_mode cull_back;

// The island's body: grass hanging over the rim, a band of dark soil, then
// layered rock that turns cooler and darker toward the underside.
// uv.x is the depth below the rim in meters.

#include "res://shaders/noise.gdshaderinc"
#include "res://shaders/paper_light.gdshaderinc"

varying vec3 wpos;
varying float rim_depth;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rim_depth = UV.x;
}

float rock_bump(vec3 p) {
	return fbm3(p * 1.6) * 0.18 + vnoise3(p * 6.0) * 0.03;
}

void fragment() {
	if (papered()) {
		vec3 fn = (INV_VIEW_MATRIX * vec4(facet_normal(VERTEX), 0.0)).xyz;
		// broad strata, each a tone of the earth ramp, cooler as it hangs deeper
		float strata = wpos.y * 0.85 + (fbm2(wpos.xz * 0.15) - 0.5) * 2.0;
		float pick = hash12(vec2(floor(strata), 3.1));
		vec3 rock = pick < 0.33 ? EARTH_2 : (pick < 0.66 ? mix(EARTH_2, EARTH_3, 0.6) : mix(EARTH_2, STONE_2, 0.55));
		rock = srgb(rock);
		rock = mix(rock, rock * srgb(vec3(0.7, 0.74, 0.9)), smoothstep(-2.0, -9.0, wpos.y));
		float wz = smoothstep(0.3, 0.7, abs(fn.z) / max(abs(fn.x) + abs(fn.z), 1e-4));
		float round_rim = wz > 0.5 ? wpos.x : wpos.z;
		// the soil band under the grass, its foot cut in a wavy line
		float depth_here = 0.45 + 0.35 * (vnoise2(vec2(round_rim * 0.8, 3.0)) - 0.5);
		float soil_amt = 1.0 - cut(depth_here, rim_depth);
		vec3 col = mix(rock, srgb(EARTH_1), soil_amt);
		// grass hanging over the rim in a row of teeth
		float teeth = vnoise2(vec2(round_rim * 9.0, 0.5)) * 0.7 + vnoise2(vec2(round_rim * 3.0, 2.5)) * 0.3;
		float reach = 0.05 + 0.2 * teeth * teeth * teeth;
		float hang = 1.0 - cut(reach, rim_depth);
		col = mix(col, grass_tint(wpos.xz) * 0.8, hang);
		// moss on the ledges
		float m = paper_moss(wpos, smoothstep(0.3, 0.8, fn.y) + (moss_field(wpos) - 0.5) * 0.6 - 0.1);
		col = mix(col, srgb(MOSS_P) * 0.85, m * (1.0 - soil_amt) * (1.0 - hang));
		// the overhang underneath sees little sky
		col *= mix(0.7, 1.0, smoothstep(-0.7, 0.3, fn.y));
		NORMAL = facet_normal(VERTEX);
		float snow = snow_on(fn.y, wpos);
		ALBEDO = weathered(col, snow, wpos);
		ROUGHNESS = weathered_rough(1.0, snow);
		SPECULAR = weathered_spec(0.1, snow);
	} else {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);

	float thickness = 0.8 + 0.7 * fbm2(wpos.xz * 0.12 + vec2(4.0, 2.0));
	float strata = wpos.y * thickness + fbm3(wpos * vec3(0.25, 0.6, 0.25)) * 2.2;
	float layer = floor(strata);
	float pick = hash12(vec2(layer, 3.1));
	vec3 rock_a = srgb(vec3(0.62, 0.52, 0.42));
	vec3 rock_b = srgb(vec3(0.50, 0.46, 0.44));
	vec3 rock_c = srgb(vec3(0.70, 0.60, 0.47));
	vec3 rock = pick < 0.33 ? rock_a : (pick < 0.66 ? rock_b : rock_c);
	rock *= 0.78 + 0.38 * fbm3(wpos * 2.0);
	float f = fract(strata);
	rock *= mix(0.62, 1.0, smoothstep(0.0, 0.07, f) * smoothstep(1.0, 0.93, f));
	// cooler and darker as it hangs deeper
	rock = mix(rock, rock * srgb(vec3(0.72, 0.76, 0.86)), smoothstep(-2.0, -8.0, wpos.y));

	// along the rim, for strands hanging straight down: x on faces turned
	// toward z, z on faces turned toward x, blended between
	float wz = smoothstep(0.3, 0.7, abs(wn.z) / max(abs(wn.x) + abs(wn.z), 1e-4));
	float round_rim = wz > 0.5 ? wpos.x : wpos.z;
	// the soil under the grass: a band of uneven depth, deeper in pockets,
	// crumbling into the rock in clods and pebbles rather than a line
	float wobble = fbm3(wpos * 3.0) - 0.5;
	float depth_here = 0.42 + 0.56 * (mix(fbm2(vec2(wpos.z * 0.9, 3.0)), fbm2(vec2(wpos.x * 0.9, 3.0)), wz) - 0.5);
	vec3 soil = srgb(vec3(0.32, 0.22, 0.15)) * (0.72 + 0.4 * fbm3(wpos * 5.0));
	float clods = vnoise3(wpos * vec3(7.0, 9.0, 7.0));
	float soil_amt = 1.0 - smoothstep(depth_here - 0.2, depth_here + 0.22, rim_depth + wobble * 0.3 + (clods - 0.5) * 0.18);
	// lighter clods in the soil, and the darker, damper soil toward its foot
	soil *= 0.9 + 0.3 * smoothstep(0.62, 0.8, vnoise3(wpos * vec3(11.0, 14.0, 11.0) + 5.0));
	soil *= mix(1.0, 0.75, smoothstep(depth_here * 0.4, depth_here, rim_depth));
	vec3 col = mix(rock, soil, soil_amt);
	// a few roots threading down through the soil
	float root_line = abs(vnoise2(vec2(round_rim * 6.0 + wpos.y * 0.8, 1.0)) - 0.5);
	col = mix(col, srgb(vec3(0.42, 0.3, 0.2)), (1.0 - smoothstep(0.0, 0.025, root_line)) * soil_amt * step(0.62, vnoise2(vec2(round_rim * 2.0, 7.0))) * 0.8);

	// grass spilling over the edge in strands of uneven length, darker in
	// under the lip where the sky does not reach
	float strands_x = vnoise2(vec2(wpos.x * 22.0, 0.5)) * 0.6 + vnoise2(vec2(wpos.x * 7.0, 2.5)) * 0.4;
	float strands_z = vnoise2(vec2(wpos.z * 22.0, 0.5)) * 0.6 + vnoise2(vec2(wpos.z * 7.0, 2.5)) * 0.4;
	float strands = mix(strands_z, strands_x, wz);
	float reach = 0.03 + 0.15 * strands * strands * strands;
	float hang = 1.0 - smoothstep(reach * 0.75, reach, rim_depth);
	vec3 grass_col = grass_tint(wpos.xz) * mix(0.75, 0.42, smoothstep(0.0, reach, rim_depth));
	grass_col *= 0.9 + 0.2 * vnoise2(vec2(round_rim * 40.0, wpos.y * 4.0));
	col = mix(col, grass_col, hang);
	// shade right under the grass lip
	col *= 1.0 - (1.0 - hang) * (1.0 - smoothstep(reach, reach + 0.14, rim_depth)) * 0.35;

	// moss settles on ledges
	float moss = smoothstep(0.25, 0.8, wn.y + (moss_field(wpos) - 0.5) * 0.9);
	col = mix(col, moss_tint(wpos) * 0.85, moss * 0.85 * (1.0 - soil_amt) * (1.0 - hang));

	float e = 0.03;
	float h0 = rock_bump(wpos);
	vec3 g = vec3(rock_bump(wpos + vec3(e, 0.0, 0.0)), rock_bump(wpos + vec3(0.0, e, 0.0)), rock_bump(wpos + vec3(0.0, 0.0, e))) - h0;
	g /= e;
	wn = normalize(wn - (g - wn * dot(g, wn)) * 0.8);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	// the overhang underneath sees little sky
	col *= mix(0.6, 1.0, smoothstep(-0.7, 0.3, wn.y));
	float snow = snow_on(wn.y, wpos);
	ALBEDO = weathered(col * 0.88, snow, wpos);
	ROUGHNESS = weathered_rough(0.92, snow);
	SPECULAR = weathered_spec(0.25, snow);
	}
	EMISSION += paper_ambient(ALBEDO, NORMAL, INV_VIEW_MATRIX);
}
