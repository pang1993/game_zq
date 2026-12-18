shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
#include "res://skirmish/fittings.gdshaderinc"
uniform float clock=0.;
uniform int kit=0;
uniform vec4 subject=vec4(0.);
varying float keep;
varying float flash;
varying float variation;
mat2 rot(float a) {
	float c=cos(a),s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}
void vertex(){
	// Mesh section numbers are stored in the otherwise unused color alpha.
	// 1..4 thighs/calves, 5..6 arms, 7 weapon, 8 shield/bow, 9..10 bracers.
	// Fade only models between the camera and its tracked commander.
	keep=1.;
	if(subject.w>0.){
		vec3 ray=subject.xyz-CAMERA_POSITION_WORLD;
		vec3 offset=MODEL_MATRIX[3].xyz-CAMERA_POSITION_WORLD;
		float f=dot(offset,ray)/max(dot(ray,ray),0.01);
		float radius=length((offset-ray*f).xz);
		float gap=(1.-f)*length(ray);
		keep=1.-smoothstep(1.5,2.45,gap)*(1.-smoothstep(2.64,2.89,radius));
	}
	int part=int(round(COLOR.a*255.));
	float seed=INSTANCE_CUSTOM.w;
	float run=INSTANCE_CUSTOM.x;
	float strike=INSTANCE_CUSTOM.y;
	float recoil=INSTANCE_CUSTOM.z;
	float phase=clock*10.4+seed*31.7;
	float sway=sin(phase)*run;
	float lift=abs(cos(phase))*run;
	float stab=kit==0 ? strike : 0.;
	float parry=kit==1 ? strike : 0.;
	float block=clamp(recoil+INSTANCE_CUSTOM.x*0.18,0.,1.);
	flash=recoil*0.25;
	variation=0.91+seed*0.17;
	rest=VERTEX;
	vertical=VIEW_MATRIX[1].xyz;
	vec3 gear=fittings(VERTEX,COLOR.rgb);
	polish=gear.x;
	plates=gear.y;
	brass=gear.z;
	vec3 p=VERTEX;
	vec3 n=NORMAL;
	if(kit>=3){
		float stride=clock*10.5+seed*31.7;
		float bob=run*0.044*sin(2.*stride);
		if(part>=11 && part<=18){
			int leg=(part-11)%4;
			bool hind=leg>=2;
			float gait=stride+((leg==1 || leg==2) ? 3.14159 : 0.);
			vec2 top=vec2(1.064+bob,hind ? -0.566 : 0.502);
			// Plant the hoof on the ground during stance. Solve the two
			// segment chain towards the ankle, bending the hock backwards.
			vec2 ankle=vec2(0.1+run*0.19*max(0.,sin(gait)),
				top.y-0.348*run*cos(gait)+(hind ? -0.068 : 0.06));
			vec2 delta=ankle-top;
			float d=length(delta);
			float a=(0.534*0.534-0.43*0.43+d*d)/(2.*d);
			vec2 axis=delta/d;
			vec2 knee=top+axis*a+vec2(axis.y,-axis.x)*(hind ? -1. : 1.)*sqrt(max(0.,0.534*0.534-a*a));
			bool lower=part>=15;
			vec2 pivot=lower?knee:top;
			vec2 aim=lower?ankle:knee;
			vec2 direction=normalize(pivot-aim);
			mat2 joint=mat2(direction,vec2(-direction.y,direction.x));
			vec2 offset=p.yz-vec2(lower?0.53:1.064,top.y);
			if(p.y<=0.13){
				p.yz=ankle+vec2(p.y-0.1,offset.y);
			}else{
				offset.x*=length(aim-pivot)/(lower?0.43:0.534);
				p.yz=pivot+joint*offset;
				n.yz=joint*n.yz;
			}
		}else{
			if(part!=19){
				if(part==7){
					mat2 spear=rot(0.42+0.53*run+strike*0.74);
					p.yz=spear*p.yz;
					n.yz=spear*n.yz;
					p+=vec3(0.28,1.054,0.358);
				}
				if(part==8) p+=vec3(-0.28,1.054,0.358);
				mat2 lean=rot(0.13*run+0.18*strike-0.22*recoil);
				p.yz=vec2(0.84,0.)+lean*(p.yz-vec2(0.84,0.));
				n.yz=lean*n.yz;
				p+=vec3(0.,0.634,-0.077);
			}
			p.y+=bob;
		}
		lift=0.;
	}else if(part>=1 && part<=4){
		float side=(part==1 || part==3) ? -1. : 1.;
		float swing=side*(0.14+0.62*sway);
		float bend=0.055+run*max(0.,sin(phase+1.32)*side)*0.77;
		if(part>=3){
			mat2 knee=rot(bend);
			p.yz=vec2(0.397,0.)+knee*(p.yz-vec2(0.397,0.));
			n.yz=knee*n.yz;
		}
		mat2 hip=rot(swing-0.32*bend);
		p.yz=vec2(0.769,0.)+hip*(p.yz-vec2(0.769,0.));
		n.yz=hip*n.yz;
		p.y-=min(p.y-0.007,0.);
	} else {
		if(part==7){
			// Lower spear points into an ordered line. Keep bows upright.
			float lean=kit==0 ? 0.86+0.18*seed+run*0.21 : 0.19+run*0.72;
			lean+=0.045*sin(phase*0.57);
			if(kit==0) lean+=stab*(1.529-lean);
			if(kit==1) lean=-0.28+2.06*parry;
			mat2 weapon=rot(lean);
			p.yz=weapon*p.yz;
			n.yz=weapon*n.yz;
			p+=vec3(0.285,1.052,0.364);
		}
		if(part==8){
			p+=vec3(-0.254,1.029,kit==2 ? 0.387 : 0.467);
		}
		if(part>=5){
			bool right=part==6 || part==7 || part==10;
			float arc=right ? (stab*0.83+0.47*parry-0.14*sway) : (block*0.72+0.12*sway);
			if(kit==2) arc=right ? 0.22+strike*0.39 : 0.65;
			if(part==5 || part==6){
				mat2 arm=rot(-arc);
				p.yz=vec2(1.29,0.)+arm*(p.yz-vec2(1.29,0.));
				n.yz=arm*n.yz;
			} else {
				p.z+=0.265*sin(arc);
				p.y+=0.265*(1.-cos(arc))+arc*0.082;
				if(kit==2 && right){
					p.z-=0.13+0.23*(1.-strike);
					p.y+=0.19;
				}
			}
		}
		float turn=(strike*0.33+0.082*sway)*smoothstep(0.71,1.02,p.y);
		p.xz=rot(turn)*p.xz;
		n.xz=rot(turn)*n.xz;
		mat2 back=rot(0.116*run+0.164*strike-0.219*recoil);
		p.yz=vec2(0.82,0.)+back*(p.yz-vec2(0.82,0.));
		n.yz=back*n.yz;
	}
	p.y+=0.033*lift;
	VERTEX=p;
	NORMAL=n;
}
void fragment(){
	if(keep<1. && keep<=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(0.0671,0.00584))))) discard;
	ALBEDO=material_color(COLOR.rgb)*variation+vec3(0.91,0.49,0.16)*flash;
}
