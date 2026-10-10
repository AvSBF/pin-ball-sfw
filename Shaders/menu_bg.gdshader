shader_type canvas_item;

uniform float cell_px : hint_range(1.0, 8.0) = 3.0;
uniform vec4 base_top : source_color = vec4(0.02, 0.03, 0.06, 1.0);
uniform vec4 base_bottom : source_color = vec4(0.06, 0.07, 0.13, 1.0);
uniform float clouds_amount : hint_range(0.0, 1.0) = 0.5;
uniform float stars_brightness : hint_range(0.0, 1.0) = 0.5;
uniform float shooting_period : hint_range(4.0, 40.0) = 10.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float cloud(vec2 p) {
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	p += (vec2(value_noise(p * 0.7 + 3.7), value_noise(p * 0.7 + 9.1)) - 0.5) * 1.2;
	float n = value_noise(p);
	p = rot * p * 2.03 + 13.7;
	n += value_noise(p) * 0.5;
	p = rot * p * 2.01 + 71.3;
	n += value_noise(p) * 0.25;
	return n / 1.75;
}

float star_layer(vec2 uv, float scale, float density, float brightness) {
	vec2 gv = uv * scale;
	vec2 id = floor(gv);
	vec2 f = fract(gv) - 0.5;
	float rnd = hash(id);
	if (rnd < 1.0 - density) {
		return 0.0;
	}
	vec2 offset = (vec2(hash(id + 1.3), hash(id + 7.7)) - 0.5) * 0.55;
	float d = length(f - offset);
	float twinkle = 0.7 + 0.3 * sin(TIME * (0.4 + rnd * 1.6) + rnd * 40.0);
	return smoothstep(0.055, 0.0, d) * twinkle * brightness;
}

void fragment() {
	vec2 grid = 1.0 / max(SCREEN_PIXEL_SIZE * cell_px, vec2(0.0001));
	vec2 cell = floor(UV * grid);
	vec2 px = (cell + 0.5) / grid;

	vec3 col = mix(base_top.rgb, base_bottom.rgb, px.y);

	float c1 = cloud(px * 5.0 + vec2(TIME * 0.06, -TIME * 0.04));
	float c2 = cloud(px * 3.2 + vec2(-TIME * 0.05, TIME * 0.03) + 40.0);
	float n = clamp(c1 * 0.65 + c2 * 0.5, 0.0, 1.0);
	n = smoothstep(0.3, 0.95, n);
	vec3 nebula = mix(vec3(0.16, 0.09, 0.34), vec3(0.07, 0.24, 0.4), c2);
	col += nebula * n * clouds_amount;

	col += vec3(0.75, 0.85, 1.0) * star_layer(px, 40.0, 0.14, stars_brightness);
	col += vec3(1.0, 0.95, 0.85) * star_layer(px + 11.7, 26.0, 0.06, stars_brightness * 0.7);

	float seg = floor(TIME / shooting_period);
	float lt = TIME - seg * shooting_period;
	if (lt < 1.6) {
		vec2 start = vec2(hash(vec2(seg, 3.1)) * 0.6 + 0.1,
				0.1 + hash(vec2(seg, 7.7)) * 0.3);
		vec2 dir = normalize(vec2(1.0, 0.45));
		vec2 rel = px - start;
		float along = dot(rel, dir);
		float perp = abs(dot(rel, vec2(-dir.y, dir.x)));
		float head = lt * 0.32;
		float behind = head - along;
		float line = smoothstep(0.008, 0.0, perp);
		float body = smoothstep(0.0, 0.02, behind) * smoothstep(0.3, 0.0, behind);
		float window = smoothstep(0.0, 0.2, lt) * smoothstep(1.6, 1.2, lt);
		col += vec3(0.85, 0.9, 1.0) * line * body * window * 0.5;
	}

	float vig = 1.0 - smoothstep(0.5, 1.1, distance(px, vec2(0.5)) * 1.4);
	col *= mix(0.75, 1.0, vig);

	COLOR = vec4(col, 1.0);
}
