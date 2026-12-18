shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform int filter_id = 0;
void fragment() {
	vec3 screen = texture(screen_texture,SCREEN_UV).rgb;
	vec3 multiplier = filter_id==1 ? vec3(1.15,1.014,.844) : vec3(.87,1.055,1.135);
	COLOR = vec4(screen*multiplier,1.0);
}
