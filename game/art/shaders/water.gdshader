shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque;
// The bowl's water: a see-through sphere cut flat at the water line.

uniform vec4 color : source_color = vec4(0.3, 0.75, 0.95, 0.22);
uniform float level = 0.45;   // water line, in the sphere's own units

varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	if (height > level) {
		discard;
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(color.rgb, vec3(0.85, 0.97, 1.0), rim * 0.6);
	ALPHA = color.a + rim * 0.35;
	ROUGHNESS = 0.1;
	SPECULAR = 0.7;
}
