extends RefCounted
var WIDTH=641
var half=320
var wide=false
const ROWS=677
const CENTER=Vector2(110.91,30.71)
const KM=Vector2(111.32*cos(deg_to_rad(30.71)),-111.13)
const Scenarios=preload("res://gorge/scenarios.gd")
const CITY=Scenarios.CITY
const PASS=Scenarios.PASS
const PORT=Scenarios.PORT
const Realm=Scenarios.Realm
const CATALOG=Scenarios.SITES+Realm.SITES
var scenario
var SITES
var han=Curve3D.new()
var tracks={}
const origin=430

var channels=[]
var center=CENTER
var projection=KM
func _init(expanded=false):
	wide=expanded
	if wide:
		half=480
		WIDTH=961
		center=Vector2(112.65,29.5)
		projection=KM*.46
		SETBACK=SETBACK+Realm.SETBACK
	scenario=Scenarios.profile(wide)
	SITES=scenario.sites

func stream(i):
	if wide:return channels[Realm.CHANNELS.get(i,0)]
	return han if i>=Scenarios.HAN_START else river

var heights=PackedFloat32Array()
var banks=PackedFloat32Array()
var river=Curve3D.new()
var station=[]
var roads={}
var landings={}
var villages=[]
var anchors=[]
var centers=[]
var approaches=[]
var yaw=[]
# Extra clearance for the enlarged walls at the inside of tight bends.
# Port wharves can project over water, while town foundations stay inland.
var SETBACK=Scenarios.SETBACK
var earth=ShaderMaterial.new()
var masonry=ShaderMaterial.new()
var grain=NoiseTexture2D.new()
var terrain:MeshInstance3D


func sample_grid(grid:PackedFloat32Array,p:Vector2):
	var x=clampf(p.x+half,0,WIDTH-1.01)
	var z=clampf(p.y+origin,0,ROWS-1.01)
	var i=floori(z)*WIDTH+floori(x)
	var dx=x-floorf(x)
	var dz=z-floorf(z)
	# Match the two triangles actually rendered in each grid cell.
	if dx+dz<1.0:
		return grid[i]*(1.0-dx-dz)+grid[i+1]*dx+grid[i+WIDTH]*dz
	return grid[i+WIDTH+1]*(dx+dz-1.0)+grid[i+1]*(1.0-dz)+grid[i+WIDTH]*(1.0-dx)

func ground(p:Vector2):
	return sample_grid(heights,p)

func water_distance(p:Vector2):
	return sample_grid(banks,p)

func site_rotation(i):
	return yaw[i] if SITES[i][1]!=CITY else (0.20 if i!=7 else -0.21)

func channel(curve,file):
	curve.bake_interval=0.35
	var csv=FileAccess.open("res://gorge/"+file+".csv",FileAccess.READ)
	while csv.get_position()<csv.get_length():
		var pair=csv.get_csv_line()
		if pair.size()==2:
			var p=(Vector2(float(pair[0]),float(pair[1]))-center)*projection
			curve.add_point(Vector3(p.x,0,p.y))

func make_sites():
	if wide:
		channels=[river,han,Curve3D.new(),Curve3D.new()]
		for j in channels.size():channel(channels[j],"realm"+str(j))
	else:
		channel(river,"changjiang")
		channel(han,"han")
	for i in SITES.size():
		var at=(SITES[i][2]-center)*projection
		var course=stream(i)
		var distance=course.get_closest_offset(Vector3(at.x,0,at.y))
		station.append(distance)
		var v=course.sample_baked(distance)
		var bank=Vector2(v.x,v.z)
		var d=course.sample_baked(distance+2.7)-course.sample_baked(distance-2.7)
		var dir=Vector2(d.x,d.z).normalized()
		var side=dir.orthogonal()*(-1.0 if i in Scenarios.SOUTH_BANK else 1.0)
		if SETBACK[i]>0:
			at=bank+side*SETBACK[i]
		# Badong sits on a tight bend. Slide the pier along the bank to
		# keep its western end out of the channel, without moving the route.
		if i==2:
			at-=dir*1.47
		# Keep the existing ferry and road approaches on the eastern side
		# of Xiangyang. The enlarged rampart needs room inside the Han bend.
		if wide:
			# Keep enlarged wharves clear of tributaries at confluences.
			at+=Realm.BANK_OFFSETS.get(i,Vector2.ZERO)
		approaches.append(at)
		if i==12:at.x-=3.5
		centers.append(at)
		yaw.append(atan2(-dir.y,dir.x)+(PI if side.y>0 else 0))
		anchors.append(Vector3(at.x,0.0,at.y))

