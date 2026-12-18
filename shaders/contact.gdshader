shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float d = length((UV-.5)*2.0);
	ALBEDO = vec3(.085,.055,.032);
	ALPHA = (1.0-smoothstep(.04,.99,d))*.35;
}
