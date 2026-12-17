// The landscape, roofs and tree crowns share the same distance haze.
// Calibration is relative to the focus plane at each zoom level.
uniform float focus_depth = 286.0;
float air_depth(float depth) {
	float offset = depth - focus_depth;
	float far_hills = smoothstep(-0.07,0.76,offset/(focus_depth+12.0));
	float panorama = smoothstep(94.0,262.0,focus_depth);
	return clamp(0.74*far_hills+0.215*panorama*smoothstep(-0.18,0.3,offset/focus_depth),0.0,0.92);
}
vec3 aerial(vec3 color, float haze) {
	vec3 sky = mix(vec3(0.539,0.631,0.682),vec3(0.865,0.847,0.764),smoothstep(0.21,0.84,haze));
	return mix(color,sky,haze);
}
