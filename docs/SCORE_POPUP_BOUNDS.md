# Score popups at the screen edges

Formation-clear bonuses now stay fully visible even when the last enemy is
partly or completely off screen. The renderer moves only the popup picture
inward to a safe rectangle. Award amounts, progression, position of the
underlying actor, popup lifetime and collision processing are unchanged.

The number occupies a full upright 16-by-8-pixel sprite. Its bounding box is
kept within `x=3..218, y=24..231` on the 224-by-256 display, leaving space
below the HUD and at each edge. Both normal and cocktail score orientations
use these limits. Existing on-screen coordinates inside the rectangle stay
unchanged.

The shared physical Konami helper at `FB70..FBDC` uses previously reserved
padding in the existing capacity-converter allocation. It computes native
signed-magnitude sine/cosine components and clips each to `[-100,+100]`
**before** coordinate addition, byte wrapping or native offscreen rejection.
This also brings back popups the old converter would omit completely.

Both the native converter at `F2DC` and added-actor converter at `FA00` call
the helper. Exact popup attributes `48/88` and score glyphs `2A..2F`, `56`,
`57`, `81`, `95` select the new path. This also keeps the existing orb/last-enemy
score art visible. Hidden outputs, unrelated artwork, bullets and enemies
retain native geometry and offscreen behavior. No new RAM, sprites, chips,
graphics, sound or clocks are used. The physical diagnostic sum stays `FEE8`.

The helper uses the converter's existing radial scratch byte and stack. For
score art it advances the saved continuation by `55h`, reaching `F334` or
`FA58`; the existing queue code then emits the single popup piece normally.
Other art returns to the original projection instructions.

The packaged capacity fixture covers 2,880 popup cases: all nine formation
values, both banks, native/private actors, both orientations, eight bearings
and five near/far radii. It checks the full bounding box, exact projected
coordinates, glyph/attributes and exactly one queue entry. Negative cases
retain rejection for unrelated offscreen art and high-bank lookalikes.
The complete fixture passes 103,123 checks and 4,466 renderer cases.
All 60 award cases pass, including 320 actual native score commits.

Exhaustive table geometry covers all 65,280 nonzero-radius/bearing pairs.
A separate 15,000-frame live/raster run records 256 popup samples with zero
bounds violations, no resets, invalid shots or helper/table writes. Bonus
stars remain animated. Timing still fails: peak 18.349609 ms versus
16.5000165 ms, 21 over-budget returns and one nested NMI. Four gameplay queue
tails also remain in that run. The overall gameplay scenario is not a pass;
the focused popup and award checks passing do not remove the deployment block.

Exact package bindings, geometric coverage and live observations are recorded
in [SCORE_POPUP_BOUNDS_RESULTS.json](SCORE_POPUP_BOUNDS_RESULTS.json).
The expanded-capacity trial's timing and deployment restrictions still apply;
this visual correction does not establish original-board readiness.

Play the rebuilt local archive with:

```powershell
.\tools\Start-Mame.ps1
```
