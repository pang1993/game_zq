shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://gorge/air.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float night = 0.0;
uniform float quay_focus = 0.0;
uniform vec3 lanterns[10];
varying vec3 world;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = VERTEX;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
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
		float rib = (1.0-smoothstep(1.3,4.4,fwidth(line)))*(cos(line)+0.28*cos(2.0*line));
		float row = p.y*326.0;
		float lap = (1.0-smoothstep(1.6,4.8,fwidth(row)))*sin(row);
		tone *= 0.89 + 0.33*rib + 0.063*lap + 0.31*mottling + 0.18*grit;
		tone += vec3(0.054,0.067,0.081)*max(n.y,0.0);
	} else {
		float fiber = texture(grain,face*vec2(0.24,2.6)).r-0.5;
		tone *= 0.955 + 0.29*mottling + 0.22*fiber;
	}
	float haze = air_depth(-VERTEX.z);
	ALBEDO = aerial(tone,haze);
	// Local light pools are tied to the real lamps and are visible in
	// the mirrored viewport as well as on the gate and wooden boards.
	if (night*quay_focus>.001 && abs(world.y-1.5)<2.) {
		float glow=0.;
		for (int i=0;i<10;i++) {
			vec3 to_lamp=lanterns[i]-world;
			float r2=dot(to_lamp,to_lamp);
			float falloff=1.-smoothstep(.015,1.29,r2);
			glow+=falloff*falloff/(1.+9.*r2);
		}
		EMISSION=vec3(.83,.323,.053)*night*quay_focus*(1.-exp(-1.5*glow));
	}
	// Translucent paper panes are marked in the vertex alpha channel.
	if (abs(COLOR.a-0.875)<0.008) {
		float lit = smoothstep(0.23,0.84,night);
		EMISSION = vec3(1.32,0.385,0.045)*lit*(1.0-haze);
	}
}

void light() {
	float sun = smoothstep(-0.07,0.95,dot(NORMAL,LIGHT));
	vec3 bounce = vec3(0.421,0.437,0.429);
	float near_city = quay_focus*(1.0-night);
	bounce=mix(bounce,vec3(.34,.388,.47),near_city);
	vec3 key=mix(vec3(1.486,1.294,.965),vec3(1.64,1.39,1.04),near_city);
	DIFFUSE_LIGHT += mix(bounce,key,sun*ATTENUATION);
}
