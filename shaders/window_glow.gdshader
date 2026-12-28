shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Light in the windows and the door lanterns. By day a window is dark glass
// with a little of the sky in it; as the light goes (lamps, a global the
// weather sets, 0 by day to 1 at night) the panes fill with warm candle
// light, bright enough past the glow threshold to bloom, crossed by the dark
// wood of the glazing bars. colour.r: a random per window (some burn
// brighter, a few flicker); colour.g 1: a lantern's glass, no bars.

#include "res://shaders/noise.gdshaderinc"

global uniform float lamps;

void fragment() {
	float rnd = COLOR.r;
	bool lantern = COLOR.g > 0.5;
	float warm = mix(0.75, 1.25, fract(rnd * 7.13));
	float flick = 1.0 + (step(0.8, rnd) * 0.18 + 0.05) * (vnoise2(vec2(TIME * 3.0, rnd * 40.0)) - 0.5);
	// the glazing bars: one upright, one across at the spring, in cut paper
	float bars = 0.0;
	if (!lantern) {
		float bw = 0.06;
		bars = max(1.0 - cut(bw, abs(UV.x - 0.5)), 1.0 - cut(bw * 0.8, abs(UV.y - 0.55)));
		bars = max(bars, 1.0 - cut(0.05, min(UV.x, 1.0 - UV.x)));
	}
	vec3 day = srgb(vec3(0.12, 0.13, 0.16)) + srgb(vec3(0.25, 0.3, 0.4)) * UV.y * 0.4;
	// brighter low in the pane, as if the lamp stood on the sill
	vec3 candle = srgb(vec3(1.0, 0.6, 0.24)) * mix(1.25, 0.85, UV.y);
	float on = smoothstep(0.0, 1.0, lamps) * (lantern ? 1.0 : step(0.06, fract(rnd * 3.7)));
	vec3 lit = candle * (lantern ? 2.0 : 2.6) * warm * flick;
	vec3 c = mix(day, lit, on);
	ALBEDO = mix(c, srgb(vec3(0.16, 0.11, 0.08)), bars);
}
