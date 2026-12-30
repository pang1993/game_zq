extends SceneTree
var errors=0
var tests=0
var atlas
var v

func _initialize():
	run.call_deferred()

func check(ok,msg):
	tests+=1
	if not ok:
		push_error(msg)
		errors+=1

func snap(key):
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless":
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png("/private/tmp/gorge-"+key+".png")

func click(p):
	for down in [true,false]:
		var ev=InputEventMouseButton.new()
		ev.button_index=MOUSE_BUTTON_LEFT
		ev.position=p
		ev.pressed=down
		root.push_input(ev,true)
	await process_frame
	await process_frame

func key(code):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	await process_frame
	await process_frame

func check_reflection():
	var reflected=v.reflection.camera
	check(v.reflection.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"near reflection")
	check(v.contact.visible,"near contact shade")
	check(absf(reflected.position.y+v.lens.position.y)<0.001,"mirrored eye")
	# Both camera projections must meet on the waterline after a vertical flip.
	var anchor=v.region.river.sample_baked(v.region.station[2])
	for offset in [Vector3.ZERO,Vector3(2,0,1.5),Vector3(-1.5,0,-3)]:
		var a=v.lens.unproject_position(anchor+offset)/Vector2(v.size)
		var b=reflected.unproject_position(anchor+offset)/Vector2(v.reflection.size)
		check(a.distance_to(Vector2(b.x,1.0-b.y))<0.001,"reflection registration")

func check_harbours():
	var hull=v.boat.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var stops=[1,2,6,10,16,20]
	check(v.harbours.size()==stops.size(),"harbour meshes")
	for i in 3:
		var port=v.harbours[i]
		var bounds=port.get_aabb().grow(0.022)
		var clearance=INF
		for j in range(-200,201):
			v.progress=v.region.station[stops[i]]+j*0.04
			v.move_ship()
			var to_port=port.transform.affine_inverse()*v.boat.transform
			for vertex in hull:
				var q=to_port*vertex
				if q.x>=bounds.position.x and q.x<=bounds.end.x:
					clearance=minf(clearance,q.z-bounds.end.z)
		check(clearance>0.0 and clearance<INF,"boat clears "+v.region.SITES[stops[i]][0])

