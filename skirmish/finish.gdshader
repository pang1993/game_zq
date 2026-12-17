shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
#include "res://skirmish/fittings.gdshaderinc"
void vertex(){
	rest=VERTEX;
	vertical=VIEW_MATRIX[1].xyz;
	vec3 gear=fittings(VERTEX,COLOR.rgb);
	polish=gear.x;
	plates=gear.y;
	brass=gear.z;
}
void fragment(){
	ALBEDO=material_color(COLOR.rgb);
}
