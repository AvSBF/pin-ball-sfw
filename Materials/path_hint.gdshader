shader_type canvas_item;

uniform float tile_size : hint_range(8.0, 512.0) = 64.0;
uniform float scroll_speed = 0.0;

varying vec2 node_scale;

void vertex() {
	node_scale = vec2(length(MODEL_MATRIX[0].xy), length(MODEL_MATRIX[1].xy));
}

void fragment() {
	vec2 area_tiles = (1.0 / TEXTURE_PIXEL_SIZE) * node_scale / tile_size;
	vec2 uv = (UV - vec2(0.5)) * area_tiles + vec2(0.5);
	uv.y -= TIME * scroll_speed;
	COLOR = texture(TEXTURE, uv);
}
