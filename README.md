# Dylan · Windows desktop companion

![Dylan development rig on a transparent background](docs/preview.png)

A small 3D dog takes short walks above the Windows taskbar, pauses to watch the pointer and reacts to a pat. Drag him to a quiet spot to keep him there. Everything runs locally.

[Delivery plan](docs/PLAN.md) · [Model pipeline](MODEL.md) · [Report a bug](../../issues/new/choose)

**Phase 1 development preview.** The animated model is an original, simplified Blender stand-in. The proportions, coat blocks and silhouette are provisional. A recognizable, photorealistic reconstruction of Dylan is Phase 2.

## Run after setup

Double-click **Start Dylan.cmd**. The preview starts near the lower right of the selected monitor. It runs locally using the portable Godot editor binary in game mode. No administrator access, startup registration, network service or Blender installation is needed to play.

- Move the pointer near the dog to turn his head. Click him for a brief head tilt and faster wag. Drag his body to park him. Turn **Walk along taskbar** back on from the tray to return him to the bottom edge.
- Right-click the gold paw in the Windows notification area (possibly under hidden icons). Pause, change topmost mode, resize, move to the next display, cycle 15/30/60 FPS, toggle 2x MSAA, turn on optional contact shadows or quit. Escape exits while the overlay has focus.
- Screen selection via the menu, scale, topmost, frame cap and antialiasing persist in %APPDATA%\Godot\app_userdata\Dylan Preview\overlay.cfg. Drag position and pause are session-only. Crossing displays on release reanchors to the new work area.
- The default is 30 FPS. For less GPU work choose 15 FPS, disable smooth edges and reduce size. Pause freezes the character while keeping the overlay responsive.

## Fresh Windows x64 checkout

Clone this repository or extract its ZIP first. Use a desktop session with OpenGL 3.3 and Windows compositing. From the project root in PowerShell run

```powershell
.\setup.ps1
.\tests\smoke.ps1
& '.\Start Dylan.cmd'
```

Setup downloads and checks the pinned Godot 4.5.1 archive when absent, then imports app/. Alternatively open app/project.godot with Godot 4.5.1, allow imports to finish and press F6 on main.tscn or F5. Run setup again after changing assets. Only app/ is the game project. Keep img/, tools/ and .tools/ out of any distributed build. The private photos are excluded by .gitignore. This source launcher requires Godot. For distribution install matching export templates and create a Windows Desktop x86_64 release preset in the editor, including Godot and third-party notices.

## Design

| File | Responsibility |
| --- | --- |
| app/desktop.gd | Window, global pointer sampling, tray, DPI/work area placement and settings |
| app/studio.gd and shadow.gdshader | Perspective camera, lighting and translucent contact patches |
| app/model.tscn | Single GLB binding. See [model workflow](MODEL.md) |
| app/companion.gd | REST, WATCH and PET states, clip playback and damped response |
| app/patrol.gd | Work-area limits, turns, stride timing and randomized pauses |
| app/gaze.gd | SkeletonModifier3D applied after authored animation |
| tools/standin.py and preview.blend | Rebuildable development rig and editable source |

The window uses Godot's Windows backend. When the pointer is inside, the app reads rendered alpha at most 20 times per second. Pixels above 0.8 accept interaction. Shadows and empty space pass clicks through. Dragging temporarily retains input. The small viewport bounds readback cost, but fast clicks at a moving boundary can race the sample. Shadows are fixed to the standing pose. Rebind them to foot targets for locomotion.

## Verification

tests/smoke.ps1 reimports and runs a short real-renderer session using defaults without saving preferences. It briefly shows blue and red windows behind Dylan to verify real desktop transparency. It checks walking, playback, tail motion when available, head rig, pet recovery, transparent corner, solid center, native tray binding, pause, size, FPS and topmost toggling. The captured frame is .tools/test.png. A changed model may require changing the center test point. Run the test in an interactive Windows session.

Before release, manually check desktop input over a harmless empty window. Click through the corners, between legs and on the shadow. Click the chest, drag past the edge, then release. Check the menu from the overflow tray, reopen after changing settings, and test mixed DPI displays including a monitor left of primary. Inspect light and dark backgrounds for fringes and monitor GPU use while idle. The smoke test does not automate Windows clicks, hot plugging or hardware benchmarks.

## Roadmap and boundaries

1. Current preview covers desktop presence, short procedural walks and the asset contract.
2. Build and validate Dylan from private references using MODEL.md.
3. Add locomotion, sit, lie, sleep, stretch, play, paw IK, eye motion and blended actions. A separate decision module should score actions using configurable affection, protectiveness, playfulness, curiosity, stubbornness and mischievousness, with energy, happiness, boredom, sleepiness, cooldowns and quiet periods.
4. Add opt-in window geometry and per-app permissions through an isolated Windows adapter. Keep motion, launch, minimize and ordinary close as separate permissions. Require explicit authorization and user confirmation before requesting close, leave save prompts to the user and never terminate processes or dismiss prompts. This preview controls only its own window.
5. Optional event providers can later drive reminders, tasks, meeting quiet mode, speech bubbles, chat and voice. Keep core animation usable offline.

