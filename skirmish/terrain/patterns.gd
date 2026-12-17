extends RefCounted

# Assets are also available when launched from a checkout without editor import.
static var textures={}
static func texture(id):
	if not textures.has(id):
		var source=Image.load_from_file("res://skirmish/terrain/"+id+".png")
		source.generate_mipmaps()
		textures[id]=ImageTexture.create_from_image(source)
	return textures[id]
