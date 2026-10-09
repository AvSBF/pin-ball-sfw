shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.045, 0.05, 0.085, 1.0);
uniform float speed : hint_range(0.0, 0.5) = 0.16;
uniform float band_width : hint_range(0.05, 1.0) = 0.3;
uniform float glow_strength : hint_range(0.0, 2.0) = 0.5;
uniform float core_strength : hint_range(0.0, 2.0) = 0.35;

vec3 stripe_color(float t) {
	vec3 c1 = vec3(0.25, 0.8, 1.0);
	vec3 c2 = vec3(0.5, 0.45, 1.0);
	vec3 c3 = vec3(1.0, 0.4, 0.75);
	vec3 c4 = vec3(1.0, 0.68, 0.32);
	float x = fract(t) * 4.0;
	vec3 c = mix(c1, c2, clamp(x, 0.0, 1.0));
	c = mix(c, c3, clamp(x - 1.0, 0.0, 1.0));
	c = mix(c, c4, clamp(x - 2.0, 0.0, 1.0));
	c = mix(c, c1, clamp(x - 3.0, 0.0, 1.0));
	return c;
}

void fragment() {
	float along = (UV.x - UV.y) * 0.5 + 0.5;
	float across = (UV.x + UV.y) * 0.5;
	float sweep = sin(TIME * speed * 6.28318) * 0.5 + 0.5;
	float center = mix(-band_width * 0.25, 1.0 + band_width * 0.25, sweep);
	float dist = abs(across - center);
	float glow = 1.0 - smoothstep(0.0, band_width, dist);
	float core = 1.0 - smoothstep(0.0, band_width * 0.22, dist);
	vec3 band = stripe_color(along * 0.85 + TIME * speed * 0.8);
	vec3 col = base_color.rgb;
	col += band * glow * glow * glow_strength;
	col += band * core * core_strength;
	COLOR = vec4(col, 1.0);
}
