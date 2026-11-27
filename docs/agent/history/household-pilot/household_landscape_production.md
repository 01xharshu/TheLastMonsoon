> Historical pilot record, recovered from a905. Locations, statuses, links and capture references describe the old checkout and may no longer apply. Current layouts are described in `docs/world/household_livelihood_recovery.md`. Generated captures and reports are not retained.

# Household livelihoods and seasonal fields

Updated: 2026-10-08 IST. Status: IN_PROGRESS. Cultivating, craft, merchant and estate baseline livelihood layouts are integrated. Native/route evidence is linked below; exact regional forms, the weaving mechanism and broad scale-out remain open. This record implements the owner's four-kit direction as an ordered production task. It does not approve existing buildings or crops.

## Regional decision

Existing `village_period_life.md` calls Suryagarh a fictional north Indian district in 1857; `hooghly_port.md` puts the south end of the same compact map in a fictional Hooghly estuary. That is a compressed multi-region world, not a continuous local district. Decide whether Bhairavpur follows Awadh and the port is an explicit regional transition, or whether the village moves to lower Bengal. Do not blend their household forms by random roof assignment.

Working production assumption after the owner asked to continue: Awadh inland village, late June 1857. This is still provisional rather than a final story date. Proceed with reversible pilots on that basis; a later regional correction must revisit their forms and seasons. Day/night clock behavior does not establish a chapter month.

## Batch 1: exact source audit

| Existing location/source | What is present | What the owner's direction still requires |
| --- | --- | --- |
| `bhairavpur_village.gd`, Houses 0–32 | 33 stable house IDs; decoration selected by `index % 4`; selected courts; firewood | Authored household identity and work/storage connections instead of modulo dressing. Preserve IDs, doors and routes. House 0 has a separate Arjun/Dev module. |
| `bhairavpur_house_detail.gd` | Roof forms selected by index; cooking pot/hearth, chest, bedding; House25 carpenter, House27 weaver, House30 potter | Regional roof/wall/furniture evidence; complete each craft's input → working area → output flow. Bench/loom/wheel presence alone is insufficient. |
| Market stalls | Produce/grain/cloth/pottery/timber stock | Identify which household supplies or trades each stock type; distinguish stored grain from a fresh harvest. |
| `village_social_places.gd` | Estate courtyard, rent desk/ledger, grain bins, waiting mats, six uniform crop-row patches | Household quarters, supported accounts space, protected stores, livestock housing and work/service yards. Existing coach is not evidence of agricultural activity. |
| Farm edge | Twelve identical small leafy beds; drying mat and two straw stacks | Kitchen gardens are not cereal fields. Add separate worked plots, field paths, fallow/stubble and water provenance; identify old stored straw versus current processing. |
| `day_survival_forage.md` | Two approach mango trees, ten persistent collectible fruits; no timed respawn | Month-compatible fruit availability; keep IDs/save history stable when availability is later gated. |

No runtime files, terrain bakes, households or forage saves changed in this batch.

## Four production kits

These are functional layout briefs. Exact object shape/material is unresolved until regional references are selected. Household occupation is not a caste, religion or tenure assignment; those require story/evidence. A craft or merchant family can also cultivate land.

| Kit | Required connected spaces and readable livelihood | First production target |
| --- | --- | --- |
| Cultivating household | Modest dwelling; shaded threshold; compact earth work court; cooking and ventilation; water vessels; dry raised grain/seed storage; bedding; agricultural implements in a protected bay. Place tools where they can be retrieved, food away from wet/dirty work, and the court on a route to fields. | Survey House1 as pilot, retaining its footprint and doorway. Reuse grain sack, mat and vessel candidates only after support and scale review. Research plough/yoke/sickle forms before modelling. Do not treat a stool as the livelihood cue. |
| Craft household | Domestic space connected to one legible trade. Potter: clay/water preparation, wheel, shaded drying, safe firing location, finished stock. Weaver: fibre/yarn preparation, locally evidenced loom, cloth storage. Carpenter: timber staging, workbench, tools, offcuts and finished work. Keep dirty, hot or smoky work out of sleeping/cooking circulation. | Refine House25 carpenter first; then House27 weaver and House30 potter separately. Existing wheel has no firing chain; existing loom has no verified regional mechanism. Metalwork is a later researched variant, not a random extra workstation. |
| Merchant household | Larger courtyard dwelling; dry goods store; bookkeeping area; receiving space near entrance; loading/service access; household quarters behind it. Choose a specific trade and plausible stocks before dressing. | Survey a market-adjacent site before choosing an ID or expanding a footprint. No existing small house is certified as the merchant kit. Check neighbour clearance and loading routes first. |
| Landholding estate | Household quarters; separate account/rent office and waiting area; stores; livestock shelter/feed/water; work yards and service circulation. Stored produce and records should connect to dependent agricultural land. | Refine the existing estate, beginning with account/store/work-yard zoning. Survey gates and parked coach. Livestock remains deferred until animal assets/contact are credible; a trough does not complete this kit. |

