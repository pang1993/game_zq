shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform sampler2D gravel : repeat_enable, filter_linear_mipmap;
uniform bool full_scale;
varying vec3 p;
varying vec3 n;
void vertex(){
	// The playable gate is already in metres. Distant fort models are
	// scaled up after construction and use miniature coordinates.
	p=VERTEX*(full_scale ? 0.163 : 1.0);
	n=NORMAL;
}
float hash(vec2 cell){
	vec3 seed=fract(cell.xyx*vec3(0.1031,0.11369,0.13787));
	seed+=dot(seed,seed.yzx+19.19);
	return fract((seed.x+seed.y)*seed.z);
}
void fragment(){
	vec3 tint=COLOR.rgb;
	vec2 face=abs(n.y)>0.74 ? p.xz : vec2(p.x+p.z,p.y);
	vec4 grit=texture(gravel,face*1.53);
	float stains=texture(gravel,face*vec2(0.48,0.2)).r;
	if(COLOR.a<0.4){
		vec2 uv=face*vec2(11.2,26.0)+0.09*vec2(grit.r,grit.g);
		float fade=1.-smoothstep(0.22,0.89,fwidth(uv.y));
		uv.x+=0.5*mod(floor(uv.y),2.);
		vec2 f=fract(uv);
		float edge=max(abs(f.x-0.5),abs(f.y-0.5));
		float joint=smoothstep(0.425,0.494,edge);
		float bevel=(1.-smoothstep(0.,0.064,abs(f.y-0.878)))*0.097;
		float moss=1.-smoothstep(0.032,0.3,p.y+0.36*(stains-0.5)+0.14*(grit.r-0.5));
		float block=(hash(floor(uv))-0.5)*0.286+bevel-joint*0.365;
		float rain=texture(gravel,face*vec2(2.7,0.22)).r;
		tint=mix(tint,vec3(dot(tint,vec3(0.299,0.587,0.114))),0.28);
		tint*=0.802+fade*block+0.43*(grit.r-0.5)+0.61*(grit.g-0.5)+0.38*(rain-0.5);
		tint*=mix(vec3(1.),vec3(0.45,0.52,0.388),moss*(1.-abs(n.y)));
	}else if(COLOR.a<0.8){
		float line=(abs(n.z)>abs(n.x) ? p.x : p.z)*199.;
		float channel=cos(line)*(1.-smoothstep(1.8,4.2,fwidth(line)));
		float overlap=sin(p.y*339.)*(1.-smoothstep(1.6,4.,fwidth(p.y)*339.));
		tint*=0.923+0.251*channel+0.13*overlap+0.3*grit.r;
		tint+=vec3(0.038,0.063,0.072)*max(n.y,0.);
	}else{
		float fiber=texture(gravel,face*vec2(4.67,0.31)).r;
		tint*=0.94+0.49*(fiber-0.5)+0.48*(grit.g-0.5);
		if(full_scale){
			float grain=texture(gravel,face*vec2(18.,1.1)).r;
			tint*=0.85+0.38*(grain-0.35)+0.12*smoothstep(0.,.46,p.y);
		}
	}
	float air=0.29*smoothstep(19.,117.,-VERTEX.z);
	EMISSION=vec3(0.602,0.576,0.478)*air;
	ALBEDO=tint*(1.-air);
}
void light(){
	float sun=smoothstep(-0.19,0.874,dot(NORMAL,LIGHT));
	DIFFUSE_LIGHT+=vec3(0.413,0.451,0.44)+vec3(0.981,0.852,0.64)*sun*ATTENUATION;
}
