// Papercraft light, shared by every lit surface of the island.
//
// Folded paper under a lamp: each face takes one of three tones (in shade,
// half lit, fully lit) with a soft, narrow step between them, not the smooth
// fall-off of real light. The shade itself is the sky's ambient light, cool,
// so the shadows read blue-violet against the warm sun. Silhouettes against
// the light get a thin rim of it, which lifts the island off the sky. No
// highlights: paper is matte (wet and snowy surfaces keep their reflection
// of the sky, which comes from the ambient light, not from here).
//
// Light shining through leaves and petals (BACKLIGHT) is kept, in the same
// steps.

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = clamp(ndl, 0.0, 1.0) * ATTENUATION;
	// the steps: none, half, full
	// wide enough that, as the sun moves, a flat face fades from one tone to the
	// next over a while instead of flipping in one frame (a facet has one
	// angle to the light, so this softens the change in time, not across it)
	float tone = 0.55 * smoothstep(0.0, 0.22, lit) + 0.45 * smoothstep(0.3, 0.6, lit);
	vec3 light_col = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += light_col * tone;
	// the rim: faces turned away from the camera, strongest with the light
	// behind the thing, gone in shadow
	if (LIGHT_IS_DIRECTIONAL) {
		float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float rim = smoothstep(0.62, 0.72, edge) * (0.25 + 0.75 * smoothstep(-0.2, 0.6, -dot(LIGHT, VIEW)));
		DIFFUSE_LIGHT += light_col * rim * 0.45 * mix(0.25, 1.0, ATTENUATION);
	}
	// through leaves and petals
	float back = clamp(-ndl, 0.0, 1.0) * ATTENUATION;
	SPECULAR_LIGHT += BACKLIGHT * light_col * smoothstep(0.05, 0.15, back);
}
