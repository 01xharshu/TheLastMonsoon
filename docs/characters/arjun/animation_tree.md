# Arjun locomotion AnimationTree — 2026-09-25

Pistol aim/loading/recoil layers and current review limits: [2026-10-09 baseline](pistol_realism_2026-10-09.md).

## External locomotion pilot

Arjun’s CharacterVisual exposes an optional `retargeted_locomotion` AnimationLibrary. Assign a local AnimationLibrary with `walk` or `run` entries baked onto the existing Arjun skeleton and AnimationPlayer root. Clips must contain keyed pelvis, thigh, calf, foot and upper-arm rotation tracks on both sides where applicable. The loader rejects foreign paths and scale or non-root position tracks. It duplicates accepted clips, strips Root translation and installs them in the existing blend graph. Missing or rejected entries use the built-in gait.

- [Godot humanoid retargeting](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html) maps source and target bones. Bake onto Arjun's current rest pose and paths in a separate import or Blender scene before assigning the resource. Preserve the runtime rig used by clothing, carry and IK.
- [Adobe Mixamo](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html) is a first source to evaluate for baseline gaits and jumps. Confirm asset terms for raw files and repository sharing before adding downloads.
- [Action Adventure Ledge Climbing Animation Pack](https://www.fab.com/listings/fbfda52a-0a95-43ac-8875-8e5ce8b71ee0) advertises FBX, in-place and root-motion variants, and hanging and climbing transitions. Check specific swing-to-catch coverage and license before acquisition.

First preview one in-place walk and run at normal speed with foot plants, speed matching, clothing and carry. Test launch, airborne, catch, hang, pull and mantle as a connected sequence before adding traversal overrides. The climb controller should continue to own surface detection, reachability, collision and contact. A swing needs a reachable anchor and release timing. Leela will need her own target-rig bake and reach/contact review even when the source clips match Arjun’s.

The original pilot shipped without vendor clips. A disposable synthetic Arjun-rig clip verified acceptance, copying, root stripping and fallback. The existing mantle press assertion fails both with the pilot and with the pre-pilot tree.

### KayKit walk and run candidate

The first real source is Kay Lousberg’s [KayKit Character Animations 1.1](https://kaylousberg.com/game-assets/character-animations), licensed CC0. The original Rig Medium MovementBasic GLB, included license and mapping are in `WorkingAssets/Arjun/animation_sources/`. The archived download SHA-256 was `65882f31f905ad2e953819648a59287cdeab8f623908d5ef701971d3758be20f`. The baker maps `Walking_A` and `Running_A` bone rotations into Arjun’s rest axes and samples them at 60 Hz. It keeps motion in place. Rebuild from the project root:

```sh
godot --headless --path . --script res://tools/characters/bake_arjun_locomotion.gd -- \
  WorkingAssets/Arjun/animation_sources/Rig_Medium_MovementBasic.glb \
  WorkingAssets/Arjun/animation_sources/kaykit_arjun_map.json \
  characters/arjun/kaykit_locomotion_candidate.res
```

To preview, assign the resulting resource to **Retargeted Locomotion** on the player scene’s CharacterVisual. The actual player passed headless floor contact with the candidate assigned before startup. Walk covered 5.83 m with foot-bone height variation of −15 to +59 mm from idle. Sprint covered 8.52 m, with low-foot drift p90 3 mm and max 12 mm across nine samples. The default player scene continues using its current gaits pending normal-speed rendered review of the candidate’s foot plants, clothing and weapons.

Native Metal review (2026-11-24): `capture_arjun_walk_live.gd` now accepts `TLM_LOCOMOTION_CANDIDATE` and writes only to the supplied disposable `TLM_STORY_TEST_DIR`. With a candidate assigned it uses the New Journey outfit and stowed talwar, and samples walk, sprint and stop. Both Walking_A and a disposable Walking_B comparison completed and reached zero speed after release. At the current 4 m/s walk setting, Walking_A reads as a jog, while Walking_B still shows exaggerated knee lift and crouched poses in the samples. The shipped gait is unchanged. Next compare Walking_C and determine a matched cadence/stride using measured support-foot travel; require visual and sole-contact checks before promotion.

2026-12-06 candidate follow-up. Walking_C from the retained KayKit 1.1 CC0 source baked with the existing bone map and rendered at 60 Hz with the New Journey outfit. Sampled poses showed pronounced knee lift and the lowest foot varied −22 to +168 mm across the combined walk, sprint and stop sequence. The candidate was rejected for gameplay. The existing library assignment remains in use.

## Priority motion integration — 2026-11-24

The live player now assigns `characters/arjun/kaykit_priority_motion.res`. It contains KayKit Running_A and Jump_Idle retargeted as `run` and `jump_fall` using `kaykit_arjun_priority_map.json`. Rebuild with the same baker command above using that map and output. Walk retains the built-in gait. Jump takeoff remains the existing rise pose, with airborne descent blended using vertical velocity. The loader also accepts future swim idle/stroke and ledge leap/catch/hang pose overrides, preserving the existing swim and collision-driven climb logic when entries are absent.

Current actual-player headless checks: sprint traveled 8.52 m, low-foot drift p90/max 2/12 mm over 12 samples; visual tree passes swim pitch and movement blends. The physical leap fixture completed five routes but failed the standalone building catch. The same failure reproduced with the animation library unassigned, with identical route and flight-frame totals. A free swing still needs a reachable anchor, collision-safe swing/release and a handoff to the existing catch state. Native descent and live water/parkour visual review remain open.

## Fighting clips — 2026-12-02

The normal player scene assigns `characters/arjun/kaykit_melee.res`. It uses the CC0 KayKit Rig Medium melee source for alternating right and left punches and the grounded right kick. The baker mirrors the right-punch source onto the left side in the Arjun rig. The AnimationTree keeps the existing gameplay durations, finger shapes and punch trajectory through the contact window. KayKit supplies the wind-up, guard and recovery motion for the punches and the main kicking motion. The collision body owns movement, and the existing fist and boot overlap checks still determine hits.

Holding aim with weapons stowed blends into a two-handed guard based on KayKit’s held block. Releasing aim ends damage mitigation immediately while the pose blends out. The guard uses a partial clip blend to retain the existing forearm coverage.

The talwar uses KayKit’s one-handed horizontal slice for the counter-arm and upper-body motion. Arjun’s existing sword solve controls the weapon arm and grip, and the actual swept blade still determines contact.

The utility knife uses KayKit’s one-handed stab for the free arm and for the wind-up and recovery. The right wrist, shoulder and spine retain the existing blade trajectory through the damage window.

The source GLB, mapping and license are under `WorkingAssets/Arjun/animation_sources/`. Rebuild from the project root:

```sh
godot --headless --path . --script res://tools/characters/bake_arjun_locomotion.gd -- \
  "$PWD/WorkingAssets/Arjun/animation_sources/Rig_Medium_CombatMelee.glb" \
  "$PWD/WorkingAssets/Arjun/animation_sources/kaykit_arjun_melee_map.json" \
  res://characters/arjun/kaykit_melee.res
```

Run `tools/characters/validate_combat_rescue.gd` at fixed 60 Hz to verify both fists and the grounded kick against a physical receiver, an out-of-range miss, in-range and out-of-range knife and sword sweeps, and the existing grapple branch. Air kicks and opponent actions use their existing motions.

The populated regression in `tools/world/validate_populated_melee.gd` loads Suryagarh and uses the authored Thana Burkundaz. The knife pass exercises live law response. The talwar pass holds the opponent at a measured range in the fixture to check blade contact and recovery independently of the officer’s pursuit. Run with `-- --live` to retain pursuit and test Arjun’s retreat, the officer’s counterattack, and Arjun’s talwar recovery in a moving encounter.

## Parkour source and timing

The player scene assigns `characters/arjun/parkour_motion.res`. The retained Quaternius Universal Animation Library 2 Standard GLB and CC0 license are in `WorkingAssets/Arjun/animation_sources/quaternius-2/`. The offline baker maps its one-metre climb, jump start, and airborne idle onto Arjun. During setup the tree samples those actions at the normalized phases listed in `PARKOUR_PHASES` and blends their rotations into Arjun’s contact poses. The climb controller advances between the poses as Arjun reaches, catches, hangs, pulls, presses over the coping and recovers. The bar swing uses the hanging pose with a pendulum-driven body and separately solved palms. The regular falling branch retains the KayKit descent.

Rebuild with the project’s Godot executable:

```sh
godot --headless --path . --script res://tools/characters/bake_arjun_locomotion.gd -- \
  "$PWD/WorkingAssets/Arjun/animation_sources/quaternius-2/UAL2_Standard.glb" \
  "$PWD/WorkingAssets/Arjun/animation_sources/quaternius-2/parkour_map.json" \
  res://characters/arjun/parkour_motion.res
```

## Upper Thana flagpole route

The flagpole projects from the Thana’s upper east wall between two upstairs bays. Its grip is at world **(340.26, 17.99, 122)**. There is no new exterior platform, step or ground-to-pole path. The separate original ground escape window remains part of its existing route.

1. Start inside the upper floor at the open departure window. Face out and press **Space** to lower onto the outside sill.
2. Press **Space** again to leap sideways to the pole. Release with **Space** as the swing travels toward the next window.
3. Arjun catches below the destination sill and waits outside. Forward input with the shutter closed has no effect. Opening the shutter also does not move him.
4. After the shutter opens, press **W / Up** to lift through the opening. Press **S** while hanging to drop.

The destination defaults closed. During Dev’s inquiry recovery after release, the story opens this shutter when Arjun is hanging at it and no active observer is in the nearby interior. A new forward press is still required. Restoring inquiry progress closes the shutter so the story rechecks the room when Arjun returns. The fixture verifies the prerequisite stage, an occupied room, a clear room and a deliberate entry. Entry checks the opening and the interior floor with swept collision. The below-sill stance reduces exposure from inside without overriding NPC visibility.

Validate with Godot fixed 60 Hz and `--script res://tools/characters/validate_bar_swing.gd -- --world`. The ordinary isolated swing regression remains available without `--world`.


## Rest branch update — 2026-10-07

`player/arjun_rest_clips.gd` builds two editable rig-space actions from the existing MPFB seated and idle clips. `player/arjun_motion_tree.gd` seeks separate entry and wake nodes from charpai progress, while `player/arjun_visual.gd` keeps root, feet, pelvis and brief hand contact aligned with the cot. The focused motion-tree test and isolated real-time charpai sequence pass with the current code. Four fresh Forward+/Metal close samples were inspected and deleted. The final lying hand is down; the middle recline still appears partially suspended and the current trouser waist shows dark gaps. A normal-speed player-input world pass and asset-owner clothing fit remain open. No generated test images, logs, or reports are retained.

## Current wall jump and catch — 2026-10-01

Tall wall climbing now requires a physical jump, reachable catch, hanging pause and separate presses for pull/hold transfers/mantle. Backward input lets go; stamina runs down while hanging. See [controls, security constraints and Metal evidence](jump_grab_2026-10-01.md).

## Earlier solid climbing and wrist rework — 2026-10-01

The previous pass below was rejected by the owner. Current changes and evidence are in [solid climbing and grip rework](solid_climbing_2026-10-01.md): 17 shorter steps, fixed boot soles, forearm pronation and limited wrist bend, an explicit mantle press, collision-checked body travel and animated torso/head clearance. Fresh Forward+/Metal motion and collision/contact checks pass; owner motion and mesh/finger-pressure review remain open.

## Previous step pass — 2026-09-30, owner rejected

Tall authored masonry now uses repeated hand reach → opposite boot placement → upward push. Each ascent cycle lasts 0.70 seconds; body travel starts only halfway through the cycle, after both new contacts are placed. Targets stay anchored to the stones during each push. The AnimationTree alternates left/right pull poses for every step rather than once over the entire wall. A separate mantle-step pose and a crouched transfer carry Arjun onto the coping before he stands. Palm solving remains after the tree, knees bend toward the wall, and each moving boot lifts away from the stone during placement.

Fresh Forward+/Metal evidence: 13.13-second climbing sequence (test output deleted), pull (test output deleted), crouched mantle (test output deleted). The visible-wall fixture renders 394 simulation frames at 30 Hz and encodes them at 30 fps. This is a fixed-interval render review of the real climb component and visual tree; it does not establish interactive world frame rate or player-camera acceptance.

The full rendered fixture PASS checks completion, collision restoration, pauses before pushes, anchored hand targets and palm gaps below 8 cm over the push phases (maximum 0.080 m, including transitional samples). Maximum root travel during placement is 0.000009 m; hand-target travel during pushes is 0 m. The actual river/wall route PASS checks a supporting boot, forward knee bend, sampled palm gaps of 0.016 m, completion and wall-walk landing. The motion-tree regression PASS remains intact. Logs: fixture (test log deleted), world (test log deleted). The final crouch-height adjustment is covered by the complete rendered fixture; the world route ran immediately before that adjustment.

Remaining review: interactive full-world player camera, finger pressure and boot soles through every transfer, and natural mantle weight. This is a procedural rig animation refinement, with some stiffness still visible; it does not approve final animation quality or Arjun's appearance.

`player/arjun_motion_tree.gd` builds a Godot AnimationTree from the gameplay GLB's idle, swim idle, and swim forward clips, plus a runtime walk gait for the same rig. The imported walk held the hands near the hips with little visible stride, so the runtime gait adds alternating legs and opposite arm swing without changing the source GLB. The gait is based on the imported idle pose rather than the rig bind pose. Ground and water each use a one-dimensional blend; a final blend moves between them. The clips loop in memory, and the baked Root position track is removed so the CharacterBody3D controls travel and collision.

`player/arjun_visual.gd` advances the tree manually from actual horizontal speed and swimming state. Ground playback cadence increases with travel speed to reduce sliding. The visual rig lowers toward the lowest foot during walk phases; it does not move the collision body. The old forward model tilt is removed while the imported swim clip is active because that clip already pitches the body forward. Existing procedural poses still handle prone, cover, river actions, riding, weapon grip, and attacks; climbing uses tree poses with procedural hand targets. Those systems still need visual tuning and transition review. The tree is a locomotion foundation, not a completed animation set or an approval of Arjun's rejected temporary appearance.

2026-09-28 tall climb refinement: the tree contains reach, left pull, right pull, mantle and recovery poses for the same rig, blended by `ClimbComponent.progress`. Tall climbs now use a height-based duration and stepped upward pushes. Wall-facing orientation, wrist targets and alternating boot targets remain in the climb component and visual solver. The arms solve after the blended tree pose so the wrists reach the stones; the sampled pull frame measured effectively zero wrist gap, and the focused validator found a supporting boot at two ascent stages. This is an in-memory rig pose set, not an imported authored animation. Headless movement/contact checks pass, including landing on the wall walk. The new native Metal capture route `tools/characters/capture_arjun_tall_climb.gd` could not produce pixels because native scene loading reported missing `SaveManager` and `ControllerFeedback` autoload identifiers in the shared checkout; visible hand shapes, planted feet, mantle weight transfer and the rejected temporary Arjun appearance therefore remain unapproved.

Focused checks: `tools/characters/validate_arjun_motion_tree.gd` prints `ARJUN MOTION TREE: PASS` for idle/walk pose difference, speed cadence, bounded foot correction, water blending, and root track setup. `tools/characters/validate_arjun_visual_tree.gd` prints `ARJUN VISUAL TREE: PASS` for player speed feed and no second swim pitch. `tools/characters/capture_arjun_motion_tree.gd` produced fresh Forward+/Metal idle (test output deleted), walk A (test output deleted), walk B (test output deleted), walk side (test output deleted), and swim (test output deleted) captures on Apple M4. The side frame shows one boot near the floor and one in swing, but planted contact through the full cycle, travel speed, and normal-speed transitions remain unapproved. These captures use the temporary appearance that the owner rejected and must not be used for appearance approval. Full-world validation also remains open while concurrent terrain changes are in progress.

2026-09-28 sprint continuation: the ground blend now has a separate run clip at sprint speed, with a shorter cycle, longer leg reach, forward torso pitch, bent elbows, stronger opposite arm drive and light finger curl. Its cadence interpolates from walk rather than speeding the walk clip without changing the pose. A cleared cart/boat mount tag no longer leaves the tree disabled after exit. Focused motion and visual-tree checks pass, including the vehicle-exit state. The fresh side run diagnostic (test output deleted) shows a readable flight pose, but the feet are airborne in this frame and the hands still read mostly open. Planted-step contact, full-cycle timing, transitions at normal speed, and the rejected temporary body remain unapproved. The run study does not repair the hand skin or certify natural movement.

2026-09-28 rest follow-up: the tree blends the imported `sit_idle` clip for the seated phase and returns to the idle rig pose as Arjun reclines. The body turns with its width across the cot, so the two legs no longer stack vertically. The seat pivot was lowered and moved onto the cot edge; both seated boot bones now sit 0.105 m above the floor in the isolated fixture, near their sole height. During the recline, the hips stay near the weave and both feet lift onto the cot. Fresh Forward+/Metal diagnostics: sit (test output deleted), middle (test output deleted), lie (test output deleted). The full reclining frame has 2 mm left/right foot-height difference and both wrist bones above the weave. `capture_arjun_rest_contact.gd` checks those contacts and a real-time four-second entry, eight-hour clock jump, energy restore, and wake sequence; the focused motion and visual-tree checks pass. A full-world Forward+/Metal charpai check also passes and its sit/lie frames were inspected. The middle frame still reads stiff, the world lie frame has a raised hand, the source has no authored lie clip, and these sampled frames do not prove a natural continuous transition or final body approval. Player-driven entry/wake and normal-speed Metal review remain open.

2026-09-27 pistol follow-up: aim, reload, and shot recoil envelopes are tracked by `ArjunMotionTree` after its locomotion blend advances. The visual layer adds a small upper-spine response before solving the hand against the pistol grip. The held pistol is scaled to 0.72 of its source size; the fingers close around the grip, and a shot briefly retracts the hand and tips the weapon. Reloading brings the free hand toward the cylinder with timed mechanism clicks. This remains a procedural upper-body layer rather than authored firearm clips. The focused firearm and motion-tree checks pass, but normal-speed grip, trigger-finger, firing, and reload contact still need a fresh player-view Metal capture and human review. The temporary Arjun appearance remains owner-rejected.

2026-09-27 walking follow-up: `tools/characters/validate_arjun_walk_contact.gd` moves the actual player at gameplay speed across a physical floor, then lets him stop. Headless and Forward+/Metal both PASS: 5.83 m traveled, lowest foot-bone height varied from 6.2 cm below to 4.8 cm above its idle baseline, and the largest sampled left-thigh pose change was 0.206 rad per physics frame. The earlier correction pushed the foot bone 14.7 cm below baseline; the reduced correction is better balanced. This measures bones, not boot soles or planted-foot world drift. The isolated side capture shows a near-floor stance boot, but full-cycle boot contact, outdoor terrain, and normal-speed human motion approval remain open.

2026-09-28 run contact follow-up: the generated walk/run stride phase now moves a low foot backward relative to forward travel. Before that change the sprint probe sampled roughly 0.25–0.33 m of low-foot world motion per frame; after phase reversal and a 1.4 run cadence, the sustained low-foot drift is much smaller. `tools/characters/validate_arjun_run_contact.gd` drives the real Player for 90 physics frames on a floor and reports both the 90th percentile and maximum displacement. Latest headless result: 8.52 m travel, 0.065 m/frame p90, 0.074 m/frame max; Forward+/Metal: 8.52 m, 0.093 m/frame p90, 0.117 m/frame max. Occasional larger render/physics sampling jumps were also seen, so the gate allows a 0.4 m outlier while checking the sustained drift. The separate Metal side gait frame (test output deleted) is a static pose study; planted boot sole contact through the whole cycle, transitions and terrain remain unapproved. `validate_arjun_walk_contact.gd`, motion-tree and visual-tree checks still pass.

2026-09-28 climb leg correction: an owner screenshot showed a knee folding backward during the wall climb. The shared foot solver used a fixed rearward knee pole for riding and climbing. Climbing now supplies a pole toward the wall, while riding keeps its existing pole. The focused river and wall check passes and explicitly checks that the supporting knee bends toward the wall at the sampled pull stage; boot support and wall landing also pass. The full-world Metal capture stalled during its boat setup before the climb frames, so the corrected silhouette, cloth folds, and continuous climb still require rendered owner review.

2026-09-28 rendered follow-up: close Metal fixture captures exposed a second cause of the backward-leg silhouette: the climb tree's positive thigh rotations moved both legs behind the hips, especially in the upper pull and mantle. The reach, alternating pull, and mantle clips now use forward thigh rotations with matching calf bends. Fresh pull (test output deleted), upper pull (test output deleted), and mantle (test output deleted) frames from `tools/characters/capture_arjun_climb_leg_fixture.tscn` show the legs under and ahead of the hips instead of trailing backward. The fixture hides its wall mesh to expose the silhouette, so these images do not establish boot-to-stone contact, hand contact, or natural full-speed motion. The river/wall climb and motion-tree checks pass after the pose change. A full-world Metal climb sequence and owner play review are still open.

2026-09-28 hand follow-up: the close pull hand (test output deleted) and upper hand (test output deleted) views showed a forced, matching wall-palm rotation twisting the wrists into claw-like poses. The climb solver now lets the wrists follow their forearms, aims the measured palm centers at the holds, and uses a moderate finger curl. The focused wall climb check passes with palm-to-hold gaps of 0.013 m left and 0.011 m right at the sampled pull stage. The new close Metal views look straighter at the wrists, but the isolated fixture hides the stone; finger-to-stone pressure and normal-speed mantle contact remain open.

2026-09-28 rest update: the tree now seeks the imported `sit_down` and `stand_up` clips against charpai progress, blending each through `sit_idle` before or after the reclining part of the sequence. The charpai marks wake-up explicitly, so exit uses `stand_up` instead of replaying entry backward. Weapon upper-body blend weights clear during rest. `tools/characters/validate_arjun_motion_tree.gd` checks distinct entry/exit thigh poses; `tools/world/validate_charpai.gd` passes in Forward+/Metal (`/tmp/tlm_charpai_tree_metal.log`). Fresh world sit/lie captures at `docs/world/captures/charpai_{sitting,sleeping}.png` were inspected. The raised right hand in the lie frame and continuous entry/wake contact still need refinement; these checks do not approve final animation quality or the rejected runtime Arjun appearance.

2026-09-30 sleep-branch correction: `player/arjun_motion_tree.gd` now blends from the rest path into an explicit `sleep_pose` node based on reclining progress. This currently reuses the imported relaxed idle skeleton pose; the cot orientation and pelvis/foot contact corrections remain outside the tree. `player/arjun_visual.gd` no longer overwrites the tree-driven resting limbs. Fresh isolated and world Metal lying frames show both hands resting beside the torso, resolving the raised-hand defect. Motion-tree sleep engagement/release checks, isolated sit/mid/lie contact, real-time wake/clock sequence and full-world charpai validation PASS. Logs: `/tmp/tlm_rest_{lie,mid,sequence}_sep30.log`, `/tmp/tlm_charpai_sep30.log`. The middle pose remains stiff; a dedicated authored lie transition and normal-speed player camera review remain open.

2026-09-30 locomotion repair: ground locomotion now blends into distinct rise/fall jump poses using actual floor state and vertical velocity. Airborne poses release the ground foot-height correction and swimming releases the jump branch. Walk arm swing increased from 0.12 to 0.30 rad; run finger curl increased; swim cadence now follows water speed and the visual layer lifts the head after the source body pitch. Existing visual bounce retained: removing it failed sprint low-foot drift (p90 0.226 m/frame); restoring it passed (p90 0.069, max 0.077 m/frame, 8.52 m travel). Walk contact PASS (5.83 m, max thigh step 0.129 rad); motion-tree (including rise/fall separation and water release) and visual-tree PASS. Metal isolated walk/run/swim/jump pose diagnostics saved under `/tmp/arjun_locomotion_sep30_*.png`; run/swim images inspected. These are sampled poses, not continuous motion approval. Full-world terrain, landing weight, swimming waterline and normal-speed gait still need review.
