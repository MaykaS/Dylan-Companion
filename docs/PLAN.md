# Delivery plan

**Goal** — A recognizable, quietly expressive Dylan who can stay present during work without covering the desktop or taking control of other applications.

**Current build** — Windows development preview. Test it using the [README](../README.md). No production release is scheduled. Likeness approval and reliable desktop behavior are the release gates.

## Milestones

| Milestone | State | Exit evidence |
| --- | --- | --- |
| M1 · Desktop prototype | Implemented, hardware QA open | Compositor and motion tests pass. Manual clicks and mixed-DPI movement verified. |
| M2 · Individual likeness | Next | Owner approves front, profile, rear and three-quarter comparisons in neutral light. |
| M3 · Natural movement | Prototyping | Calibrated walk and turns match footage. Sit, rest, sleep, play and recovery blend smoothly. |
| M4 · Desktop interaction | Planned | Per-app permissions, cancellation and unsaved-work scenarios all pass. |
| M5 · Optional assistant | Deferred | Opt-in features can be disabled without affecting the offline companion. |

## Prioritized work

| ID | Priority | Owner role | Deliverable and acceptance check | Dependency |
| --- | --- | --- | --- | --- |
| DYL-01 | P0 | Windows QA | Verify clicks through gaps, drag capture, tray recovery and taskbar clearance at 100%, 125%, 150% and mixed scaling | Two monitors |
| DYL-02 | P0 | Character artist | Match head, muzzle length, ear fold, coat boundaries and tail curl to private views. Review matched renders with owner | [Capture checklist](../MODEL.md) |
| DYL-03 | P1 | Animator | Replace procedural stride with authored steps and foot locks. Compare slow motion for drift, clipping and pivoting | Side and front gait footage, approved rig |
| DYL-04 | P1 | Runtime | Profile idle, walking and cursor sampling on integrated and discrete graphics. Document frame times and peak memory | DYL-02 |
| DYL-05 | P1 | UX | Add quiet mode, full-screen suppression and quick hide. Verify recovery without taking focus | DYL-01 |
| DYL-06 | P2 | Behavior | Add weighted personality, energy and rest decisions. Test bounded state values, cooldowns and reproducible seeded sessions | DYL-03 |
| DYL-07 | P2 | Release | Build Windows portable package and verify launch, settings, exit and notices on a clean PC | DYL-01 through DYL-05 |

## Engineering decisions

- Keep the Godot window, tray and model binding independent. Replace the character without replacing the application.
- Short walks use procedural joint rotations. Watch for sliding feet, rigid turns and fixed shadows. These remain prototype limitations.
- Keep shadows disabled by default. Test transparency on Windows using contrasting colors because texture alpha alone missed an opaque white background.
- Keep the private capture library outside the repository. Submit only generated renders or sanitized captures in public issues.
- Keep application control out of the prototype. A future adapter must honor explicit permission, cancellation and normal save prompts.

## Review and release

Use one issue per reproducible bug or acceptance criterion. Link each change to its milestone, include the test log and identify remaining hardware checks. For visual changes compare the same angles and desktop sizes on light and dark backgrounds. Reopen a milestone if a release gate regresses.
