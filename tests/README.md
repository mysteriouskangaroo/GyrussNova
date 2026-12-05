# Tests

`test_build.py` is ROM-free and runs in CI. `mame-smoke.lua` runs locally via
the source tree's `asm/test-mame.ps1`, or automatically during normal builds.
Use `-Installed` to verify the installed archive matches the validated build
and test an isolated exact copy. See `docs/TESTING.md` for the limits.
