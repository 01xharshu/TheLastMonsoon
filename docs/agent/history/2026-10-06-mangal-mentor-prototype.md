> Historical prototype record recovered from 8bc1. The integrated rebellion story is authoritative; old status, paths and capture links may no longer apply.

# Arjun becomes wanted — Mangal's mentor arc

Updated: 2026-10-06 IST. Owner-directed story specification; fictional encounters and dialogue. Implementation status is recorded separately below.

## Story spine and timing

Arjun seeks Dev through Company officials. His requests first produce evasions and then a blocked lead. The player follows a concrete clue to a records transfer or detention convoy. At that encounter, an officer destroys or confiscates the clue and orders Arjun detained. Arjun resists and escapes through a playable fight. Witnesses identify him; a wanted notice changes how checkpoints respond to him. The trigger is the resolved escape and identification, not a requirement to kill an arbitrary number of soldiers. Dev's fate remains unknown.

Mangal hears that the wanted man is looking for his brother rather than pursuing loot. He observes Arjun evade a patrol near a roadside shrine on the foothill route, approaches once the patrol leaves, and asks about Dev. Arjun initially suspects a Company trap because Mangal is a sepoy. Mangal offers a concealed route and says that charging every checkpoint will close the search rather than advance it. Arjun chooses to follow. Their acquaintance, Mangal's intervention and his personal refuge are invented story events.

Working chronology: this entire first mentor arc occurs before 29 March 1857, and certainly before Mangal's execution on 8 April. Mangal's mountain refuge is a private, occasional shelter during fictional off-duty travel, not a claim that the historical soldier deserted to live in a mountain fort. Its distance from his duty station and the game's geography must support the chosen travel window. Later reports of Barrackpore and his death can affect Arjun; a living Mangal cannot continue teaching after that date without an explicitly alternate-history decision.

## Trigger contract

1. `british_inquiry_failed`: completed official inquiry yields no usable answer about Dev.
2. `brother_trace_found`: acquire the convoy/record clue, rather than infer it from proximity.
3. `escape_fight_resolved`: survive/escape the specific detention confrontation.
4. `wanted_identity_confirmed`: a witness/notice establishes recognition; persist the state.
5. `mangal_encounter_entered`: enter the meeting area while wanted and after patrol disengagement. Play the wary first conversation once.
6. `hideout_arrived`: finish the concealed approach and reach the refuge; only then begin lessons.
7. Lessons unlock in sequence. Completing a demonstration or skipping it opens practice; only verified player performance completes practice.
8. `mentor_basics_complete`: unlock the weapon-source lead and next search objective. Revisit allows replay without resetting story completion.

Crossing a trigger early does not silently award later progress. Re-entering a completed area does not replay mandatory dialogue. Leaving during practice preserves its checkpoint. Death/loading resumes at a safe practice start with necessary equipment and ammunition; integration must not duplicate rewards. The checkpoint state must be included in the game's save system before the arc is declared persistent.

## Hideout: a new fictional Indian khandahar

Create a new mountain hideout instead of renaming the existing fort blockout as finished art. Retain its useful elevation/path ideas, but make the refuge its own location. Approach through a narrow, partly collapsed gateway; the refuge occupies a modest inner courtyard, a shaded vaulted cell and a ruined parapet terrace. Thick lime-plastered stone walls, an arched gateway, restrained chhajja remnants, recessed niches and irregular coursed masonry should read as an Indian fort. Specific regional architectural references are still to be selected; avoid mixing unrelated monuments as if they were one historical site.

Broken roof edges, a missing stair flight, rubble under actual collapse points, roots in mortar joints, creepers over the entrance and rough scrub discourage visitors. Preserve safe sightlines and traversable routes beneath this detail. A surviving cell roof provides shade and rain shelter; place a charpai, water pot, lamp, cartridge pouch and discreet weapon rack there. Mangal is an occasional user, so the space should feel spare. The practice terrace faces an unoccupied rock backstop; targets and firing direction cannot aim at the approach, dwelling or civilians. Separate disguise/dressing, discussion, cover/movement and firearm practice stations.

The new refuge is fictional; do not label it Mangal's documented residence. Fort construction and its main-world placement require their own rendered/traversal validation.

## Demonstration → practice

All demonstrations are live 3D scene choreography with the existing rigs, props, lighting and cameras. No prerecorded movie replaces game state. A skip action blends out, restores the gameplay camera and enters the same practice checkpoint as natural completion. Skip never grants practice success or consumes ammunition. Pause, death, leaving the area and input-device changes must release temporary camera/control locks safely.

