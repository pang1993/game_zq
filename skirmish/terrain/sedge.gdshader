shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
varying float elevation;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	elevation=VERTEX.y;
	VERTEX.x+=0.131*VERTEX.y*VERTEX.y*sin(TIME*2.4+p.x*0.91+p.z*0.67);
}
void fragment(){
	ALBEDO=COLOR.rgb*(0.64+0.46*elevation);
}
void light(){
	DIFFUSE_LIGHT+=vec3(0.51,0.57,0.63)+vec3(0.87,0.71,0.49)*ATTENUATION;
}
