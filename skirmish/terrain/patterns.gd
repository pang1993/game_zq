extends RefCounted

# Assets are also available when launched from a checkout without editor import.
static var textures={}
static func texture(id,folder="terrain"):
	var path="res://skirmish/"+folder+"/"+id+".png"
	if not textures.has(path):
		var source=Image.load_from_file(path)
		source.generate_mipmaps()
		textures[path]=ImageTexture.create_from_image(source)
	return textures[path]
