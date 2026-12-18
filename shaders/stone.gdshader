shader_type spatial;
uniform vec4 tint : source_color = vec4(.26,.31,.28,1);
uniform float moss = 0.0;
varying vec3 point;
void vertex() { point = (MODEL_MATRIX * vec4(VERTEX,1)).xyz; }
void fragment() {
	float strata = sin(point.y*14.0 + point.x*4.0 + sin(point.z*3.0)*1.9);
	float fine = point.x*79.+point.z*16.3;
	float grit = sin(fine)*sin(point.z*63.7+point.y*42.2)*(1.-smoothstep(.31,2.,fwidth(fine)));
	float blotch = sin(point.x*3.0+point.y*2.8)*cos(point.z*4.4-point.y*1.1);
	vec3 rock = tint.rgb * (.70+strata*.11+blotch*.22+grit*.046);
	float cover = moss * smoothstep(-.20,.70,blotch+strata*.17);
	ALBEDO = mix(rock,vec3(.14,.22,.077),cover);
	ROUGHNESS = .76-cover*.22;
}
