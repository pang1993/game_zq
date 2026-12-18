shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth_buffer : hint_depth_texture, filter_nearest, repeat_disable;
uniform float strength = 0.0;

vec3 point_at(vec2 uv, mat4 inv) {
	float z = textureLod(depth_buffer,uv,0.0).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec3 clip = vec3(uv,z)*2.0-1.0;
	#else
		vec3 clip = vec3(uv*2.0-1.0,z);
	#endif
	vec4 q = inv*vec4(clip,1.0);
	return q.xyz/q.w;
}

void vertex() {
	POSITION = vec4(VERTEX.xy,1.0,1.0);
}

void fragment() {
	vec3 p = point_at(SCREEN_UV,INV_PROJECTION_MATRIX);
	vec3 toward_camera = normalize(-p);
	float radius = 0.505;
	float pixels = clamp(0.5*radius*abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y/(-p.z),3.0,23.0);
	// Thin ink at depth breaks, sharing the existing close-range contact pass.
	vec2 px=1.0/VIEWPORT_SIZE;
	float ridge=0.;
	for (int axis=0;axis<2;axis++) {
		vec2 step_uv=axis==0 ? vec2(px.x,0.) : vec2(0.,px.y);
		float a=point_at(SCREEN_UV+step_uv,INV_PROJECTION_MATRIX).z;
		float b=point_at(SCREEN_UV-step_uv,INV_PROJECTION_MATRIX).z;
		ridge+=abs(a+b-2.*p.z);
	}
	float ink=smoothstep(0.0028,0.011,ridge/max(-p.z,0.01));
	vec2 dir = vec2(0.8,0.6);
	float blocked = 0.0;
	// Opposite samples cancel on an inclined plane. Reject large depth
	// jumps so edges of the one-kilometre terrain grid don't get inked.
	for (int j=0;j<10;j++) {
		float r = (float(j)+1.0)/10.0;
		vec2 offset = round(dir*max(1.0,r*pixels))/VIEWPORT_SIZE;
		vec3 a = point_at(SCREEN_UV+offset,INV_PROJECTION_MATRIX)-p;
		vec3 b = point_at(SCREEN_UV-offset,INV_PROJECTION_MATRIX)-p;
		float span = max(length(a),length(b));
		float bend = dot(toward_camera,a/max(0.0001,length(a))+b/max(0.0001,length(b)));
		blocked += smoothstep(0.316,1.45,bend)*(1.0-smoothstep(0.19,radius*1.72,span));
		dir = mat2(vec2(0.36236,0.93204),vec2(-0.93204,0.36236))*dir;
	}
	ALBEDO = vec3(0.101,0.074,0.046);
	ALPHA = min(0.615,blocked*0.105+0.321*ink)*strength*(1.0-smoothstep(50.0,92.0,-p.z));
}
