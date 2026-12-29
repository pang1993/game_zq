extends SceneTree
var board
var errors=0
var count=0

func _initialize():
	run.call_deferred()

func check(ok,message):
	count+=1
	if not ok:
		errors+=1
		push_error(message)

func snap(name):
	await process_frame
	await process_frame
	# A covered macOS window can skip normal draws. Request the frame explicitly
	# so this coroutine cannot get stuck waiting for a skipped post-draw signal.
	RenderingServer.force_draw()
	var screen=root.get_texture().get_image()
	if screen==null or screen.is_empty() or screen.save_png("/private/tmp/jz-"+name+".png")!=OK:
		check(false,"capture failed: "+name)

func click(x,y):
	for down in [true,false]:
		var ev=InputEventMouseButton.new()
		ev.position=Vector2(x,y)
		ev.button_index=MOUSE_BUTTON_LEFT
		ev.pressed=down
		root.push_input(ev,true)
	await process_frame
	await process_frame

func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	await process_frame
	await process_frame

func action(x,y):
	if board.compact and y>162:
		x+=350
		y-=165
	await click(board.card.position.x+x,board.card.position.y+y)

func tap(i):
	var pos=board.marker_rects[i].get_center()
	await click(pos.x,pos.y)

func start_march():
	if not board.opened:
		await tap(board.chosen_site)
	await action(260,352)

