# From reference to a production Dylan

## Evidence and capture

Keep all 15 originals in img/ private and unchanged. Use IMG_20220909_185738.jpg for the standing side outline, IMG_20240827_182613.jpg for the front three-quarter head, ear folds and ruff, IMG_20250312_170904.jpg for the resting forepaws and the March 2026 water scenes for the saddle and tail. The seven December views clarify the bridge length, black feathered ear tips, fuller neck ruff and sleeping chin position. The smiling close-up is useful for expression but wide-angle perspective exaggerates the muzzle. Check coat boundaries separately on both sides. Do not infer exact iris color, measurements or gait from these stills.

Collect level, diffuse-daylight front, rear and both profile views in the same standing pose, plus overhead, paws, nose, eyes, ears and tail base. Include a scale and neutral gray card in a matching lighting setup. Record shoulder height, chest circumference, shoulder-to-rump length and muzzle length. Film relaxed walking and trotting from the side, front and rear at 60 fps, plus turns, sit, breathing, blinking, ear responses and a loose wag. Keep ground and all paws visible. Moving, furry surfaces make unaligned photogrammetry unreliable.

## Blender authoring

1. Use meters. Set cameras to match perspective and align floor, eye line, shoulder, hip and paw landmarks. Block out skull, stop, muzzle taper, jaw, rib cage, tucked abdomen, hocks and tail carriage before adding fur. Compare silhouettes from unused photos as well as working views.
2. Sculpt asymmetry, lip line, eyelids, ear cartilage, paw pads and toes. Retopologize with loops around the jaw, shoulders, elbows, stifles and eyelids. Keep separate cornea, iris, wet nose, gums, teeth and tongue. Review a neutral face and happy open-mouth pose with the owner before rigging.
3. UV unwrap and project color-calibrated views. Remove baked sunlight, harness and cast shadows, then hand-paint seams and individual tan/ivory transitions. Use sRGB base color and linear roughness, occlusion and tangent normals. Keep fur nonmetallic. Bake groom direction and fine strands into maps. Use sparse, clumped, alpha-tested mesh cards around ruff, ears, belly, feathering and tail. Convert Blender hair to exportable geometry or baked textures. Test cutouts over both dark and bright desktops.
4. Start with a 2K coat atlas and a 1K face atlas. Measure GPU time at the intended window sizes. Reduce invisible layers and card overlap before reducing face detail. Provide a lower-detail mesh for small sizes if needed.
5. Rig root, pelvis, flexible spine, scapulae, neck, head, jaw, ear chains, eyes, tail and four limb chains through paws. Align joint pivots to anatomy. Normalize weights, limit to four influences per vertex, and test deep flexion. Use pole targets, foot locks and IK in Blender, then bake deform bones. Preserve named paw contacts for later runtime IK. Keep a single rest pose and fixed bone lengths across clips.
6. Match stride timing, stance duration, head counter-motion and tail rhythm to video. Key breathing, ear flicks and eyelid shapes. Bake seamless Idle and optional Pet actions without root travel. Save additional clips separately by name. Check the loop boundary, foot drift, skin collapse and eye clipping.

## Current character and replacement contract

The original temporary model is archived in Git commit db26acb. The new source is [tools/dylan.py](tools/dylan.py) with an editable [Blender file](tools/dylan.blend). The script builds a continuous voxel-remeshed body with a tapered muzzle, asymmetrical vertex-painted saddle, a pale facial blaze, darker ear edges, separate mouth and eyes, swept guard hairs and a chained plume. Geometry and vertex colors are authored from visual inspection. Godot adds portrait detail from a separate material atlas. No photographs are embedded in the GLB. The generator does not measure or reconstruct geometry automatically from new photos.

- Keep the current asset intact while iterating. Export an alternate GLB with skins, vertex colors, materials, normals and sampled animation. Exclude cameras, lights and control bones. Blender -Y faces forward, Godot +Z faces forward. Use meters, with paws on Y=0 in Godot and approximately 0.78 m to the crown.
- Keep one Skeleton3D, one AnimationPlayer, a Head pivot and a looping Idle clip. The optional Pet clip blends back after 1.8 seconds. The rig also has Root, Pelvis, Chest, Jaw, Ear0/1, Eye0/1, Tail through Tail4 and sixteen limb bones. Each Front or Rear name ends in side 0 or 1 followed by joint 0 through 3. Preserve the bind positions and orientations for the procedural poses in app/gaze.gd. Use the current rig as the retargeting template. A different skeleton needs retargeting for the custom actions.
- Keep the extended tongue named Tongue. The Tongue base, Incisor, Canine and Gingiva meshes follow the jaw and hide as it closes. Check vertex color import, shoulder and hip weights, iris orientation, paw contact, lower jaw closure and tail clearance. The custom contact patches are optional.
- Reimport with setup.ps1 or the Godot editor. Change the external scene path in app/model.tscn to the new GLB. Run tests/smoke.ps1 from an interactive Windows session. Compare matched renders on light and dark backgrounds. Restore res://assets/dylan.glb to roll back.
- Review the idle and walk beside video before signing off. The current test verifies pose states and rendering. It cannot judge likeness, timing or anatomy.

