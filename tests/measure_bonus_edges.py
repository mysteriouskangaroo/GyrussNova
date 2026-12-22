"""Measure side clipping for the paired Mars and Earth bonus paths.

Run with python tests/measure_bonus_edges.py. No edits to the selection rules.
"""
from functools import lru_cache
from itertools import islice
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from entry_geometry import OUTER_GATE_PARAMETER, OUTER_GATE_END, project, trajectory
from project import current_build, write


def measure(main, sub, formations):
    @lru_cache(None)
    def clipped(radius, angle):
        box = project(sub, radius, angle)
        # Completely suppressed sprites do not count as partly visible.
        return 0 if box is None else max(0, -box[0], box[2] - 223)

    @lru_cache(None)
    def approach(angle, route):
        # All chance routes share the same source vector at 5092. Each
        # retained fraction adds a constant to the native fixed-point trace.
        path = list(islice(trajectory(main, sub, formations[0], angle, route), 64))

        def traces(key):
            values = [point[key] for point in path]
            # Between these carry boundaries every projected integer is
            # identical. Cross both partitions to cover all 256x256 starts.
            fractions = {0} | {(-value) & 255 for value in values}
            return [[((value + f) >> 8) & 255 for value in values] for f in fractions]

        angles = traces("angle_fixed")
        worst = longest = 0
        for radii in traces("radius_fixed"):
            gate = next(i for i, r in enumerate(radii)
                        if OUTER_GATE_PARAMETER <= r < OUTER_GATE_END)
            for bearings in angles:
                worst = max(worst, clipped(radii[gate], bearings[gate]))
                run = 0
                for i, (r, a) in enumerate(zip(radii, bearings)):
                    if clipped(r, a):
                        run += 1
                        longest = max(longest, run)
                    else:
                        run = 0
                        if i >= gate:
                            break
                else:
                    raise AssertionError("Approach still clipped at end of sample")
        return worst, longest

    results = {}
    for f in formations:
        assert f["chance"] and f["paired"] and not f["inner"]
        # Each follower repeats one of the two leaders' paths.
        streams = {tuple(record[:2]) for record in f["records"]}
        assert len(streams) == 2
        metrics = {}
        for rotation in f["entry_rotation_bins"]:
            samples = [approach((rotation + sign * angle) & 255, route ^ flip)
                       for sign, flip in ((1, 0), (-1, 128))
                       for angle, route in streams]
            pixels, ticks = map(max, zip(*samples))
            metrics[rotation] = dict(clipped_pixels_at_orbit=pixels, longest_run=ticks)
        results[f["id"]] = metrics
    return results


if __name__ == "__main__":
    out, build = current_build("gyruss-nova", True)
    catalog = ROOT / "src/gyruss-nova/asm/formation-catalog.json"
    results = measure((out / "cpu-main.bin").read_bytes(),
                      (out / "cpu-sub-physical.bin").read_bytes(),
                      json.loads(catalog.read_text())["formations"][40:48])
    for pattern, metrics in results.items():
        # Comparison only. Seven steps is the longest run among the short
        # approaches that also fit fully at the crossing on this build.
        candidates = [r for r, m in metrics.items()
                      if not m["clipped_pixels_at_orbit"] and m["longest_run"] <= 7]
        from entry_formations import rotation_for_sample
        chosen = {rotation_for_sample(pattern, value) for value in range(256)}
        assert len(chosen) == 8 and chosen.issubset(candidates), (pattern, chosen, candidates)
        print(pattern, "worst partial steps", max(m["longest_run"] for m in metrics.values()),
              "screened", max(metrics[r]["longest_run"] for r in chosen),
              "enabled rotations", sorted(chosen))
    write(out / "bonus-side-approaches.json",
          dict(source_sha256=build["source_sha256"], archive_sha256=build["archive_sha256"],
               results=results, limits="Native movement steps and 16px sprite boxes. "
               "Video timing, transparent pixels and occlusion require separate checks."))
