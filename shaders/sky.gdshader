shader_type sky;
uniform vec4 zenith : source_color = vec4(.14,.47,.66,1);
uniform vec4 glow : source_color = vec4(.84,.94,.84,1);
uniform vec4 sun_tint : source_color = vec4(1.,.9,.68,1);
uniform vec3 sun = vec3(-.4,.36,-.7);
uniform float night = 0.0;
uniform float cloud_cover = .4;
uniform float mist = 0.0;
uniform float drift = 0.0;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p) {
	vec2 f=smoothstep(vec2(0),vec2(1),fract(p)), i=floor(p);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void sky() {
	float h = max(0., EYEDIR.y);
	vec3 col = mix(glow.rgb, zenith.rgb,pow(h,.53));
	float s = max(0., dot(EYEDIR, normalize(sun)));
	col += sun_tint.rgb * (pow(s,18.)*.23 + smoothstep(.9991,.9995,s)*1.25);
	vec2 xy = EYEDIR.xz / (h+.27) * 2.5 + vec2(drift,drift*.19);
	float clouds = noise2(xy)*.61 + noise2(xy*2.1)*.25 + noise2(xy*4.7)*.10 + noise2(xy*9.1)*.04;
	float cover = smoothstep(.65-cloud_cover*.37,.78-cloud_cover*.33,clouds) * smoothstep(.018,.19,h);
	col = mix(col,mix(glow.rgb,vec3(.22,.30,.39),night*.85+mist*.12),cover*.77);
	vec2 grid = SKY_COORDS*vec2(740,340);
	float star = step(.992,hash(floor(grid))) * (1.-smoothstep(.08,.26,length(fract(grid)-.5)));
	col += vec3(.7,.87,1.)*star*night*smoothstep(.02,.3,h)*(1.-cover);
	COLOR = col;
}
