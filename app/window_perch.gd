extends RefCounted
# Tracking exists only while perched. A new selection always opens a fresh pipe.
const BRIDGE := "res://../.tools/WindowBridge.exe"
enum Item { PICK = 40, WALK, NUDGE, LEAVE }
var countdown := 0.
var pipe: FileAccess
var pid := -1
var border := Rect2i()
var home := Vector2i.ZERO
var walking := false
var push := 0.
var approved := Rect2i()
var waiting := 0.
var message := ""
var pending := ""
var active: bool:
	get: return pipe!=null

func add_menu(menu: PopupMenu) -> void:
	menu.add_separator()
	if not active:
		menu.add_item("Sit on a window...",Item.PICK)
		menu.set_item_disabled(menu.item_count-1,not FileAccess.file_exists(BRIDGE))
	else:
		menu.add_item("Walk along this window",Item.WALK)
		menu.add_item("Nudge this window once",Item.NUDGE)
		menu.add_item("Leave window",Item.LEAVE)

func attach(point: Vector2i, origin: Vector2i, required_pid := 0) -> void:
	home = origin
	var args := [str(point.x),str(point.y),str(OS.get_process_id())]
	if required_pid:
		args.append(str(required_pid))
	var helper := OS.execute_with_pipe(ProjectSettings.globalize_path(BRIDGE),args,false)
	if helper.is_empty():
		message = "Run setup to enable windows"
		return
	pipe = helper.stdio
	pid = helper.pid
	waiting = 0.
	pipe.store_line("track")

func detach() -> void:
	if pipe:
		pipe.close()
	pipe = null
	border = Rect2i()
	walking = false
	push = 0.
	countdown = 0.
	pending = ""

func request_nudge() -> void:
	approved = border
	push = .4

func fits(frame: Rect2i, area: Rect2i, size: Vector2i) -> bool:
	return (frame.size.x>=size.x and frame.position.x>=area.position.x and frame.end.x<=area.end.x
		and frame.position.y>=area.position.y+roundi(size.y*.92) and frame.position.y<area.end.y)

# Return false if the selected window disappeared or no longer fits.
func follow(dt: float, win: Window, area: Rect2i, patrol: RefCounted) -> bool:
	waiting += dt
	if not OS.is_process_running(pid) or waiting>2.:
		message = "Choose a restored window"
		return false
	if push>0.:
		push = maxf(0.,push-dt)
		if push==0.:
			pipe.store_line("nudge %d %d %d %d" % [approved.position.x, approved.position.y, approved.end.x, approved.end.y])
	pending += pipe.get_buffer(256).get_string_from_ascii()
	if not pending.contains("\n"):
		return true
	var line := pending.get_slice("\n",0).strip_edges()
	pending = pending.substr(pending.find("\n")+1)
	waiting = 0.
	pipe.store_line("track")
	if line=="blocked":
		message = "Window stayed in place"
		return true
	var edges := line.split(" ")
	if edges.size()!=4:
		return false
	var frame := Rect2i(int(edges[0]),int(edges[1]),int(edges[2])-int(edges[0]),int(edges[3])-int(edges[1]))
	if not fits(frame,area,win.size):
		message = "Leave more room above the window"
		return false
	if push>0. and frame!=approved:
		push = 0.
		message = "Window moved. Nudge canceled."
	var left := frame.position.x
	var right := frame.end.x-win.size.x
	var x := left+roundi((right-left)*.24)
	if border.has_area():
		x = clampi(win.position.x+left-border.position.x,left,right)
		if walking and patrol.remaining>0:
			patrol.x = clampf(patrol.x+left-border.position.x,left,right)
			patrol.remaining = minf(patrol.remaining,right-x if patrol.direction>0 else x-left)
	border = frame
	# Paws project slightly higher in profile than in the seated pose.
	var floor_y := lerpf(.905,.835,patrol.turn)
	var position := Vector2i(x,frame.position.y-roundi(win.size.y*floor_y))
	if win.position!=position:
		win.position = position
	return true