| Lesson | Mangal demonstrates | Arjun must actually do |
| --- | --- | --- |
| Peasant disguise | remove distinctive equipment, change outer garments, settle headcloth, adjust posture and show restraint | equip the disguise and pass a staged recognition test |
| Sadhu/Baba disguise | wrap garments, handle cloth/beads/staff, change silhouette and measured gait | equip it and complete the staged checkpoint without exposed weapon/recognition |
| Concealment | break sightline, hide, move quietly and wait for patrol | enter concealment and remain undiscovered until the observation completes |
| Run and cover | accelerate, stop with weight transfer, enter/exit cover and peek | run between marked points and enter valid nearby cover |
| Weapon handling/attack | carry, present, raise/lower and demonstrate appropriate attack | equip the required weapon and land a verified practice-target hit |
| Aim and shoot | plant feet, shoulder stock, align gaze, fire/recover | aim at and hit the designated target using actual combat controls |
| Reload | take cartridge, manipulate paper, muzzle-load, ram, return rod, handle cap/lock, return ready | empty the practice gun, start reload and finish its real reload state |
| Weapon-source discussion | talk, point to route/map and check Arjun's understanding | receive a fictional lead after required practices complete |

Disguise is behaviour plus clothing, not automatic invisibility. Recognition can still occur through distance, sustained inspection, exposed weapons, violent behaviour and suspicious movement. A disguise wardrobe/recognition system is not implemented by changing a tutorial flag.

Prompts use the currently active device and actual action binding. Keyboard/mouse examples: hold right mouse to aim, left mouse to fire, R to reload. Controller prompts use its configured triggers/buttons, not keyboard letters. Update immediately when devices change. Wrong input, missed shots, cancelled reloads and leaving cover do not advance the lesson. Permit retry and ammo replenishment without requiring another story fight. The firearm demonstrations and practice must use the same period weapon type; its exact historical issue remains a research item.

## Realism acceptance

For both bodies, retain the MakeHuman/MPFB foundations. Review continuous motion from front/side/three-quarter and the gameplay camera. Hands must grasp the actual gun, cartridge, rod and cloth; wrists cannot rotate abruptly or bend through the forearm. Aim requires a credible support palm, trigger hand, shoulder butt, cheek/eye-line and planted stance. Recoil returns through shoulders/torso without separating the gun from hands. Reload needs visible object transfer and reachable elbows, including cap/lock actions; timer completion is not choreography approval.

Running, turning, stopping and cover need foot support, sensible knees/hips, momentum and wall clearance. Dressing needs cloth/hands/hair contact and plausible transitions between costumes. Do not replace this with a universal gesture loop. Validate control locks, skip/replay, death/reload and practice transitions separately from rendered appearance.

## Implementation at this update

Mangal has an independent idle/walk/listen/speak AnimationTree and procedural ready/aim/fire/reload weapon studies. Paper cartridge/pinch targeting exists. Their current rendered-contact limits are in `docs/characters/npcs/mangal_pandey.md`.

`characters/npcs/mangal/mangal_story_flow.gd` provides the ordered event/checkpoint contract, demo skip versus practice completion, repeat-event rejection and serializable state. It is a reusable story foundation; official inquiry, wanted AI, disguise wardrobe/recognition, new hideout, full choreography and save/UI/player adapters are not implied by this state machine. Those integrations must report their own evidence.

## Playable firearm rehearsal — 2026-10-06

Run `res://world/mangal_hideout/hideout.tscn` in Godot. Approach Mangal and use the displayed interaction binding (E in the current keyboard map) to begin. He demonstrates aiming/recoil and loading in live 3D; the same interaction action skips to practice. Control and the player's camera are restored for practice. The HUD resolves current mouse/keyboard or controller bindings each frame. A designated practice-target hit from Arjun's real aimed rifle shot advances to loading; the real reload component must start and finish with a loaded round to complete. Skipping alone never completes practice. Missed shots can be retried/reloaded with practice ammunition.

Owned files: `world/mangal_hideout/hideout.gd`, `practice_target.gd`, `training_director.gd`. The new independent mountain layout includes a courtyard, shade cell/chhajja, broken gateway arch/parapets, rubble/creeper studies, cover and a target/backstop lane. It is **blockout art**: the geometry, foliage and hill remain visibly primitive, and there is no main-world approach route yet. It is not final Indian fort realism or approved Mangal choreography.

`tools/characters/validate_mangal_hideout.gd` PASS: actual player/MPFB actor load, demo-to-practice/skip camera and movement restoration, equipment/ammo, rejection of unverified target damage, a real rifle shot hitting the target and real reload completion. Cache imports were rebuilt; a missing GameTimeSystem was repaired by including the existing clock in the rehearsal. `capture_mangal_lesson.gd` produced rendered demo/practice views (`docs/characters/npcs/mangal_lesson_demo.png`, `mangal_lesson_practice.png`), inspected at 1280×800.

This rehearsal does not award full mentor-story completion or pretend that disguise, wanted-state, movement/cover lessons or save persistence are implemented. Those remain separate integration work. Its purpose is a usable live demonstration/practice baseline with the actual gameplay firearm, rather than a video or a button-only completion mock. Next: garment/recognition lessons, cover/running demonstrations and ruin art refinement; wire main-story triggers/save only after those practices can be verified.
