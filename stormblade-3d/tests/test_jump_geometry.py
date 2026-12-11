"""Analytical centerline checks, not a substitute for Godot physics tests."""
import math
import pathlib
import re
import unittest

SOURCE = (pathlib.Path(__file__).resolve().parents[1] / "racing/storm_grid_expansion.gd").read_text()
BLOCK = SOURCE.split("const JUMPS := [", 1)[1].split("\n]\n", 1)[0]


def parse_jumps():
    jumps = []
    for block in re.findall(r"\{(.*?)\}", BLOCK, re.S):
        vectors = {
            name: tuple(float(n.strip()) for n in value.split(","))
            for name, value in re.findall(r'"(\w+)": Vector3\(([^)]*)\)', block)
        }
        numbers = {
            name: float(value)
            for name, value in re.findall(r'"(width|minimum_speed|impulse)": ([\d.]+)', block)
        }
        jumps.append(vectors | numbers)
    return jumps


class JumpGeometry(unittest.TestCase):
    def test_ballistic_centerline_at_minimum_normal_and_boost_speeds(self):
        jumps = parse_jumps()
        self.assertEqual(len(jumps), 2)
        for jump in jumps:
            lip, approach, landing, finish = (jump[n] for n in ("lip", "approach", "landing", "finish"))
            dx, dz = lip[0] - approach[0], lip[2] - approach[2]
            length = math.hypot(dx, dz)
            dx, dz = dx / length, dz / length
            ex, ez = finish[0] - landing[0], finish[2] - landing[2]
            deck_length = math.hypot(ex, ez)
            disc = jump["impulse"] ** 2 - 60 * (landing[1] - lip[1])
            self.assertGreater(disc, 0)
            time = (jump["impulse"] + math.sqrt(disc)) / 30
            # Launch trigger is slightly before the lip; allow one unit for it.
            for speed in (jump["minimum_speed"], 32.0, 32.0 * 1.45):
                if speed < jump["minimum_speed"]:
                    continue
                x, z = lip[0] + dx * (speed * time - 1), lip[2] + dz * (speed * time - 1)
                along = ((x - landing[0]) * ex + (z - landing[2]) * ez) / deck_length
                lateral = abs((x - landing[0]) * ez - (z - landing[2]) * ex) / deck_length
                self.assertGreaterEqual(along, 0.0, (jump, speed))
                self.assertLess(along, deck_length, (jump, speed))
                self.assertLess(lateral, jump["width"] / 2 - 0.35, (jump, speed))


if __name__ == "__main__":
    unittest.main()
