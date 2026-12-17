shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform vec4 tint : source_color;
uniform float phase;
varying float fold;
void vertex() {
	float t = TIME*2.7+phase;
	float wave = UV.x*7.0-t+0.42*UV.y;
	float ripple = 0.063*sin(wave)+0.018*sin(wave*2.26)+0.031*sin(t*0.71);
	VERTEX.z += UV.x*ripple;
	VERTEX.y += UV.x*UV.x*(0.047*sin(3.0*UV.x+t)-0.046);
	fold = 0.912+UV.x*(0.17*cos(wave)+0.058*cos(wave*2.26));
}
void fragment() {
	float end = 0.87+abs(UV.y-0.5)*0.24;
	if (UV.x > end) {discard;}
	float seam = min(min(UV.y,1.0-UV.y),min(UV.x,end-UV.x));
	float mark = abs(UV.x-0.42)+abs(UV.y-0.5)*0.694;
	float border = 1.0-smoothstep(0.023,0.042,seam);
	float symbol = 1.0-smoothstep(0.113,0.136,mark);
	vec3 cloth = mix(tint.rgb,vec3(0.881,0.692,0.412),max(border,symbol));
	ALBEDO = cloth*fold;
}
void light() {
	float transmitted = abs(dot(LIGHT,NORMAL));
	DIFFUSE_LIGHT += mix(vec3(0.636,0.65,0.708),vec3(1.284,1.18,1.036),(0.55+0.45*transmitted)*ATTENUATION);
}