## Regenerating the study

Save hand edits separately. This command overwrites tools/dylan.blend and app/assets/dylan.glb. Use Blender 4.5 LTS and adjust the executable path if needed.

```powershell
& .\.tools\blender-4.5.9-windows-x64\blender.exe -b --factory-startup --python-exit-code 1 -P tools/dylan.py
.\tests\smoke.ps1
```

## Phase 2 appearance review

The owner identified Dylan as a Great Pyrenees. His profile guides the broad upper muzzle, shallow forehead transition, low folded ears and substantial chest. His individual white blaze, dark ear tips and warm tan saddle come from the photographs. The calm standing expression uses a relaxed jaw. While standing and watching the cursor, the jaw opens slightly to show a recessed tongue and lower dental arch. The six incisors, two canines and gum line are estimated from the visible smile. Movement and petting use the extended tongue.

Use all 15 private references together. The standing views inform the pale legs, warm saddle and chest outline. Sofa and sunset profiles inform the neck volume, ear folds and dark fringe. The forward-facing outdoor portraits inform the white blaze, dark eye contour, whisker roots, nose and open smile. Light and perspective vary across the images. Colors and proportions are visual estimates.

The groom uses short tapered strands on the muzzle, forehead and legs. Longer segmented strips bend into locks over the ruff, flanks, breeches and white plume. Shared direction fields produce waves. Root and tip shading add depth without a hair simulation. The exported mesh has 543,714 triangles and the GLB is 47.2 MB. Profile the full coat on integrated graphics before release.

The muzzle, brows and toes use a 4.1 mm voxel grid in model space. The nose has recessed nares and a textured surface. Each eye uses a curved iris with a dark limbal ring, shaped lids and a separate Godot material for the reflection. The forelegs narrow above and below the wrist, with a longer slope from hock to hind paw. Four digits on each foot carry individual nails.

### Portrait materials

The public 512 by 512 [atlas](app/assets/markings.png) contains masked samples of the brow, bridge, eye surrounds, nose leather and ear fur from one outdoor portrait. It includes some of the original lighting and reflections. The same portrait is used for alignment, so check the result against other angles as well. The local originals and comparison stay outside Git.

Blender exports the rest position of each facial vertex in two UV sets. In Godot, X is UV.x minus 0.5, height is 1 minus UV.y and forward depth is UV2.x. These coordinates move with the skin. Keep the names **Dylan coat**, **Brown eye**, **Lid margin**, **Fold** and **Nose** for the projected materials. If replacing the head, recalibrate app/portrait.gdshader and app/eye.gdshader against its landmarks or use new mesh names to retain the replacement materials. The Blender viewport shows the underlying vertex colors.

Keep the name **Guard hairs** for the coat shader. Each long body lock uses a separate UV strip for fine highlights. Short filaments and the approved tail have constant primary UVs. The second UV set carries bind coordinates for fur shading in app/fur.gdshaderinc. A negative U skips this shading on the tail. Shorter, denser leg hairs follow the wrist and hock down to the toe valleys. The generator resets the random sequence at the plume so changing the coat elsewhere leaves the tail unchanged. The 30 joints, bind matrices and 90 animation channels match the prior revision.

After setup, run the following from the repository root to reproduce the review images.

```powershell
& .\.tools\Godot_v4.5.1-stable_win64_console.exe --path app --resolution 64x64 --script res://review.gd
```

Godot renders the actual imported mesh and studio lighting into a transparent 1440 by 1280 viewport, then reduces it to 720 by 640. The nine PNGs are written to .tools/. The small live overlay has less detail. The guide curves and painted markings are approximations, especially at the eyes, lip line and ear edges. Compare the full silhouette and portrait with the references before approving the character. Phase 3A uses this model for motion review. app/rest_motion.gd controls posture transitions and breathing. app/gaze.gd applies the resulting targets to the skeleton.

### Private reference review

Normal setup uses the checked-in atlas. To rebuild it, the original 1200 by 1600 JPEG named in tools/bake_markings.gd must be present in img/. The sample coordinates are specific to this file. Inspect any regenerated atlas for stray background detail before publishing. Run the following from the repository root after setup.

```powershell
$godot = '.\.tools\Godot_v4.5.1-stable_win64_console.exe'
& $godot --headless --path app --script ../tools/bake_markings.gd
& $godot --headless --path app --import
& $godot --path app --resolution 64x64 --script res://review.gd
& $godot --headless --path app --script ../tools/compare.gd
```

The last command places a crop of the photograph beside the front render in .tools/dylan-comparison.png. It also requires the original 1800 by 4000 IMG_20240827_182613.jpg for .tools/dylan-standing.png. That second view checks the panting silhouette and leg proportions from another angle. The cameras and poses are approximate. Gray behind the render is for review only. The overlay and the published model views retain transparency.
