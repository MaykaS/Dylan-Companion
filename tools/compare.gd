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
	if pair.save_png(base+".tools/dylan-comparison.png") != OK:
		quit(1)
		return
	var standing := Image.load_from_file(base+"img/IMG_20240827_182613.jpg")
	var model := Image.load_from_file(base+".tools/standing.png")
	if standing == null or model == null or standing.get_size()!=Vector2i(1800,4000):
		quit(1)
		return
	var body := standing.get_region(Rect2i(0,0,1800,3600))
	body.convert(Image.FORMAT_RGBA8)
	body.resize(320,640,Image.INTERPOLATE_LANCZOS)
	var full := Image.create(732,640,false,Image.FORMAT_RGBA8)
	full.fill(Color("#515860"))
	full.blit_rect(body,Rect2i(0,0,320,640),Vector2i.ZERO)
	full.fill_rect(Rect2i(320,0,12,640),Color.WHITE)
	full.blend_rect(model,Rect2i(160,0,400,640),Vector2i(332,0))
	quit(full.save_png(base+".tools/dylan-standing.png"))
