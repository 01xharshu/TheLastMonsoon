# Sound coverage and shared wind — 2026-10-07

Status: broad action/ambience implementation retained; 2026-10-07 bounded asset/player/environment checks PASS. Fresh full-world environment run timed out before assertions at 180 seconds; integration, owner listening and final visual/asset acceptance OPEN. This does not certify sound for every possible game event.

## Sound and contact

`systems/world_audio.gd` caches 25 action keys, six recorded footstep variants and caps simultaneous one-shot voices at 24. `systems/environment_audio.gd` uses eight positional fire-loop voices and two bounded river/current-bank voices; `systems/wind_system.gd` uses one wind player. Environment loops retire or mute when their scene/location is unavailable. Failed or voice-capped dispatch does not count as an emitted ambience event.

Arjun footsteps now trigger from newly accepted stance contacts in the existing locomotion foot solver, with a per-foot duplicate guard that rearms only after visible sole clearance. Distance timing remains for unsupported low stances and swimming; grounded fallback now uses the same tagged/ancestor material lookup and swimming retains its splash sound. Nearby Indian, British, household and purpose actors use planted-side changes when their solver supplies them, with distance fallback. Cattle hoof contacts follow their actual stance acquisition. Collider/ancestor surface names and explicit `audio_surface` tags select material sounds; untagged ambiguous surfaces retain a dirt fallback. Inactive, dead and knocked-out NPCs do not emit movement sounds. These sounds do not approve clothing or sole fit.

Successful inventory additions, treasure opening, water-pot/river filling, drinking, Satchel/document handling, blade/bow/melee contact, boat water strokes and flag cutting are connected. Currency uses a metallic handling cue. Hinged doors play only after collision accepts movement. Successful market sorting has a table-contact cue; completed office services have paper handling. Repeated completed paperwork produces no success sound. Fodder handling follows the actual transfer count; water bearers slosh while moving; cart frames creak while travelling. Existing firearm/horse/carriage/menu/bell/opening audio remains.

Generic player-dispatched interaction fallback indicates dispatch, not guaranteed transaction success. Quill sounds are bound to the seated writing candidate's pen contact and pause while responding, but the live offices currently install standing staff; no quill audio is falsely emitted there. Workshops without active tool animations remain quiet.

## Location/state ambience

Recorded fire plays only for nearby visible gathering-fire lights and stops when extinguished or remote. Recorded river water follows the closest bank and stops inland; roof exposure also lowers its level. Recorded house sparrows call intermittently at nearby mango canopies during daylight and adequate outdoor exposure. Live idle cattle vocalize occasionally; chewing/drinking cues require established mouth contact. Dead/knocked-out actors are suppressed. Fire and river loops use overlap-crossfaded WAV derivatives; starts are staggered.

[Audio credits](../../AUDIO_CREDITS.md) retain authors, source URLs and licences; original recordings/archive, SHA-256 checksums and reproducible processing are in `WorkingAssets/Audio/world_sources` and `tools/audio`. Cow and river field recordings are generic sound candidates recorded outside India; they are not claimed as exact local/breed recordings. House sparrows were recorded in India. Cattle chewing, hoof and cart/work contact textures remain synthesized candidates.

## Wind

Wind gradually changes strength/direction and supplies a travelling spatial gust field shared by grass, forest foliage, mango leaves, flags and Arjun's existing damped cloth spring. Displacement is transformed into each mesh's local space and roots stay fixed. Flag roots turn gradually into the wind, while their actual authored `wind` clip varies speed with local gusts. Flag updates continue even while no camera is active. This remains an authored flutter animation rather than cloth simulation.

A four-per-second overhead-collision sample smooths camera shelter exposure and reduces wind audio, river noise and Arjun's cloth response indoors. The current mix retains the later near-field audibility adjustments. This is an approximate roof test, not room acoustics or full wall occlusion. No wind force is added to player movement or ballistics.

## Verification and in-game review

Reusable checks: `python3 tools/world/run_audio_checks.py`; `--quick` runs the bounded asset/player/environment checks without loading Suryagarh. Add `--native-route` for a six-location Forward+/Metal route. The runner gives concise console results and deletes temporary logs, frames and recordings on completion or interruption; no report is written into the checkout. The capture script requires the runner's temporary output directory. Editable sound sources, licence manifests and runtime WAV assets are retained.

