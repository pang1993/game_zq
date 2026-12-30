extends SceneTree

# Called inside the staged project, never the live checkout.
func _initialize():
	var f=FileAccess.open("res://Godot-Notices.txt",FileAccess.WRITE)
	if not f:quit(1);return
	f.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		f.store_line("\n"+component.name)
		for part in component.parts:
			for holder in part.copyright:f.store_line("Copyright "+holder)
			f.store_line(part.license)
	var licenses=Engine.get_license_info()
	for key in licenses:f.store_line("\n"+key+"\n"+licenses[key])
	f.close()
	var icon=Image.new()
	if icon.load_svg_from_string(FileAccess.get_file_as_string("res://fort.svg"))!=OK:quit(1);return
	quit(icon.save_png("res://fort.png"))