All four kits need credible door clearances, roof drainage, load-bearing posts/joists, floor support, smoke escape and wet-season maintenance. Avoid copying Rajasthan elite decoration into an Awadh or Bengal village merely because a dated haveli reference exists.

## Research basis and limits

- [Imperial Gazetteer, volume VIII (1886), university transcription](https://famineanddearth.exeter.ac.uk/displayhtml.html?id=fp_00101_en_impgazetteerindia_vol08): later colonial district reporting, not direct evidence for every 1857 household. The Lucknow entry distinguishes wheat/barley/gram/peas in rabi from rice/millets/maize in kharif. Nearby Kheri reports summer sowing and autumn harvest for kharif. These support seasonal separation as a regional candidate; neither its crop proportions nor Kheri's precise calendar should be copied to fictional Bhairavpur. Colonial descriptions of cultivation quality are not art-direction judgments.
- [ICAR Uttar Pradesh kharif advisory](https://www.icar.gov.in/sites/default/files/2025-10/ICAR-En-Kharif-Agro-Advisories-for-Farmers-2025.pdf): modern rice nursery/transplant timing offers an agronomic cross-check for young rice around early rains. Modern varieties, fertilisers, row densities and equipment are excluded from the period kit. It does not authenticate the 1857 opening date or actual rainfall.
- [National Horticulture Board mango guide](https://nhb.gov.in/Horticulture%20Crops%5CMango%5CMango1.htm): modern growing belts include Lucknow and Faizabad; harvesting varies with variety and climate. Its June/July post-harvest guidance makes a summer fruit scenario plausible. This is not proof of a named local cultivar in 1857, nor of indefinitely edible fallen fruit.
- Existing social/historical evidence remains in [village period life](village_period_life.md). Its landlord/revenue context does not settle exact walls, roofs, loom designs or furniture. Obtain dated/local drawings, descriptions or surviving fabric with alteration history before promoting a form to final art.

## Fields: landscape and season requirements

| Landscape | Candidate direction | Resolve before implementation |
| --- | --- | --- |
| Inland plain | Seasonal grain/pulse plots; selected watered gardens or cane; rice only at an evidenced suitable wet/irrigated site | District analogue, soil, opening month, source of water, crop stage and household relationship |
| Wetter lower river | Rice-oriented scenes at appropriate freshwater sites; field banks and water access matching local practice | Local settlement form, rice season, drainage, flooding and freshwater/tidal salinity. An estuary location does not make every nearby plot suitable for rice. |
| Rocky/drier margin | Grazing, scrub, exposed ground and researched crop candidates | Actual geological region, rainfall, soil depth and species. An Awadh inland-plain choice does not automatically explain a rocky biome. |
| Commercial crop site | One story-required cotton, indigo or opium site with its own processing and transport | Exact place/year evidence, labour/tenure context and processing sequence. None is assigned to Bhairavpur yet. |

For the provisional late-June Awadh scenario, production inference is: a mix of worked bare earth, remaining rabi stubble, fallow, early kharif establishment and small watered gardens. Rice nursery/early-stage land is a candidate only where the water supply supports it. Stored grain and straw can remain after a previous harvest. Do not render simultaneous ripe wheat, ripe rice, flowering cotton and mature poppy as generic abundance. Cane height also needs an establishment/harvest schedule before placement.

A field record must carry: stable ID; landscape/site; linked livelihood; crop or fallow type; month/stage; water source and drainage; path/boundary; processing/storage destination; evidence and uncertainty. Small variation in height, row spacing and missing plants should follow that state, not randomly mix seasons. Use uneven earth edges and foot routes that connect real work destinations; avoid filling every spare rectangle with plants.

Season review includes fresh market food versus stored staples, mango availability, rain/dust/mud, travel and drying/processing tasks. Keep calendar configuration separate from the accelerated daily clock. If later chapter progression changes fruit spawning, collected IDs must continue to suppress already harvested fruit; no migration is implemented here.

## Ordered next batches and acceptance

1. **Regional lock and cultivating pilot:** resolve village analogue/month and multi-region transition; collect references for ordinary local walls, roofs, furniture and tools. Survey House1; build one complete functional kit and its linked plot/store path. Inspect exterior, interior and work court in fresh Metal views, then actual-player door/route clearance. Owner appearance review stays open until given.
2. **Craft kits:** carpenter, weaver, then potter. Finish input/work/output/storage chains one at a time. Check work clearances, supports and normal-speed contact for any enabled action. No new resident placement while existing gait/cloth failures remain open.
3. **Merchant and estate:** survey larger courtyard site; choose trade; build merchant kit; complete estate domestic/account/store/service zoning. Verify gate/loading/visitor/player routes and rendered regional detail.
4. **Seasonal landscape pilot:** retrofit a small inland cluster plus fallow/stubble, earth banks, paths, shade and verified water access; review from player height. Then treat downstream and dry-margin clusters separately with local evidence. Commercial crops remain story-dependent.
5. **Scale-out:** assign every household an authored primary/secondary livelihood; replace modulo dressing; link fields, workshops, stores and stalls. Expand only after each pilot passes visual and traversal review. Bake terrain/map only when surveyed ground changes; compare new crops/availability against the selected month.

For every batch record model/material, rendered appearance, placement/collision, regional evidence, gameplay and motion/contact separately. Structural success is not realism approval. Decorative production tools do not imply usable farming/crafting prompts.

Batch 2: [House1 cultivating pilot](cultivating_household_pilot.md) implemented, with source limits and current verification. Batch 3 carpenter candidate is implemented: [House25 review](carpenter_household_pilot.md). Its existing site is (-237,278), facing west, footprint 8.6 × 6.4 m. The current bench stands at local (2.25,0,4.2); timber is behind the dwelling at (4.05,.32,-4.2), the candidate moves timber under the front shade and adds work/output storage with separate clearance checks. House27 yarn/work/cloth layout: [weaving candidate](weaving_household_pilot.md). Its inherited loom mechanism remains unresolved and must not receive a worker/action implying functional weaving. House30 production chain is integrated: [pottery review](pottery_household_pilot.md), using Dobbs's 1895 Oudh reference with stated date limits. Merchant trade and estate zoning are now integrated: [merchant kit](merchant_household_kit.md), [estate kit](estate_household_kit.md). Exact architecture, weaving mechanism and broader household/landscape scale-out remain separate acceptance work. No final historical reconstruction or seasonal runtime system is claimed.

## Greenery coordination — 2026-10-05

The coordinating chat supplied additional field/greenery requirements: denser region- and season-appropriate trees, cultivated khet and field edges; grass should avoid obvious flat leaf-card appearance. Preserve traversable routes and allow a later crop-concealment escape sequence; The coordinating chat relayed the owner clarification that the character is Tatya Tope; the exact episode, date and route still require historical research and story alignment. Its referenced shared brief, `docs/world/living_world_requirements_2026-10-05.md`, is not present in this checkout at the time of this update. Coordinate grass with the terrain work before replacing shared systems. This batch only owns House1 and its small linked plot; broader terrain/grass changes are not implemented here.

Before scaling vegetation, measure mesh surfaces/draw submissions, frame time and active simulation cost in the actual world. Reuse shared assets/materials, use distance culling or LOD where appropriate, and bound active simulation. Do not interpret a static capture as performance evidence. Any later human residents must use the established complete-body MakeHuman/MPFB foundation; this household pilot adds no humans.
