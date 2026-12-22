extends RefCounted
const WIDTH=641
const ROWS=493
const CENTER=Vector2(110.91,30.71)
const KM=Vector2(111.32*cos(deg_to_rad(30.71)),-111.13)
const CITY=0
const PASS=1
const PORT=2
# Name, type, geographic anchor, label offset at overview, interpretation.
# Anchor on the river is distinct from the model centre on the bank.
const SITES=[
	["夔门",PASS,Vector2(109.59,31.04),Vector2(-25,-80),"瞿塘峡西口","两岸山崖在这里收紧，白帝城就在北岸。"],
	["巫山港",PORT,Vector2(109.88,31.07),Vector2(-8,67),"巫峡西段","沿江设一处泊地，往东便是巫峡。"],
	["巴东港",PORT,Vector2(110.33,31.04),Vector2(-15,-80),"巴东江岸","两峡之间的中途泊地，船队在此补给。"],
	["秭归",CITY,Vector2(110.69,31.0),Vector2(-28,82),"西陵峡上游","城依山临江，沿水路向东可到西陵峡。"],
	["南津关",PASS,Vector2(111.23,30.74),Vector2(-74,-75),"西陵峡东口","长江从这里出峡，向东逐渐进入平原。"],
	["夷陵",CITY,Vector2(111.29,30.70),Vector2(-41,78),"峡口江城","水陆在这里相接，北通当阳，东连江陵。"],
	["枝江港",PORT,Vector2(111.77,30.42),Vector2(-24,76),"荆江上游","在江湾设港，衔接夷陵和江陵两座城。"],
	["江陵",CITY,Vector2(112.195,30.35),Vector2(38,-83),"江汉平原","城南临江，城北沿平原陆路可通当阳。"],
	["当阳",CITY,Vector2(111.79,30.82),Vector2(28,-84),"荆西陆路","位于长江以北，经陆路连接夷陵和江陵。"]
]
var heights=PackedFloat32Array()
var banks=PackedFloat32Array()
var river=Curve3D.new()
var station=[]
var roads={}
var landings={}
var villages=[]
var anchors=[]
var centers=[]
var yaw=[]
# Extra clearance for the enlarged walls at the inside of tight bends.
# Port wharves can project over water, while town foundations stay inland.
const SETBACK=[5.75,3.2,3.2,8.97,7.3,8.96,3.2,8.26,0.0]
var earth=ShaderMaterial.new()
var masonry=ShaderMaterial.new()
var grain=NoiseTexture2D.new()
var terrain:MeshInstance3D


func sample_grid(grid:PackedFloat32Array,p:Vector2):
	var x=clampf(p.x+320,0,WIDTH-1.01)
	var z=clampf(p.y+246,0,ROWS-1.01)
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

func make_sites():
	river.bake_interval=0.35
	var csv=FileAccess.open("res://gorge/changjiang.csv",FileAccess.READ)
	while csv.get_position()<csv.get_length():
		var pair=csv.get_csv_line()
		if pair.size()==2:
			var p=(Vector2(float(pair[0]),float(pair[1]))-CENTER)*KM
			river.add_point(Vector3(p.x,0,p.y))
	for i in SITES.size():
		var at=(SITES[i][2]-CENTER)*KM
		var distance=river.get_closest_offset(Vector3(at.x,0,at.y))
		station.append(distance)
		var v=river.sample_baked(distance)
		var bank=Vector2(v.x,v.z)
		var d=river.sample_baked(distance+2.7)-river.sample_baked(distance-2.7)
		var dir=Vector2(d.x,d.z).normalized()
		var side=dir.orthogonal()*(-1.0 if i in [0,2,4] else 1.0)
		if SETBACK[i]>0:
			at=bank+side*SETBACK[i]
		# Badong sits on a tight bend. Slide the pier along the bank to
		# keep its western end out of the channel, without moving the route.
		if i==2:
			at-=dir*1.47
		centers.append(at)
		yaw.append(atan2(-dir.y,dir.x)+(PI if side.y>0 else 0))
		anchors.append(Vector3(at.x,0.0,at.y))

func build(root):
	make_sites()
	var data=FileAccess.get_file_as_bytes("res://gorge/relief.bin")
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
		var pad=7.27 if k==7 else [6.1,4.92,3.26][SITES[k][1]]
		var level=[0.81,0.92,0.48][SITES[k][1]]
		anchors[k].y=level
		for z in range(int(p.y)-17,int(p.y)+18):
			for x in range(int(p.x)-17,int(p.x)+18):
				var idx=(z+246)*WIDTH+x+320
				var r=p.distance_to(Vector2(x,z))
				var cast=(p+Vector2(0.42,-0.25)).distance_to(Vector2(x,z))
				shade[idx]=minf(shade[idx],lerpf(0.57,1.0,smoothstep(pad*0.48,pad*1.04,cast)))
				if banks[idx]>2.65:
					var visible=level+maxf(r-pad,0.0)*0.54
					heights[idx]=minf(visible,lerpf(level*smoothstep(2.65,3.3,banks[idx]),heights[idx],smoothstep(pad,pad+6.0,r)))
				else:
					heights[idx]=0.0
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
			vertices[i]=Vector3(x-320,heights[i],z-246)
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
	rock.material_override=earth
	rock.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rock)
	terrain=rock
	masonry.shader=preload("res://gorge/masonry.gdshader")
	masonry.set_shader_parameter("grain",grain)
