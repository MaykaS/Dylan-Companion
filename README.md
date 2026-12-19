# Dylan · Windows desktop companion

![Dylan character study on a transparent background](docs/preview.png)

Dylan is a Great Pyrenees with a white ruff, warm tan saddle and dark ear tips. He takes short walks above the Windows taskbar and settles down between walks. He can curl up like a croissant, sleep stretched out, or raise a front and back leg for belly rubs. Everything runs locally.

### Phase 4B · Sitting on windows

1. Restore a normal application window on Dylan's monitor. Leave about one Dylan-height of room above the title bar. Keep the window within the work area.
2. Right-click Dylan or the tray paw and choose **Sit on a window...**. Point inside the chosen window before the three seconds expire. No click is needed. Keep the pointer there until Dylan sits.
3. Dylan follows the top edge when the window moves or resizes. Right-click him or the paw for the commands below.

| Command | What it does |
| --- | --- |
| Walk along this window | One short walk toward the roomier end of the top edge. He turns back and sits again. Allow at least 48 pixels of walking room beyond the overlay width. |
| Nudge this window once | One paw gesture and a horizontal shift of up to 8 pixels, then back. Each nudge requires a fresh selection. It requests no resizing, activation or change in stacking order. |
| Leave window | Returns Dylan to his previous desktop position. Dragging him off parks him where you release him. Other regular pose or movement commands also end the perch. |

Window play is manual. Automatic roaming stops while perched. Focus, quiet work and meetings block border walks and nudges. A meeting freezes the overlay until tracking resumes. A paused companion can resume through the tray. If the window closes, minimizes, maximizes or no longer fits, Dylan leaves it on the next active check.

The helper watches one selected window by handle, thread and process, without reading its title or contents. It rejects owned dialogs, tool windows and unsupported frames. A nudge is refused when there is insufficient room or the frame changes before the push. If another program or the user changes the window during a nudge, Dylan yields instead of forcing the old position. Some applications restrict external movement or use custom frames. Windows can also be hidden behind other apps, so use a visible, unobstructed top edge. **Always on top** helps Dylan stay visible.

### Battery icons

![Simulated low charge with a raised paw](docs/low-power.png)

The tray's **Battery icons** toggle is on by default when the Windows helper is available. Dylan checks charge and AC power locally every 15 seconds. On a desktop with no reported battery, nothing appears.

| Power change | Silent bubble |
| --- | --- |
| Below 20% on battery | Low battery and coffee cup |
| Below 10% | Low battery and plug |
| Below 5% | Low battery and red exclamation mark |
| Charger connected | Green battery and plug |
| Reaches 100% on AC | Green battery and check mark |

When standing freely, Dylan also raises a paw for low charge. Focus and quiet work get icons only. Meetings, pause, dragging and active timer banners suppress cues. Dylan checks again afterwards. The deepest warning appears once per discharge during a session. Reconnecting resets the warnings. Battery cues never start a break, change his simulated energy or replace Windows alerts.

### Phase 4A · Working with Dylan

Right-click Dylan or the tray paw to start a timer. Hover over the paw to check time remaining. Drag Dylan to keep him beside your work. The **Always on top** setting controls whether he stays above other windows.

![Silent reminder above Dylan](docs/break.png)

| Control | What happens |
| --- | --- |
| Focus for 25 or 50 min | Stops roaming. Dylan can sit, lie down, sleep and respond to you. The timer runs even while you read or type without moving the mouse. At the end he offers a 5 or 10 minute break respectively. |
| Take a break | Starts the break countdown. A silent message marks the end. Starting another focus session is up to you. |
| Remind me in 5 min / Skip this break | Defer the same offer once per selection or clear it. The prompt fades after 10 seconds. The menu keeps the options until you choose. |
| Pause timer / End timer | Resume when ready or cancel. The separate tray Pause freezes Dylan and timing together. |
| Break reminders every 50 min | Optional tray setting. Outside a timer, count time while the pointer has moved within the last 90 seconds. After 50 accumulated minutes, offer a 5 minute break. A new session or dismissal resets this counter. |
| Quiet while working | Restricts automatic choices to restful poses. Use this without a timer to keep him nearby. |
| Meeting quiet | Freezes Dylan in place, makes the overlay click-through and suspends reminders and timers. Use the **tray paw** to switch it off. Time resumes where it stopped. He remains visible and can appear in screen shares. |