Current quick checks PASS: cached recordings and voice limits; tagged ground material; walking, standing and airborne footsteps; fire state/distance; river distance; day/night bird calls; missing-camera/clock loop retirement; actual flag asset grounding/alignment and gust-driven authored flutter with no camera. Full-world tests additionally cover bird voice attenuation reset, cattle, successful/repeated paperwork, duplicate foot contacts and actual office shelter, but their current run timed out before assertions. These functional checks do not approve sound naturalness or final visual motion.

`git diff --check` passes. The shared handoff size check currently fails (51 lines, over 6000 characters); concurrent owner entries remain preserved.

Historical native route completed six locations without script errors but reported one Metal fence timeout. Its disposable media/reports have been removed and are not current evidence. Full-world performance acceptance remains open.

To review in-game:

1. Start or continue Suryagarh. Walk, stop and jump on dirt, tagged stone and timber surfaces; footsteps should follow planted steps, stop when standing and stay silent while airborne. Low-stance fallback should retain surface material; swimming should splash.
2. Walk toward and away from the river and a lit evening gathering fire. Their level should follow location and fire state. Listen near mango trees by day; daytime bird calls should cease at night. Visit the cattle yard for occasional idle calls and contact-driven feeding/drinking cues.
3. Complete an available office service and repeat it: successful paperwork should sound once. Try a blocked door movement: collision-rejected motion should remain silent.
4. Watch grass, mango leaves and roadside flags for at least a minute. Poles should stay rooted while cloth direction gradually follows the breeze and flutter speed changes with gusts. Enter an office then return outdoors: wind sound and Arjun's existing cloth response should ease under the roof and recover outside.

Open gates: owner listening/mix/naturalness acceptance; final character/clothing/contact art; exact local cattle/water asset preference; seated writing and active workshop animations owned by their character/work scopes; wall occlusion/underwater acoustics and species-specific night ambience. Do not represent structural checks or sample levels as those approvals.

River follow-up: [river flow realism](river_flow_realism.md) adds stronger upper-reach current sound and shoreline wash tied to the actual bank, plus current/wave gameplay. Full Suryagarh environment-audio regression now PASS; the earlier startup timeout is superseded for that check.

## Quieter ambient mix and category Settings — 2026-10-09

User rejected the continuous buzz. Filtered quieter wind, PCM loop-seam smoothing, independent saved Ambient volume (40% default), and shared Settings submenus are integrated. Current evidence and listening instructions: [ambient audio settings](ambient_audio_settings.md). This supersedes the earlier wind gain increase.

## Smoke, road dust and gust refinement — 12 October 2026

Fire, weapon and escape smoke share a soft billboard shader with two scales of irregular density, world-position variation and the shared wind clock. Weapon smoke now expands, slows and fades over 2.4 seconds; escape smoke stops emission before removal, retaining its existing sight-cover contract. Wind combines three travelling gust variations rather than one repeating sine. Audio gain is unchanged.

Existing live-cart wheel effects now add bounded dry-road dust: actual wheel ground contact, speed above 1.2 m/s, authored route proximity, no overhead roof and nearby-player gating. Wet road contact emits existing mud clods instead; stopped carts emit neither. Dust settles and disperses in shared wind. References are cached at setup. This is not weather-derived soil moisture or whole-world performance approval.

Reusable checks: `tools/world/validate_air_effects.gd` (native shader review; optional OS-temporary `TLM_AIR_REVIEW` output, caller must delete), `tools/world/validate_air_world.gd` (native actual-world dry/wet/stopped cart contact), and existing `validate_audio_wind_isolated.gd`. Isolated checks passed; native smoke pixels were inspected and deleted. Initial main-world fixture checks removed terrain collision when freezing the world; the focused fixture now retains collision with KEEP_ACTIVE. The corrected native Forward+/Metal actual-world check passed wet mud/dry dust exclusion and stopped-cart emission. Extended normal-play visual/motion and frame-budget approval remain open.

## Character dialogue

