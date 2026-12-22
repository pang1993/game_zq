shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
varying float glint;

void vertex(){
	float seed=float(INSTANCE_ID)*37.31;
	float t=TIME*.49+seed;
	vec3 drift=vec3(1.23*sin(t),.39*sin(1.7*t),.53*cos(t));
	vec3 center=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz+drift,1.)).xyz;
	float depth=-center.z;
	float haze=1.-smoothstep(2.,7.,depth);
	glint=smoothstep(.8,3.,depth)*(1.-smoothstep(12.,24.,depth));
	glint*=pow(.5+.5*sin(2.3*t+seed),2.)*(1.-.83*haze);
	MODELVIEW_MATRIX=mat4(1.);
	VERTEX=center+VERTEX*(.067+.026*sin(seed)+.093*haze);
}

void fragment(){
	float r=length(UV-.5);
	ALBEDO=vec3(1.,.78,.32);
	ALPHA=glint*(.25*(1.-smoothstep(.04,.5,r))+.66*(1.-smoothstep(.06,.19,r)));
}
