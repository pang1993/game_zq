extends RefCounted

const Grove=preload("res://skirmish/terrain/grove.gd")
const W=213
const H=131
const STEP_SIZE=1.374
const CENTER_X=106
const START_Z=18.0
var points=PackedVector3Array()
var slope=FastNoiseLite.new()
var forest=Grove.new()

func elevation(x,z,beach):
	var back=-z-(40 if beach else 29)
	var bank=absf(x)-32-maxf(0,z)*1.3
	if beach and z< -18 and z> -40:
		return 0.0
	var rim=maxf(back,bank)
	if rim<=0:
		return 0.0
	var small=slope.get_noise_2d(x*1.31,z)
	var broad=slope.get_noise_2d(x*0.48,z*0.56)
	var depth=0.242*rim+9.8+3.7*sin(0.087*x-0.14*z)
	var peak=depth+19.5*broad+7.1*small
	var height=maxf(0.0,peak*smoothstep(0,18,rim))
	if beach:
		height+=smoothstep(0,4.7,back)*(1.28+0.61*small)
	return height

func grow(world,kind,site):
	slope.frequency=0.038
	slope.fractal_octaves=5
	slope.seed=915+site
	var normals=PackedVector3Array()
	var indices=PackedInt32Array()
	points.resize(W*H)
	normals.resize(W*H)
	for j in H:
		for i in W:
			var x=(i-CENTER_X)*STEP_SIZE
			var z=START_Z-j*STEP_SIZE
			var k=j*W+i
			points[k]=Vector3(x,elevation(x,z,kind==2)-0.245,z)
			if i and j:
				indices.append_array(PackedInt32Array([k-W-1,k-W,k,k-W-1,k,k-1]))
	for j in H:
		for i in W:
			var k=j*W+i
			var dx=points[k+mini(1,W-1-i)]-points[k-mini(1,i)]
			var dz=points[k+mini(1,H-1-j)*W]-points[k-mini(1,j)*W]
			normals[k]=dx.cross(dz).normalized()
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	var hills=MeshInstance3D.new()
	hills.mesh=ArrayMesh.new()
	hills.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://skirmish/hills.gdshader")
	mat.set_shader_parameter("relief",Grove.Patterns.texture("alluvium"))
	hills.material_override=mat
	hills.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(hills)
	forest.grow(world,self,kind,4129+site)

# Interpolate the exact triangle beneath a trunk, including the join to the plain.
func floor_at(x,z):
	var u=x/STEP_SIZE+CENTER_X
	var v=(START_Z-z)/STEP_SIZE
	var i=clampi(floori(u),0,W-2)
	var j=clampi(floori(v),0,H-2)
	var dx=clampf(u-i,0,1)
	var dz=clampf(v-j,0,1)
	var k=j*W+i
	var side=k+1 if dx>dz else k+W
	return maxf(0,points[k].y*(1-maxf(dx,dz))+points[side].y*absf(dx-dz)+points[k+W+1].y*minf(dx,dz))
