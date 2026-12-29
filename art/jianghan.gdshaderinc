// Shared display palette. Apply to the rendered stage before any lettering.
vec3 jianghan(vec3 base, vec2 uv, float daylight) {
	float y=dot(base,vec3(.26,.65,.09));
	float shade=1.-smoothstep(.06,.49,y);
	float glint=smoothstep(.54,.95,y);
	vec3 c=mix(vec3(y),base,1.09);
	c=mix(c,c*vec3(.72,.94,1.03)+vec3(.012,.025,.04),shade*.83);
	c+=glint*vec3(.122,.078,.015)*daylight;
	vec2 p=uv-.5;
	c*=1.-.30*smoothstep(.085,.49,dot(p,p));
	// A stationary, unobtrusive two-pixel grain so the silhouettes stay crisp.
	float grain=fract(52.982*fract(dot(floor(uv*vec2(720.,450.)),vec2(.06711,.005837))));
	return clamp(c+(grain-.5)*.013,vec3(0.),vec3(1.));
}
