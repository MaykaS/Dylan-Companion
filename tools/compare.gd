extends SceneTree

func _initialize() -> void:
	var base := ProjectSettings.globalize_path("res://../")
	var photo := Image.load_from_file(base+"img/WhatsApp Image 2026-12-18 at 17.21.49 (4).jpeg")
	var render := Image.load_from_file(base+".tools/reference.png")
	if photo == null or render == null or photo.get_size()!=Vector2i(1200,1600) or render.get_size()!=Vector2i(720,640):
		quit(1)
		return
	var crop := photo.get_region(Rect2i(122,365,756,672))
	crop.convert(Image.FORMAT_RGBA8)
	crop.resize(720,640,Image.INTERPOLATE_LANCZOS)
	var pair := Image.create(1452,640,false,Image.FORMAT_RGBA8)
	pair.fill(Color("#515860"))
	pair.blit_rect(crop,Rect2i(0,0,720,640),Vector2i.ZERO)
	pair.fill_rect(Rect2i(720,0,12,640),Color("#ffffff"))
	pair.blend_rect(render,Rect2i(0,0,720,640),Vector2i(732,0))
	quit(pair.save_png(base+".tools/dylan-comparison.png"))
