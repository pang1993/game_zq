shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_test_disabled, depth_draw_never;
uniform sampler2D view_color : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float distance_to_focus;
#include "res://art/jianghan.gdshaderinc"
uniform float opacity=1.;

void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}

void fragment(){
	vec2 uv=SCREEN_UV;
	float z=texture(depth_tex,uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z=z*2.-1.;
#endif
	vec4 view=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,z,1.);
	float depth=-view.z/view.w;
	float far_shot=smoothstep(14.,49.,distance_to_focus);
	float span=abs(depth-distance_to_focus)/distance_to_focus;
	float blur=smoothstep(0.077+far_shot*0.18,0.59,span)*(1.-far_shot);
	vec3 c=texture(view_color,uv).rgb;
	// Explicit aperture samples also work without screen mipmaps on OpenGL.
	if(blur>0.025){
		vec2 axis=vec2(1.,0.);
		mat2 rotate=mat2(vec2(-.73737,.67549),vec2(-.67549,-.73737));
		float radius=mix(6.3,2.6,smoothstep(6.,26.,distance_to_focus))*blur;
		for(int i=1;i<=18;i++){
			axis=rotate*axis;
			vec2 delta=axis*sqrt(float(i)/18.)*radius/VIEWPORT_SIZE;
			c+=texture(view_color,uv+delta).rgb;
		}
		c/=19.;
	}
	float luma=dot(c,vec3(.299,.587,.114));
	vec3 shadow=vec3(0.02,0.047,0.091)*(1.-smoothstep(0.09,0.57,luma));
	c=mix(vec3(luma),c,1.05-blur*.20);
	c=(c-0.39)*1.11+0.39+shadow;
	c*=vec3(1.0,1.01,1.08);
	c=mix(c,vec3(.35,.51,.58),blur*.12);
	c+=max(luma-.65,0.)*vec3(.39,.26,.13);
	vec2 q=uv-.5;
	float vignette=1.-0.43*smoothstep(.057,.49,dot(q,q));
	float sun=pow(clamp(1.-length(uv-vec2(.17,-.12)),0.,1.),3.);
	ALBEDO=jianghan(c*mix(1.,vignette,.26)+vec3(.28,.207,.112)*sun,uv,1.);
	ALPHA=opacity;
}
