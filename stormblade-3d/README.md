# Stormblade 3D — visual prototype

A separate Godot project inspired by the Visual Design Bible in the repository root. This is an **unvalidated, work-in-progress visual prototype**, not a complete game. Survival, Racing, score, health, blade throwing, dash, saves, accounts, leaderboards and extra maps are not implemented.

## Open and run locally

1. Install the **standard Godot 4.4.1 stable editor** for your operating system from the [Godot 4.4.1 release archive](https://godotengine.org/download/archive/4.4.1-stable/). The .NET edition is not required. This is the recommended baseline, **not a version verified by an engine run**.
2. Clone this repository and check out the branch containing the prototype, or download its files. Keep the `stormblade-3d/` directory intact.
3. Open Godot. In the Project Manager choose **Import**, browse to `stormblade-3d/project.godot`, and choose **Import & Edit**. Alternatively, open that file directly from an existing Godot Project Manager entry.
4. Let Godot import the project. Press **F5** or click **Run Project** (the play button at the upper right). The configured main scene is `res://scenes/prototype.tscn`.
5. Check the editor's Output and Debugger panels if import or execution reports errors. This project has not yet been run in an engine, so please report errors as well as visual and control observations.

The project uses Godot's Compatibility renderer, GDScript and built-in geometry/materials. No asset downloads, plugins or third-party runtime packages are required. The first run creates a local `.godot/` cache, which is ignored by Git.

### Controls

- **Desktop:** arrow keys move; **C** switches between overhead and perspective; **P** or **Escape** pauses/resumes.
- **Touch:** drag in the lower-left area to move, release to stop. Use the top-right camera and pause buttons. Touch behavior needs physical-device validation.
- The prototype is configured for landscape. Camera views use the same scene and character; their appearance at gameplay scale still requires comparison.

## Android

See [ANDROID_EXPORT.md](ANDROID_EXPORT.md) for the toolchain, debug-export steps and device-test checklist. Desktop editor execution does not require Android SDK tools. Export templates are only needed when exporting, and must match the installed editor version.

## Milestone status

- **Milestone 1: incomplete.** Project files and an Android export preset exist, but Godot execution and Android deployment have not been verified.
- **Milestone 2: incomplete.** Geometry, camera, controls and HUD code are present, but their actual appearance and behavior are unverified. User visual review and approval are required before completion.

The initial sandbox had no Godot editor, Android SDK, JDK, ADB or physical device; downloading the editor was blocked. GDScript was checked by a third-party parser/linter, **not** run in Godot. No camera-scale, rendering, input or Android performance claims have been validated.

The root design documents and screenshots remain untouched. Compare the prototype against `../CHARACTER_DESIGN.md`, `../ENVIRONMENT_DESIGN.md` and `../screenshots/stormblade-gameplay.png`. World dimensions, camera settings and animation are provisional. Materials currently use unshaded color and a simulated contact shadow rather than dynamic lighting or post-processing.
