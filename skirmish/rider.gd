extends Node3D
const Art=preload("res://skirmish/armour.gd")
const War=preload("res://jingzhou/war.gd")
const WEAPONS=["偃月刀","长剑","蛇矛","银枪","佩剑","铁鞭","长矛","长刀","重枪","长剑","长刀","铁戟","佩剑","长矛","佩剑","长刀","佩剑","长矛","佩剑","长刀"]
const HIDE=Color("341d16")
const GOLD=Color("e4ad51")
var officer
var dye
var staff
var flag
var flank=1
var last_time=-1.0
var escort=-1
var regrouping=false
var sprite
const STRIDE_LENGTH=2.18
var stride=0.0

func setup(h,side,player_side,pixels):
	officer=h
	flank=1 if player_side else -1
	dye=War.COLOR[side].lightened(0.03)
	if h==0:
		dye=Color("205637")
	sprite=pixels.mount(self,side)
	wartag()

func wartag():
	var post=Art.new()
	post.link(Vector3.ZERO,Vector3.UP*4.902,0.038,0.034,HIDE)
	post.crown(Vector3.UP*4.884,0.089,0.287,GOLD)
	post.link(Vector3(-0.749,4.771,0),Vector3(0.749,4.771,0),0.032,0.032,GOLD)
	staff=post.build(get_parent())
	var field=MeshInstance3D.new()
	var silk=PlaneMesh.new()
	silk.orientation=PlaneMesh.FACE_Z
	silk.size=Vector2(1.235,2.45)
	silk.subdivide_width=18
	silk.subdivide_depth=15
	var heraldry=ShaderMaterial.new()
	heraldry.shader=preload("res://skirmish/standard.gdshader")
	heraldry.set_shader_parameter("fabric",Art.Patterns.texture("alluvium"))
	heraldry.set_shader_parameter("officer",true)
	heraldry.set_shader_parameter("phase",float(officer))
	heraldry.set_shader_parameter("tint",dye)
	field.material_override=heraldry
	field.mesh=silk
	field.position=Vector3(0,3.537,0.062)
	staff.add_child(field)
	flag=Label3D.new()
	var font=SystemFont.new()
	font.font_names=PackedStringArray(["Songti SC","STSong","Noto Serif CJK SC"])
	font.font_weight=800
	flag.font=font
	flag.font_size=83
	flag.outline_size=4
	flag.outline_modulate=dye.darkened(0.52)
	flag.modulate=Color("ffecbe")
	var name=War.HERO[officer].name
	flag.text="夏\n侯" if name.begins_with("夏侯") else name.left(1)
	flag.pixel_size=0.0102 if officer!=10 else 0.0083
	flag.position=Vector3(0,3.773,0.102)
	staff.add_child(flag)

func move(r,origin,facing,clock):
	var xz=origin+facing*Vector3(-3.77*flank,0,-1.02)
	var dt=maxf(0,clock-last_time)
	if escort!=-1 and escort!=r.lane:
		regrouping=true
	escort=r.lane
	last_time=clock
	if regrouping:
		var offset=xz-position
		xz=position.move_toward(xz,dt*6.65)
		regrouping=offset.length()>0.33
		if regrouping:
			var yaw=atan2(offset.x,offset.z)
			facing=Basis(Vector3.UP,lerp_angle(rotation.y,yaw,1-exp(-dt*9)))
	# Advance by distance, independent of frame rate and camera changes.
	if dt>0.0 and clock>0.0 and (regrouping or r.speed>0.0):
		stride=fposmod(stride+position.distance_to(xz)/STRIDE_LENGTH,1.0)
	transform=Transform3D(facing,xz)
	var speed=1.0 if regrouping else minf(1.0,r.speed/3.55)
	var attack=clampf(1-absf(clock-r.swing-0.192)/0.32,0,1)
	var windup=0.0
	if r.until>clock:
		windup=smoothstep(0.0,0.38,clock-r.called)
	elif clock-r.impact<0.21:
		windup=1-smoothstep(0,0.21,clock-r.impact)
	var blow=sin(PI*clampf((clock-r.impact)/0.54,0,1))
	var hurt=sin(PI*clampf((clock-r.hit)/0.36,0,1))
	staff.position=position+facing*Vector3(0,0,-2.042)
	staff.rotation.y=-0.12+sin(clock*2.4)*0.053
	var frame=0
	if windup>0.1:
		frame=3
	if attack>0.08 or blow>0.08:
		var elapsed=minf(clock-r.swing,clock-r.impact)
		frame=3 if elapsed<0.1 else (4 if elapsed<0.22 else 5)
	sprite.material_override.set_shader_parameter("rider_pose",Vector4(speed,frame,hurt,stride))
