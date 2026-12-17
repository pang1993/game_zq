shader_type spatial;
render_mode cull_disabled, unshaded;
varying float height;
varying float sunlight;
void vertex() {
	height = VERTEX.y;
	sunlight = dot(NORMAL,vec3(-0.775,0.53,0.345));
}
void fragment() {
	if (height < 0.035) {discard;}
	vec3 hills = mix(vec3(0.37,0.388,0.274),vec3(0.137,0.224,0.185),smoothstep(0.09,0.52,UV.x));
	ALBEDO = hills*(0.69+0.58*max(sunlight,0.0));
}
