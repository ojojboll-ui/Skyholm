shader_type spatial;
render_mode cull_back, world_vertex_coords;

// Papercraft tree crowns (tree_builder.gd, _lump_mesh): a few faceted lumps
// of folded paper instead of thousands of leaf cards. Each lump is one green,
// darker the lower it sits in the crown (colour r, in three steps) and a
// little different from its neighbours (colour g); the faces take the three
// paper tones from the light. The whole crown leans and sways with the wind,
// the top lumps most.

#include "res://shaders/noise.gdshaderinc"
#include "res://shaders/paper_light.gdshaderinc"

THING_UNIFORM vec3 leaf_color = vec3(0.46, 0.66, 0.20);

varying float outer;
varying float rnd;
varying vec3 wpos;

void vertex() {
	outer = COLOR.r;
	rnd = COLOR.g;
	vec3 p = VERTEX;
	float sway = sin(TIME * 1.1 + p.x * 0.4 + p.y * 0.3 + rnd * 3.0) + 0.6 * vnoise2(p.xz * 0.2 + TIME * 0.3);
	VERTEX += vec3(sway * 0.05, 0.0, sway * 0.03) * (0.3 + outer) * wind_sway();
	VERTEX += wind_dir() * wind_lean() * (0.15 + outer) * 0.22;
	wpos = VERTEX;
}

void fragment() {
	vec3 lit = srgb(leaf_color);
	// three greens by height, cut, not blended
	float tone = floor(clamp(outer, 0.0, 0.999) * 3.0) / 2.0;
	vec3 col = lit * mix(vec3(0.66, 0.74, 0.82), vec3(1.06, 1.04, 0.92), tone);
	col *= 0.95 + 0.1 * rnd;
	NORMAL = facet_normal(VERTEX);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float snow = snow_on(wn.y, wpos);
	ALBEDO = weathered(col, snow, wpos);
	ROUGHNESS = weathered_rough(0.9, snow);
	SPECULAR = weathered_spec(0.2, snow);
	EMISSION += paper_ambient(ALBEDO, NORMAL, INV_VIEW_MATRIX);
}
