shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform vec4 tint : source_color;
uniform sampler2D fabric : repeat_enable, filter_linear_mipmap;
uniform bool officer=false;
uniform float phase;
varying float fold;
void vertex(){
	float t=TIME*3.3+phase;
	float f=officer ? UV.y : UV.x;
	float w=8.4*UV.x+1.76*UV.y-t;
	float flutter=sin(w)+0.34*sin(2.32*w+t*0.4)+0.23*sin(4.7*w+t);
	float loose=officer ? (0.07*f+smoothstep(0.72,1.,f)*0.89) : f;
	VERTEX.z+=loose*flutter*0.126;
	VERTEX.y+=loose*loose*(0.055*sin(w)-0.048);
	VERTEX.x-=loose*0.059*cos(w*0.67);
	fold=0.876+0.173*cos(w)+0.077*cos(2.32*w+t*0.4)+0.067*sin(w*5.12);
}
void fragment(){
	vec4 grain=texture(fabric,UV*0.793);
	float fray=0.034*grain.r+0.018*grain.g;
	float end=1.;
	vec2 cloth=UV;
	if(officer){
		float tail=0.973-0.312*abs(fract(5.*UV.x)-0.28);
		if(UV.y>tail-fray*0.32) discard;
		cloth.y*=1.193;
	}else{
		end=0.937+abs(UV.y-0.5)*0.118-fray;
		end-=0.071*smoothstep(0.68,0.82,grain.r)*smoothstep(0.817,0.946,UV.x);
		if(UV.x>end) discard;
	}
	vec2 inset=min(cloth,vec2(end,1.)-cloth)*vec2(officer ? 0.62 : 0.843,1.);
	float hem=min(inset.x,inset.y);
	float embroidery=1.-smoothstep(0.011,0.017,hem);
	embroidery+=1.-smoothstep(0.002,0.006,abs(hem-0.029));
	if(officer && cloth.y>1.0) embroidery=0.;
	vec2 q=(UV-vec2(0.459,0.5))*vec2(0.843,1.);
	float angle=atan(q.y,q.x);
	float d=length(q);
	float circle=1.-smoothstep(0.006,0.012,abs(d-0.205));
	float crest=1.-smoothstep(0.11,0.128,d-0.054*pow(abs(cos(angle*6.0)),4.));
	float ring=smoothstep(0.035,0.049,d);
	if(!officer) embroidery=max(embroidery,max(circle,crest*ring));
	vec3 gold=vec3(0.897,0.704,0.387);
	vec3 base=mix(tint.rgb*(0.84+0.18*UV.y),gold,clamp(embroidery,0.,1.));
	ALBEDO=base*fold*(0.75+0.266*grain.r+0.21*grain.g);
}
void light(){
	float cloth=0.45+0.55*abs(dot(LIGHT,NORMAL));
	DIFFUSE_LIGHT+=vec3(0.651,0.704,0.784)+vec3(0.827,0.71,0.542)*cloth*ATTENUATION;
}
