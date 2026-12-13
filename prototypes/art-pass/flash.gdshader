shader_type canvas_item;
// Mixes a sprite toward one flat colour: white for a hit flash, orange for
// a hot machine. Only solid pixels change, so soft shadows drawn by the same
// node are left alone.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash * step(0.9, COLOR.a));
}
