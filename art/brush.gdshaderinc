// Short tapered strokes in the material's own coordinates. Offsetting each row
// keeps tips staggered. Fade out before the bristles alias when zooming out.
float brush_mark(vec2 pos, vec2 grain_dir, float length_scale, float breadth) {
	vec2 uv=vec2(dot(pos,grain_dir),dot(pos,vec2(-grain_dir.y,grain_dir.x)))/vec2(length_scale,breadth);
	float pixels=max(fwidth(uv.x),fwidth(uv.y));
	uv.x+=floor(uv.y)*0.618;
	vec3 q=fract(floor(uv).xyx*vec3(0.1031,0.11369,0.13787));
	q+=dot(q,q.yzx+19.19);
	vec3 seed=fract((q.xxy+q.yzz)*q.zyx);
	vec2 local=fract(uv)*2.0-1.0;
	local.y+=local.x*(seed.y-0.5)*0.63;
	float edge=abs(local.y)+0.33*abs(local.x)+0.24*local.x*local.x;
	float mark=1.0-smoothstep(0.45,0.82,edge+0.12*seed.z);
	mark*=1.0-smoothstep(0.71,1.0,abs(local.x));
	return (seed.x-0.5)*mark*(1.0-smoothstep(0.22,0.71,pixels));
}
