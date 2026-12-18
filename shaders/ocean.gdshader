shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec4 shallow : source_color = vec4(.19,.85,.75,1);
uniform vec4 deep : source_color = vec4(.025,.32,.52,1);
uniform vec4 horizon : source_color = vec4(.5,.78,.84,1);
uniform vec4 zenith : source_color = vec4(.16,.42,.56,1);
uniform vec4 reflection_tint : source_color = vec4(1.0,.75,.48,1.0);
uniform vec2 sun_vector = vec2(-.6,-.8);
uniform vec2 coast_scale = vec2(22.,18.);
uniform vec2 wind = vec2(.91,.41);
uniform int island = 0;
uniform float clock = 0.0;
uniform float storm = 0.0;
uniform float glow = 0.0;
uniform float quality = 1.0;
uniform vec3 ripple_origin = vec3(0.,-1.,0.);
uniform vec3 splash_origin = vec3(0.,-5.,0.);
varying vec3 p;
const vec2 SWELL = vec2(.72,.39);
const vec2 CHOP = vec2(-.30,1.28);

float coast(vec2 pos) {
	vec2 uv = pos / coast_scale;
	float a = atan(uv.y, uv.x + .00001);
	float r = 1.0 + sin(a*3.0 + float(island))*.12 + cos(a*5.0)*.07;
	if (island==2) { r -= .39 * pow(max(0., cos(a+1.23)), 5.0); }
	if (island==4) { r -= .30 * pow(max(0., cos(a-1.6)), 7.0); }
	return length(uv) / r;
}

float wave(vec2 q) {
	return (sin(dot(q,SWELL)+clock*1.7)*.074 + cos(dot(q,CHOP)-clock*2.15)*.041) * (1.0+storm);
}

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX,1)).xyz;
	VERTEX.y += wave(p.xz) * (1.-smoothstep(34.,70.,length(p.xz)));
}

void fragment() {
	vec2 q = p.xz;
	float distance_to_island = length(q);
	float d = coast(q);
	float t = clock;
	float swell_phase = dot(q,SWELL)+t*1.7;
	float chop_phase = dot(q,CHOP)-t*2.15;
	vec2 slope = (cos(swell_phase)*SWELL*.074 - sin(chop_phase)*CHOP*.041)*(1.+storm);
	float detail_fade = (1.-smoothstep(12.,47.,distance_to_island))*quality;
	slope *= mix(1.,.16,smoothstep(14.,99.,distance_to_island));
	float capillary = sin(dot(q,wind)*7.5 + sin(dot(q,vec2(-wind.y,wind.x))*2.6+t*.7)*2.5+t*2.7);
	slope += vec2(capillary,-capillary*.31)*.033*detail_fade;
	vec3 normal_world = normalize(vec3(-slope.x,1.,-slope.y));
	vec3 eye_world = normalize(CAMERA_POSITION_WORLD-(p+vec3(0.,wave(q),0.)));
	float fresnel = .022+.69*pow(1.-max(0.,dot(eye_world,normal_world)),4.);
	vec3 sky_reflected = mix(horizon.rgb,zenith.rgb,smoothstep(.04,.67,reflect(-eye_world,normal_world).y));

	float depth = max(0.,(d-.962)*2.82 + wave(q)*.45);
	float absorption = smoothstep(.10,1.65,depth);
	vec2 distortion = slope*(.22+min(depth,1.2)*.65);
	vec2 bed = (q+distortion)*vec2(4.5,4.1);
	float cells = abs(sin(bed.x+sin(bed.y*.64+t*.82)*1.19)*cos(bed.y+sin(bed.x*.51-t*.56)*1.25));
	float caustics = pow(cells,6.)*(1.-smoothstep(.07,.72,depth))*detail_fade;
	vec3 bottom = mix(shallow.rgb, vec3(.44,.56,.31), .33*(1.-smoothstep(.03,.37,depth)));
	vec3 color = mix(bottom,deep.rgb,absorption);
	color += vec3(.27,.38,.26)*caustics*.46;

	float break_line = .973+wave(q)*.092+sin(swell_phase*2.35)*.009;
	float flecks = sin(bed.x*1.72+bed.y*.31)*sin(bed.y*1.78+t*.77);
	float whitewater = (1.-smoothstep(.004,.020,abs(d-break_line))) *
		(.52+.48*smoothstep(-.42,.69,flecks));
	float foam_trail = (1.-smoothstep(.004,.014,abs(d-break_line-.029))) * (.14+.12*capillary);
	float ripple_d = length(q-ripple_origin.xz);
	float trails = pow(max(0.,sin(ripple_d*11.2-t*6.4)),5.) * exp(-ripple_d*.66) * max(0.,ripple_origin.y);
	float splash_age = t - splash_origin.y;
	float pulse = (1.-smoothstep(.02,.24,abs(length(q-splash_origin.xz)-splash_age*1.45))) *
		(1.-smoothstep(.10,2.10,splash_age))*step(0.,splash_age);
	float foam = min(.84,whitewater+foam_trail+trails*.20+pulse*.42);

	vec2 ocean_dir = normalize(q+vec2(.01));
	float reflection_path = exp(-abs(dot(ocean_dir,vec2(-sun_vector.y,sun_vector.x)))*10.) *
		smoothstep(3.,41.,distance_to_island) * max(0.,dot(ocean_dir,sun_vector));
	float sparkle = pow(max(0.,.61*cos(swell_phase*3.1)+.25*capillary+.14*flecks),5.);
	color = mix(color,sky_reflected,fresnel*.82);
	color = mix(color,horizon.rgb,smoothstep(37.,176.,distance_to_island)*.57);
	ALBEDO = mix(color,vec3(.69,.88,.79),foam);
	NORMAL = normalize((VIEW_MATRIX * vec4(normal_world,0.)).xyz);
	ROUGHNESS = .35+foam*.40+abs(capillary)*.094;
	SPECULAR = .22;
	EMISSION = color*.10 + reflection_tint.rgb*reflection_path*(.029+sparkle*.235) +
		vec3(.034,.46,.77)*glow*(whitewater*.77+trails*.72+pow(max(0.,flecks*capillary),6.)*(1.-smoothstep(.99,1.33,d))*.19+pulse*.7);
}
