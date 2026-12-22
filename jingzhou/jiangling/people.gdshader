shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 frames[16];
uniform int walker_row=-1;
uniform float clock;
varying vec2 source;
varying float tint;

void vertex(){
	vec3 pose=INSTANCE_CUSTOM.xyz;
	if(walker_row>=0){
		float step_id=floor(clock*(walker_row==2 ? 2.5 : 7.)+float(INSTANCE_ID)*.34);
		pose=vec3(float(4*walker_row)+mod(step_id,4.),.61/285.*length(MODEL_MATRIX[0].xyz),.97);
	}
	int frame=int(round(pose.x));
	vec4 rect=frames[frame];
	vec3 side=MAIN_CAM_INV_VIEW_MATRIX[0].xyz;
	float facing=dot(MODEL_MATRIX[2].xyz,side)<0. ? -1. : 1.;
	source=mix(rect.xy,rect.zw,UV);
	vec2 p=vec2((UV.x-.5)*facing*(rect.z-rect.x),(1.-UV.y)*(rect.w-rect.y))*pose.y;
	vec3 up=normalize(mix(vec3(0.,1.,0.),MAIN_CAM_INV_VIEW_MATRIX[1].xyz,.48));
	VERTEX=MODEL_MATRIX[3].xyz+side*p.x+up*p.y;
	MODELVIEW_MATRIX=VIEW_MATRIX;
	tint=pose.z;
}

void fragment(){
	float size=max(length(dFdx(source)),length(dFdy(source)));
	vec2 pixel=mix(floor(source/4.)*4.+2.,source,smoothstep(2.,5.,size));
	vec4 sample_color=textureLod(sheet,pixel/vec2(textureSize(sheet,0)),log2(max(2.2,size*.79)));
	if(sample_color.a<.46) discard;
	ALBEDO=sample_color.rgb*tint;
}

void light(){
	DIFFUSE_LIGHT+=vec3(.58,.61,.67)+vec3(.55,.47,.37)*ATTENUATION;
}
