# Track-data foundation and next interfaces

## Implemented now

`track_data/storm_grid_template.gd` is the only authored template. It holds the original ten control points in their original order and creates shared track data (default width 14). The last point connects to the first. `track_data/track_data.gd` represents a **closed polyline**, not a `Curve3D`: 3D segment lengths and linear interpolation preserve the existing sharp turns, mitered surface and slopes rather than smoothing the course.

Configure the data once with a copied `PackedVector3Array`, positive width and optional copied metadata. It rejects fewer than three points, non-finite values, and zero-horizontal-length segments; failure leaves any previously configured data unchanged. Returned point/metadata collections are copies. Reconfiguration of valid data is rejected, avoiding a changed route behind already-built meshes. These checks are basic representation safety, **not** full procedural-layout validation.

- `get_point_count()`, `get_point(i)`, `get_points()`, `get_width()`, `get_metadata()` and `get_total_length()` describe the course.
- `get_segment(i)` provides endpoints, 3D length, start distance, tangent, horizontal lateral vector and elevation delta.
- `sample(distance)` wraps positive and negative distances around the loop and returns position, tangent (`direction` is an alias for existing consumers), horizontal lateral, elevation, segment index, segment fraction and wrapped distance. At exact joints the preceding segment wins, matching the previous sampler; tangent is discontinuous at a sharp corner.
- `get_corner_offset(i)` exposes the original miter calculation, shared by track surface/collision and environment edges. Coordinates and directions are in the track's local space.

`storm_grid_track.gd` is the existing builder: it uses that data for the same floor triangles, collision triangles and grid. `sample_course` and its distance fields remain as compatibility wrappers. Its `set_track_data(data)` accepts an already configured, valid alternative **before the node enters the scene tree**; runtime replacement is deliberately rejected because visual meshes and collision must not get out of sync. The environment reads the builder's shared data; its authored gate indices, monoliths and palette remain Storm Grid-specific and are not a generic placement system. The scene currently assumes the track and environment share an untransformed parent/local coordinate space.

## Bounded branch assembly — experimental

`track_data/route_assembler.gd` assembles the authored outer branch with bounded
seeded control-point variation. It records segment entry/exit, direction,
elevation, width, collision, clearance and permitted next types. It checks
length, grade, extreme reversal and proximity to nonadjacent or existing route
segments, with conservative vertical separation, retrying and finally rejecting
invalid candidates. The exact same assembled points go to the track builder,
minimap and recovery. Open-route endpoint offsets are calculated without the
excluded closing edge. The current system is limited to variations of one
handcrafted open route; it is not a library of interchangeable modules or a proof
of physical reachability. No Godot execution has validated it yet.

## Longer-term interfaces — not implemented

1. **Template provider:** produce a fresh, validated track-data snapshot plus authored anchors/allowed variation ranges. Storm Grid is the first example; copying a template must not mutate it.
2. **Segment definitions:** declare local geometry/path, entry/exit position and tangent, elevation/width constraints and obstacle/environment sockets. An assembler would align connectors and return a track-data snapshot.
3. **World definition:** select a template/segment library, palette, geometry and environment/obstacle rules. Visual placement uses track-relative anchors, not gameplay logic.
4. **Seeded generator:** accept `(world, template, seed, version, options)`, use a local RNG and stable iteration ordering, return a candidate plus reproducibility metadata. It must not depend on global random state. Bounded seeded variation of the outer branch is now implemented as described above; a general world generator is not.
5. **Layout validator:** check continuity, grade, curvature, self-intersections, clearance, traversable width, route connectivity and playable obstacle spacing; produce actionable failures. The current data checks do not establish playability.
6. **Track and collision builders:** consume the *same validated data snapshot*. The current Storm Grid builder is an initial example, not yet a world-agnostic builder. Future rebuilding must replace geometry and physics together.
7. **Race-data generation:** derive checkpoints, spawn positions, progress measurements, AI paths and environment sockets from the same validated snapshot; verify ordering and safe placement independently. None of these race systems exist yet.

## Performance and verification

Build once per selected track, cache distances and batch geometry; profile mesh creation, collision, draw calls and particles on Android before selecting budgets. `sample()` currently scans segments and returns a dictionary: adequate for the ten-segment template, but profile and consider binary search/typed samples for large procedural layouts. Preserve the Compatibility renderer baseline and avoid introducing external dependencies without measurement.

Neither the refactor nor the preview has been run in Godot in this environment. Run the checks in the project README, compare both preview cameras to the previous build, and inspect generated surface and collision geometry before declaring equivalence.
