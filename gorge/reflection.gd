extends SubViewport

# Reflect the camera through the water plane. The two cameras share the
# actual buildings and vegetation (layer 1). Layer 2 is the main terrain.
# The reflection camera sees a dry copy on layer 3 instead, so it never
# samples the texture it is rendering into.
const SCENERY=1
const SURFACE=2
const BANKS=4
const CUTOFF=78.0
var camera=Camera3D.new()

func setup(view):
	size=view.size/2
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	view.add_child(self)
	add_child(camera)
	camera.current=true
	camera.cull_mask=SCENERY|BANKS
	camera.fov=view.lens.fov
	camera.near=view.lens.near
	camera.far=180
	camera.environment=view.lens.environment
	view.lens.cull_mask=SCENERY|SURFACE
	var region=view.region
	region.terrain.layers=SURFACE
	var banks=MeshInstance3D.new()
	banks.mesh=region.terrain.mesh
	banks.layers=BANKS
	banks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://gorge/banks.gdshader")
	banks.material_override=mat
	view.world.add_child(banks)
	region.earth.set_shader_parameter("mirror",get_texture())
	region.earth.set_shader_parameter("mirror_cutoff",CUTOFF)

func sync(lens,target,distance):
	if distance>=CUTOFF:
		render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var invert=Vector3(1,-1,1)
	camera.position=lens.position*invert
	camera.look_at(target*invert,Vector3.UP)
