# Cannon recovery candidate

The cannon code and focused checks were recovered from the older 8eab checkout as inactive source. That checkout used a different occupied compound, rampart and police setup. Current main has a static courtyard cannon and a revised site, so this source has not been placed in the active world or approved for the present layout.

The old system included traverse and elevation, projectile and muzzle effects, physical carriage loading, a gunner camera, operator motion and autonomous police use. Its old tests and notes describe bounded historical results, not verification on current main. The recovered tests may require the older police actor and test runner dependencies; `run_cannon_checks.py` must be adapted to the current no-retained-test-artifacts policy before use.

To integrate it, establish a supported and historically coherent emplacement in the current world, connect the existing interaction, player, camera, save and police owners, then verify the actual approach, loading, firing, cancellation and restored controls. Review native motion and contact separately. Keep the current world unchanged until the integration passes those checks.
