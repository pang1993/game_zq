extends "res://tests/skirmish_ui.gd"

# Art probe: captures fixed battlefield and map framings every run so a visual change can
# be compared before and after. Screenshots land in /private/tmp/jz-<tag>-*.png
# Run: godot --path . --script tests/art_probe.gd -- --tag=before

func run():
	var tag="run"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			tag=arg.trim_prefix("--tag=").validate_filename()
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("jz-art-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await process_frame
	await key(KEY_B)
	var f=board.combat
	check(f.stage.lens.get_child(0).material_override.render_priority<0,"cinema precedes translucent effects")
	await snap(tag+"-deploy")
	f.stage.close_camera()
	f.stage.update(1)
	await snap(tag+"-close")
	f.stage.reset_camera()
	f.stage.update(1)
	# Set the follow state directly: two G presses occasionally drop one.
	f.stage.tracking=true
	f.stage.hero_camera()
	f.stage.update(1)
	await key(KEY_H)
	await snap(tag+"-portrait")
	f.stage.reset_camera()
	f.sim.cast(0,1)
	f.sim.advance(2.1)
	f.stage.update(1)
	check(f.stage.legion.effects.markers[1].visible,"skill visible with cinema")
	await snap(tag+"-rush")
	await key(KEY_H)
	await key(KEY_ESCAPE)
	check(board.panel=="lords","leave drill")
	board.open_tour()
	board.focus_name("江陵")
	await board.view.fly.finished
	await key(KEY_H)
	var view=board.view
	check(view.contact.visible and not board.pins,"near map has depth lines")
	await snap(tag+"-city")
	view.distance=67.0
	view.pitch=deg_to_rad(47)
	view.update_lens()
	await snap(tag+"-plain")
	view.reset()
	check(not view.contact.visible,"no outline pass on overview")
	await snap(tag+"-atlas")
	board.queue_free()
	await process_frame
	await process_frame
	print("Art probe ",tag," ",count," checks, ",errors," errors")
	quit(errors)
