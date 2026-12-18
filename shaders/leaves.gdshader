shader_type spatial;
render_mode cull_disabled;
uniform float sway = .13;
uniform float clock = 0.;
uniform vec2 wind = vec2(.91,.41);
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float motion = sin(clock*1.58-dot(root.xz,wind)*.53+VERTEX.y*.7);
	vec3 world_wind = vec3(wind.x,0.,wind.y);
	vec3 local_wind = transpose(mat3(MODEL_MATRIX))*world_wind;
	VERTEX += normalize(local_wind)*motion*sway*UV.y*UV.y;
}
void fragment() {
	float vein = .7+.3*smoothstep(.01,.22,abs(UV.x-.5));
	float ribs = sin(UV.y*124.)*.035;
	ALBEDO = COLOR.rgb*(vein+ribs);
	ROUGHNESS = .62 + vein*.18;
	BACKLIGHT = COLOR.rgb*.29;
	AO = .85+UV.y*.15;
}
