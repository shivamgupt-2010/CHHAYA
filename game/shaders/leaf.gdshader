shader_type spatial;
// CHHAYA — leaf cards.
//
// Every canopy leaf is a small quad carrying the generated leaf texture, cut
// out with an alpha scissor so it sorts and casts shadows like solid geometry.
// The cards are baked into one mesh per tree, so a whole canopy is a single
// draw call, and the sway is a vertex nudge keyed off world position — no
// skeleton, no per-leaf node, nothing for the phone's GPU to choke on.

render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float sway : hint_range(0.0, 3.0) = 1.0;
uniform float scissor : hint_range(0.05, 0.95) = 0.42;

void vertex() {
	// VERTEX is already in world space: the canopy is merged by the static
	// batcher at load, so there is no model transform left to apply.
	vec3 wp = VERTEX;
	float ph = wp.x * 0.62 + wp.z * 0.51 + wp.y * 0.33;
	float t = TIME;
	// gust envelope: the canopy breathes in and out, it does not buzz
	float gust = 0.62 + 0.38 * sin(t * 0.27 + wp.x * 0.035 + wp.z * 0.031)
			* sin(t * 0.11 + 1.7);
	VERTEX += vec3(sin(t * 1.15 + ph) * 0.030,
			sin(t * 1.65 + ph * 1.7) * 0.012,
			cos(t * 0.92 + ph * 0.8) * 0.026) * sway * gust;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	// a touch more green in the mix: the cards are dark by design, and a
	// neutral tint leaves the canopies reading as grey masses in flat daylight
	ALBEDO = c.rgb * COLOR.rgb * vec3(1.01, 1.07, 0.90);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = scissor;
	ROUGHNESS = 0.88;
	SPECULAR = 0.12;
	// a little light through the thin leaf, warm and green
	BACKLIGHT = vec3(0.110, 0.160, 0.052);
}
