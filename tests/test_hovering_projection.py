"""Check single-shot coverage between alternating parked-enemy collision passes."""
from collections import defaultdict
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(1, str(ROOT/'tools'))
from entry_geometry import component


class HoveringProjectionTests(unittest.TestCase):
    def test_moving_ring_pixel_crossings(self):
        build = ROOT/'src/gyruss-nova/build'
        main = (build/'cpu-main.bin').read_bytes()
        sub = (build/'cpu-sub-physical.bin').read_bytes()

        # Invert the native projection for the possible projectile positions.
        # The first displayed radius is 45, then 204A advances by five.
        def point(radius, bearing):
            return (component(sub, bearing, sub[radius]),
                    component(sub, bearing, sub[radius], True))

        ray_map = {}
        for shot in range(45, 256, 5):
            rays = defaultdict(list)
            for bearing in range(256):
                rays[point(shot, bearing)].append(bearing)
            ray_map[shot] = rays

        # One 64-frame radial cycle plus a full flight. Keep accumulating
        # the angle through the wrap, since only the table index repeats.
        poses = []
        angle = radial = 0
        for frame in range(64 + len(ray_map)):
            poses.append((angle, radial))
            angle = (angle + main[0x241b + (frame // 2) % 32]) & 255
            radial = (radial + main[0x243b + ((frame + 1) // 2) % 32]) & 255

        for identity, selector, expected in ((0, 0x5b1c, 68680), (12, 0x5b28, 46528), (24, 0x5b34, 29844)):
            radius = main[0x3761 + 2 * identity]
            # Read the actual LD A,n bounds in the assembled selector.
            self.assertEqual(main[selector], 0x3e)
            width = main[selector + 1]
            # Preserve the extra step for one-pixel grazes and the first
            # intentional miss outside each ring, even if exact centers pass.
            self.assertEqual(width, {240: 10, 216: 8, 192: 6}[radius])
            self.assertLess(width * 2, 21)
            total = 0
            for start in range(64):
                checks = []
                matches = set()
                for tick, (shot, rays) in enumerate(ray_map.items()):
                    frame = start + tick
                    delta, drift = poses[frame]
                    target = (radius + drift) & 255
                    if abs(shot - target) > 6:
                        continue
                    if frame % 2 == 0:
                        checks.append(delta)
                    # A coincident pixel can occur on either frame parity.
                    for base in range(256):
                        for ray in rays.get(point(target, base + delta), ()):
                            matches.add((base, ray))
                self.assertTrue(checks)
                for base, ray in matches:
                    distance = min(abs((base + a - ray + 128) % 256 - 128) for a in checks)
                    self.assertLessEqual(distance, width, (identity, start, base, ray, checks))
                total += len(matches)
            self.assertEqual(total, expected)


if __name__ == '__main__':
    unittest.main()
