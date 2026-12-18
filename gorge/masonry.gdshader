shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://gorge/air.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = VERTEX;
	n = NORMAL;
}

float hash21(vec2 id) {
	vec3 q = fract(id.xyx*vec3(0.1031,0.11369,0.13787));
	q += dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}

void fragment() {
	vec3 tone = COLOR.rgb;
	vec2 face = abs(n.y)>0.74 ? p.xz : vec2(p.x+p.z,p.y);
	float mottling = texture(grain,face*0.18).r-0.5;
	float grit = texture(grain,face*1.3).r-0.5;
	// Vertex alpha identifies stone, tile or timber and plaster.
	if (COLOR.a < 0.4) {
		vec2 uv = face*vec2(9.6,21.5);
		vec2 aa = fwidth(uv);
		uv.x += 0.5*mod(floor(uv.y),2.0);
		vec2 f = abs(fract(uv)-0.5);
		float joints = smoothstep(0.408,0.49,max(f.x,f.y));
		float fade = 1.0-smoothstep(0.24,0.91,aa.y);
		float courses = (hash21(floor(uv))-0.5)*0.327 - 0.33*joints;
		// Splash staining is strongest on the bottom courses and at the feet of piers.
		float damp = (1.0-smoothstep(-0.015,0.31,p.y+0.19*mottling+0.06*grit))*(1.0-abs(n.y));
		tone *= (0.963+fade*courses+0.32*mottling+0.23*grit)*mix(vec3(1.0),vec3(0.584,0.65,0.635),damp);
	} else if (COLOR.a < 0.8) {
		// Alternating ridges and channels. Filter them out before they shimmer.
		float line = (abs(n.z)>abs(n.x) ? p.x : p.z)*205.0;
		float rib = (1.0-smoothstep(1.3,4.4,fwidth(line)))*cos(line);
		float row = p.y*326.0;
		float lap = (1.0-smoothstep(1.6,4.8,fwidth(row)))*sin(row);
		tone *= 0.97 + 0.22*rib + 0.088*lap + 0.31*mottling + 0.18*grit;
		tone += vec3(0.058,0.051,0.039)*max(n.y,0.0);
	} else {
		float fiber = texture(grain,face*vec2(0.24,2.6)).r-0.5;
		tone *= 0.955 + 0.29*mottling + 0.22*fiber;
	}
	ALBEDO = aerial(tone,air_depth(-VERTEX.z));
}

void light() {
	float sun = smoothstep(-0.07,0.95,dot(NORMAL,LIGHT));
	vec3 bounce = vec3(0.421,0.437,0.429);
	DIFFUSE_LIGHT += mix(bounce,vec3(1.486,1.294,0.965),sun*ATTENUATION);
}