No sounds, forced breaks or focus-stealing reminder windows. Reminders and automatic detection default off. These preferences persist in overlay.cfg. Active timers, elapsed work time and manual meeting mode reset when Dylan exits.

#### Optional automatic quiet

Enable **Auto quiet for meetings / full screen** in the tray to check every 10 seconds. The local Windows helper checks the Windows presentation and full-screen Direct3D notification states, then matches visible window titles against Zoom Meeting, Meet, Google Meet and selected Microsoft Teams call or meeting patterns. Only a yes/no result returns to Dylan. No titles are stored or transmitted. The helper does not read calendars, audio, keystrokes or battery state.

Title matching can miss localized or background calls or match a window left open. Some borderless full-screen apps do not set the Windows notification state. Use manual meeting mode for certainty. When both modes apply, both must clear before timing resumes. Disable auto quiet in the tray to override a false match.

### Phase 3C habits and quiet companionship

| Sniff around | Yawn |
| --- | --- |
| ![Sniff](docs/habits/sniff.png) | ![Yawn](docs/habits/yawn.png) |

Stroke Dylan several times while he stands. He turns his rump toward you after four strokes, or three when rump scratches are a favorite. He leans toward your hand, closes his eyes and wiggles. Try **Ask for belly rubs**, rub his belly, then stop for about 1.2 seconds. He reaches once with his paw and muzzle. Standing, he tilts his head and raises the paw on the pointer side.

Right-click for **Sniff around**, **Settle nearby**, **Shake off** or **Yawn**. Nearby rests use the horizontal pointer position on his current display when the command starts. Dylan stays on his current horizontal path. During a shake he braces his legs, squints and turns his head, followed by his shoulders, hips and tail.

#### How he decides

* Automatic roaming waits for about 32 idle seconds on startup, then 55–105 eligible seconds between choices. Pausing freezes the simulation. Parking suspends automatic choices. An explicit resting pose lasts until another command.
* Dylan draws from weighted activities and excludes the previous choice. Higher sleepiness and lower energy favor naps. Curiosity and boredom encourage sniffing and walks. Affection encourages settling nearby. Spontaneous belly requests have a six-minute cooldown.
* A nap begins with a yawn. The first dream twitch comes after about 18 seconds asleep and others follow every 22–46 seconds. Stubbornness gives a default 42% chance of lingering for 25 extra seconds once per automatic nap. He yawns and stretches on waking. An ordinary automatic lie-down can end with a shake.
* After ten minutes of mouse activity without a 90-second pause, he favors a guard sit at the next free opportunity. Automatic choices are limited to sitting, lying down and sleeping until the mouse has been still for 90 seconds. Use the tray option **Quiet while working** to hold that restriction while reading or typing. Direct commands still work.
* After five minutes of mouse stillness, movement triggers a brief welcome wag when awake outside manual quiet mode. From 10 PM to 7 AM local time he gets sleepy faster and uses the same restful choices.
* His personality is independent of battery state. The separate battery helper reads charge and AC status only. Mouse movement is an imperfect activity estimate. Only three petting counts persist in %APPDATA%\Godot\app_userdata\Dylan Preview\favorites.cfg. They influence leaning, belly requests and rump presentation. Quit and remove that file to reset those counts. No cursor history is saved.

### Phase 3B movement and personality

Right-click Dylan for **Walk**, **Run** or **Stretch**. Walk and Run are one trip toward the roomier side of the current screen. He steps into the turn and eases up to speed. Walk uses four beats and Run uses a faster diagonal gait. Stretch lowers his chest and reaches his forepaws forward for about three seconds.

