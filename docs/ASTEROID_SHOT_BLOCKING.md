# Asteroids absorb player shots

The dedicated asteroid blocks single and powered volleys while its9E20
activity isFF. A hit consumes the existing player volley, including both
pieces of powered fire. The asteroid survives and awards no points. Inactive
or materializing asteroid records do not block shots.

The check runs before parked and routed enemies, so an asteroid protects an
aligned enemy behind it. It uses the displayed polar coordinates9E90/9E93,
the existing single/paired angular bounds, and the player-shot radial sweep
[-15,+5]. No pool is enlarged and no extra sprite, RAM or frame scan is added.
The native asteroid movement, appearances, cooldown, player-ship collision,
death cleanup and wave-end wait remain intact.

5AE6 calls the constant-time check at5B0A. It preserves both register banks
and IX/IY, returning F0/NZ through the six existing shot-hit callers. It never
writes the asteroid's record or queues an enemy kill. Sharing the three native
ring-setup tails and reclaiming the retired5B00 selector fits the change inside
5AE6..5B52; routed collision at5B53/5B66 and enemy-shot/ship collision stay fixed.
The moving-ring correction remains in the same selector.

`python tools/test_asteroid_shots.py` exercises packaged collision code, all
three single/paired volleys, angular wrap, radial/angular misses, inactive
states, protected enemies, real projectile/asteroid movement and score commits.
The build retains all native integrity checks and physical chip sizes. These
functional checks do not lift the existing hardware timing/deployment block.

The840-case fixture passes, including162 direct/travelling interceptions. The
source-built image before this feature reproduces192 failed assertions.
[HUD_ALIGNMENT_AND_ASTEROIDS_RESULTS.json](HUD_ALIGNMENT_AND_ASTEROIDS_RESULTS.json)
records the exact package, fixture bindings and limits.
