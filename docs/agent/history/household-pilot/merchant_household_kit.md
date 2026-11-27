> Historical pilot record, recovered from a905. Locations, statuses, links and capture references describe the old checkout and may no longer apply. Current layouts are described in `docs/world/household_livelihood_recovery.md`. Generated captures and reports are not retained.

# Merchant household livelihood kit

Updated: 2026-10-08 IST. Status: integrated; five headless/native routes and eight sack-support checks PASS; three fresh Metal views inspected.

Uses the existing `WealthyHouseholds/MerchantHousehold` at (-413,7.2,282), retaining its private rooms, residents, servants, coach and service buildings. No second merchant dwelling is added. `merchant_trade_kit.gd` waits for the existing deferred household build, then adds a distinct `MerchantTradeKit`; it does not modify the other owner's household/actor/coach code.

The trade is a provisional stored-grain business. A supported dry store holds eight existing tied-grain sacks in the front-left indoor bay; a front account desk/ledger serves visitors without requiring entry into the rear sleeping rooms. A supported visitor bench is under the veranda. An east-side loading deck and low court side edges define receiving space while leaving the centre open. Species, quantities, actual trader inventory, record text and precise regional architecture remain unresolved. The livelihood arrangement is an original functional design, not a replica of a dated merchant house. Regional/season evidence remains in [the production brief](household_landscape_production.md).

Eight physical sack bodies reuse shared assets; their two visual surfaces are instanced into two MultiMeshes. Wood/earth static details merge by material. New trade-kit visual batches cull at 120 m. No added simulation loop, actor, craft prompt, trading UI or stock economy. Geometry batching is not measured full-game frame performance.

Fixture `tools/world/review_merchant_house.gd` uses actual Player input with corner braking: entrance, exit, stock-to-accounts, visitor and loading approaches. Initial headless five routes PASS; 33 village IDs and three craft groups retained. Native five routes and all eight physical support rays PASS; fresh exterior, account/store and grain-store views inspected. Bench, desk and stock deck sit on their supported legs; sacks retain spacing and shelf contact. The support check was strengthened from counting sacks to physical downward rays excluding each sack's own collider. Final evidence: `merchant_house_{headless,metal}.json`, `captures/merchant_house_{exterior,work,stock}.png`. Earlier headless shutdown reported six ObjectDB objects/two resources; retain as a genuine full-world shutdown limitation.

Estate storage/work-yard zoning is now integrated separately. Next: regional architecture/detail refinement and broader household livelihood assignment. Inherited house roof/material forms and normal-play feel remain open.
