shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, cull_disabled;
uniform sampler2D surface_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear;
uniform float clock;
uniform float density;
uniform float focus;
uniform vec3 sun_dir;

void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}

void fragment(){
	float z=textureLod(surface_depth,SCREEN_UV,0.).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z=z*2.-1.;
#endif
	vec4 point=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*(point.xyz/point.w);
	vec3 end=CAMERA_POSITION_WORLD+ray;
	// Integrate the final stretch below the roofline. Taller structures
	// emerge through the mist while the low water stays cool and hazy.
	float slope=max(.13,-normalize(ray).y);
	float path=clamp((2.8-end.y)/slope,0.,min(length(ray),13.));
	vec2 flow=vec2(.006,-.002)*clock;
	float cloud=0.;
	for(int i=0;i<4;i++){
		vec3 p=end-normalize(ray)*path*(float(i)+.5)*.25;
		vec2 uv=p.xz*vec2(.041,.081);
		float w=texture(grain,uv+flow).r+.38*texture(grain,uv*2.1-flow).r;
		cloud+=smoothstep(.4,.98,w)*exp(-.87*max(p.y,0.));
	}
	float behind=smoothstep(.88,1.96,length(ray)/focus);
	float backlight=smoothstep(-.85,.9,dot(normalize(ray),sun_dir));
	ALBEDO=mix(vec3(.71,.825,.86),vec3(1.,.86,.63),backlight);
	ALPHA=density*clamp(.037*cloud*path+.32*behind,0.,.72);
}
