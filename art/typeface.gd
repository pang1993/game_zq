extends RefCounted

const PORTABLE="res://art/han.ttf"

static func embedded():
	return load(PORTABLE) if ResourceLoader.exists(PORTABLE) else null

static func signboard(bold=false):
	var bundled=embedded()
	if bundled:return bundled
	var font=SystemFont.new()
	font.font_names=PackedStringArray(["Songti SC","STSong","Noto Serif CJK SC"])
	if bold:font.font_weight=800
	return font