func reselect():
	await click(657,562)
	check(board.panel=="confirm" and not board.quitting,"check before discarding progress")
	await click(675,516)
	check(board.panel=="lords","return to factions")

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("jz-ui-"+str(Time.get_ticks_usec())+".dat")
	root.add_child(board)
	check(board.panel=="lords" and board.war.s.owners.size()==9,"launch directly into Jingzhou")
	check(board.textures.size()==3,"load only portraits")
	await create_timer(0.48).timeout
	await snap("lords")
	await click(1132,779)
	check(board.panel=="" and board.war.s.player==2 and board.chosen_site==7,"choose Cao")
	check(board.paused,"paused on start")
	await snap("map")
	for i in 9:
		for j in range(i+1,9):
			check(not board.marker_rects[i].intersects(board.marker_rects[j]),"name overlap")
	await tap(7)
	await action(104,295)
	await action(220,356)
	check(board.war.s.men[7]==540,"recruit")
	await start_march()
	check(board.panel=="target","choose target")
	await snap("target")
	var p=board.marker_rects[5].get_center()
	await click(p.x,p.y)
	check(board.panel=="order" and board.destination==5,"set target")
	await click(589,309)
	check(board.hero==9,"choose general")
	await click(1073,406)
	check(board.size_order==530,"maximum size")
	await click(496,407)
	check(board.size_order==520,"step troops")
	await click(684,478)
	check(board.cargo==10,"pack cargo")
	await snap("order")
	await click(893,720)
	check(board.panel=="" and not board.paused and board.following==1,"issue order")
	if board.war.s.armies.is_empty():
		quit(1)
		return
	await key(KEY_SPACE)
	var tick=board.war.s.tick
	await create_timer(0.3).timeout
	check(board.paused and tick==board.war.s.tick,"pause")
	await key(KEY_3)
	check(board.speed==4 and not board.paused,"4x")
	await create_timer(1.89).timeout
	await key(KEY_SPACE)
	await snap("march")
	check(board.life.units.has(1),"marching army")
	await key(KEY_F)
	await snap("roads")
	await key(KEY_ESCAPE)
	check(board.panel=="menu","menu")
	var saved=board.war.s.duplicate(true)
	await click(529,408)
	check(FileAccess.file_exists(board.save_path),"scenario save")
	await snap("menu")
	await click(658,480)
	check(board.panel=="lords" and board.life.units.is_empty(),"save and return")
	await snap("continue")
	await click(1086,41)
	check(board.war.s==saved and board.paused,"load in-progress march")
	await click(284,167)
	check(board.following==1,"follow restored")
	await key(KEY_3)
	await create_timer(3.71).timeout
	await key(KEY_SPACE)
	await snap("night")
	await key(KEY_F)
	await key(KEY_ESCAPE)
	await reselect()
	await click(162,791)
	check(board.war.s.player==0 and board.chosen_site==3,"choose Liu")
	await start_march()
	p=board.marker_rects[4].get_center()
	await click(p.x,p.y)
	await click(795,418)
	for n in 3:
		await click(504,418)
	await snap("gate-plan-loss")
	check(board.size_order==180 and board.war.gate_plan.cache.size()>=4,"gate preview updates with unit size")
	await click(682,418)
	await click(682,418)
	await snap("gate-plan-win")
	check(board.size_order==200 and not board.war.s.armies and not board.war.pending,"preview commits no orders")
	await click(1045,418)
	await click(896,723)
	check(board.war.s.armies.size()==1,"dispatch by water")
	await key(KEY_3)
	await create_timer(1.76).timeout
	await key(KEY_SPACE)
	await snap("fleet")
	check(board.life.units[1].ships[0].visible,"ship visible")
	check(board.view.region.earth.get_shader_parameter("wake_count")>=3,"fleet wakes")
	await key(KEY_3)
	for i in 160:
		if board.panel=="battle": break
		board.update_world(0.15)
	check(board.panel=="battle" and board.war.s.owners[4]==1,"siege waits for orders")
	if board.combat==null:
		quit(1)
		return
	await snap("deploy")
	var fight=board.combat
	await key(KEY_1)
	await key(KEY_E)
	check(fight.sim.ranks[0].mode==2 and fight.sim.ranks[1].mode==0,"wing orders")
	await click(1158,791)
	await key(KEY_R)
	check(fight.phase=="running" and fight.sim.drum_until>0,"start and rally")
	await key(KEY_SPACE)
	check(fight.phase=="paused","battle pause")
	var tick_before=board.war.s.tick
	fight.sim.advance(0.88)
	fight.stage.update(0.3)
	await snap("volley")
	await key(KEY_C)
	fight.sim.advance(2.85)
	fight.stage.update(1.0)
	await snap("near")
	await key(KEY_2)
	fight.sim.advance(2.6)
	fight.stage.update(1.0)
	await snap("melee")
	await key(KEY_F)
	await snap("field")
	await key(KEY_0)
	await key(KEY_Q)
	await key(KEY_TAB)
	await key(KEY_SPACE)
	check(fight.rate==3 and fight.phase=="running","battle speed")
	fight.sim.advance(80)
	await snap("report")
	check(fight.phase=="report" and fight.sim.result.winner==0,"manual win")
	check(board.war.s.tick==tick_before and board.war.s.men[4]==fight.sim.result.left[0],"transfer exact losses")
	await click(710,662)
	check(board.paused and board.panel=="" and board.combat==null,"return paused")
	check(board.war.s.owners[4]==0 and board.war.s.station[0]==4 and board.chosen_site==4,"capture Nanjin")
	await snap("capture")
	await key(KEY_ESCAPE)
	await reselect()
	await click(680,797)
	check(board.war.s.player==1 and board.chosen_site==5,"choose Sun")
	await start_march()
	p=board.marker_rects[6].get_center()
	await click(p.x,p.y)
	await click(1090,480)
	check(board.size_order==0 and board.cargo==0,"officer only")
	await key(KEY_ENTER)
	check(board.war.s.station[4]==-1 and board.war.s.men[5]==430,"transfer with no troops")
	await key(KEY_ESCAPE)
	await reselect()
	# Replay the original no-diplomacy victory with the visible rules toggle.
	await click(805,628)
	await click(954,630)
	await click(1103,630)
	await key(KEY_1)
	check(board.panel=="" and not board.war.s.story and not board.war.s.navy and not board.war.s.diplomacy.enabled,"classic rules for baseline")
	board.war.interactive=false # simulate the remaining campaign via quick resolution
	var player=preload("res://tests/jingzhou.gd")
	for i in 7000:
		player.play_day_step(board.war)
		if board.war.s.outcome:break
	board.paused=false
	for i in 220:
		board.update_world(board.war.TICK)
		if board.panel=="end":
			break
	check(board.panel=="end" and board.war.s.outcome==1 and board.paused,"victory dialog")
	await snap("end")
	await click(684,551)
	check(board.panel=="lords" and board.war.s.armies.is_empty() and board.life.units.is_empty(),"reset")
	await key(KEY_3)
	check(board.war.s.player==2 and board.war.s.owners.count(2)==2,"restart")
	await key(KEY_ESCAPE)
	await click(675,671)
	check(board.panel=="confirm" and board.quitting,"guard exit")
	await snap("quit")
	await key(KEY_ESCAPE)
	check(board.panel=="menu","cancel quit")
	await key(KEY_ESCAPE)
	var before_close=board.war.s.duplicate(true)
	board.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await process_frame
	check(board.panel=="confirm" and board.quitting,"guard window close")
	await key(KEY_ESCAPE)
	check(board.panel=="" and board.war.s==before_close,"cancel window close")
	await key(KEY_P)
	check(board.panel=="","tour cannot interrupt a campaign")
	await key(KEY_ESCAPE)
	await reselect()
	await key(KEY_ESCAPE)
	check(board.panel=="confirm" and board.quitting,"title exit")
	await key(KEY_ESCAPE)
	check(board.panel=="lords","cancel title exit")
	await key(KEY_P)
	check(board.panel=="tour","enter river tour")
	await key(KEY_J)
	check(board.panel=="lords" and board.view.show_routes,"reopen title")
	await click(1086,41)
	check(board.panel=="" and board.war.s==saved,"discard and tour leave previous save intact")
	DirAccess.remove_absolute(board.save_path)
	print("Jingzhou UI ",count," failed ",errors)
	quit(errors)
