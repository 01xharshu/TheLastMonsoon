> Historical prototype record recovered from 8bc1. The integrated rebellion story is authoritative; old status, paths and capture links may no longer apply.

# Mangal Pandey — historical story character

Updated: 2026-10-01 IST. Status: **MAKEHUMAN RIGGED CANDIDATE; PERIOD COSTUME AND GAME REVIEW OPEN**.

## Historical boundary

Mangal Pandey serves in the 34th Bengal Native Infantry. His action at Barrackpore on 29 March 1857 and execution on 8 April 1857 anchor the story timeline. Sources: [Ministry of Culture district repository](https://amritmahotsav.nic.in/district-reopsitory-detail.htm?10425=) and [PIB New India Samachar, July 2023](https://newindiasamachar.pib.gov.in/WriteReadData/Magazine/2023/Jul/M202307161.pdf). He cannot be a living recurring companion in episodes after his execution. No authenticated facial likeness has been established for this asset; the face and moustache are an artistic interpretation, not a film actor likeness.

[British Museum Company uniform plates](https://www.britishmuseum.org/collection/object/P_1938-0212-11-1-37) support a red-coat Bengal sepoy design direction, but do not establish the 34th regiment's exact facings, headwear or equipment. Those details remain unresolved. The current modern-derived fitted collar, skirt, straps and oversized boots are construction studies requiring replacement/refinement. No regiment badge is invented.

## Story role — Arjun's weapons mentor (owner direction)

Mangal personally teaches Arjun to handle weapons, aim, shoot and reload, and discusses where weapons can be obtained. Their fictional encounter takes place at the existing ruined-building/fort candidate. This replaces the earlier proposal that introduced Mangal only through Dev's recollection. Dev remains Arjun's elder brother; Mangal's mentor relationship is a major story role in its own right.

The encounter must precede 8 April 1857; a pre-29-March lesson is the working draft, with geography/travel still to resolve. The current ruined fort is an isolated blockout rather than an established Barrackpore historical site. Do not present it as the documented location of Mangal's life or transfer his real confrontation there. The tutorial, dialogue, acquaintance with Arjun and weapon-source lead are fiction; the historical timeline remains grounded.

Lesson sequence draft: meeting/discussion → unarmed safety/handling demonstration → present/hold firearm → shoulder/aim → firing/recoil demonstration → lower/inspect → cartridge/ramrod reload demonstration → Arjun practice → Mangal observe/correct → discuss a weapon-source lead. No weapon-source claim or completed tutorial unlock is implemented yet. Each lesson needs both actor choreography, prop contact and player/control feedback.

Required animation coverage: unarmed idle/listen/talk, walk/turn, weapon carry/present, ready, raise/lower, aim/eye-line, fire/recovery, cartridge pouch/reach, paper-cartridge manipulation, muzzle loading, ramrod withdrawal/ramming/return, percussion-cap/lock handling, instruction/pointing and observing/correcting Arjun. Current procedural candidates cover only a subset; do not mark the full mentor sequence complete.

The game Enfield P53 is a provisional demonstration prop, not verified as Mangal's personally issued firearm. [National Army Museum cartridge record](https://collection.nam.ac.uk/detail.php?acc=1972-03-37-1%29) supports period cartridge/ramrod loading. His 34th-regiment weapon issue, uniform facings/headwear and any reliable portrait evidence still require specific research. An exact historical face cannot be established from the current sources; avoid substituting a film actor's face or claiming reconstructed likeness is authenticated.

## Assets and reproduction

- Editable independently generated MPFB body and 53-bone game rig: `WorkingAssets/NPCs/mangal_pandey/mangal_pandey_mpfb.blend`.
- Static preview GLB and front/profile/three-quarter PNGs in the same folder; hashes in `manifest.json`.
- Editable idle/walk study: `WorkingAssets/NPCs/mangal_pandey/mangal_idle_candidate.blend`.
- Skinned runtime candidate: `characters/npcs/mangal/mangal_idle_candidate.glb`; export hashes and two clip names in `idle_manifest.json`.
- Builders: `tools/characters/build_mangal_pandey.py`, then `tools/characters/export_mangal_candidate.py`, using `/Applications/Blender.app/Contents/MacOS/Blender -b --python <script>`.

The Dev tooling is adapted, but this builder creates a fresh MPFB body with separate macro proportions, materials, rig and outputs. External image textures are packed in the editable source. Body source is MakeHuman/MPFB; fitted upper derives from the installed `male_casualsuit03` asset. Preserve MakeHuman asset provenance; licence/distribution audit is still open.

Blender build/export completed. Front, profile and three-quarter rendered pixels inspected; costume remains visibly a blockout. Idle and walk are inherited procedural studies; sole-height correction is not planted-foot locking. No world placement, collision or dialogue triggers are integrated. The AnimationTree is described below. Godot import/render and continuous motion/contact review remain open.

Next: tailor a period standing collar and footwear, fit the cross strap to the coat, research 34th headwear/facings, then review a close face render and Godot idle/walk before narrative placement.

## Realism refinement — 2026-10-01

Rebuilt the cross strap and placket along ray-sampled fitted coat surfaces; reduced brass buttons and pulled them onto the chest. Narrowed skirt and trousers, replaced oversized tall boot tubes with fitted ankle uppers and smaller smooth shoes. Preserved the MPFB hair alpha/material rather than rendering its cards as solid opaque plates. Added brown-eye texture, softer closed moustache volumes, differentiated skin/leather/brass shading and subtle fabric relief. Added a 960×1200 close face render at `WorkingAssets/NPCs/mangal_pandey/face_close.png`.

Rendered front/profile/three-quarter and close face inspected after rebuild. An initial height-mask tore the shoulders; replaced it with local collar edits retaining shoulder topology. No torn shoulder remains in the final static views. The experimental standing collar was removed after rendered review exposed folded triangles; the continuous modern-derived source collar is retained pending period retopology; footwear has simplified soles, hair highlights read grey and the moustache remains too smooth. These are unresolved appearance issues, not final realism approval. Updated editable source and rigged GLB retain the independent character. Procedural cloth relief is Blender shading; glTF will not reproduce those noise nodes without texture baking. Continuous garment/contact, Godot rendering and period headwear remain open.

Next: properly retopologize collar/neck opening, add garment folds and leather seams/soles, replace smooth moustache volumes with textured facial hair, then bake material maps and review game motion.

## Personal AnimationTree — 2026-10-01

Reusable actor scene: `characters/npcs/mangal/mangal_actor.tscn`, script `mangal_actor.gd`. Each instance generates its own figure, AnimationPlayer, state machine and locomotion graph. The root has Locomotion, Listen and Speak states with 0.22-second crossfades in both directions. Locomotion blends idle/walk over 0.20 seconds and adjusts walking playback rate from supplied speed; all clips are in place. `set_move_speed(metres_per_second)` sets animation intent; `set_story_state("Listen" / "Speak" / "Locomotion")` drives dialogue transitions. Story states suppress walk blend, then locomotion resumes the last requested speed. Navigation/world translation remains a caller responsibility; the actor has no autonomous patrol or collision.

The Blender exporter now authors four separate clips: idle, walk, a listening nod and a speaking arm gesture. These are procedural motion studies, not lip sync or production acting. No weapon handling/combat clips are substituted. Source and runtime hashes/clip names are in `idle_manifest.json`.

Focused runtime check: `tools/characters/validate_mangal_animation_tree.gd`; result `mangal_animation_tree_validation.json`. Checks cover blending, live leg and story-bone motion, looping, transition travel, dialogue stop, walk resume, invalid-state rejection and two independent instances. Studio tree capture: `tools/characters/capture_mangal_animation_tree.gd`; rendered idle/walk/listen/speak/resume PNGs `mangal_tree_*.png` beside this note. Rendered stills show a speaking arm gesture and connected clothing; hands remain spread, gait/contact and garment deformation require continuous review. Initial project cache startup reported unrelated SaveManager class-resolution errors; focused tree result itself passed.

Next: review continuous tree transitions and planted-foot drift, relax fingers, then tailor cloth around the speaking elbow. Story scene placement and dialogue hooks remain unimplemented.

## Continuous tree review — 2026-10-01

Recorded 360 rendered Godot Compatibility frames at fixed 30 Hz (12 seconds): idle → walk → listen → speak → resume → stop. Video: `mangal_tree_motion.mp4`; measured bone continuity: `mangal_tree_motion_samples.json`; reproducible command: Godot `--path . --rendering-method gl_compatibility --script tools/characters/capture_mangal_animation_tree.gd -- --record`, followed by ffmpeg encoding `/tmp/tlm_mangal_tree_frames/%04d.png` at 30 fps. Frame count and duration verified with ffprobe. Sampled transition, stride, gesture and rest frames visually inspected. Slight resting finger curl authored in all four clips and exported; fingers still need more natural spacing.

Runtime tree checks pass again after the updated export, including dialogue-bone movement and stopped locomotion during story states. Character remains stationary in this review, so the recorded foot-bone movement measures pose continuity, not planted-foot drift during travel. Walking has visible contact limitations and a stiff skirt; strap/cloth intersections and game acting remain open. Video is a review artifact, not final animation approval.

Next: author grounded walk support and knee/ankle timing, test actual world travel, tailor elbow/skirt deformation and improve speaking hand shapes.

## Mentor weapon demonstration — 2026-10-01

`characters/npcs/mangal/mangal_weapon_demo.gd` is an independent post-AnimationTree pose layer on Mangal's MPFB skeleton. Actor API `set_weapon_demo("Ready" / "Aim" / "Fire" / "Reload" / "None")` drives an Enfield candidate, two-arm target solving, palm orientation, finger curl, short recoil recovery and a 12-second shared ramrod path. It suppresses walking and uses the listening body clip underneath. These are procedural weapon modes, not new fully authored Blender clips; switching weapon modes currently snaps the prop rather than providing a finished raise/lower transition. It spawns no projectiles or damage.

Validation `tools/characters/validate_mangal_weapon_demo.gd` and `mangal_weapon_demo_validation.json`: all target-reach/timer checks PASS after raising the loading grip for Mangal's arm length. Worst measured palm-target residuals: ready 0.12 mm, aim <0.01 mm, recoil 0.15 mm, reload 7.38 mm. These numbers only measure authored palm landmarks against targets; they do not certify finger surface, cheek, stock, elbow cloth or historical loading choreography. Initial ready/reload target failures were corrected rather than relaxed away.

Godot Compatibility studio captures `mangal_weapon_ready.png`, `mangal_weapon_aim.png`, `mangal_weapon_fire.png`, `mangal_weapon_reload.png` produced by `tools/characters/capture_mangal_weapon_demo.gd`. Aim/reload pixels inspected. Aim arms/stock/cheek remain awkward and cloth deformation is visibly simplified; reload has a reachable vertical gun/ramrod study. No paper cartridge, cap, lock handling, muzzle flash, target practice, weapon-source dialogue, tutorial progression or ruined-fort placement is implemented. The mentor sequence is **IN_PROGRESS / VISUAL_CONTACT_OPEN**, not complete.

Next: correct shoulder/elbow/cheek pose in close rendered views, blend weapon raise/lower, add visible cartridge and cap/lock actions, then stage both Mangal and Arjun at a checked ruined-fort location with tutorial progression.

## Support hand and visible cartridge — 2026-10-05

Separated the support-palm orientation from the trigger-palm orientation and lowered the elbow pole direction. The revised rendered aim view no longer lifts the supporting wrist directly in front of Mangal's face; arm and coat shape still need refinement. Added the shared paper cartridge visual to his skeleton and fingertip pinch targeting during its visible loading phase. It disappears before the ramrod phase and when unarmed. The capture tool now includes a cartridge phase and forces viewport rendering so background-window waits do not stall captures.

Weapon checks PASS for 360 reload samples, ready/aim/recoil, cartridge visibility transitions and completion. Latest worst target residual: ready 0.065 mm, aim/recoil 18.03 mm, reload 7.38 mm. Aim residual remains significant for close prop contact despite being below the test's 20 mm reach limit; do not confuse this with precise finger/stock contact. Fresh Compatibility aim/cartridge/ramrod images inspected. AnimationTree regression checks pass.

Historical cap/lock, cartridge opening, powder/ball sequence, shoulder/cheek contact, blended raise/lower and ruined-fort gameplay remain open. Next: close shoulder/support-hand fit and cartridge manipulation, then cap/lock action and two-character lesson rehearsal.

## Trigger mentor story — 2026-10-06

Owner expanded the arc: failed British inquiry → brother clue → detention fight/escape → identified/wanted → wary meeting with Mangal → secluded mountain hideout → disguises, concealment, running/cover, weapon handling, shooting/reloading → weapon-source lead. The detailed story/trigger, fictional hideout brief, demonstration/practice distinction and realism criteria are now in `docs/story/mangal_mentor_arc.md`. This supersedes the earlier narrower training outline.

Implemented `mangal_story_flow.gd`: ordered resolved-event progression, seven ordered lessons, demonstration completion/skip that cannot award practice, wrong/duplicate event rejection, validated checkpoint serialization/restoration. `mangal_lesson_prompt.gd` resolves keyboard/mouse or controller InputMap bindings when queried. Focused tests pass including JSON roundtrip and controller-vs-mouse prompt resolution. These components are not yet wired to a wanted/wardrobe/save system or new fort scene.

Weapon realism started with a 0.32-second transform blend for ready↔aim↔fire poses, keeping arm solving on the moving gun; reload/stow blends still require work. Existing target/cartridge checks pass with unchanged 18 mm aim limit. Fresh raising/aim/cartridge captures produced by the studio tool; rendered review remains separate from mathematical reach. Next: integrate story driver and live demonstration/practice UI into a new fictional hideout, with clothing/recognition and grounded action choreography.
