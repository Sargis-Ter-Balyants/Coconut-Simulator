shader_type spatial;
uniform vec4 tint : source_color = vec4(.56,.30,.14,1);
uniform float wetness = 0.0;
uniform float sand = 0.0;
varying float contact;
void vertex() { contact = (MODEL_MATRIX * vec4(VERTEX,1.)).y - MODEL_MATRIX[3].y; }
uniform int finish = 0;
void fragment() {
	float u = UV.x * 6.283185;
	float line = sin(u*92.0+sin(UV.y*12.+u*7.)*1.5+sin(UV.y*25.-u*9.)*.7);
	float fiber = pow(.5+.5*line, 4.) * (.65+.35*sin(UV.y*160.+u*41.));
	float grain = fract(sin(dot(floor(UV*vec2(780,460)), vec2(127.1,311.7)))*43758.54);
	float patch = cos(UV.y*24. + u*5.) * sin(u*10. + UV.y*9.);
	vec3 shell = tint.rgb * (.61 + .26*fiber + .16*patch + .15*grain);
	if (finish > 0) {
		float band = smoothstep(.32,.34,UV.y) * (1.-smoothstep(.49,.51,UV.y));
		shell = mix(shell, tint.rgb*1.55 + vec3(.12,.055,.022),band*.48);
	}
	float dirt = sand * smoothstep(.43,.84,grain+patch*.16) * (.37+.63*(1.-smoothstep(-.48,.27,contact)));
	ALBEDO = mix(shell * mix(1.,.56,wetness),vec3(.46,.29,.13),dirt*.55);
	AO = .78+.22*clamp(grain+fiber,0.,1.);
	NORMAL_MAP = vec3(.5 + line*.092, .50 + patch*.08, 1.);
	ROUGHNESS = mix(.78-fiber*.16,.25+fiber*.14,wetness)+dirt*.12;
	SPECULAR = .37;
}
