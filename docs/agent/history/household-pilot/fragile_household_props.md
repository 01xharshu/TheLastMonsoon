> Historical pilot record, recovered from a905. Locations, statuses, links and capture references describe the old checkout and may no longer apply. Current layouts are described in `docs/world/household_livelihood_recovery.md`. Generated captures and reports are not retained.

# Fragile household props and shadows

Updated: 2026-10-08 IST. Status: integrated; expanded headless/native checks PASS, rendered burst/fall/settled and unfired views inspected. User clarified that break animation applies to all fragile household props, for Arjun running impacts and gunshots.

## Coverage and behaviour

The current vessel inventory contains 47 fragile props in the loaded world: procedural cooking/market/pottery vessels and the cultivating household's covered earthen water jars. The reusable interactive `objects/water_pot.tscn` also receives the behaviour wherever instantiated; the fixture creates one additional instance, reporting 48. Brass pots/lamps, wood furniture, grain sacks and the masonry well are distinct materials. No glass household object was found in the current object inventory.

`objects/household/breakable_earthenware.gd` handles positive damage through the existing firearm `take_damage` path. A small approach sensor catches actual Arjun movement at ≥4.8 m/s before slide collision loses incoming speed; ordinary walking remains intact. Physical collision is removed when broken. Fired pottery splits into eight thick curved shards, scatters/falls and settles over 0.65 s. Unfired vessels use a shorter 0.35 s, smaller-spread crumble. This is a controlled prop tween, not a simulated brittle-material solver. Wet clay on the wheel still uses this simplified collapse rather than a deformable-clay simulation.

Procedural pots remain individual damageable bodies/visuals instead of joining the permanent house mesh. Imported covered jars retain their lid/shell in the fracture and hide stored water. Interactive water sources stop filling after destruction; the shared water-source script checks for an `EarthenShell`, preserving the masonry well. Existing household IDs and actor rigs remain stable. Break state currently lasts for the scene; save/restore of destroyed vessels is not implemented.

Fracture pieces are generated only on impact. Impact polling runs only while Arjun overlaps an intact prop's approach area. At most twelve debris sets remain; older sets are removed. Intact visuals cull at 90 m, fragments at 60 m. Debris is visual and does not create independent active rigid bodies. Landing rays exclude characters/fragile props and start below overhead roofs so fragments settle on the local floor, deck or terrain. Twelve sets bound retained geometry, not the number of different vessels that can be destroyed.

## Rendered appearance and shadows

Small vessel/shard visuals explicitly cast two-sided shadows. Sun normal bias reduced from 1.2 to 0.8 and depth bias to 0.08; the more aggressive 0.3/0.025 trial produced visible self-shadow speckling and was rejected. Subtle SSAO (radius 0.45, intensity 1.2) supplies contact shading beneath vessels under veranda shade. Directional atlas remains 2048, two cascades and 130 m distance. Scene lighting changes are in `world/suryagarh/suryagarh_world.tscn`.

`tools/world/review_household_shadows.gd` compares the same static actual-world view at 1280 × 720, then temporarily moves the same jar into sunlight for a cast-shadow view. Forty warmed samples per state: CPU render/setup median 1.614 ms before, 2.155 ms after (about +0.54 ms). GPU measurements returned zero and are recorded as unavailable, not zero cost. This is a static local rendering comparison, not full-game frame-rate approval. [Godot's measurement API documentation](https://docs.godotengine.org/en/stable/classes/class_renderingserver.html) explains that these CPU readings exclude script/other engine work. Evidence: `household_shadows_metal.json`, `captures/household_shadows_{before,after,sunlit}.png`.

## Verification and repaired failures

`tools/world/review_fragile_props.gd` uses actual Player sprint input and `RifleCombat.fire()` with its real muzzle ray/ammo consumption. Headless PASS: walking intact; sprint fracture; removed pot collision; eight fragments; gunshot fracture; idle polling stopped; unfired crumble; interactive water disabled; masonry well retained; covered jar/water removed; thirteen additional impacts keep at most twelve debris sets. Earlier failures: typed callback erased static bodies from a character-only array; foot helper returned a container, not a mesh; sprint area activated after velocity was lost; bullet decal was included as a ninth fragment. All repaired.

Native burst/fall/settled sequence was inspected. First shards were overly tall strips; changed to upper/lower sectors with wall thickness and closed cut edges. Current native sequence and unfired view are in `captures/fragile_props_{burst,fall,settled,unfired}.png`; reports `fragile_props_{headless,metal}.json`. Final headless shutdown still reported two ObjectDB instances/one resource, matching the prior full-world review limit; no clean headless-exit claim. Normal-play feel and longer full-game performance review remain open.

Broader household work continues in [the production brief](household_landscape_production.md): merchant courtyard and estate still require their remaining livelihood zoning; the inherited weaving mechanism remains unresolved.

Final regression after damageable collisions/shadows: seven cultivating, five weaving and six pottery walking routes PASS. JSON reports remain at their kit evidence paths. Merchant trade work now continues separately.
