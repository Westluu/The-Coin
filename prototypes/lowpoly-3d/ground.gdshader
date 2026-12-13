shader_type spatial;
// The yard's paving: square stone slabs in a few warm greys, each a slightly
// different shade, with darker joints. Outside the yard it fades to grass.

uniform vec2 yard_half = vec2(9.5, 6.0);   // half size of the paved area
uniform float slab = 1.0;
uniform vec3 stone_a : source_color = vec3(0.70, 0.60, 0.58);
uniform vec3 stone_b : source_color = vec3(0.62, 0.55, 0.57);
uniform vec3 joint : source_color = vec3(0.44, 0.37, 0.38);
uniform vec3 grass : source_color = vec3(0.47, 0.70, 0.36);
uniform vec3 grass_dark : source_color = vec3(0.38, 0.60, 0.30);

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz / slab;
	// Every other row is shifted half a slab, like laid paving.
	p.x += step(1.0, mod(floor(p.y), 2.0)) * 0.5;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float h = hash(cell);
	vec3 stone = mix(stone_a, stone_b, h) * (0.94 + 0.08 * hash(cell + 7.0));
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float j = 1.0 - smoothstep(0.02, 0.05, edge);
	vec3 paved = mix(stone, joint, j);

	vec2 out_of = abs(world.xz) - yard_half;
	float outside = smoothstep(-0.2, 0.6, max(out_of.x, out_of.y) + (hash(floor(world.xz * 2.0)) - 0.5) * 0.5);
	vec3 g = mix(grass, grass_dark, hash(floor(world.xz * 1.5)));
	ALBEDO = mix(paved, g, outside);
	ROUGHNESS = 0.95;
}
