extends RefCounted
# One clock for explicit sessions and optional rolling breaks. Meeting time
# suspends both clocks, so there is never a backlog of expired prompts.
enum Stage { IDLE, FOCUS, DUE, SNOOZE, BREAK }
enum Item { SHORT = 20, LONG, PAUSE, CANCEL, TAKE, LATER, SKIP, MEETING, AUTO, REMIND }
const INTERVAL := 50 * 60.
var stage := Stage.IDLE
var remaining := 0.
var break_minutes := 5
var paused := false
var manual := false
var detected := false
var automatic := false
var reminders := false
var worked := 0.
var notice := ""
var visible_for := 0.
var meeting: bool:
	get: return manual or detected
var calm: bool:
	get: return meeting or stage != Stage.IDLE

func change(next: Stage, seconds := 0., message := "") -> void:
	stage = next
	remaining = seconds
	paused = false
	worked = 0.
	notice = message
	visible_for = 10. if message else 0.

func select(id: int) -> void:
	match id:
		Item.SHORT, Item.LONG:
			var minutes := 25 if id==Item.SHORT else 50
			break_minutes = minutes/5
			change(Stage.FOCUS,minutes*60.,"%d min focus  ·  I'm here" % minutes)
		Item.PAUSE:
			paused = not paused
			visible_for = 0.
		Item.TAKE:
			change(Stage.BREAK,break_minutes*60.,"%d min break  ·  Let's stretch" % break_minutes)
		Item.LATER:
			change(Stage.SNOOZE,300.)
		Item.CANCEL, Item.SKIP:
			change(Stage.IDLE)
		Item.MEETING:
			manual = not manual
		Item.AUTO:
			automatic = not automatic
			detected = false
		Item.REMIND:
			reminders = not reminders
			worked = 0.

func advance(seconds: float, active: bool) -> void:
	if paused or meeting:
		return
	visible_for = maxf(0.,visible_for-seconds)
	if stage==Stage.IDLE and reminders and active:
		worked += seconds
		if worked>=INTERVAL:
			break_minutes = 5
			change(Stage.DUE,0.,"Time for a 5 min break?")
	elif stage in [Stage.FOCUS,Stage.SNOOZE,Stage.BREAK]:
		remaining = maxf(0.,remaining-seconds)
		if remaining==0.:
			if stage==Stage.BREAK:
				change(Stage.IDLE,0.,"Break over  ·  Welcome back")
			else:
				change(Stage.DUE,0.,"Time for a %d min break?" % break_minutes)

func status() -> String:
	var parts := PackedStringArray(["Dylan"])
	if meeting:
		parts.append("Meeting quiet" if manual else "Auto quiet")
	if stage==Stage.DUE:
		parts.append("Break ready")
	elif stage!=Stage.IDLE:
		var seconds := ceili(remaining)
		var label := "Focus" if stage==Stage.FOCUS else ("Break" if stage==Stage.BREAK else "Snoozed")
		parts.append("%s %02d:%02d" % [label,seconds/60,seconds%60])
		if paused:
			parts.append("Paused")
	return "  ·  ".join(parts)
