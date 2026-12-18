shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://gorge/air.gdshaderinc"
uniform vec3 sun_dir = vec3(-0.775,0.53,0.345);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 leaves;
varying vec3 world;
varying float trunk;

void vertex() {
	// Local UV is a branch marker. Bark and leaf clusters share one draw call.
	trunk = UV.x;
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float level = clamp((VERTEX.y-0.21)/1.65,0.0,1.0);
	vec3 n = normalize(mat3(MODEL_MATRIX)*NORMAL);
	float sun = smoothstep(-0.46,1.0,dot(n,normalize(sun_dir)));
	vec3 dark = COLOR.rgb*vec3(0.292,0.354,0.346)+vec3(0.01,0.032,0.036);
	vec3 top = COLOR.rgb*vec3(1.39,1.237,0.944)+vec3(0.077,0.061,0.026);
	leaves = mix(dark,top,(0.18+0.82*level)*(0.28+0.72*sun));
}
void fragment() {
	float close = 1.0-smoothstep(42.0,114.0,focus_depth);
	// Two projections break up the outline without moving the grain when the camera turns.
	float clusters = texture(grain,(world.xz+vec2(0.28,0.7)*world.y)*0.57).r;
	float fleck = texture(grain,(world.xy+vec2(-0.51,0.97)*world.z)*1.56).r;
	float density = clusters*0.52+fleck*0.48;
	float facing = abs(dot(NORMAL,VIEW));
	if(trunk<0.5 && density<close*(0.433-0.34*facing)) {discard;}
	vec3 leaf = leaves*(0.47+0.75*density+0.156*smoothstep(0.46,0.56,density));
	leaf += vec3(0.141,0.128,0.077)*smoothstep(0.53,0.76,density)*close;
	ALBEDO = aerial(mix(leaf,vec3(0.2,0.148,0.107),trunk),air_depth(-VERTEX.z));
}
void light() {
	DIFFUSE_LIGHT += mix(vec3(0.46,0.529,0.576),vec3(1.0),ATTENUATION);
}
