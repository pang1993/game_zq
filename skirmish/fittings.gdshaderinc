// Classify the palette before interpolation so that the hundreds of animated
// soldiers and the rider can share one draw per mesh and still have distinct
// silk, iron, hide and brass responses. Use rest coordinates to keep detail
// attached to each joint when the infantry shader deforms it.
#include "res://art/brush.gdshaderinc"
uniform sampler2D weave : repeat_enable,filter_linear_mipmap;
varying vec3 rest;
varying float polish;
varying float plates;
varying float brass;
varying vec3 vertical;
vec3 fittings(vec3 at,vec3 paint){
	float iron=step(0.18,paint.b)*step(paint.r+0.034,paint.b)*step(paint.g-0.006,paint.b);
	float silver=step(0.54,min(paint.r,paint.b));
	float brass_v=step(0.55,paint.r)*step(paint.b+0.24,paint.g)*step(paint.g+0.1,paint.r);
	float polish_v=max(max(0.79*iron,silver),0.96*brass_v);
	float plates_v=iron*step(paint.b,paint.g+0.056)*step(paint.b,0.37)*step(0.69,at.y)*step(at.y,1.375);
	return vec3(polish_v,plates_v,brass_v);
}
vec3 material_color(vec3 tone){
	vec2 uv=vec2(rest.x+rest.z*0.62,rest.y-rest.z*0.161);
	vec4 fiber=texture(weave,uv*vec2(0.94,0.53));
	float variation=0.91+0.32*(fiber.r-0.44)+0.31*(fiber.g-0.5);
	variation+=0.31*brush_mark(uv,vec2(0.57,0.82),0.114,0.029);
	vec2 lacing=vec2(rest.x+rest.z*0.77,rest.y)*vec2(23.0,12.1);
	vec2 pixels=fwidth(lacing);
	float fade=1.-smoothstep(0.36,0.98,max(pixels.x,pixels.y));
	vec2 tile=fract(lacing);
	float seam=smoothstep(0.034,0.122,min(tile.x,1.-tile.x));
	float stud=1.-smoothstep(0.068,0.19,length((tile-vec2(0.52,0.71))*vec2(1.,1.67)));
	tone*=variation+plates*fade*(0.41*seam-0.31+0.16*tile.y);
	tone+=plates*fade*stud*vec3(0.56,0.375,0.171);
	return tone;
}
void light(){
	// Skylight and a broad ground bounce, then a tight warm glint at the rim.
	float front=dot(NORMAL,LIGHT);
	float facing=clamp(dot(NORMAL,VIEW),0.,1.);
	float rim=pow(1.-facing,3.);
	float top=dot(NORMAL,vertical);
	float lit=clamp(front*0.91+0.162,0.,1.)*ATTENUATION;
	float gloss=clamp(dot(NORMAL,normalize(LIGHT+VIEW)),0.,1.);
	// Broad warm planes, a cool reflected half-tone and small gold highlights.
	lit=mix(lit,0.57*smoothstep(0.16,0.31,lit)+0.43*smoothstep(0.67,0.83,lit),0.54);
	vec3 sky=vec3(0.392,0.367,0.345)+top*vec3(0.126,0.136,0.142);
	DIFFUSE_LIGHT+=sky+lit*vec3(1.0,0.83,0.56);
	vec3 shine=mix(vec3(0.955,0.938,0.847),vec3(1.,0.674,0.326),brass);
	float spec=pow(gloss,18.+46.*polish)*(0.013+0.39*polish)*ATTENUATION;
	float edge=rim*(0.042+0.139*polish+0.084*lit);
	SPECULAR_LIGHT+=shine*(edge+spec)+vec3(0.062,0.084,0.094)*polish*max(0.,top);
}
