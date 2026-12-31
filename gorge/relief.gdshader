shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://gorge/air.gdshaderinc"
#include "res://art/brush.gdshaderinc"
uniform vec3 sun_dir = vec3(-0.775,0.53,0.345);
uniform sampler2D roads : repeat_disable, filter_linear_mipmap;
uniform vec2 road_extent;
uniform vec2 road_center;
uniform float half_width=320.;
uniform float north_limit=246.0;
uniform bool show_routes;
uniform float dawn=0.0;
uniform vec4 south_gate;
uniform vec4 xiangyang;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
varying vec3 face;

void vertex() {
	pos = VERTEX;
	face = NORMAL;
}

float fb(vec2 p) { return texture(grain,p).r; }
#include "res://gorge/river.gdshaderinc"

float field_hash(vec2 grid) {
	vec3 q = fract(grid.xyx*vec3(0.1031,0.103,0.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

// Curved boundaries shared between neighbouring plots. Fade the furrows
// before they become smaller than a pixel on the overview.
vec3 paddies(vec2 p, vec3 loam, float coverage, float detail) {
	vec2 q = mat2(vec2(0.86,-0.51),vec2(0.51,0.86))*p;
	q += 1.12*sin(q.yx*vec2(0.24,0.168))+0.42*sin(q.yx*0.47);
	vec2 cell = q*vec2(0.64,1.31);
	float seed = field_hash(floor(cell));
	vec2 rim = min(fract(cell),1.0-fract(cell));
	vec2 aa = max(fwidth(cell),vec2(0.001));
	vec2 edge = smoothstep(vec2(0.02),vec2(0.02)+aa*0.74,rim);
	float grove = smoothstep(0.35,0.66,coverage);
	vec3 crop = mix(vec3(0.319,0.389,0.225),vec3(0.711,0.586,0.322),seed);
	crop = mix(crop,vec3(0.238,0.369,0.243),smoothstep(0.84,1.0,seed));
	float furrow = sin(cell.y*37.7) * (1.0-smoothstep(0.064,0.17,aa.y));
	// Follow the local plough direction, including the bends at plot boundaries.
	float stroke = brush_mark(q,vec2(1.,0.),0.6,0.12);
	crop *= 1.0 + stroke*0.49;
	crop += detail*0.085 + 0.018*furrow;
	vec3 berm = mix(loam*0.88,vec3(0.59,0.503,0.346),0.45);
	crop = mix(berm,crop,edge.x*edge.y);
	return mix(loam,crop,grove*0.92);
}

void fragment(){
	vec2 p = pos.xz;
	float height = UV.x;
	vec3 norm = normalize(face);
	float rough = fb(p*0.049);
	float fine = fb(p*0.282);
	float broad = fb(p*0.009);
	float detail = 0.44*rough+0.56*fine-0.5;
	float bank = UV.y + (rough-0.5)*0.31 + (fine-0.5)*0.13;
	float forest = smoothstep(0.07,0.46,height+0.33*(broad-0.46)+0.13*(rough-0.5));
	vec3 loam = mix(vec3(0.306,0.371,0.231),vec3(0.548,0.523,0.298),smoothstep(0.18,0.793,broad+0.17*detail));
	float flatness = smoothstep(0.94,0.998,norm.y)*(1.0-smoothstep(0.135,0.39,height));
	float crops = fb(p*0.018+0.34)+0.18*detail+0.039;
	loam = mix(loam,paddies(p,loam,crops,detail),flatness*smoothstep(2.5,4.5,bank)*COLOR.a);
	vec3 grove = mix(vec3(0.117,0.218,0.183),vec3(0.323,0.388,0.245),smoothstep(0.11,0.905,broad+0.19*(rough-0.5)));
	vec3 albedo = mix(loam,grove,forest);
	// Across steep banks use both plan and vertical projections so the
	// limestone beds wrap around a spur instead of stretching over a wall.
	float slope = 1.0-norm.y;
	float gorge = smoothstep(0.24,0.88,height)*(1.0-smoothstep(5.5,11.6,bank));
	float rock = smoothstep(0.15,0.506,slope+0.059*gorge+0.282*(rough-0.5)+0.18*detail);
	vec2 strata_uv = vec2(p.x+p.y*0.68,pos.y+0.153*p.y+0.28*rough+0.115*(fine-0.5));
	float strata = fb(strata_uv*vec2(0.121,0.305));
	float ledge=abs(fract(strata_uv.y*2.73+strata*.69)-.5);
	float fissure = fb(strata_uv*vec2(0.326,0.055));
	vec3 stone = mix(vec3(0.169,0.189,0.175),vec3(0.574,0.584,0.521),strata*0.56+0.44*fissure+0.37*detail);
	stone*=.82+.25*smoothstep(.012,.118,ledge+fwidth(ledge));
	stone=mix(stone,vec3(.43,.49,.54),.24*smoothstep(.4,1.4,height));
	albedo = mix(albedo,stone,max(rock,smoothstep(1.68,2.65,height+0.33*detail)));
	// Damp shingle gives way to small colonising plants at the high water line.
	float wet = smoothstep(1.92,2.37,bank+0.16*detail);
	vec3 gravel = mix(vec3(0.227,0.222,0.177),vec3(0.571,0.495,0.353),wet);
	gravel = mix(gravel,stone,0.31+0.473*gorge)+0.222*detail;
	albedo = mix(gravel,albedo,smoothstep(2.14,3.14,bank+0.79*detail+0.45*(rough-0.5)));
	// Shade microrelief with the same sun that casts the building shadows.
	float granules = fb(p*0.689);
	vec2 angle=normalize(vec2(1.0,0.22+0.88*(rough-0.5)));
	float daub=brush_mark(p,angle,1.07,0.31)+0.55*brush_mark(p,vec2(0.84,-0.54),0.39,0.09);
	albedo*=1.0+0.39*daub;
	float close = 1.0-smoothstep(68.0,173.0,focus_depth);
	vec2 relief = vec2(rough+granules-1.0,fine+fissure-1.0);
	norm = normalize(norm+vec3(relief.x,0.0,relief.y)*close*(0.16+rock*0.481));
	float light = dot(norm,normalize(sun_dir));
	vec3 shadow = albedo*vec3(0.37,0.47,0.56)+vec3(0.038,0.063,0.088);
	vec3 sunny = albedo*vec3(1.41,1.305,1.142)+vec3(0.051,0.042,0.027);
	vec3 color = mix(shadow,sunny,smoothstep(-0.22,1.0,light+0.124*detail));
	color *= (1.0+0.13*detail+0.072*close*(granules-0.5))*COLOR.a;
	// Large moving pools of light keep individual mountains legible.
	color *= 0.735+0.32*smoothstep(0.21,0.69,fb(p*0.005+vec2(0.00065*TIME,0.0)));
	vec2 track = texture(roads,(p-road_center)/road_extent+0.5).rg;
	float lane = smoothstep(0.05,0.49,track.r+detail*0.195);
	vec3 soil = mix(vec3(0.463,0.36,0.238),vec3(0.791,0.69,0.518),0.67+detail);
	color = mix(color,soil*(0.76+light*0.24),lane*0.93);
	if(show_routes) {
		vec3 marked = mix(vec3(0.483,0.252,0.137),vec3(1.0,0.855,0.578),smoothstep(0.38,0.65,track.g));
		float near_track = 1.0-smoothstep(50.0,147.0,focus_depth);
		vec3 earth_path = soil*(0.74+light*0.26)*(0.87+0.24*granules);
		float rut = 1.0-smoothstep(0.021,0.123,abs(track.g-0.61+0.081*detail));
		earth_path *= 1.0-0.154*rut*(0.55+granules);
		float verge = smoothstep(0.06,0.407,track.g+detail*0.145);
		float visibility = mix(smoothstep(0.02,0.144,track.g),verge,near_track);
		color = mix(color,mix(marked,earth_path,near_track),visibility);
	}
	float cloud=fb(p*.012+vec2(.002*TIME,-.001*TIME));
	color*=1.-.18*smoothstep(.44,.74,cloud);
	color=mix(color,color*vec3(.69,.81,.88)+vec3(.035,.06,.09)*flatness,.83*rainfall);
	float transition = max(0.04,0.66*min(fwidth(bank),0.35));
	// Evaluate stroke derivatives on both sides of the bank. The grain follows
	// the surface instead of the screen, with a slight current across the light.
	vec2 ripple_uv=p+vec2(TIME*0.029,0.114*rough+0.043*fine);
	float glint=brush_mark(ripple_uv,vec2(0.977,0.213),0.64,0.114);
	if(bank<2.16) {
		vec3 view_dir = normalize(CAMERA_POSITION_WORLD-pos);
		vec3 water = channel(p,bank,broad,fine,glint,SCREEN_UV,view_dir);
		color = mix(water,color,smoothstep(1.86-transition,1.86+transition,bank));
	}
	// Follow the rotated rampart; fade before this trench is sub-pixel.
	if(xiangyang.z>0. && focus_depth<85. && distance(p,xiangyang.xy)<12.){
		vec2 axis=p-xiangyang.xy;
		vec2 q=abs(vec2(dot(axis,vec2(xiangyang.z,-xiangyang.w)),dot(axis,xiangyang.wz)));
		vec2 corner=q-vec2(5.6,4.27);
		float trench=length(max(corner,vec2(0.)))+min(max(corner.x,corner.y),0.);
		float rim=abs(trench-1.09);
		float boundary=(1.-smoothstep(.53,.73,rim))*(1.-smoothstep(40.,85.,focus_depth));
		vec3 pool=mix(vec3(.094,.241,.265),vec3(.30,.55,.5),fb(ripple_uv*vec2(.42,1.2)));
		pool+=glint*.19;
		pool=mix(pool,vec3(.39,.338,.231),smoothstep(.39,.55,rim));
		color=mix(color,pool,boundary);
	}
	// Soft contact below the loading platform on the exposed bank.
	vec2 delta = p-south_gate.xy;
	vec2 quay = vec2(dot(delta,vec2(south_gate.z,-south_gate.w)),dot(delta,south_gate.wz));
	vec2 edge_dist = abs(quay-vec2(-3.17,5.33))-vec2(2.51,0.81);
	float cover = 1.0-smoothstep(-0.23,0.55,max(edge_dist.x,edge_dist.y));
	color *= mix(vec3(1.0),vec3(0.43,0.52,0.57),cover*close);
	float mist = air_depth(-VERTEX.z);
	float valley = smoothstep(0.26,0.72,fb(p*vec2(0.009,0.025)-vec2(TIME*0.0014,0.0)))*exp(-pos.y*0.347);
	color = mix(color,vec3(0.765,0.744,0.603),valley*(0.031+mist*0.406+0.39*dawn)*smoothstep(1.92,3.5,bank));
	color = aerial(color,mist);
	color=mix(color,vec3(.57,.68,.72),.18*smoothstep(.48,.72,cloud)*forest*(1.-close));
	float edge = smoothstep(0.75,0.995,max(abs(pos.x)/half_width,abs(pos.z)/(pos.z<0.0 ? north_limit : 246.0)));
	ALBEDO = mix(color,vec3(0.865,0.847,0.764),edge);
}

void light() {
	DIFFUSE_LIGHT += mix(vec3(0.409,0.464,0.508),vec3(1.0),ATTENUATION);
}
