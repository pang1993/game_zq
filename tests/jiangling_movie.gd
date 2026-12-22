extends SceneTree

# A fixed-frame survey of the existing map. Compress the daylight cycle
# separately from street animation so the walk cycles stay at normal speed.
func _initialize():
	record.call_deferred()

func record():
	# In a covered window macOS can skip movie-writer frames. An explicit
	# image sequence with --disable-render-loop keeps every simulation step.
	var output=""
	if "--frames" in OS.get_cmdline_user_args():
		output=OS.get_temp_dir().path_join("jiangling-%d"%Time.get_ticks_usec())
		if DirAccess.make_dir_recursive_absolute(output)!=OK:
			quit(1)
			return
		print("Frames ",output)
	var board=load("res://main.tscn").instantiate()
	root.add_child(board)
	board.open_tour()
	board.pins=false
	board.set_process(false)
	var view=board.view
	var region=view.region
	var gate=region.centers[7]
	var dock=gate+Vector2(.68,4.63).rotated(-region.site_rotation(7))
	for frame in 405:
		var t=frame/30.
		var approach=smoothstep(.35,5.7,t)
		view.eye=gate.lerp(dock,approach)
		view.distance=lerpf(23.9,11.65,approach)
		view.yaw=.39-.53*smoothstep(0.,13.5,t)
		view.pitch=deg_to_rad(lerpf(37.,20.45,approach))
		view.update_lens()
		var hour=lerpf(6.47,7.14,smoothstep(0.,3.5,t))
		hour+=10.16*smoothstep(3.4,8.58,t)+3.48*smoothstep(8.48,12.35,t)
		board.life.update(1./30.,hour,[])
		board.queue_redraw()
		await process_frame
		if not output.is_empty():
			RenderingServer.force_draw(true,1./30.)
			var image=root.get_texture().get_image()
			if image.save_jpg(output.path_join("%03d.jpg"%frame),.98)!=OK:
				quit(1)
				return
	board.queue_free()
	await process_frame
	await process_frame
	quit()
