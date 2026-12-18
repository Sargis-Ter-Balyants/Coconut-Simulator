shader_type spatial;
render_mode cull_disabled;
uniform float clock = 0.0;
void fragment() {
	float t = UV.y * 29.0 + clock * 11.0;
	float streams = sin(UV.x * 42.0 + sin(t*.21)*.56);
	float foam = smoothstep(.31,.95,sin(t + UV.x*63.0)*.61+streams*.39);
	ALBEDO = mix(vec3(.11,.36,.39),vec3(.74,.91,.86),foam*.71 + .18);
	EMISSION = vec3(.055,.15,.16) * foam;
	ROUGHNESS = .38 + foam*.38;
}
