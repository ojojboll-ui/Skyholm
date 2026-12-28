shader_type spatial;
// The ink line of the papercraft look: a thin outline, a darker shade of the
// piece in front, round
// everything that stands in front of something else, and along the sharp
// folds, as if each piece were cut out and inked. A full-screen quad in the
// 3D view (like shafts.gdshader), drawn after the solid things, reading the
// depth buffer: where the inverse depth bends (it runs straight across any
// flat face, so only a jump or a fold shows), there is a line. On the
// desktop the normals add the folds; the web renderer has no normal buffer,
// so there only outlines show.
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest, repeat_disable;
#endif

uniform float shade = 0.45;       // the line is the nearer piece's own colour times this
uniform float richness = 1.35;   // and a little more saturated, as darker paper is
uniform float ink = 1.0;          // how dark the line is, 0 none
uniform float width = 1.0;        // in pixels at 1080 lines
uniform float folds = 0.6;        // how much the folds are inked

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
}

// 1 / view depth at uv: straight across any flat face on the screen
float inv_depth(vec2 uv, mat4 inv_proj) {
	float d = textureLod(depth_tex, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#endif
	vec4 v = inv_proj * vec4(ndc, 1.0);
	return -v.w / v.z;
}

void fragment() {
	vec2 px = width * max(VIEWPORT_SIZE.y / 1080.0, 1.0) / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float c = inv_depth(uv, INV_PROJECTION_MATRIX);
	float l = inv_depth(uv - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float r = inv_depth(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float u = inv_depth(uv - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float d = inv_depth(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float near = max(max(max(c, l), max(r, u)), d);
	// the line takes its colour from whichever piece is in front here
	vec2 at = uv;
	if (l == near) at = uv - vec2(px.x, 0.0);
	if (r == near) at = uv + vec2(px.x, 0.0);
	if (u == near) at = uv - vec2(0.0, px.y);
	if (d == near) at = uv + vec2(0.0, px.y);
	if (c == near) at = uv;
	vec3 own = textureLod(screen_tex, at, 0.0).rgb;
	// how much the inverse depth bends here, against its size
	float bend = (abs(l + r - 2.0 * c) + abs(u + d - 2.0 * c)) / max(near, 1e-6);
	float line = smoothstep(0.03, 0.09, bend);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	vec3 nc = textureLod(normal_tex, uv, 0.0).xyz * 2.0 - 1.0;
	vec3 nl = textureLod(normal_tex, uv - vec2(px.x, 0.0), 0.0).xyz * 2.0 - 1.0;
	vec3 nr = textureLod(normal_tex, uv + vec2(px.x, 0.0), 0.0).xyz * 2.0 - 1.0;
	vec3 nu = textureLod(normal_tex, uv - vec2(0.0, px.y), 0.0).xyz * 2.0 - 1.0;
	vec3 nd = textureLod(normal_tex, uv + vec2(0.0, px.y), 0.0).xyz * 2.0 - 1.0;
	float turn = 4.0 - dot(nc, nl) - dot(nc, nr) - dot(nc, nu) - dot(nc, nd);
	// only folds sharper than about 50 degrees, and not out in the sky
	line = max(line, smoothstep(1.2, 1.8, turn) * folds * step(1e-6, c));
#endif
	// thinner and lighter far away, so a distant island does not go black
	float dist = 1.0 / max(near, 1e-6);
	line *= mix(1.0, 0.45, smoothstep(60.0, 160.0, dist));
	float grey = dot(own, vec3(0.299, 0.587, 0.114));
	ALBEDO = max(mix(vec3(grey), own, richness), 0.0) * shade;
	ALPHA = clamp(line * ink, 0.0, 1.0);
}
