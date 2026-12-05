shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

uniform float grade_contrast : hint_range(0.5, 2.0) = 1.06;
uniform float grade_saturation : hint_range(0.0, 2.0) = 0.93;
uniform vec3 grade_lift : source_color = vec3(0.012, 0.010, 0.008);
uniform vec3 grade_gain : source_color = vec3(1.0, 0.985, 0.955);

uniform float grain_amount : hint_range(0.0, 0.3) = 0.045;
uniform float vignette_amount : hint_range(0.0, 1.0) = 0.62;
uniform float aberration : hint_range(0.0, 0.02) = 0.0011;
uniform float fade : hint_range(0.0, 1.0) = 1.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - vec2(0.5);
	float r2 = dot(d, d);

	vec2 off = d * aberration * (0.5 + r2 * 3.0);
	vec3 col;
	col.r = texture(screen_tex, uv + off).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - off).b;

	// contrast + saturation around a filmic pivot
	float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = mix(vec3(luma), col, grade_saturation);
	col = (col - vec3(0.5)) * grade_contrast + vec3(0.5);

	// warm lift: crushed blacks go slightly brown, never pure black
	col = col * grade_gain + grade_lift;

	// film grain, slower than frame rate so it reads as film not noise
	vec2 gp = floor(uv * vec2(1280.0, 720.0)) + floor(TIME * 24.0) * vec2(37.0, 17.0);
	float g = hash12(gp) - 0.5;
	col += g * grain_amount * (1.0 - smoothstep(0.0, 0.35, luma));

	// vignette
	float v = smoothstep(0.95, 0.18, length(d) * 1.32);
	col *= mix(1.0, v, vignette_amount);

	COLOR = vec4(max(col, vec3(0.0)) * fade, 1.0);
}
