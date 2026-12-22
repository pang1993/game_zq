shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "res://art/brush.gdshaderinc"
uniform sampler2D ground : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool beach;
uniform bool road;
uniform bool narrow;
uniform bool pass_road;
varying vec3 point;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
float hill(vec2 uv) {return texture(ground,uv).r;}
float cobble(vec2 id){
	vec3 u=fract(id.xyx*vec3(0.1031,0.103,0.0973));
	u+=dot(u,u.yzx+33.33);
	return fract((u.x+u.y)*u.z);
}
void fragment(){
	vec2 p=point.xz;
	// Independent scales for the meadow, patches of exposed soil and individual stones.
	float a=hill(p*0.017);
	float b=hill(p*0.048);
	float c=hill(p*0.145);
	mat2 turn=mat2(vec2(0.8,0.6),vec2(-0.6,0.8));
	vec4 soil=texture(ground,turn*p*0.114);
	vec4 fine=texture(ground,p*0.31);
	float rim=smoothstep(10.,19.,max(abs(p.y),abs(p.x)*0.68)+3.1*(b-0.5));
	float lane=abs(p.y+0.72*sin(0.21*p.x)+0.7*(a-0.5));
	if(narrow){
		lane=min(lane,abs(abs(p.y)-9.2+0.55*(a-0.5)));
	}
	float cart=abs(lane-1.11+0.17*c);
	float track=1.-smoothstep(0.03,0.19,cart);
	float path=1.-smoothstep(0.96,3.5,lane+1.77*(b-0.5)+0.74*(c-0.5));
	float cover=smoothstep(0.32,0.64,0.58*a+0.37*b+0.28*c+0.17*rim-0.175);
	cover*=1.-path*(road ? 1. : 0.84);
	if(beach) cover*=1.-smoothstep(11.,18.,-p.y);
	float light=0.51*b+0.32*c+0.17*fine.r;
	vec3 sod=mix(vec3(0.176,0.222,0.129),vec3(0.641,0.567,0.324),smoothstep(0.31,0.76,light));
	vec3 dirt=mix(vec3(0.295,0.213,0.156),vec3(0.747,0.622,0.459),smoothstep(0.2,0.8,0.56*soil.r+0.44*b));
	vec3 earth=mix(dirt*vec3(0.865,0.909,0.94),sod*vec3(0.857,0.95,0.946),cover);
	vec2 stroke=normalize(vec2(1.,0.72*b-0.26));
	float paint=brush_mark(p,stroke,1.03,0.27)+0.62*brush_mark(p,vec2(0.83,0.56),0.45,0.115);
	earth*=1.0+paint*0.525;
	float stones=soil.g-0.5;
	earth*=0.95+stones*0.41+0.22*(fine.g-0.5)+0.28*(c-0.5);
	earth*=1.-(road ? 0.23 : 0.079)*track;
	earth*=1.-0.32*rim;
	// Gradient stored in the same coordinates as the sampled patch.
	vec2 grade=transpose(turn)*(soil.ba-0.5)*0.81+(fine.ba-0.5)*0.4;
	grade.y+=sign(p.y)*sign(lane-1.11)*track*0.21;
	if(pass_road){
		// Offset courses across the gateway. Break up the edges into packed
		// soil, cart ruts and exposed stone, keeping the centre easy to read.
		vec2 grid=p/vec2(.57,.91)+.068*(soil.ba-.5);
		grid.y+=.5*mod(floor(grid.x),2.);
		float slab=cobble(floor(grid));
		vec2 local=fract(grid)-.5;
		vec2 d=abs(local)*vec2(1.,.98);
		float border=max(d.x,d.y)+.20*max(0.,d.x+d.y-.75);
		float worn=border+.044*(fine.g-.5)+.03*slab;
		float seams=smoothstep(.436,.504,worn);
		float lip=smoothstep(.37,.45,worn)-seams;
		float erosion=abs(p.x)+1.5*abs(p.y)+3.2*(b-.5)+.9*(slab-.5);
		float paving=(1.-smoothstep(3.9,9.4,erosion))*(1.-smoothstep(2.65,3.32,abs(p.y)));
		vec3 stone=mix(vec3(.34,.32,.285),vec3(.63,.595,.51),slab);
		stone*=.96+.49*(soil.g-.5)+.38*(fine.r-.5)+.24*(c-.5);
		stone=mix(stone,vec3(.22,.192,.148),seams*.89);
		stone*=1.-track*.15;
		earth=mix(earth,stone,paving);
		grade+=paving*lip*sign(local)*(d.x>d.y ? vec2(.63,0.) : vec2(0.,.63));
		// Cool moss in the hollows, warm dust along the three approaches.
		earth*=mix(vec3(.72,.94,.98),vec3(1.15,1.04,.95),max(path,1.-cover));
		earth*=1.-.13*track;
		float footing=length(max(abs(vec2(p.x,abs(p.y)-4.55))-vec2(1.2,1.03),vec2(0.)));
		earth*=.52+.48*smoothstep(0.,1.13,footing);
	}
	float wave=0.;
	if(beach){
		float depth=-p.y+0.64*b;
		float ripple=hill(p*vec2(0.035,0.34)+vec2(TIME*0.011,TIME*0.02));
		float swell=hill(p*vec2(0.1,0.64)-vec2(TIME*0.011,TIME*0.01));
		vec3 sea=mix(vec3(0.048,0.235,0.283),vec3(0.49,0.653,0.596),0.66*ripple+0.34*swell);
		sea+=0.39*(1.-smoothstep(0.,0.43,abs(depth-19.6-ripple)));
		wave=smoothstep(19.,19.4,depth-ripple);
		earth=mix(earth,sea,wave);
		grade=mix(grade,vec2(ripple-0.5,swell-0.5)*0.58,wave);
	}
	NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(vec3(grade.x,1.0,grade.y)));
	ALBEDO=earth;
	ROUGHNESS=mix(0.92,0.27,wave);
	SPECULAR=mix(0.09,0.43,wave);
}
