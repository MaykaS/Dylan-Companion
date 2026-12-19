extends SceneTree
# Build a material atlas from isolated canine surface samples in the reference
# portrait. Only the derived atlas is used at runtime. No scenery or metadata.
var ref: Image
var atlas := Image.create(512,512,false,Image.FORMAT_RGB8)

func sample(x:float,y:float) -> Color:
	return ref.get_pixel(roundi(x),roundi(y))

func _initialize() -> void:
	var path := ProjectSettings.globalize_path("res://../img/WhatsApp Image 2026-12-18 at 17.21.49 (4).jpeg")
	ref = Image.load_from_file(path)
	if ref == null or ref.get_size()!=Vector2i(1200,1600):
		printerr("Reference missing or wrong dimensions. Keep the shipped atlas.")
		quit(1)
		return
	atlas.fill(Color(.79,.77,.73))
	# Masked bridge, cheeks and brow. Cut out the occluded eyes and nose
	# so closing the lids or viewing the dog in profile cannot duplicate them.
	for y in 352:
		for x in 384:
			var u := x+308
			var v := y+480
			var side := 1 if u>=500 else -1
			var w := absf(u-500)
			var edge := 162.0-0.0025*pow(maxf(0,600-v),2)-0.0015*pow(maxf(0,v-698),2)
			var top := 503+.0025*w*w
			var mask := smoothstep(0,26,edge-w)*smoothstep(0,22,v-top)
			if mask<=0: continue
			var c := sample(u,v)
			var orbit := Vector2((w-105)/32.0,(v-610-side*5)/24.0).length()
			c = Color(.28,.23,.21).lerp(c,smoothstep(.76,1.06,orbit))
			var nose := Vector2((u-492)/78.0,(v-737)/66.0).length()
			if nose<1.16:
				var fur := sample(492+side*89,clampi(v,675,797))
				c = fur.lerp(c,smoothstep(1.0,1.16,nose))
			var balance := 1.05+.12*smoothstep(540,760,v)
			c = c*Color(1.025,1.035,1.04)*balance
			atlas.set_pixel(x,y,Color(.83,.79,.71).lerp(c,mask))
	# Independently normalized eyes, nose leather and folded ear fringe.
	for side in 2:
		for y in 64:
			for x in 80:
				var col := sample((394 if side==0 else 606)+x-40,(606 if side==0 else 615)+y-32)
				atlas.set_pixel(404+x,16+side*80+y,col*1.42)
	for y in 144:
		for x in 164:
			atlas.set_pixel(x,360+y,sample(492+x-82,736+y-72)*1.1)
	for y in 144:
		for x in 144:
			var t := y/143.0
			var center := 314-61*t
			var width := 25+17*sin(PI*t)-13*t
			var c := sample(center+width*(x/71.5-1),568+189*t)
			atlas.set_pixel(200+x,360+y,c*1.2)
	var result := atlas.save_png(ProjectSettings.globalize_path("res://assets/markings.png"))
	quit(result)
