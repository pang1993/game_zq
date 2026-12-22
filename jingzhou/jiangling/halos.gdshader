shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, shadows_disabled, cull_disabled;
uniform float strength;
uniform float clock;
varying float pulse;

void vertex(){
	vec3 center=MODEL_MATRIX[3].xyz;
	pulse=.93+.07*sin(clock*3.7+center.x);
	// A small offset clears the paper shade. The city walls, stalls and
	// sail still depth-test against the halo from every viewing angle.
	VERTEX=(VIEW_MATRIX*vec4(center,1.)).xyz+vec3(VERTEX.xy*.94,.105);
	MODELVIEW_MATRIX=mat4(1.);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float r2=dot(p,p);
	float glow=.44*exp(-4.6*r2)+.56*exp(-31.*r2);
	ALBEDO=vec3(1.,.282,.059);
	ALPHA=glow*pulse*strength*(1.-smoothstep(.75,1.,r2));
}
