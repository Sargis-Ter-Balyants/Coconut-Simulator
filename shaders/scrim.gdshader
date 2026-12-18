shader_type canvas_item;
uniform float strength = 1.0;
void fragment() {
	float a = (1.-smoothstep(.05,.65,UV.x))*.92;
	float b = smoothstep(.65,1.,UV.y)*.43;
	COLOR = vec4(.018,.079,.094,max(a,b)*strength);
}
