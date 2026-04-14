shader_type canvas_item;

render_mode unshaded;

// Пикселизация (мозаика) экрана.
// Материал должен стоять на ColorRect во весь экран.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float pixel_size : hint_range(1.0, 128.0) = 6.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = SCREEN_UV;

	// Переводим UV в пиксели, квантуем, обратно в UV.
	vec2 screen_px = uv / SCREEN_PIXEL_SIZE;
	vec2 snapped_px = floor(screen_px / pixel_size) * pixel_size;
	vec2 snapped_uv = snapped_px * SCREEN_PIXEL_SIZE;

	vec4 src = texture(screen_tex, uv);
	vec4 pix = texture(screen_tex, snapped_uv);

	COLOR = mix(src, pix, strength);
}

