shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform vec3 ink : source_color;
uniform float age;
void fragment(){
	vec2 q=(UV-0.5)*2.;
	float d=length(q);
	float edge=1.-smoothstep(0.004,0.019,abs(d-0.923));
	float arc=1.-smoothstep(0.002,0.009,abs(d-0.873));
	float wave=fract(age*0.88);
	float pulse=(1.-smoothstep(0.,0.15,abs(d-(0.46+0.44*wave))))*(1.-wave);
	float ticks=step(0.74,cos(atan(q.y,q.x)*32.))*smoothstep(0.82,0.86,d)*(1.-smoothstep(0.879,0.883,d));
	float mark=abs(q.x)-0.28*q.y;
	float tip=(1.-smoothstep(0.006,0.023,abs(mark+0.174)))*step(q.y,0.84)*step(0.62,q.y);
	ALBEDO=ink;
	ALPHA=clamp(0.81*edge+arc*0.43+ticks*0.62+pulse*0.45+tip,0.,1.);
}
