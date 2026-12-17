shader_type canvas_item;
uniform float daylight=1.0;
uniform float sunset=0.0;
uniform float side=1.0;
void fragment() {
	vec3 base=texture(TEXTURE,UV).rgb;
	vec3 moon=base*vec3(0.30,0.428,0.61)+vec3(0.016,0.024,0.058);
	vec3 color=mix(moon,base,daylight);
	float sun=side>0.0?UV.x:1.0-UV.x;
	float edge=pow(sun,2.0)*(1.0-UV.y);
	color=mix(color,color*vec3(1.21,0.935,0.751)+vec3(0.078,0.028,0.009),sunset);
	color+=sunset*edge*vec3(0.29,0.152,0.044);
	COLOR=vec4(color,1.0);
}
