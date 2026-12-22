shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

void vertex(){
	// A few leaves tumble end over end as the breeze carries them down.
	if(INSTANCE_ID%23==0){
		float seed=float(INSTANCE_ID)*.37;
		float t=fract(TIME*(.081+.022*sin(seed))+seed);
		float spin=seed+14.*t;
		float angle=sin(spin);
		VERTEX.xy=mat2(vec2(cos(spin),angle),vec2(-angle,cos(spin)))*VERTEX.xy;
		VERTEX*=smoothstep(0.,.12,t)*(1.-smoothstep(.89,1.,t));
		MODELVIEW_MATRIX[3].xyz+=mat3(VIEW_MATRIX)*vec3(
			5.*t+sin(spin*.83),6.*(1.-t)+.31*sin(spin),cos(spin*.53));
	}
}

void fragment(){
	ALBEDO=COLOR.rgb;
}

void light(){
	DIFFUSE_LIGHT+=vec3(.48,.43,.42)+vec3(.73,.67,.55)*ATTENUATION;
}
