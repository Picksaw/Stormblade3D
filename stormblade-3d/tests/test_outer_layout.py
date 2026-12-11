"""Analytical tests for authored outer centerline; not Godot collision testing."""
import math
import pathlib
import re
import unittest

SOURCE = (pathlib.Path(__file__).resolve().parents[1] / 'racing/storm_grid_expansion.gd').read_text()


def route(name):
    block = SOURCE.split(f'const {name} := [', 1)[1].split(']', 1)[0]
    return [tuple(map(float, p.split(','))) for p in re.findall(r'Vector3\(([^)]+)\)', block)]


def distance_point_segment(p, a, b):
    dx, dz = b[0] - a[0], b[2] - a[2]
    t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[2] - a[2]) * dz) / (dx*dx + dz*dz)))
    return math.hypot(p[0] - a[0] - t * dx, p[2] - a[2] - t * dz)


def orientation(a, b, c):
    return (b[0]-a[0])*(c[2]-a[2]) - (b[2]-a[2])*(c[0]-a[0])


def segment_distance(a, b, c, d):
    v = [orientation(a, b, c), orientation(a, b, d), orientation(c, d, a), orientation(c, d, b)]
    if v[0]*v[1] < 0 and v[2]*v[3] < 0:
        return 0.0
    return min(distance_point_segment(a, c, d), distance_point_segment(b, c, d),
               distance_point_segment(c, a, b), distance_point_segment(d, a, b))


class AuthoredOuterLayout(unittest.TestCase):
    def test_connections_grade_and_surface_clearance(self):
        outer, parent = route('OUTER_ROUTE'), route('EXPANSION_ROUTE')
        self.assertEqual(outer[0], parent[6])
        self.assertEqual(outer[-1], parent[7])
        for i, (a, b) in enumerate(zip(outer, outer[1:])):
            length = math.hypot(b[0]-a[0], b[2]-a[2])
            self.assertGreater(length, 24)
            self.assertLessEqual(abs(b[1]-a[1])/length, 0.22)
            for j in range(i + 2, len(outer) - 1):
                # Four-unit allowance for +/-2-unit seeded control-point offsets.
                self.assertGreaterEqual(segment_distance(a, b, outer[j], outer[j+1]), 48, (i, j))
            for j, (c, d) in enumerate(zip(parent, parent[1:])):
                if a in (c, d) or b in (c, d):
                    continue
                self.assertGreaterEqual(segment_distance(a, b, c, d), 46, (i, j))


if __name__ == '__main__':
    unittest.main()
