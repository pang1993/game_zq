// Water and floodplain use a shared distance to the river centreline.
uniform float rainfall=0.;
uniform float quay_focus=0.;
uniform float night=0.;
uniform vec4 ship;
uniform sampler2D mirror : repeat_disable, filter_linear;
uniform float mirror_cutoff = 78.0;

uniform vec4 flotilla[6];
uniform int wake_count = 0;

float hull_foam(vec2 p, vec4 hull, float fine, float froth) {
	// Foam follows the moving hull and breaks apart down the wake.
	float size = length(hull.zw);
	if(size < 0.001) { return 0.0; }
	vec2 heading = hull.zw/size;
	vec2 delta = (p-hull.xy)/size;
	float aft = -dot(delta,heading);
	float across = abs(dot(delta,vec2(heading.y,-heading.x)));
	float spread = 0.463+aft*0.188;
	float trail = 1.0-smoothstep(0.009,0.105+0.042*max(aft,0.0),abs(across-spread+(fine-0.5)*0.22));

	float wake = (0.36+froth*0.57)*trail+0.31*froth*(1.0-smoothstep(0.0,max(spread+0.2,0.01),across));
	wake *= smoothstep(-0.93,0.5,aft)*(1.0-smoothstep(0.84,5.2,aft));
	return wake;
}

vec3 channel(vec2 p, float shore, float broad, float fine, float glint, vec2 screen, vec3 view_dir) {
	float t = TIME*0.013;
	vec2 q = p*vec2(0.076,0.456);
	float a = fb(q+vec2(-t,t*0.42));
	float b = fb(q*vec2(0.74,1.4)+vec2(t*0.6,-t));
	float wave = (a+b)*0.5;
	float shallows = smoothstep(0.73,1.93,shore+0.16*(fine-0.5));
	vec3 water = mix(vec3(0.063,0.196,0.197),vec3(0.202,0.398,0.346),broad);
	water = mix(water,vec3(0.343,0.395,0.329),0.67*shallows);
	float glancing = pow(1.0-clamp(view_dir.y,0.0,1.0),2.0);
	vec3 sky = vec3(0.581,0.752,0.805);
	if (focus_depth < mirror_cutoff) {
		// A Y flip keeps the reflected points on the same horizontal baseline.
		vec2 warp = vec2(a-b,3.2*(wave-0.5))*0.017;
		// Quieter ripples close to the moorings preserve the hull silhouette.
		float ripple = fb(q*vec2(1.65,3.21)-vec2(t*.7,t*1.24))-.5;
		warp = mix(warp,warp*vec2(.57,.48)+vec2(ripple*.002,ripple*.014),quay_focus);
		vec2 uv = vec2(screen.x,1.0-screen.y)+warp;
		vec3 reflected = texture(mirror,uv).rgb;
		float edge = min(min(uv.x,uv.y),min(1.0-uv.x,1.0-uv.y));
		float weight = smoothstep(0.0,0.037,edge)*(1.0-smoothstep(mirror_cutoff-24.0,mirror_cutoff,focus_depth));
		sky = mix(sky,reflected*vec3(0.749,0.886,0.96),weight);
		// Spread warm light along the ripples, sampling the actual mirror so
		// the streaks move with the camera and vanish when a lamp is hidden.
		if (night*quay_focus>.001) {
			float amber=0.;
			for (int i=-3;i<=3;i++) {
				vec2 sample_uv=uv+vec2(.005*(a-b),float(i)*.012+.022*ripple);
				vec3 source=texture(mirror,sample_uv).rgb;
				amber+=smoothstep(.35,.87,source.r-source.b)*smoothstep(.58,.99,source.r)
					*(1.-abs(float(i))*.17);
			}
			sky+=vec3(1.49,.479,.072)*amber*weight*night*quay_focus*(.34+.79*wave);
		}
	}
	float fresnel=mix(.186+.364*glancing,.45+.49*glancing,quay_focus);
	water=mix(water,sky,fresnel);
	float shine=1.-quay_focus*(.58+.39*night);
	water += vec3(0.161,0.197,0.182)*(wave-0.46);
	vec3 sun = normalize(sun_dir);
	vec3 wave_normal = normalize(vec3((a-0.5)*0.59,1.0,(b-0.5)*0.79));
	// Short broken reflections in patches of rippled water.
	water+=shine*vec3(0.86,0.783,0.502)*smoothstep(0.24,0.48,glint)*smoothstep(0.427,0.663,wave);
	float sparkle = pow(max(dot(reflect(-sun,wave_normal),view_dir),0.0),74.0);
	water += shine*vec3(0.96,0.862,0.68)*(0.48*smoothstep(0.643,0.746,wave)+sparkle*0.77);
	float froth = smoothstep(0.39,0.69,a+0.14*b);
	float wake = hull_foam(p, ship, fine, froth);
	if(focus_depth < 88.0) {
		for(int i = 0; i < wake_count; i++) {
			wake = max(wake, hull_foam(p, flotilla[i], fine, froth));
		}
	}
	float lace = 1.-smoothstep(.022,.096,abs(shore-1.72+.12*sin(TIME*1.35+p.x*2.)+.16*(fine-.5)));
	water=mix(water,vec3(.49,.77,.68),.28*shallows*quay_focus);
	water+=vec3(.42,.47,.39)*lace*froth*quay_focus;
	if (rainfall>.01 && focus_depth<62.) {
		vec2 tile=p*2.45;
		float age=fract(TIME*1.6+fract(dot(floor(tile),vec2(.163,.425))));
		vec2 offset=fract(sin(mat2(vec2(5.7,19.1),vec2(83.7,11.4))*floor(tile))*441.08);
		float ring=abs(length(fract(tile)-.31-offset*.38)-age*.30);
		water+=rainfall*(1.-age)*.24*(1.-smoothstep(.012,.047,ring));
	}
	return mix(water,vec3(0.879,0.902,0.831),min(wake,1.0));
}