func run():
	atlas=load("res://main.tscn").instantiate()
	atlas.save_path=OS.get_temp_dir().path_join("jz-tour-"+str(Time.get_ticks_usec())+".dat")
	root.add_child(atlas)
	await snap("entry")
	check(atlas.panel=="lords","open faction selection")
	await click(Vector2(780,40))
	check(atlas.panel=="tour","enter atlas")
	if atlas.panel!="tour":
		quit(1)
		return
	v=atlas.view
	await create_timer(0.65).timeout
	await snap("overview")
	await key(KEY_H)
	check(not atlas.pins,"hide controls")
	check(v.woods.distant,"simple crowns in overview")
	check(not v.contact.visible and v.reflection.render_target_update_mode==SubViewport.UPDATE_DISABLED,"skip near effects in overview")
	check((v.reflection.camera.cull_mask & v.region.terrain.layers)==0,"no reflection feedback")
	await key(KEY_H)
	check(atlas.pins,"show controls")
	var region=v.region
	check(region.centers.size()==22 and atlas.marker_rects.size()==22,"sites")
	for i in atlas.marker_rects:
		for j in atlas.marker_rects:
			if j>i:
				check(not atlas.marker_rects[i].intersects(atlas.marker_rects[j]),"overlapping labels")
	for i in region.SITES.size():
		if i<8 and i>0:
			check(region.station[i]>region.station[i-1],"downstream")
		if atlas.marker_rects.has(i):
			await click(atlas.marker_rects[i].get_center())
			check(atlas.chosen_site==i,"select site "+str(i))
			v.reset()
			await process_frame
	# Sample the front and rear edges, including the outer towers.
	# Wharves intentionally extend over the river.
	for i in region.SITES.size():
		var kind=region.SITES[i][1]
		if kind==region.PORT:
			continue
		var bounds=Vector2(4.764,0.521)
		if kind==region.CITY:
			bounds=Vector2(5.878,4.556) if i in [7,12,15] else Vector2(4.641,3.615)
		var minimum=INF
		for j in 41:
			for k in [-1,1]:
				var local=Vector2(bounds.x*(j/20.0-1.0),k*bounds.y)
				var q=region.centers[i]+local.rotated(-region.site_rotation(i))
				minimum=minf(minimum,region.water_distance(q))
		check(minimum>2.4,"wall in water at "+str(i))
	for i in region.SITES.size():
		atlas.focus_name(region.SITES[i][0])
		check(atlas.chosen_site==i,"site name "+str(i))
		v.fly.custom_step(1.)
		await process_frame
		await snap("site"+str(i))
		check(v.screen(i).distance_to(Vector2(720,450))<35,"focus")
		check(v.distance<=31 and atlas.marker_rects.has(i),"close view "+str(i))
		check(atlas.marker_rects[i].end.y<300,"label covers roof "+str(i))
		if i==2:
			check_reflection()
			v.yaw+=0.56
			v.update_lens()
			await snap("turn")
			check_reflection()
		if i==7:
			check(not v.woods.distant,"nearby canopy detail")
			var motion=InputEventMouseMotion.new()
			motion.position=Vector2(380,450)
			root.push_input(motion,true)
			await key(KEY_H)
			await snap("jiangling")
			v.yaw=0.0
			v.distance=72.0
			v.pitch=deg_to_rad(47)
			await key(KEY_H)
			await snap("jiangling-wide")
	v.zoom(0.1,Vector2(720,450))
	check(v.distance==9,"minimum site zoom")
	v.zoom(80.0,Vector2(720,450))
	check(v.distance==540,"maximum zoom")
	await click(Vector2(1093,40))
	check(v.distance==528 and v.eye==Vector2(50,-87),"reset camera")
	await click(Vector2(941,40))
	check(v.show_routes and region.earth.get_shader_parameter("show_routes"),"roads")
	await snap("roads")
	await click(Vector2(1170,821))
	check(v.tour,"boat starts")
	check(region.earth.get_shader_parameter("ship")!=Vector4.ZERO,"wake visible")
	await create_timer(1.28).timeout
	await snap("voyage")
	await click(Vector2(1170,821))
	var last=v.progress
	await process_frame
	check(v.paused and v.progress==last,"pause boat")
	await click(Vector2(1170,821))
	check(v.tour and v.progress>last,"resume boat")
	check_harbours()
	var sunken=0
	for i in 901:
		v.progress=lerpf(region.station[0],region.station[7],i/900.0)
		v.move_ship()
		var p=v.boat.position
		if region.ground(Vector2(p.x,p.z))>0.04:
			sunken+=1
	check(sunken==0,"river blocked at %d points"%sunken)
	await process_frame
	await process_frame
	check(not v.tour and atlas.chosen_site==7,"travel ends")
	await key(KEY_F)
	check(region.earth.get_shader_parameter("ship")==Vector4.ZERO,"wake cleared")
	await click(Vector2(1336,39))
	check(atlas.panel=="lords" and v.show_routes,"return to title")
	await key(KEY_P)
	check(atlas.panel=="tour" and not v.show_routes,"keyboard entry")
	await key(KEY_SPACE)
	check(v.tour and v.boat.visible,"sail again")
	await key(KEY_ESCAPE)
	check(atlas.panel=="lords" and not v.tour and not v.boat.visible,"escape from tour")
	await key(KEY_2)
	check(atlas.panel=="" and atlas.war.s.player==1 and atlas.paused,"start on the same map")
	check(v==atlas.view and v.show_routes and atlas.marker_rects.size()==22,"reuse world")
	print("Atlas checks ",tests," failed ",errors)
	atlas.queue_free()
	await process_frame
	await create_timer(.2).timeout
	quit(errors)
