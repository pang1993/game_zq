shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment(){
	ALBEDO=vec3(0.085,0.051,0.025);
	ALPHA=0.52*(1.-smoothstep(0.035,0.49,length(UV-0.5)));
}
