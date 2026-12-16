# READY placement

READY now begins at upright screen (88,184), four tile rows below its previous
(88,152) location. Its five characters remain horizontally centered, between
the playfield center and the player's starting orbit.

Text record3042 changes destination8653 to8657. Both native renderer07EF and
eraser381C select this record through40DE, so the erase follows the text.
Timing, color, characters, warning behavior and cocktail flip are unchanged.
Only main chip2's record byte and chip3's full-program compensation change
relative to the validated deathless-survival scoring build.

The visible-warning death/recolor scenarios explicitly check the five glyphs
at the lower destination, then follow native respawn and capture READY.
The ordinary-input READY erase test still checks for gold-bar residue, even
when the relocated text no longer intersects a warning. Physical cleanup
fixtures and both48-type formation tours retain their timing/geometry checks.
See READY_PLACEMENT_VALIDATION.json for exact-package results and the preceding
survival validation to which this two-byte change is bound.
