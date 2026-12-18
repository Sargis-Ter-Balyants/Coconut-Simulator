shader_type spatial;
uniform vec4 tint : source_color = vec4(.45,.30,.17,1);
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float drift = sin(p.x*2.6+sin(p.z*28.)*.19)*1.3;
	float phase = p.z*145.+drift+sin(p.x*14.+p.z*29.)*.81;
	float vein = sin(phase)*(1.-smoothstep(.22,2.,fwidth(phase)));
	float old = sin(p.z*36.+drift)*sin(p.x*4.5+p.z*3.);
	float salt = pow(.5+.5*sin(p.x*112.+p.z*102.),6.);
	ALBEDO = tint.rgb*(.85+vein*.11+old*.16+salt*.053);
	ROUGHNESS = .68+old*.13;
	NORMAL_MAP = vec3(.5,.5+vein*.08,1.);
}