Arjun's opening line, the inquiry, Chacha's repeatable advice, Mangal's rescue and briefing, community conversations, the reading-room and courtyard discussions, the consignment briefing and camp celebration, and the two passenger-cart arrival announcements use generated recordings. Arjun, Chacha, Mangal, the station officer and the cart driver have separate Indian English voice identities. British officials have individual British English voices. Nearby city residents use Indian or British male and female greetings during their existing friendly conversations. Street voices share the existing positional sound pool and are limited by distance and a five-second cooldown. Reading-room and courtyard lines use the selected participant’s Indian male or female voice and follow that person’s position.

The voice files are generated offline. The generator, model attribution and speaker assignments are in `tools/voices/generate_inquiry_voices.py` and `assets/audio/dialogue/NOTICE.md`. Community captions with a witness and Chacha, or a soldier and Arjun, play separate voices in sequence. The consignment celebration also sequences the fighter and Mangal. Dialogue subtitles remain visible for at least the duration of each recording. Scene skip and arrival cancellation stop their current voices. Other mission captions may still be silent, and generated accents and performances need listening review.

The installed `PlayerStreetConversation` owner can play four occasional four-turn Mary/Arjun exchanges for explicitly adult residents on the primary female profile. It waits for all primary Mary clips to be imported before choosing that profile, leaves the alternate female voice distinct, and falls back to ordinary greetings when a particular pair is unavailable. Ordinary greetings can include an additional recorded Arjun closing when that clip is available. The resident pauses and faces Arjun during a face-to-face exchange; walking away, death, or a cinematic ends it. Audio is positional and subtitles follow the active turn. When a recorded departure is available, Arjun can choose Talk more (1 or A) or I need to go (2 or B) after the resident opens an ordinary or playful conversation. After eight seconds without a selection, Arjun gives the polite departure response. The resident turns toward Arjun and uses speaking and listening gestures. Facial playback uses temporary expressions, blinking, and mouth movement driven by the recorded waveform. Hand and head poses blend across speaking and listening turns. Regenerate the timing data after changing contextual WAVs with `python3 tools/voices/build_conversation_motion.py`. Real-user listening and the full range of later scene voices remain open.

Arjun’s situational remarks use the selected Raghav voice. The authoring command is `python tools/voices/generate_errand_voices.py --arjun-callouts` inside the Indic Parler environment. It writes WAVs to `assets/audio/dialogue/` before play. The game only loads recordings. A missing clip leaves the event silent. Event hooks cover a hard but safe landing, a high mantle above the terrain, an upper-window departure, a hostile defeat with or without another active opponent nearby, and the unskipped consignment ending. The offline generator also writes a waveform envelope for each callout. The player-owned voice uses it for mouth motion, yields to dialogue and cinematics, and throttles repeated remarks.

In-game review can start with Arjun's opening line and the Bhairavpur cart arrival, the police-station inquiry, and the Chacha conversation. Later, the rescue, community conversations and consignment celebration exercise the other authored voices. Listening is still needed to assess pronunciation, delivery, accent, and how the lines mix with the scene.

## Shared wind in showers, wheel dust, and river chop

Suryagarh showers follow the existing saved world clock. Rain streaks lean with the same local wind sample as nearby vegetation and dust. One camera-local emitter runs outdoors, with the overhead shelter test suppressing it indoors. Road wetness builds through the shower and dries gradually afterward. On authored roads, rain-wet wheel contact produces the existing mud and splash effects. Dry wheel dust follows the wind while airborne.

Wind advects the river’s fine surface ripples and strengthens their contribution to the shading as wind speed rises. The broad downstream waves and current retain their existing direction, and the current still determines swimmer and boat drift. Shore collisions and water levels use the established world geometry.

To review in-game, visit an open road or the river during the first day’s midday shower, around 12:20, then step under a roof. On the second day the shower arrives in the late afternoon. The reusable populated-world check is `tools/world/validate_wind_weather.gd`. Set `TLM_WEATHER_REVIEW` to an OS-temporary directory for an optional native capture and delete it after review.

Resident street meetings can rotate through four prerecorded question-and-answer topics. A topic becomes available for a pair once both recordings are imported, and the responder keeps the topic selected by the first speaker. Ordinary player conversations offer **Ask about this place** on 3 or controller Y when Arjun’s question and the resident’s reply are both present. The option shares the conversation’s facial, gesture and interruption behavior. New takes are authored offline and become available after asset import.
