# Agent read order

1. Read `CODEX_HANDOFF.md` for current status, failures and the exact next action.
2. Inspect `git status --short` and the exact files involved before editing; concurrent assets are often dirty.
3. Open only the relevant section or file from `docs/README.md`. Use `rg` to locate code. The long root `README.md` is project vision, not a live task log.
4. Keep `CODEX_HANDOFF.md` brief and current. Move finished detail to a focused document or dated history file; retain evidence paths and unresolved failures.
5. Do not equate structural checks with rendered appearance, motion/contact, or final asset approval.

## Assignment completion and coordination

- Continue the chat's existing assigned responsibility through implementation, integration and verification. Establish a usable in-game baseline, then complete the remaining scope; realism may be delivered in focused batches. Include applicable AnimationTree wiring, transitions, motion, clothing fit and contact in that responsibility.
- Do not stop at an inventory of missing work, a plan, structural checks, or an intermediate candidate when actionable assigned work remains. Continue fixing and reviewing. Report completion only with evidence; retain honest unresolved defects and identify any genuine blocker that cannot be resolved autonomously.
- Do not pause another chat, interrupt its work, or repeatedly request status. Send a message only to the specific owner when an actionable dependency, shared-file conflict, required decision or integration handoff makes it necessary. Do not request acknowledgements or routine replies to coordination messages.
- Preserve existing ownership and concurrent changes. Status/coordination chats must not take over another owner's files merely to make progress; resolve their own assigned scope and contact an owner only when needed.

## Test output and source retention

- User policy (2026-10-07): do not retain test screenshots, videos, recordings, logs or generated test reports. Prefer a concise result in chat and exact instructions for the user to test in-game. Keep reusable test code.
- Use an OS temporary directory for test output and delete it in a finally/exit cleanup after success, failure or interruption. If legacy tools write into the checkout, run `python3 tools/maintenance/clean_test_artifacts.py --apply` afterward and remove any other output created by that run. Do not commit generated test artifacts.
- Existing documentation may describe historical checks; removed captures/reports do not provide current evidence or final approval. Record unresolved defects honestly in concise text.
- Keep useful editable Blender sources, active candidates, textures, references and rebuild inputs. Remove established obsolete copies and redundant backups only after checking dependencies and retained replacements. Never ignore all `.blend` files: a recoverable clone needs its editable sources.
- Do not use Git history as a backup for disposable output. History migration and asset storage changes must preserve a verified fresh-clone rebuild; see `docs/assets/repository_storage.md`.

## Universal human creation rule

- Every human, including drivers, NPCs and placeholders, must be created with the MakeHuman/MPFB extension in Blender. Reuse an existing MakeHuman character or create a new one through that extension.
- Do not construct human bodies or human placeholders from Blender primitives, boxes, spheres, or procedural block meshes. This rule applies to every human creation task in this project.

## Complete human body beneath clothes

- Every human used in the game must retain their complete MakeHuman/MPFB body beneath all clothing, in editable assets and runtime exports. This includes player characters, NPCs, drivers, staff and placeholders.
- Disable clothing-driven body masks and do not delete covered body surfaces. Exclude only non-human MPFB helper geometry. Preserve the same physique under every outfit; fix intersections by fitting clothing.
- Retain separate opaque foundation garments for clearly adult characters. Full-body topology does not grant clothing/deformation/contact approval.

## Gameplay HUD and opening guidance

- Before changing opening controls, HUD placement/reveal or destination instructions, read `docs/world/morning_tutorial.md` and inspect the current HUD, tutorial and marker owners linked there.
- Preserve the minimap's established placement. Instructions belong at the top left; introduction blinks the existing UI element itself without adding highlight boxes. Reuse the existing survival diamonds and shared map/waypoint state.
- Keep the opening → tutorial → horse/story handoff and saved tutorial progress integrated. Update the focused documentation and reusable validation when that contract changes.

## Universal game integration rule

