shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform float clock;
varying vec4 params;
void vertex(){
	params=INSTANCE_CUSTOM;
	vec3 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX*=size;
}
void fragment(){
	vec2 p=UV-0.5;
	float age=params.x;
	float seed=params.y;
	float grit=texture(grain,UV*0.43+vec2(0.0,age*0.21)+seed).r;
	if(params.z<0.5){
		float fog=1.-smoothstep(0.052,0.47,length(p)+0.26*(grit-0.5));
		ALBEDO=mix(vec3(0.553,0.401,0.258),vec3(0.92,0.783,0.524),grit);
		ALPHA=fog*(1.-age)*params.w;
	} else {
		float shape=abs(p.x+0.13*sin(8.0*p.y+seed+clock*9.0)*UV.y);
		float noise=texture(grain,vec2(UV.x*0.42+seed,UV.y*0.32+clock*0.59)).r;
		float flame=(1.0-smoothstep(0.0,0.445,shape+0.34*(1.0-UV.y)+0.21*(noise-0.5)));
		flame*=smoothstep(0.,0.14,1.0-UV.y);
		ALBEDO=mix(vec3(1.0,0.233,0.013),vec3(1.,0.933,0.54),flame);
		ALPHA=clamp(flame*2.32,0.,1.);
	}
}