func build(root):
	make_sites()
	var data=FileAccess.get_file_as_bytes("res://gorge/realm.bin") if wide else FileAccess.get_file_as_bytes("res://gorge/north.bin")+FileAccess.get_file_as_bytes("res://gorge/relief.bin")
	assert(data.size()==WIDTH*ROWS*4)
	var count=WIDTH*ROWS
	heights.resize(count)
	banks.resize(count)
	var uv=PackedVector2Array()
	var shade=PackedFloat32Array()
	shade.resize(count)
	shade.fill(1.0)
	uv.resize(count)
	for i in count:
		var h=data.decode_u16(i*4)*0.001
		var dist=data.decode_u16(i*4+2)*0.01
		banks[i]=dist
		uv[i]=Vector2(h,dist)
		# Exaggerate the survey relief but cap near-channel slopes so the ship
		# remains visible above the foreground bank from a 45-degree camera.
		var raw=0.35+6.1*h
		var valley=0.32+maxf(0,dist-1.96)*(0.41+0.37*smoothstep(0.17,1.08,h))
		var ground_level=minf(raw,valley+0.42*smoothstep(0.485,1.05,h))
		heights[i]=ground_level*smoothstep(2.65,3.55,dist)
	# Preserve the real ridge lines but make room at the banks for enlarged models.
	for k in SITES.size():
		var p=centers[k]
		var pad=7.27 if k in preload("res://gorge/realm.gd").GRAND else [6.1,4.92,3.26][SITES[k][1]]
		var level=[0.81,0.92,0.48][SITES[k][1]]
		anchors[k].y=level
		for z in range(int(p.y)-17,int(p.y)+18):
			for x in range(int(p.x)-17,int(p.x)+18):
				var idx=(z+origin)*WIDTH+x+half
				var r=p.distance_to(Vector2(x,z))
				var cast=(p+Vector2(0.42,-0.25)).distance_to(Vector2(x,z))
				shade[idx]=minf(shade[idx],lerpf(0.57,1.0,smoothstep(pad*0.48,pad*1.04,cast)))
				if banks[idx]>2.65:
					var visible=level+maxf(r-pad,0.0)*0.54
					heights[idx]=minf(visible,lerpf(level*smoothstep(2.65,3.3,banks[idx]),heights[idx],smoothstep(pad,pad+6.0,r)))
				else:
					heights[idx]=0.0
	if root==null:return
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var faces=PackedInt32Array()
	var ao=PackedColorArray()
	ao.resize(count)
	vertices.resize(count)
	normals.resize(count)
	faces.resize((WIDTH-1)*(ROWS-1)*6)
	var f=0
	for z in ROWS:
		for x in WIDTH:
			var i=z*WIDTH+x
			vertices[i]=Vector3(x-half,heights[i],z-origin)
			# Horizon shade under overhanging ridges, independent of zoom.
			var rise=maxf(heights[clampi(i-3+WIDTH,0,count-1)]-heights[i]-1.75,heights[clampi(i-6+2*WIDTH,0,count-1)]-heights[i]-3.5)
			ao[i]=Color(1,1,1,shade[i]*(1.0-0.21*smoothstep(-0.5,2.4,rise)))
			var nx=heights[maxi(i-1,0)]-heights[mini(i+1,count-1)]
			var nz=heights[maxi(i-WIDTH,0)]-heights[mini(i+WIDTH,count-1)]
			var wide_x=heights[maxi(i-2,0)]-heights[mini(i+2,count-1)]
			var wide_z=heights[maxi(i-2*WIDTH,0)]-heights[mini(i+2*WIDTH,count-1)]
			normals[i]=Vector3(nx+0.34*wide_x,3.36,nz+0.34*wide_z).normalized()
			if x+1==WIDTH or z+1==ROWS:
				continue
			faces[f]=i
			faces[f+1]=i+1
			faces[f+2]=i+WIDTH
			faces[f+3]=i+1
			faces[f+4]=i+WIDTH+1
			faces[f+5]=i+WIDTH
			f+=6
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_COLOR]=ao
	arrays[Mesh.ARRAY_INDEX]=faces
	var grid=ArrayMesh.new()
	grid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var rock=MeshInstance3D.new()
	rock.mesh=grid
	earth.shader=preload("res://gorge/relief.gdshader")
	grain.seamless=true
	var noise=FastNoiseLite.new()
	noise.seed=335
	noise.frequency=0.036
	noise.fractal_octaves=5
	grain.noise=noise
	earth.set_shader_parameter("grain",grain)
	earth.set_shader_parameter("half_width",float(half))
	earth.set_shader_parameter("north_limit",float(origin))
	rock.material_override=earth
	rock.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rock)
	terrain=rock
	masonry.shader=preload("res://gorge/masonry.gdshader")
	masonry.set_shader_parameter("grain",grain)
