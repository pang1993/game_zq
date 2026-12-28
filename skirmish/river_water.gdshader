shader_type spatial;
render_mode cull_disabled;
uniform float clock;
uniform float flow=1.;
uniform vec4 fleet[14];
varying vec2 coord;
float hash(vec2 a){
	return fract(sin(dot(a,vec2(13.71,78.37)))*41731.779);
}
float noise(vec2 a){
	vec2 f=fract(a);
	f=f*f*(3.-2.*f);
	vec2 b=floor(a);
	return mix(mix(hash(b),hash(b+vec2(1,0)),f.x),mix(hash(b+vec2(0,1)),hash(b+vec2(1,1)),f.x),f.y);
}
void vertex(){
	coord=VERTEX.xz;
}
void fragment(){
	vec2 p=floor(coord*vec2(17.,10.))/vec2(17.,10.);
	float t=floor(clock*12.)*flow/12.;
	vec2 q=p*vec2(0.45,1.5);
	float n=noise(q+vec2(t*.22,0.));
	float ripple=noise(q*4.6+vec2(-t,0.1*t)+n*1.8);
	float glitter=noise(q*vec2(6.5,16.)+vec2(t,0.)+ripple*1.5);
	float lines=sin(q.y*11.+n*10.+ripple*3.+t);
	vec3 base=mix(vec3(.037,.132,.145),vec3(.105,.32,.30),n);
	base=mix(base,vec3(.48,.53,.415),smoothstep(0.,14.,-p.y)*.62);
	base+=.045*lines+.052*(ripple-.5);
	float light=smoothstep(.59,.94,glitter+.12*lines)*(.1+.86*exp(-.027*pow(abs(p.x+4.+n*4.),2.)));
	float foam=0.;
	for(int j=0;j<14;j++){
		vec4 f=fleet[j];
		if(f.w<=0.)continue;
		vec2 d=(p-f.xy)/f.w;
		d.x*=f.z;
		d.y+=.14*lines;
		float dist=length(d*vec2(.46,1.));
		// A dark broken reflection directly below the waterline.
		vec2 reflected=d-vec2(-.18,.35+.15*ripple);
		float shade=1.-smoothstep(.64,1.22,length(reflected*vec2(.44,1.65)));
		base=mix(base,vec3(.011,.042,.05),shade*.88);
		light*=1.-shade;
		float wake=abs(abs(d.y)-.9+min(0.,d.x)*.32);
		foam+=(1.-smoothstep(.02,.45,wake))*smoothstep(-5.,-.6,d.x)*(1.-smoothstep(.8,1.65,d.x));
		foam+=1.-smoothstep(0.,.19,abs(dist-.93));
	}
	base=mix(base,vec3(.72,.83,.72),clamp(foam*(ripple+.24*glitter),0.,.94));
	ALBEDO=base;
	EMISSION=vec3(.82,.62,.34)*light;
	ROUGHNESS=.38;
	SPECULAR=.2;
}
