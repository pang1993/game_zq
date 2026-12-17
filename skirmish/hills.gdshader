shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
varying vec3 slope;
void vertex(){
	pos=VERTEX;
	slope=NORMAL;
}
void fragment(){
	vec3 n=normalize(slope);
	// Rock strata wrap around the headlands, moss clings to shelves.
	vec2 uv=vec2(pos.x+pos.z*0.53,pos.y+pos.z*0.124);
	vec4 grain=texture(relief,uv*vec2(0.044,0.018));
	vec4 chips=texture(relief,uv*0.157);
	float bands=texture(relief,uv*vec2(0.008,0.114)+grain.r*0.064).r;
	float strata=grain.r*0.62+bands*0.38;
	float meadow=smoothstep(0.41,0.897,n.y+0.68*(chips.r-0.5));
	vec3 forest=mix(vec3(0.091,0.156,0.132),vec3(0.346,0.393,0.195),grain.r);
	vec3 rock=mix(vec3(0.134,0.161,0.161),vec3(0.584,0.537,0.449),strata);
	vec3 cliff=mix(rock,forest,meadow)*(0.73+0.57*chips.g);
	n=normalize(n+vec3(grain.b-0.5,grain.a-0.5,chips.r-0.5)*0.92);
	float sun=smoothstep(-0.04,1.,dot(n,normalize(vec3(-0.79,0.48,0.39))));
	cliff*=vec3(0.472,0.561,0.647)+sun*vec3(0.94,0.797,0.543);
	float mist=0.094+smoothstep(34.,163.,-VERTEX.z)*0.753+0.156*exp(-max(0.,pos.y+grain.r*4.)*0.102);
	vec3 air=mix(vec3(0.58,0.678,0.709),vec3(0.909,0.856,0.736),smoothstep(0.53,1.0,mist));
	ALBEDO=mix(cliff,air,min(0.963,mist));
}
