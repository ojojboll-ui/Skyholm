shader_type spatial;
render_mode cull_back, unshaded, shadows_disabled;

// Cotton-ball clouds: each puff is a sphere pushed in and out by noise so it
// reads as cauliflower rather than a ball, lit with soft wrap lighting, a
// shaded underside and a faint glow of their own. The weather script tints
// them for the hour (peach at dusk, silver-blue at night) and greys them
// for rain.
//
// Papercraft: no lighting of their own, two tones of cut paper, the lit
// colour above and the shade below.

#include "res://shaders/noise.gdshaderinc"

uniform vec3 lit_color : source_color = vec3(0.95, 0.95, 0.96);
uniform vec3 shade_color : source_color = vec3(0.70, 0.76, 0.88);
uniform vec3 glow : source_color = vec3(0.05, 0.055, 0.07);

varying vec3 wnormal;
varying vec3 wpos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// one sphere of radius 1 for every puff, scaled to its size: the bumps
	// are divided by that (INSTANCE_CUSTOM.x), so they keep their size
	float r = INSTANCE_CUSTOM.x > 0.0 ? INSTANCE_CUSTOM.x : 1.0;
	VERTEX += NORMAL * (fbm3(wp * 0.9 + vec3(0.0, TIME * 0.03, 0.0)) - 0.5) * 0.7 / r;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (papered()) {
		// each facet one of three tones: lit from above and the sun side,
		// half, and the shade colour underneath
		vec3 fn = normalize(cross(dFdx(wpos), dFdy(wpos)));
		if (dot(fn, wpos - CAMERA_POSITION_WORLD) > 0.0) { fn = -fn; }
		float k = dot(fn, normalize(vec3(0.6, 0.55, 0.45)));
		vec3 half_c = mix(lit_color, shade_color, 0.45);
		vec3 deep_c = mix(shade_color, shade_color * shade_color, 0.35);
		vec3 c = mix(deep_c, half_c, step(0.15, k));
		c = mix(c, lit_color, step(0.62, k));
		ALBEDO = c * 1.3;
	} else {
		float under = 1.0 - cut(-0.25, wnormal.y);
		ALBEDO = mix(lit_color, mix(lit_color, shade_color, 0.75), under) * 1.3;
	}
}
