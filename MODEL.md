# From reference to a production Dylan

## Evidence and capture

Keep the eight originals in img/ private and unchanged. Use IMG_20220909_185738.jpg for the standing side outline, IMG_20240827_182613.jpg for the front three-quarter head, ear folds and ruff, IMG_20250312_170904.jpg for the resting forepaws and the March 2026 water scenes for the saddle and tail. The smiling close-up is useful for expression but wide-angle perspective exaggerates the muzzle. Check coat boundaries separately on both sides. Do not infer exact iris color, measurements or gait from these stills.

Collect level, diffuse-daylight front, rear and both profile views in the same standing pose, plus overhead, paws, nose, eyes, ears and tail base. Include a scale and neutral gray card in a matching lighting setup. Record shoulder height, chest circumference, shoulder-to-rump length and muzzle length. Film relaxed walking and trotting from the side, front and rear at 60 fps, plus turns, sit, breathing, blinking, ear responses and a loose wag. Keep ground and all paws visible. Moving, furry surfaces make unaligned photogrammetry unreliable.

## Blender authoring

1. Use meters. Set cameras to match perspective and align floor, eye line, shoulder, hip and paw landmarks. Block out skull, stop, muzzle taper, jaw, rib cage, tucked abdomen, hocks and tail carriage before adding fur. Compare silhouettes from unused photos as well as working views.
2. Sculpt asymmetry, lip line, eyelids, ear cartilage, paw pads and toes. Retopologize with loops around the jaw, shoulders, elbows, stifles and eyelids. Keep separate cornea, iris, wet nose, gums, teeth and tongue. Review a neutral face and happy open-mouth pose with the owner before rigging.
3. UV unwrap and project color-calibrated views. Remove baked sunlight, harness and cast shadows, then hand-paint seams and individual tan/ivory transitions. Use sRGB base color and linear roughness, occlusion and tangent normals. Keep fur nonmetallic. Bake groom direction and fine strands into maps. Use sparse, clumped, alpha-tested mesh cards around ruff, ears, belly, feathering and tail. Convert Blender hair to exportable geometry or baked textures. Test cutouts over both dark and bright desktops.
4. Start with a 2K coat atlas and a 1K face atlas. Measure GPU time at the intended window sizes. Reduce invisible layers and card overlap before reducing face detail. Provide a lower-detail mesh for small sizes if needed.
5. Rig root, pelvis, flexible spine, scapulae, neck, head, jaw, ear chains, eyes, tail and four limb chains through paws. Align joint pivots to anatomy. Normalize weights, limit to four influences per vertex, and test deep flexion. Use pole targets, foot locks and IK in Blender, then bake deform bones. Preserve named paw contacts for later runtime IK. Keep a single rest pose and fixed bone lengths across clips.
6. Match stride timing, stance duration, head counter-motion and tail rhythm to video. Key breathing, ear flicks and eyelid shapes. Bake seamless Idle and optional Pet actions without root travel. Save additional clips separately by name. Check the loop boundary, foot drift, skin collapse and eye clipping.

## Runtime contract and swap

- Keep the preview intact. Export app/assets/dylan.glb from Blender using glTF 2.0 binary, +Y up, skins, materials, embedded textures, normals, tangents, shape keys and sampled actions. Apply object transforms before binding. Exclude camera, lights, control bones and reference planes. The preview faces Blender -Y, Godot +Z. Center the root between the paws on Y=0 in Godot.
- Use a single Skeleton3D and AnimationPlayer, a Head bone with its pivot at the neck, and an exact Idle clip. Tail is used by the optional motion check. The procedural walking preview uses Front00 through Front12 and Rear00 through Rear12 (side number followed by joint number 0, 1 or 2). Disable walking for rigs without these chains until an authored locomotion clip is available. Pet is optional and blends back after 1.8 seconds. Avoid baking cursor turns into Idle. Match the preview framing (about 0.82 m high) with uniform scene scale only. Recalibrate camera and shadow positions in studio.gd for different physical dimensions.
- Import with setup.ps1 or the Godot editor. Inspect the skeleton and clip names. Change only the external scene path in app/model.tscn from res://assets/preview.glb to res://assets/dylan.glb. Restart and run tests/smoke.ps1. Restore the preview path to roll back.
- Compare the final render with matched reference views at full size and desktop size. Verify asymmetric markings, ear folds, muzzle, eyes, tail curl, planted feet, blink closure and natural timing. Obtain owner approval before calling the model Dylan.

## Regenerating the temporary asset

The editable source is tools/preview.blend. The original generator uses lofted surfaces, skinned tapered strands and PBR materials. It overwrites both preview files, so save hand edits under a different name first. Blender 4.5.9 LTS portable is installed locally under .tools/. For a fresh checkout use Blender 4.5 LTS and adjust the executable path.

```powershell
& .\.tools\blender-4.5.9-windows-x64\blender.exe -b --factory-startup --python-exit-code 1 -P tools/standin.py
.\tests\smoke.ps1
```

