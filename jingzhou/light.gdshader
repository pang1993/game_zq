shader_type canvas_item;
#include "res://art/jianghan.gdshaderinc"
uniform float near_view=0.;
uniform float effects=1.;
uniform float daylight=1.0;
uniform float sunset=0.0;
uniform float windows=0.0;
uniform float side=1.0;
void fragment() {
	vec3 base=texture(TEXTURE,UV).rgb;
	// Only the near camera uses the miniature lens. The atlas remains sharp.
	float blur=near_view*effects*(1.-windows)*smoothstep(.24,.54,abs(UV.y-.51));
	if(blur>.01){
		vec2 d=TEXTURE_PIXEL_SIZE*blur*3.1;
		vec3 a=texture(TEXTURE,UV+d).rgb+texture(TEXTURE,UV-d).rgb;
		a+=texture(TEXTURE,UV+vec2(-d.x,d.y)).rgb+texture(TEXTURE,UV+vec2(d.x,-d.y)).rgb;
		base=mix(base,a*.25,blur*.78);
	}
	vec3 moon=base*vec3(0.30,0.428,0.61)+vec3(0.016,0.024,0.058);
	// Keep the light of bright amber paper windows through the cool night grade.
	float warm=smoothstep(.45,1.04,base.r)*smoothstep(.26,.92,base.r-base.b);
	moon+=windows*warm*vec3(.57,.205,.022);
	vec3 color=mix(moon,base,daylight);
	float sun=side>0.0?UV.x:1.0-UV.x;
	float edge=pow(sun,2.0)*(1.0-UV.y);
	float morning=windows*step(side,0.0);
	color=mix(color,color*vec3(1.21,0.935,0.751)+vec3(0.078,0.028,0.009),sunset*(1.-morning*.81));
	color=mix(color,color*vec3(.81,.983,1.19)+vec3(.003,.029,.046),morning*sunset);
	color+=sunset*edge*vec3(0.29,0.152,0.044);
	vec3 grade=mix(jianghan(color,UV,daylight),color,windows*.83);
	float rays=pow(max(0.,1.-distance(vec2(.89,.04),UV)),3.)*sunset;
	grade+=vec3(.24,.127,.055)*rays*near_view;
	COLOR=vec4(mix(color,grade,effects),1.0);
}