- Apply this rule to every game integration, including assets, shaders, animation, world systems, libraries and authoring tools. Reuse suitable project resources and freely available or open-source resources when they fit the game's goals. Verify that each external resource's license permits its intended use, including modification and distribution where applicable. Record its source, version, license and required attribution alongside the integration.
- Choose implementations that improve or preserve period realism, visual quality and responsive gameplay within the target runtime budget. Reduce GPU and overall frame cost where possible. Reuse established visibility, LOD, streaming and simulation systems where applicable. Review changes through the normal gameplay route with the expected population, interactions and effects active.
- For changes that may materially affect runtime cost, compare native before-and-after frame times in milliseconds on representative routes, using the same actual 3D resolution, quality, camera path, population and gameplay state. Report p50, p95, p99 and hitches, and separate GPU and CPU timing where profiling supports it. Check visible quality and gameplay behavior in the same scenarios. Record the limits of the evidence and resolve material regressions before accepting the integration.

## Universal handheld paper reader

- Route any paper Arjun deliberately reads through the shared handheld reader. This includes notes, job notices and assignments, letters, newspapers, articles and readable physical maps. Keep the original document content and actions with their existing gameplay owners.
- Frame the sheet from above in Arjun's hands. Show hands and lower forearms around the paper with the world behind it. Exclude the head, torso and equipment from the reading camera. Use original period appropriate layouts and assets.
- Place Zoom, Previous, Next, Read, Flip and Put away on the right as applicable. Put the document title below a divider. Restore the prior camera, controls and equipment when the paper is put away. Verify the rendered grip and paper contact through the actual entry points.

## Expansion performance rule

- Reuse terrain/forest visibility and LOD and `systems/simulation_budget.gd` for new autonomous content. Keep nearby interactions/combat at full rate; accumulate elapsed time for remote updates, retain schedules/identity/save state and swept obstacle checks, and restore immediately on approach. Cache world references during setup, scope caches to the world, amortise spawning, and keep expensive work out of frame loops. Activate optional effects by region; never suspend a quest/save owner or remove collision merely because it is distant. Measure native frame times at the actual 3D budget before accepting batching or pooling.

## World population optimization rule

- Keep one fair, world-scoped materialization budget shared by population owners. Bound expensive actor creation per rendered frame, carry denied work forward and prevent starvation at low frame rates. Preserve nearby spawn priority and saved vehicle/quest restoration; diagnostics may compare the original uncapped behavior explicitly.
- Preserve authored population counts, stable identities, routes, daily work, conversations, health/incapacitation and save/Continue state. Remote people may remain logical records until their region is approached; already instantiated quest/service owners and their collision must remain valid.
- Reuse `systems/simulation_budget.gd` and existing visibility/LOD. Nearby interactions, combat and active story actors run at full rate. Accumulate remote elapsed time, retain swept movement/support checks and restore full behavior immediately on approach or essential-state promotion.
- Cache actor inputs and world references during setup. Scope caches to the owning world; use weak requests for scheduling and clear departed/cancelled work. Avoid recurring global tree scans, repeated imported-mesh readbacks and quadratic crowd/traffic searches in frame loops. Preserve complete MakeHuman/MPFB bodies and clothing sources.
- Measure combined populations across owners, including density, movement, materialization stalls and save restoration. Compare native before/after frame distributions at the same actual 3D resolution, quality, camera path and population state, without competing native checks. Headless/component results do not establish whole-world FPS or visual/contact approval; retain honest failures and delete disposable test output.

## Period world design and travelled paths

- World elements must fit the established1856–1859 Indian setting. Author structures, props, roads, materials and construction details for their region and purpose; do not introduce modern-looking concrete slabs, asphalt, road markings, street furniture, fixtures or other modern elements.
- Remote mountain shelters use period-plausible local stone, earth and timber construction. Review the rendered result; a period material label alone does not make a modern silhouette appropriate.
- Travelled footpaths must read as worn earth/stone with irregular edges and clearance from tall grass. Retain natural long grass on mountain verges and uncultivated ground. Keep existing collision, terrain support, route continuity, forest/grass LOD and performance contracts.