Dylan usually rests while you work. He takes occasional walks, stretches after automatic naps and only runs on command. He waits at least six minutes between spontaneous belly-rub requests. Rump scratches give a larger happiness boost. Drag him to park him and suspend automatic choices. Explicit movement commands still work while parked.

To customize him, quit Dylan and add or edit this optional section in %APPDATA%\Godot\app_userdata\Dylan Preview\overlay.cfg. Values range from 0 to 1. These are the defaults. Needs reset each session.

```ini
[personality]
affection=0.9
protectiveness=0.6
playfulness=0.48
curiosity=0.55
stubbornness=0.42
mischievousness=0.2
```

### Phase 3A resting motion

Right-click Dylan and choose **Curl up and sleep**. He lowers his chest, curls inward and settles his chin. Choose **Stand up** during the curl to see how he reverses the movement. Try **Sprawl and sleep** for the extended pose. During **Ask for belly rubs**, stroke his body and pause for a little over a second. Watch the upper forepaw and muzzle reach together.

### Phase 2 appearance

| Front | Side | Face |
| --- | --- | --- |
| ![Front](docs/appearance/front.png) | ![Profile](docs/appearance/profile.png) | ![Face](docs/appearance/portrait.png) |

[Smile](docs/appearance/reference.png) | [Standing](docs/appearance/standing.png) | [Legs and paws](docs/appearance/legs.png) · [Opposite side](docs/appearance/other-side.png) · [Open-mouth expression](docs/appearance/panting.png) · [Render notes](MODEL.md#phase-2-appearance-review)

[Delivery plan](docs/PLAN.md) · [Model pipeline](MODEL.md) · [Report a bug](../../issues/new/choose)

**Character study · current animation model.** The new Blender sculpt and 30-bone rig were built from 15 private reference views. The standing model smiles when watching the pointer, pants during walks and relaxes his jaw at rest. The muzzle, folded ears and eyes follow the outdoor portrait. The ruff and legs use layers of finer fur over the shaped coat. Godot maps details from that photo onto the moving face using a small texture atlas. The original photos stay private. Proportions and colors are estimated. Poses and gait are procedural interpretations pending video comparison. Fine fur, joint deformation and facial fidelity still need work before photorealistic approval.

## Run after setup

Double-click **Start Dylan.cmd**. The preview starts near the lower right of the selected monitor. It runs locally using the portable Godot editor binary in game mode. No administrator access, startup registration, network service or Blender installation is needed to play.

- **Right-click Dylan** to sit, lie down, curl up, sprawl, ask for belly rubs, roll onto his back or stand. An explicit pose holds until another command. Stand up to resume the routine with walking enabled.
- **Stroke without pressing a button.** Move back and forth over his body. Rump scratches add a wiggle. When you stop during a belly rub, watch for the raised paw and nudge. Hold the left button to drag instead.
- Move the pointer near the dog to turn his head. Click him for a brief head tilt and faster wag. Drag his body to park him. Turn **Walk along taskbar** back on from the tray to return him to the bottom edge.
- Right-click the gold paw in the Windows notification area (possibly under hidden icons). Pause, change topmost mode, resize, move to the next display, cycle 15/30/60 FPS, toggle 2x MSAA, turn on optional contact shadows or quit. Escape exits while the overlay has focus.
- Screen selection via the menu, scale, topmost, frame cap and antialiasing persist in %APPDATA%\Godot\app_userdata\Dylan Preview\overlay.cfg. Drag position and pause are session-only. Crossing displays on release reanchors to the new work area.
- Fresh settings use 75% size and 30 FPS. Existing saved sizes are respected. For less GPU work choose 15 FPS, disable smooth edges and reduce size. Pause freezes the character while keeping the overlay responsive.

## Fresh Windows x64 checkout

Clone this repository or extract its ZIP first. Use a desktop session with OpenGL 3.3 and Windows compositing. From the project root in PowerShell run

```powershell
.\setup.ps1
.\tests\smoke.ps1
& '.\Start Dylan.cmd'
```

Setup builds the optional helpers from tools/QuietProbe.cs, tools/BatteryProbe.cs and tools/WindowBridge.cs when the Windows .NET Framework C# compiler is present. Without the helper, manual meeting mode and all timers still work. Setup downloads and checks the pinned Godot 4.5.1 archive when absent, then imports app/. Alternatively open app/project.godot with Godot 4.5.1, allow imports to finish and press F6 on main.tscn or F5. Run setup again after changing assets. Only app/ is the game project. Keep img/, tools/ and .tools/ out of any distributed build. The private photos are excluded by .gitignore. This source launcher requires Godot. For distribution install matching export templates and create a Windows Desktop x86_64 release preset in the editor, including Godot and third-party notices.

## Design

| File | Responsibility |
| --- | --- |
| app/desktop.gd | Window, global pointer sampling, tray, DPI/work area placement and settings |
| app/studio.gd and shadow.gdshader | Perspective camera, lighting and translucent contact patches |
| app/model.tscn | Single GLB binding. See [model workflow](MODEL.md) |
| app/companion.gd | Pose transitions, calm routine, affection and clip playback |
| app/window_perch.gd and tools/WindowBridge.cs | Per-window selection, frame tracking and one-shot nudge |
| app/patrol.gd | Work-area limits, turns, acceleration and stride timing |
| app/work_session.gd and work_controls.gd | Focus and break state, notification display, tray controls and optional local meeting checks |
| app/habits.gd | Petting preferences, quiet periods, greetings and reaction timing |
| app/personality.gd | Temperament, changing needs and weighted activity choices |
| app/gaze.gd | Skeletal posing, analytic two-link leg IK, gaze, breathing and roll |
| tools/dylan.py and tools/dylan.blend | Rebuildable development rig and editable source |

The window uses Godot's Windows backend. When the pointer is inside, the app reads rendered alpha at most 20 times per second. Pixels above 0.8 accept interaction. Shadows and empty space pass clicks through. Dragging temporarily retains input. The small viewport bounds readback cost, but fast clicks at a moving boundary can race the sample. Optional contact patches approximate standing foot positions and hide during rest. The rest poses are designed for the custom skeleton.

## Verification

Run py tests/test_appearance.py with Python 3 to verify the eye and coat inputs, all 16 nails and the approved tail vertex positions. This check uses the standard library.

tests/smoke.ps1 reimports and runs a short real-renderer session using defaults without saving preferences. It tests all 49 resting command pairs at 15, 30 and 60 FPS, including two mid-transition interruptions per pair. It checks timer expiry, snooze, cancellation, meeting suspension and a rendered break prompt. Meeting pattern tests use synthetic titles. It also exercises petting memory, sleep and quiet periods, the activity scheduler, walk and run in both directions, plus stretch and run captures in .tools/. It briefly shows blue and red windows behind Dylan to verify real desktop transparency. It checks walking, playback, tail motion when available, head rig, pet recovery, transparent corner, solid center, native tray binding, pause, size, FPS and topmost toggling. The test cycles through seven commands and checks viewport bounds, sleeping, rolling, the nudge envelope and scratch response. Captures go to .tools/test.png and .tools/pose0.png through pose6.png. A changed model may require changing the center test point. Run the test in an interactive Windows session.

Run tests/windows.ps1 after setup from an interactive Windows desktop. It opens a disposable test form on the primary monitor, checks movement, resizing, nudge cancellation, exact return, focus, walking, quiet mode and detachment, then closes the form. The test bridge rejects targets outside that fixture process.

Before release, manually check desktop input over a harmless empty window. Click through the corners, between legs and on the shadow. Click the chest, drag past the edge, then release. Check the menu from the overflow tray, reopen after changing settings, and test mixed DPI displays including a monitor left of primary. Inspect light and dark backgrounds for fringes and monitor GPU use while idle. The smoke test does not automate Windows clicks, hot plugging or hardware benchmarks.

## Scope and roadmap

See the [phase plan](docs/PLAN.md) for the full original backlog, interview decisions and acceptance tests. Next priorities are gait calibration against video and feedback on workday timing. Games, AI and voice are future features. Dylan cannot open, minimize or close other applications.
