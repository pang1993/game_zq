shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, cull_disabled;

uniform sampler2D surface_depth : hint_depth_texture, filter_nearest, repeat_disable;
varying vec3 foot;
varying vec2 radii;

void vertex() {
	// Reuse the sprite instances. The cart's long shadow follows the same
	// screen-facing axis as its wheels, even when the camera circles it.
	foot=MODEL_MATRIX[3].xyz;
	bool cart=INSTANCE_CUSTOM.x>=12.;
	float scale=INSTANCE_CUSTOM.y*(cart ? 219. : 455.);
	radii=(cart ? vec2(.79,.235) : vec2(.235,.133))*scale;
	VERTEX=(VIEW_MATRIX*vec4(foot,1.)).xyz+vec3(VERTEX.xy*radii*vec2(2.2,3.0),0.);
	MODELVIEW_MATRIX=mat4(1.);
}

void fragment() {
	// Intersect with the visible deck, planks or sloping field. No flat
	// decal hanging over the edge of the pier or crossing the actor.
	float z=textureLod(surface_depth,SCREEN_UV,0.).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z=z*2.-1.;
#endif
	vec4 pos=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	vec3 delta=(INV_VIEW_MATRIX*vec4(pos.xyz/pos.w,1.)).xyz-foot;
	vec2 right=INV_VIEW_MATRIX[0].xz;
	vec2 axes=vec2(dot(delta.xz,right),dot(delta.xz,vec2(-right.y,right.x)))/radii;
	float r=dot(axes,axes);
	float contact=(1.-smoothstep(.019,.089,abs(delta.y)))*(1.-smoothstep(.012,.038,delta.y));
	ALBEDO=vec3(.073,.044,.05);
	ALPHA=contact*(.38*exp(-3.*r)+.34*exp(-12.*r))*(1.-smoothstep(.79,1.,r));
}
