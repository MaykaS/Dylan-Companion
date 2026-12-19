extends RefCounted

# Only aggregate counts survive a session. Count a bout once per area.
const MEMORY := "user://favorites.cfg"
var counts := {"body":0, "rump":0, "belly":0}
var dirty := false
var last_area := ""
var last_touch := -10.
var strokes := 0
var present := 0.
var welcome := 0.
var still := 0.
var work := 0.
var manual_quiet := false
var quiet := false
var guard := false
var asleep := 0.
var dream_in := 18.
var dream := 0.
var shake := 0.
var yawn := 0.
var sniff := 0.
var offer := 0.
var lean := 0.

func load_memory(path := MEMORY) -> void:
	var file := ConfigFile.new()
	if file.load(path)==OK:
		for area in counts:
			counts[area] = clampi(int(file.get_value("pets",area,0)),0,1000000)

func save_memory(path := MEMORY) -> void:
	if not dirty:
		return
	var file := ConfigFile.new()
	for area in counts:
		file.set_value("pets",area,counts[area])
	dirty = file.save(path)!=OK

func preference(area: String) -> float:
	return (counts[area]+1.)/(counts.body+counts.rump+counts.belly+3.)

func touch(now: float, area: String, side: float, standing: bool) -> void:
	var fresh := now-last_touch>1.25
	if fresh or area!=last_area:
		counts[area] += 1
		dirty = true
	strokes = 1 if fresh else strokes+1
	last_area = area
	last_touch = now
	lean = clampf(side,-1.,1.)*(.6+preference(area))
	offer = 0.
	sniff = 0.
	if area=="rump":
		present = minf(present,1.8)
	elif standing and strokes >= (3 if preference("rump")>.4 else 4):
		present = 4.

# Mouse activity is a local proxy for a work session. No input history.
func observe(dt: float, moved: bool) -> void:
	if moved and still>=300.:
		welcome = 3.
	still = 0. if moved else still+dt
	work = work+dt if still<90. else 0.
	var working := manual_quiet or work>=600.
	if working and not quiet:
		guard = true
	quiet = working
	if quiet:
		welcome = 0.
	else:
		guard = false

func advance(dt: float, sleeping: bool, upright: bool) -> void:
	present = maxf(0.,present-dt)
	welcome = maxf(0.,welcome-dt)
	dream = maxf(0.,dream-dt)
	yawn = maxf(0.,yawn-dt)
	if upright:
		shake = maxf(0.,shake-dt)
		sniff = maxf(0.,sniff-dt)
		offer = maxf(0.,offer-dt)
	if sleeping:
		asleep += dt
		dream_in -= dt
		if dream_in<=0.:
			dream = 1.25
			dream_in = randf_range(22.,46.)
	else:
		asleep = 0.
		dream_in = 18.
		dream = 0.

func pulse(left: float, duration: float) -> float:
	return sin(PI*clampf(left/duration,0.,1.))
