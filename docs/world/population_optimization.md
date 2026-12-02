# World population scheduling

Updated 29 November 2026, /root. Runtime admission and written rule are implemented; focused/world regressions pass. Native performance acceptance is BLOCKED by repeatedly overlapping checks and runtime edits between attempts. No completed before/after FPS comparison is accepted.

CityRoutePopulation and PopulationExpansion share one fair materialization budget per world. A rendered frame admits at most one queued materialization. Denied records stay in their original queues and request again on the next frame. This limits simultaneous actor setup without removing population or changing saved identities.

The older optional stagger flag only checked whether a frame already had a spawn. At low frame rates, the first manager could become ready every frame and repeatedly win. The new weak FIFO requests give the other manager its next-frame turn. Cancelled, departed and silent owners cannot retain an indefinite reservation; requests are scoped to the owning world and do not retain nodes through static references.

The normal path now enables shared admission. `--unstaggered-live-population` is an explicit diagnostic reference. Existing nearby priority, saved-cart priority, logical travel, work schedules, incapacitation, collision/support checks and save/Continue contracts remain with their existing owners. Distance tiers remain full rate within80m,0.1s through200m and0.5s beyond200m, with existing essential-state bypass. This change does not implement or approve a different LOD, clothing, animation or crowd distribution system.

## Verification

```sh
python3 tools/world/run_population_optimization.py --private-carry-workaround --import-assets --world
python3 tools/world/run_population_optimization.py --private-carry-workaround --native-spawn
```

The carry workaround normalizes an unrelated concurrently edited player script only in a disposable copy and excludes main-project editor tabs from that copy. It does not repair the main source or establish a main-source compile pass. Omit the flag when that source compiles normally.

- Shared admission:48 checks pass, including same-frame cap, fairness at10FPS, pending order/count, cancellation, stale/freed requesters and independent world lifetime.
- Logical state: tier boundaries, essential bypass, retained remote travel, office/home pauses, paused-save restoration and incapacitation pass. The test explicitly checks the authored clerk18s office pause and separate6s home pause; it no longer assumes every endpoint uses the home delay.
- Actual populated world:188 city civilian identities,20 police,16 carts and158 counterpart identities retained. Original/counterpart groups match, no unresolved sources or reported errors, and20/20 initially sampled walkers progressed. The current neighbourhood materialized76 city walkers and77 counterparts; the remaining identities stayed logical.
- Native profiler: captures180 actual rendered frames at Medium1280x720/1.0scale in the same village camera, comparing the explicit uncapped reference with fair admission. It reports frame distributions, actual owner spawn calls, simultaneous admissions and stable identity counts. It starts after engine checks finish, rejects stale/unrendered frames and overlapping native renderers, reports headless CPU overlap separately and invalidates runtime-input changes. These are spawn-window measurements, not sustained whole-game FPS or final motion/contact approval.

The runner uses private saves and deletes snapshots, captures and logs in final cleanup. Reusable test code and editable human sources remain. The enforceable project rule is in `AGENTS.md` under “World population optimization rule.”

## Native acceptance blocker

Three comparison attempts were rejected by overlap guards; only the profiler's own processes were stopped and disposable output was deleted. One isolated reference snapshot completed180 Forward+/Metal frames at1280x720/1.0scale:77 frames had two population setup calls, setup CPU p95 was11.686ms/max17.337ms, and whole-frame median/p95 were202.137/226.769ms. The33.3ms frame target therefore failed in that reference snapshot. Combined density sampled167 social actors, maximum7 neighbours and5 actors with at least5 neighbours. This does not close the distribution gate.

An interrupted fair run reached120 frames with60 setup calls for each owner, demonstrating progress under the cap, but it did not complete an accepted timing window. Runtime-input inventory also changed between attempts (1482 to1484 relevant files). Resume the native command above after a quiet, stable window; accept a comparison only if both phases complete with unchanged inputs and the reported CPU isolation is suitable. All owned checks are stopped.
