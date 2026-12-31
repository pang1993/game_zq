shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D gallop : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 rects[17];
uniform float pivots[17];
uniform float scale_px;
uniform int kit;
uniform int captain=-1;
uniform bool salute=false;
uniform int faction;
uniform bool leader;
uniform bool march=false;
uniform float clock;
uniform vec4 subject;
uniform vec4 rider_pose;
varying vec2 source;
varying float flash;
varying float tint;
varying flat float running;

void vertex(){
	bool officer=leader;
	vec4 pose=officer ? rider_pose : INSTANCE_CUSTOM;
	vec3 origin=MODEL_MATRIX[3].xyz;
	if(march) pose=vec4(1.,0.,0.,fract(float(INSTANCE_ID)*.117+.41));
	vec3 right=MAIN_CAM_INV_VIEW_MATRIX[0].xyz;
	vec3 forward=normalize(MODEL_MATRIX[2].xyz);
	float side=dot(forward,right);
	float sign_x=side<0.0 ? -1. : 1.;
	float phase=clock*(kit>=3 ? 9. : 8.)+(officer ? 0. : pose.w*13.);
	int step_id=int(mod(floor(phase),4.));
	int frame=0;
	if(pose.x>0.1){
		frame=step_id==1 ? 1 : (step_id==3 ? 2 : 0);
	}
	if(kit==5){
		if(pose.y>0.0){
			frame=int(pose.y);
		}else if(pose.x>0.1){
			frame=9+min(7,int(pose.w*8.));
		}else if(abs(side)<0.64 && pose.x<0.1){
			frame=dot(forward,MAIN_CAM_INV_VIEW_MATRIX[2].xyz)>0. ? 6 : (abs(side)<0.24 ? 8 : 7);
			if(frame==8) sign_x=1.;
		}
	}else if(pose.y>0.48){
		frame=3;
	}
	vec4 rect=rects[frame];
	float pivot=pivots[frame];
	if(captain>=0){
		frame=pose.x>.1 ? 1+min(7,int(pose.w*8.)) : 0;
		if(pose.y>2.) frame=6+int(pose.y);
		if(pose.z>.52) frame=13;
		if(salute) frame=12;
		vec2 off=vec2(float(frame)*128.,float(captain)*104.);
		rect=vec4(off,off+vec2(128.,103.));
		pivot=off.x+49.;
	}
	running=kit==5 && frame>=9 ? 1. : 0.;
	source=mix(rect.xy,rect.zw,UV);
	vec2 p=vec2((source.x-pivot)*sign_x,rect.w-source.y)*scale_px*length(MODEL_MATRIX[0].xyz);
	float breath=clock==0. ? TIME*2.24+pose.w*4. : phase*0.31;
	p.y*=1.+0.009*sin(breath);
	if(running>0.5) p*=0.966;
	if(frame==2 && kit>=3 && captain<0) p.y+=0.08;
	p.x-=sign_x*pose.z*.13*p.y;
	if(salute) p.y+=.095;
	vec3 up=vec3(0.,1.,0.);
	// Tip the plane slightly towards high cameras. Always orient to the main
	// camera even in the sun's shadow pass, so the shadow matches the cutout.
	up=normalize(mix(up,MAIN_CAM_INV_VIEW_MATRIX[1].xyz,0.26));
	float fallen=abs(forward.y);
	vec3 point=origin+right*p.x+mix(up,normalize(cross(right,vec3(0.,1.,0.))),fallen)*p.y;
	if(!officer && subject.w>0.){
		vec3 ray=subject.xyz-MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
		vec3 delta=origin-subject.xyz;
		float ahead=dot(delta,normalize(ray));
		if(ahead < -1.35 && length(delta-normalize(ray)*ahead)<3.1) point=origin;
	}
	MODELVIEW_MATRIX=VIEW_MATRIX;
	VERTEX=point;
	flash=0.23*pose.z;
	tint=(officer ? 1. : 0.80+0.15*pose.w)-0.34*fallen;
}

void fragment(){
	// Keep the same pixel grid through zoom, then mip-filter at a distance.
	float block=captain>=0 ? 1. : (kit>=4 ? 3.0 : 4.0);
	float footprint=max(length(dFdx(source)),length(dFdy(source)));
	vec2 px=mix((floor(source/block)+0.5)*block,source,smoothstep(block*0.54,block*1.4,footprint));
	float lod=log2(max(block*0.60,footprint*0.81));
	vec4 c;
	if(running>0.5){
		c=textureLod(gallop,px/vec2(textureSize(gallop,0)),lod);
	}else{
		c=textureLod(sheet,px/vec2(textureSize(sheet,0)),lod);
	}
	if(c.a<0.48) discard;
	vec3 col=c.rgb;
	if(faction!=0 && kit<5 && captain<0){
		float green=smoothstep(0.008,0.065,col.g-max(col.r*0.88,col.b));
		vec3 target=faction==3 ? vec3(1.15,0.60,1.48) : faction==4 ? vec3(1.6,0.99,0.32) : faction==5 ? vec3(0.29,1.22,1.26) : faction==1 ? vec3(1.57,0.32,0.25) : vec3(0.38,0.76,1.65);
		col=mix(col,col.g*target,green);
	}
	ALBEDO=col*tint;
	EMISSION=vec3(1.,0.53,0.23)*flash;
}

void light(){
	DIFFUSE_LIGHT+=vec3(0.56,0.59,0.65)+vec3(0.53,0.46,0.33)*ATTENUATION;
}
