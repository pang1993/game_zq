shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float clock;
uniform float gallop;
void vertex() {
	float t=clock*5.8+VERTEX.x*10.0+VERTEX.z*3.0;
	float loose=smoothstep(0.0,0.99,-VERTEX.z);
	VERTEX.y+=loose*(0.075*sin(t)+0.037*sin(t*1.73)+0.28*gallop);
	VERTEX.x+=loose*(0.09*sin(clock*4.2)+0.05*sin(t*0.66));
}
void fragment(){
	ALBEDO=COLOR.rgb*(0.91+0.12*abs(dot(NORMAL,VIEW)));
	ROUGHNESS=0.78;
}
