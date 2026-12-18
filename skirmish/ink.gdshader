shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_test_disabled, depth_draw_never;

// Ink outline for the battlefield. A full-screen quad rebuilds view positions from
// the depth buffer and draws two kinds of line: silhouettes, where the linear depth
// bends sharply, and interior creases, where the surface normal flips between the
// four quadrants around the pixel (armour plates, straps, brick joints, blades).
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

uniform float width = 1.22;
uniform float width_far = 0.82;
uniform float fade_start = 12.0;
uniform float fade_end = 51.0;
uniform float fade_floor = 0.44;
uniform float threshold = 0.014;
uniform float softness = 0.05;
uniform float crease = 0.29;
uniform float crease_threshold = 0.17;
uniform float opacity = 0.64;
uniform vec3 ink : source_color = vec3(0.118, 0.083, 0.052);

void vertex(){
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec3 view_position(vec2 uv, mat4 inv_projection){
	float d = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#endif
	vec4 v = inv_projection * vec4(ndc, 1.0);
	return v.xyz / v.w;
}

void fragment(){
	mat4 inv_projection = INV_PROJECTION_MATRIX;
	vec3 p = view_position(SCREEN_UV, inv_projection);
	float c = -p.z;
	// Distant geometry gets a thinner, fainter line so that a forest of leaf
	// cards does not turn into a page of scribbles behind the troops.
	float span = clamp((c - fade_start) / max(fade_end - fade_start, 0.001), 0.0, 1.0);
	float strength = mix(1.0, fade_floor, span);
	vec2 px = width * mix(1.0, width_far, span) / VIEWPORT_SIZE;

	vec3 l = view_position(SCREEN_UV - vec2(px.x, 0.0), inv_projection);
	vec3 r = view_position(SCREEN_UV + vec2(px.x, 0.0), inv_projection);
	vec3 u = view_position(SCREEN_UV - vec2(0.0, px.y), inv_projection);
	vec3 d = view_position(SCREEN_UV + vec2(0.0, px.y), inv_projection);

	float bend = abs(l.z + r.z - 2.0 * p.z) + abs(u.z + d.z - 2.0 * p.z);
	float edge = smoothstep(threshold, softness, bend / max(c, 0.001));

	// One normal per quadrant, all wound the same way. A flat face returns the same
	// vector four times; a crease splits them, and the weakest pair sets the line.
	vec3 n1 = normalize(cross(r - p, d - p));
	vec3 n2 = normalize(cross(d - p, l - p));
	vec3 n3 = normalize(cross(l - p, u - p));
	vec3 n4 = normalize(cross(u - p, r - p));
	float agree = min(min(dot(n1, n2), dot(n1, n3)), min(min(dot(n1, n4), dot(n2, n4)), min(dot(n2, n3), dot(n3, n4))));
	float fold = smoothstep(crease_threshold, 1.0, 1.0 - agree) * crease;

	// A translucent line avoids copying and replacing the entire scene colour.
	ALBEDO = ink;
	ALPHA = max(edge, fold) * opacity * strength;
}
