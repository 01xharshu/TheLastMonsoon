# Mangal mentor recovery candidate

The actor, weapon demonstration, standalone hideout scene, ordered lesson-state prototype and their checks were recovered from the older 8bc1 checkout. They are **inactive candidates**: the current rebellion story remains the active owner of Mangal, the hideout and firearm training. The old standalone prototype demonstrates aiming and reload before requiring real player practice; it does not implement or approve the full mentor arc, disguise/recognition, or current-world integration.

The retained original notes are historical records in `docs/agent/history/2026-10-01-mangal-candidate.md` and `docs/agent/history/2026-10-06-mangal-mentor-prototype.md`. Their old scene paths, capture links, reviews and statuses should not be treated as current evidence. The older actor and clothing are candidates, not approved final assets.

The recovered capture tools require `TLM_MANGAL_REVIEW_DIR` to point to a disposable absolute directory; the caller must remove it after use. Their parser and behavior must be checked against the current player, save and story APIs before use. Integrating a mentor demonstration requires the existing rebellion story owner, actual player control/camera release, saved checkpoints, and native contact/animation verification; simply loading the standalone prototype does not establish that integration.

The isolated prototype passed Godot 4.7.2 headless state ordering, two-instance AnimationTree, weapon target/timing, and actual-player demo/skip, target-hit and reload checks. The demonstration uses the existing detailed loading sequence for both hand/ramrod and cartridge. These checks do not establish rendered hand contact, clothing, live-story behavior or final approval.
