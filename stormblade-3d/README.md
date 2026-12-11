# Stormblade 3D — visual prototype

A separate Godot project inspired by the Visual Design Bible in the repository root. This is an **unvalidated, work-in-progress visual prototype**, not a complete game. The arena movement foundation is in progress. Complete Survival and Racing modes, score, health, blade throwing, dash, saves, accounts, leaderboards, extra maps and procedural generation are not implemented.

## Open and run locally

1. Install the **standard Godot 4.4.1 stable editor** for your operating system from the [Godot 4.4.1 release archive](https://godotengine.org/download/archive/4.4.1-stable/). The .NET edition is not required. This is the recommended baseline, **not a version verified by an engine run**.
2. Clone this repository and check out the branch containing the prototype, or download its files. Keep the `stormblade-3d/` directory intact.
3. Open Godot. In the Project Manager choose **Import**, browse to `stormblade-3d/project.godot`, and choose **Import & Edit**. Alternatively, open that file directly from an existing Godot Project Manager entry.
4. Let Godot import the project. Press **F5** or click **Run Project** (the play button at the upper right). The configured main scene is `res://scenes/prototype.tscn`.
5. Check the editor's Output and Debugger panels if import or execution reports errors. This project has not yet been run in an engine, so please report errors as well as visual and control observations.

The project uses Godot's Compatibility renderer, GDScript and built-in geometry/materials. No asset downloads, plugins or third-party runtime packages are required. The first run creates a local `.godot/` cache, which is ignored by Git.

### Controls

- **Desktop:** WASD or arrow keys move; **C** switches between overhead and perspective; **Escape** (or P) pauses/resumes. Space is reserved in the Input Map as `storm_boost` for a future boost mechanic; it does nothing in the current prototype.
- **Touch:** drag in the lower-left area to move, release to stop. Use the top-right camera and pause buttons. Touch behavior needs physical-device validation.
- The prototype is configured for landscape. Camera views use the same scene and character; their appearance at gameplay scale still requires comparison.

## Movement testing and tuning

1. In Godot 4.4.1, import the project and press **F5**. Click the running game window to focus it, then use WASD or the arrow keys to move freely; there is no automatic forward motion. Both schemes use the same movement controller as touch.
2. Try each direction with both WASD and arrow keys, release it, and quickly reverse direction. Check initial response, stopping distance, turns and whether the hood faces the desired direction without snapping.
3. Hold an arrow for a fixed time, then hold two perpendicular arrows for the same time. Compare travel across the grid: full-speed diagonal movement should cover the same distance as straight movement. Keep away from the boundary during the comparison.
4. Move into each edge and corner. The player should stay within the arena and continue sliding along an edge when a diagonal direction is held. Look for jitter, sticking or walking animation while completely blocked.
5. Press **C** and repeat in both camera views. Press **Escape** to pause and release all keys before resuming; confirm that movement stops. Change window focus while moving and check that it does not drift afterward.
6. On Android, drag the lower-left virtual stick gently and fully in different directions; verify analog response, release to stop, simultaneous camera/pause taps and focus loss. Physical touch behavior is not yet verified.

For tuning, open `scenes/prototype.tscn`, select **Movement** in the Scene dock, and edit its exported properties in the Inspector. Defaults: `Max Speed` **4.0** units/second; `Acceleration` **30.0** and `Deceleration` **38.0** units/second²; `Facing Response` **14.0** (larger turns faster); `Touch Deadzone` **0.08**; `Arena Half Extents` **(11, 13)** units on X/Z. Change one value at a time and rerun. The rectangular bounds limit the player's origin, not a physics collider; they are provisional for Storm Grid and should be reconfigured for a different arena. Partial stick displacement moves more slowly; full diagonals are capped to full straight-line speed.

Optional automated checks, from a terminal with Godot on PATH (use the executable name for your installation):

```sh
godot --headless --path stormblade-3d --script res://tests/test_movement.gd
```

They check input actions, touch priority, diagonal speed, stopping, boundary sliding, dead zone and pause reset. These checks have been authored but **not run in Godot** in this environment. They do not replace an editor feel test or Android touchscreen testing.

## Future map direction

A future hybrid system will combine handcrafted map templates with seeded procedural obstacle layouts and per-map geometry, palettes and rules. No generator or map architecture has been implemented here.

## Android

See [ANDROID_EXPORT.md](ANDROID_EXPORT.md) for the toolchain, debug-export steps and device-test checklist. Desktop editor execution does not require Android SDK tools. Export templates are only needed when exporting, and must match the installed editor version.

## Milestone status

- **Milestone 1: incomplete.** Project files and an Android export preset exist, but Godot execution and Android deployment have not been verified.
- **Milestone 2: incomplete.** Geometry, camera, controls and HUD code are present, but their actual appearance and behavior are unverified. User visual review and approval are required before completion.

The initial sandbox had no Godot editor, Android SDK, JDK, ADB or physical device; downloading the editor was blocked. GDScript was checked by a third-party parser/linter, **not** run in Godot. No camera-scale, rendering, input or Android performance claims have been validated.

The root design documents and screenshots remain untouched. Compare the prototype against `../CHARACTER_DESIGN.md`, `../ENVIRONMENT_DESIGN.md` and `../screenshots/stormblade-gameplay.png`. World dimensions, camera settings and animation are provisional. Materials currently use unshaded color and a simulated contact shadow rather than dynamic lighting or post-processing.

## Racing development — stage 1 only

A separate, unfinished handcrafted course is in `racing/track_preview.tscn`. It does **not** replace the existing main scene and is not yet a playable race. The track script contains the closed-loop centerline, a batched grid/surface, a static collision surface and visual landmarks. Sloped route sections provide the intended elevation changes. The centerline and its distance sampler are intended to support later movement, AI and checkpoint work; procedural map variation is not implemented.

To review in Godot 4.4.1:

1. Open `racing/track_preview.tscn` in the editor and press **F6** (Run Current Scene), not F5. Press **C** to switch between the overhead and angled overview cameras.
2. Inspect the connected course, sharp turns, ramp transitions, grid contrast and colored landmarks. Use the editor's 3D viewport to inspect the route at closer range and compare the elevations. This scene has no player, touch controls, race or obstacle interaction.
3. Optional sampling checks (not a substitute for editor testing): `godot --headless --path stormblade-3d --script res://tests/test_track.gd`.

Neither the course scene nor these automated checks have been run in Godot in the development sandbox. Surface/collision alignment, ramp handling, corner readability, actual appearance and Android performance remain unverified. That course-preview scene has no functional obstacles or boost pads; the separate Racing movement test has its own controller and HUD. AI and race management are not implemented. The movement and visual milestones above remain incomplete.

### Environmental refinement review

The separate `StormGridEnvironment` node adds cyan edge accents, directional chevrons, violet slope ticks, four labeled visual-only gates, architectural monoliths and a suspended geometric landmark. The track's existing route, dimensions, surface and collision generation have not been changed. The environment node also adds unshadowed local lights and a small CPU particle field; its geometry is batched by material and does not depend on bloom.

Open `racing/track_preview.tscn` and press **F6**, then press **C** to compare the overhead and angled views. Inspect the gate clearance and visibility of edge markings, slope ticks, signs and landmarks from both perspectives; move around in the editor viewport for a closer look. Select `StormGridEnvironment` in the scene tree to toggle **Show Particles** and **Show Labels** in the Inspector before running. The gates have no checkpoint logic or collision. There is no racer, boost or race progression in this scene.

This refinement has not been run in Godot or tested on Android in the development environment. Please check appearance, occlusion, performance and any editor errors before treating it as visually validated.

### Track-data architecture foundation

The original P-shaped course is now defined in `racing/track_data/storm_grid_template.gd` and sampled through `track_data.gd`. The existing track builder and environmental layer share this data; no procedural generation or race logic is implemented. See [TRACK_ARCHITECTURE.md](racing/TRACK_ARCHITECTURE.md) for the implemented contract and proposed future interfaces.

Run `godot --headless --path stormblade-3d --script res://tests/test_track.gd` from the repository root to check route points, distance sampling, tangents, lateral vectors, elevation, input validation and copy safety. Also open `racing/track_preview.tscn`, press **F6**, switch views with **C**, and compare the original route, ramps, markings, gates and landmarks. In the editor use **Debug → Visible Collision Shapes** while running to inspect collision alignment. Run the existing movement test (`res://tests/test_movement.gd`) and main scene (**F5**) for regression coverage. These checks remain unexecuted in this sandbox; they do not substitute for Android testing.

## Racing movement test (experimental)

Open `racing/racing_test.tscn` and press **F6** in Godot 4.4.1 Standard. The default main scene remains the Survival visual prototype; the separate `track_preview.tscn` remains the course overview. This movement test contains no AI, checkpoints, lap timing or results.

- **Keyboard:** hold **W / Up** to accelerate; **S / Down** brakes; **A / D** or **Left / Right** steer. Release the throttle to coast. Press **Space** for a timed boost, **C** for the overhead debug camera, **R** to reset and **Escape** or **P** to pause.
- **Android touch:** drag the left stick up/down to accelerate/brake and left/right to steer. Tap **BOOST** with another finger; the button also displays its remaining cooldown. **CAMERA**, **RESET** and **PAUSE** buttons are at the top. Test multitouch and safe-area handling on a physical device.
- Boost increases the speed limit and acceleration while active. Its cyan trail uses a small CPU particle emitter and no bloom. Falls return to a recently validated, track-aligned local position when available. There are no invisible guardrails or obstacle interactions. The Racing scene also includes optional extended routes and jump decks.

To tune, open `racing/racing_test.tscn` and select **Racer** in the Scene dock. Its Inspector groups expose `Max Speed` (32 units/s), `Acceleration` (22 units/s²), `Coast Deceleration` (7 units/s²), `Brake Deceleration` (35 units/s²), `Gravity` (30 units/s²), `Steering Rate` (2.4 rad/s), `Momentum Response` (6; higher aligns velocity faster) and `High Speed Steering` (0.65 multiplier). Boost exposes speed multiplier 1.45, acceleration multiplier 2.0, duration 1.8 s and cooldown 6 s after the boost. Choose **ChaseCamera** to tune follow distance/height, response, base FOV, speed and boost FOV gains, and speed lag. Defaults are initial values, not established balance.

In the editor, check acceleration, coasting, braking, steering at both speeds, momentum at corners, the cooldown, camera lag/clipping and both camera views. Follow the P-shaped course and optional connected loops; check track contact at elevation transitions and local recovery after falling. Enable **Debug → Visible Collision Shapes** for track/racer alignment; run the main prototype separately to check that its blade and movement remain unchanged.

Optional state checks from the repository root: `godot --headless --path stormblade-3d --script res://tests/test_racing.gd`. Also run `test_track.gd` and `test_movement.gd` for regressions. These checks do not simulate a full race or physical touch.

**Validation status:** this test scene, controller, camera, touch UI and automated checks have not been run in Godot or on Android in the development environment. Performance, floor collision/adhesion, camera clipping, controls and handling require real editor and device testing before this can be considered a playable milestone.

### Racing ground-contact regression check

The track's one-sided collision triangles use Godot's clockwise winding, separately from the double-sided visual mesh. The racer and track explicitly use collision layer/mask 1. The capsule bottom starts approximately 0.15 units above the sampled centerline; the fall reset remains at `y < -15` and gravity remains enabled.

From the repository root, after installing Godot 4.4.1 Standard, run:

```sh
godot --headless --path stormblade-3d --script res://tests/test_racing_ground.gd
```

This check is intended to verify generated collision winding and layers, spawn ray, settling, forward motion, steering and movement on the existing incline. Then open `racing/racing_test.tscn`, press **F6**, and manually check idle contact, accelerating, steering and the existing slopes with **Debug → Visible Collision Shapes** enabled. Driving beyond the edges can still cause a fall; there are no track guardrails.

The collision winding and source-level checks were examined in the development environment, but this physics test and gameplay have **not** been run there because no Godot executable is available. Please report the test output and editor behavior; do not treat ground contact as validated until the engine test succeeds.

### Expanded routes, jumps and local fall recovery

In `racing/racing_test.tscn`, the original P-shaped course remains available. Near its upper corner follow **EAST LOOP** for a long connected extension; near the far corner follow **OUTER LOOP** for a still larger loop. Both routes rejoin their parent at existing course points. The original `track_preview.tscn` stays unchanged. The two added branches use the shared track data and builder, each excluding its implicit closing segment because its parent already supplies that connection.

**STORM CUT** and **CROWN CUT** are optional cyan-edged jump decks on the East Loop. Approach their signs at speed, align with the ramp and continue accelerating across the gap. Storm Cut has the higher minimum launch speed (26 units/s); Crown Cut's minimum is 18 units/s. Launch applies upward velocity only when grounded and travelling toward the lip. Gravity and landing remain physical; a failed jump can fall into the void. Speeds and impulse values require real-device tuning.

During a fall or manual recovery, the racer searches the registered connected main routes for the nearest level candidate to the last grounded position. Candidates are checked by a downward ray and capsule clearance, and kept away from segment endpoints; jump decks are excluded. A rapid repeated recovery tries a different candidate. The last verified safe point, then original spawn, are fallbacks. Recovery clears movement but preserves boost cooldown; **R** and RESET perform local recovery. There is currently no lap or standings state to preserve.

The outer branch now follows an authored sequence of bends and grades instead of the earlier large rectangle. Its interior control points receive bounded deterministic seeded variation, subject to the route assembler checks described below. It is not an unrestricted procedural track generator.

For review, run the Racing scene with **F6** and follow both branches; test both jumps at different speeds, falls from original/elevated/outer sections and jump decks, and landing after recovery. Enable **Debug → Visible Collision Shapes**. From the repository root, run `godot --headless --path stormblade-3d --script res://tests/test_racing_expansion.gd` and the existing ground, track and movement checks. The expansion, jumps and respawns have **not** been exercised in Godot or on Android in the development sandbox; geometry, launch timing, safe-point clearance, performance and handling must be validated before calling this milestone stable.

### Racing correction work in progress

The Racing HUD now includes a vector map sourced from the track and shortcut
coordinates. Press **M** or tap the map to switch world/local views.
Down brakes then reverses; R or RESET searches nearby registered level routes
without resetting boost cooldown. Jump decks are intentionally excluded
from recovery. Ground and air steering are independently tunable in the racer.

These changes are **not yet gameplay-validated**. The recovery search assumes
the explicitly registered routes are connected; it does not prove pathfinding
reachability. Repeated recoveries within eight seconds try a different checked
point, but this does not prove every trap is resolved. Shortcut landings, ramp
intersections, turning and touch layout still need Godot and device testing.

With Godot 4.4.1 installed, run the existing tests and the new diagnostic:

```sh
godot --headless --path . --script res://tests/test_racing_ground.gd
godot --headless --path . --script res://tests/test_racing_expansion.gd
godot --headless --path . --script res://tests/test_track_validation.gd
godot --headless --path . --script res://tests/test_route_assembler.gd
godot --headless --path . --script res://tests/test_racing_controls.gd
godot --headless --path . --script res://tests/test_racing_jumps.gd
python3 tests/test_jump_geometry.py
python3 tests/test_outer_layout.py
```

The geometry diagnostic reports suspicious overlaps as warnings rather than
assuming bridges or shared junctions are errors. It is a conservative centerline
check, not a collision, reachability or clearance proof. Inspect its output and
exercise both shortcuts at different speeds before shipping.

The Python jump test checks ideal ballistic centerlines only; it does not model
trigger timing, body collision, changing throttle, slope contact or air steering.

### Outer course redesign (in progress)

The P-shaped reference remains untouched. The outer branch now uses a shorter,
non-rectangular sequence of straights, bends and elevation changes between the
same two East Loop junctions. An assembler applies small deterministic offsets
to the interior control points, validates segment length, grade, turn reversal,
self-proximity and proximity to the East Loop, and retries or rejects the route.
The default seed is `7319`; it can be changed on the expansion node. Segments
expose connector, width, elevation, collision and compatibility metadata. This
is bounded variation of a handcrafted branch, **not** a general modular solver;
its checks do not prove collision clearance, recovery reachability, or gameplay.

Open track ends now use the actual adjoining road direction rather than the
excluded imaginary closing edge for their edge offsets. Four batched, visual-only
megastructure assemblies are placed relative to the outer road. They have not
been visually inspected in Godot and are not finished art. Neither the new
route nor these structures have been tested on Android. Existing jumps and the
recovery system still require physics testing. A fully validated bridge/crossing,
general modular generation and real circuit playthrough remain to be done.
