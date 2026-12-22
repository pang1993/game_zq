extends SceneTree

# Record at 30 fps with --write-movie /private/tmp/jz-pass.avi --fixed-fps 30.
# Use normal game commands and simulation time, without modifying the campaign.
func _initialize():
	record.call_deferred()

func record():
	var board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("jz-movie-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	board.practice()
	var f=board.combat
	f.hud=false
	f.follow_hero()
	f.stage.update(1)
	for i in 34:
		await process_frame
	f.toggle()
	var wide=false
	var cast=false
	var close=false
	while f.sim.clock<11.65 and not f.sim.result:
		await process_frame
		if f.sim.clock>=2.68 and not wide:
			wide=true
			f.camera(true)
			f.stage.update(1)
		if f.sim.clock>=5.73 and not close:
			close=true
			f.follow_hero()
			f.stage.update(1)
		if f.sim.clock>=6.15 and not cast:
			cast=true
			f.select(1)
			f.use_skill()
	print("Gate opened at ",f.sim.gate.breached)
	var passed=f.sim.gate.hp==0
	f.set_process(false)
	f.sounds.silence()
	for i in 4:
		await process_frame
	board.queue_free()
	await process_frame
	await process_frame
	quit(0 if passed else 1)
