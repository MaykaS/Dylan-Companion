# Dylan delivery plan

**Product goal** — A quiet Windows companion that feels like Dylan even when the user is concentrating. Prioritize his resting habits, affection and individual appearance. Keep the desktop usable and the photos private.

## Agreed priorities

1. Default to 75% of the previous size. A calm routine alternates quiet time, occasional walks and requests for attention. Keep resize, park and pause easy to find.
2. Review the sit, lie-down, croissant curl, stretched sleep, one-sided belly request and roll onto the back before expanding the trick set. A pause in belly rubs should elicit a gentle paw or nudge. Rump scratches are a favorite.
3. Use right-click for commands and natural mouse strokes for affection. Next prioritize focus sessions, breaks and meeting quiet mode. Keep tricks, desktop interaction and AI in the backlog.

## Milestones and acceptance

| Phase | Status | Delivery and exit test |
| --- | --- | --- |
| 1 · Windows foundation | Implemented, hardware QA open | Transparent, frameless Godot overlay, tray, draggable hit target, click-through, work-area placement, optional contact patches, topmost, size, quality and FPS. Verify real clicks and mixed scaling across monitors. |
| 2 · Individual likeness | Baseline for Phase 3 | New Blender body, custom coloring, face, feathered tail and 30-bone rig from 15 stills. Validate silhouette from both sides, ear folds, muzzle, expressive eyes, markings and coat under neutral light. Require owner acceptance before calling the model final. |
| 3A · Rest and affection | Transition review | Sit, lie, curl, sprawl, expose belly, roll onto back, wiggle, paw and nudge. Staged settling, continuous breathing and a single paw reach are implemented. Check timing against video and review the transition between curl and sprawl. Eliminate sliding, clipping and intersections. |
| 3B · Movement and personality | In review | Four-beat walk, diagonal run, stepped turns, waking stretch and weighted activities. Validate against footage, refine eye tracking and tune paw contact. Quality gate includes planted paws and consistent scale through transitions. |
| 3C · Individual habits | In review | Verify rump presentation, belly requests, dreams, yawning, shaking, quiet guard behavior, greetings and learned preferences. See [decision rules](../README.md#how-he-decides). |
| 4A · Focus and quiet mode | In review | [Focus timers and breaks](../README.md#phase-4a--working-with-dylan), manual meeting silence and optional local detection. Verify real calls, screen sharing and full-screen apps on target devices. |
| 4A.1 · Battery awareness | In review | Wordless power cues with a paw gesture. Verify threshold suppression and AC reset. |
| 4B · Play and desktop | Window features in review | Manual perching, top-edge walks and one-shot nudges implemented. Validate custom frames and mixed DPI. Further tricks and productivity reactions remain in the backlog. |
| 5 · Optional integrations | Planned | Configurable application controls, task management, conversation, natural-language commands and optional voice. Core companion must remain usable offline with integrations disabled. |

## Personality design

Affection affects the response to petting and the chance of a belly request. Protectiveness favors sitting watch. Playfulness and curiosity encourage walks. Curiosity also changes how near the pointer must be to attract attention. Stubbornness lengthens quiet rests. Mischievousness favors belly requests within the cooldown.

Energy, happiness, boredom and sleepiness affect choices. Automatic choices exclude the last activity and never include a run. User commands take priority. Settings and defaults are in the [README](../README.md#phase-3b-movement-and-personality). Phase 3C adds manual quiet companionship and a mouse activity heuristic. Phase 4A adds explicit focus sessions, optional reminders and meeting silence. Battery level is independent of these decisions.

## Release backlog

| ID | Priority | Role | Acceptance evidence |
| --- | --- | --- | --- |
| DYL-01 | P0 | Windows QA | Click through empty pixels, stroke the rump, open the action menu, park, pause and recover the tray at 100%, 125%, 150% and mixed DPI. Record GPU, frame times and memory. |
| DYL-02 | P0 | Character artist | Match calibrated profiles and head closeups. Compare fur cards, iris, muzzle, teeth, tongue and paw shape at desktop size. See [capture guide](../MODEL.md). |
| DYL-03 | P0 | Animator | Review field lie-down, raised legs, chin and tail placement, croissant shape, sleep breathing and nudge with owner. Compare slow-motion walk and foot locks with footage. |
| DYL-04 | P1 | UX | Timer and overlay tests cover skip, snooze, cancellation and meeting suspension. Validate detection against real meeting clients and check reminder readability on mixed DPI monitors. |
| DYL-05 | P1 | Runtime | Add personality and activity selection with reproducible tests. Budget idle GPU and power use. |
| DYL-06 | P2 | Desktop | Review per-window geometry and one-shot permissions on mixed DPI and custom frames. Test cancellation, unavailable applications and unsaved documents. |
| DYL-07 | P2 | Release | Package a portable Windows build and verify startup, offline operation, settings, notices, exit and removal on a clean PC. |

## Boundaries

The only external window change is a one-shot nudge of the selected perch, requested explicitly each time. Separate permissions for moving, opening, minimizing and requesting normal close of explicitly allowed apps. Require confirmation before a close request. Never kill a process, accept save dialogs, discard edits or bypass a refusal. Voice, AI, tasks and calendar access are optional. Keep original photos, videos and unredacted desktop captures out of public issues and commits.

Use one issue per defect or acceptance criterion. Link each change to its milestone. Include test evidence, matched before/after renders and any remaining hardware checks. No release date is committed.
