shader_type spatial;
render_mode diffuse_burley;
uniform vec4 base : source_color = vec4(.87,.73,.51,1);
uniform vec4 wet_tint : source_color = vec4(.55,.71,.63,1);
uniform float rain = 0.;
uniform float detail = 1.;
uniform float clock = 0.;
varying vec3 p;
float hash(vec2 q) { return fract(sin(dot(q,vec2(127.1,311.7))) * 43758.5453); }
float n(vec2 q) {
	vec2 i = floor(q), f = smoothstep(vec2(0),vec2(1),fract(q));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX,1)).xyz; }
void fragment() {
	vec2 q = p.xz;
	float grain = n(q*51.);
	float shell_dust = smoothstep(.79,.98,grain);
	float patches = n(q*.71)*.62+n(q*2.1+12.7)*.38;
	float warp = n(q*1.7) * 4.2;
	float ridge = q.y*16.+q.x*5.1+warp;
	float contrast = 1.-smoothstep(.32,1.69,fwidth(ridge));
	float ripple = sin(ridge)*contrast;
	float tidal = (1.-smoothstep(-.09,.46,p.y+sin(q.x*1.74)*.037+sin(clock*1.68+q.x*.72)*.061))*.87;
	float wet = min(1.,tidal+rain*.15);
	vec3 dry = base.rgb*(.76+patches*.25+grain*.15+ripple*.017) + vec3(.092,.067,.040)*shell_dust;
	float cloud_shadow = n(q*.072 + vec2(clock*.047,clock*.019));
	ALBEDO = dry * mix(vec3(1),wet_tint.rgb,wet)*mix(.84,1.02,smoothstep(.19,.75,cloud_shadow));
	vec2 grad = vec2(cos(ridge)*.0085*contrast,(grain-.5)*.056)*detail;
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(grad.x,0.,grad.y));
	AO = .87+patches*.13;
	ROUGHNESS = mix(.9,.43,wet);
	SPECULAR = mix(.19,.35,wet);
}
