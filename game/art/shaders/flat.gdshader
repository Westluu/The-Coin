shader_type spatial;
// Faceted (flat-shaded) colour, so spheres and capsules made in code look
// low-poly like the Kenney models instead of smooth.
uniform vec4 albedo : source_color = vec4(1.0);
uniform float roughness = 0.8;
uniform float glow = 0.0;
uniform float flash = 0.0;   // 0..1, turns the part white when hit

void fragment() {
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	ALBEDO = mix(albedo.rgb, vec3(1.0), flash);
	ROUGHNESS = roughness;
	EMISSION = albedo.rgb * glow + vec3(flash * 0.6);
}
