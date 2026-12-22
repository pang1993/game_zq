shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://art/brush.gdshaderinc"
uniform sampler2D sprig : filter_linear_mipmap, repeat_disable;
uniform bool river_mist=false;
varying float sky;
varying float bark;
varying vec3 here;
void vertex() {
	here=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	bark=step(UV.x,-0.5);
	float wind=sin(1.63*TIME+here.x*0.63+here.z*0.317)+0.44*sin(2.6*TIME+here.z);
	VERTEX.x+=wind*VERTEX.y*0.009;
	sky=clamp(VERTEX.y*0.79+0.3,0.0,1.0);
}
void fragment(){
	vec4 leaf=texture(sprig,UV);
	float dab=brush_mark(UV,vec2(0.68,0.73),0.15,0.056);
	if (bark<0.5 && leaf.a<0.31) discard;
	vec3 wood=vec3(0.247,0.178,0.12)*(0.85+0.21*sin(here.x*53.+here.z*64.));
	vec3 blade=COLOR.rgb*(0.49+leaf.r*1.06+0.41*dab);
	blade=mix(blade,blade*vec3(1.08,1.01,0.74),sky*0.74);
	float haze=0.78*smoothstep(33.,144.,-VERTEX.z);
	if(river_mist) haze=0.67*smoothstep(7.,39.,length(here-CAMERA_POSITION_WORLD));
	ALBEDO=mix(wood,blade,(1.-bark)*leaf.g)*(1.-haze);
	EMISSION=(river_mist?vec3(0.61,0.665,0.595):vec3(0.57,0.56,0.429))*haze;
}
void light(){
	float side=abs(dot(NORMAL,LIGHT));
	vec3 sun=vec3(0.971,0.818,0.573)*(0.51+0.49*side)*ATTENUATION;
	DIFFUSE_LIGHT+=vec3(0.438,0.423,0.37)+sun*sky;
}
