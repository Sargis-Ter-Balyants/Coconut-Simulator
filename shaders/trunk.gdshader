shader_type spatial;
uniform vec4 tint : source_color = vec4(.46,.32,.19,1);
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	float ridge=sin(local.y*28.+sin(UV.x*36.)*.42);
	float fiber=sin(UV.x*121.+sin(local.y*9.)*2.4);
	float grain=fract(sin(dot(floor(vec2(UV.x*205.,local.y*90.)),vec2(127.1,311.7)))*43758.54);
	ALBEDO=tint.rgb*(.76+ridge*.108+fiber*.093+grain*.12);
	AO=.87+ridge*.085;
	ROUGHNESS=.83;
	NORMAL_MAP=vec3(.5+fiber*.07,.5+ridge*.13,1.);
}
