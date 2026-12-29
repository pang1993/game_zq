shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float clock=0.0;
uniform bool ash=false;
uniform float visibility=1.0;
varying float phase;

void vertex() {
	vec3 center=MODEL_MATRIX[3].xyz;
	phase=dot(center.xz,vec2(2.07,1.75));
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment() {
	float y=1.0-UV.y;
	float lift=clock*0.145+phase;
	float shift=0.23*y*y+0.076*y*sin(lift*2.8-y*6.0);
	float noise=texture(grain,vec2(UV.x*0.121,(UV.y+lift)*0.206)).r;
	float width=0.04+0.27*y;
	float drift=(noise-0.5)*y*0.42;
	float alpha=1.0-smoothstep(0.0,width,abs(UV.x-0.34-shift+drift));
	ALBEDO=ash ? vec3(.124,.092,.087) : vec3(0.862,0.857,0.784);
	ALPHA=visibility*alpha*noise*0.97*smoothstep(0.0,0.1,y)*(1.0-smoothstep(0.16,0.97,y));
}
