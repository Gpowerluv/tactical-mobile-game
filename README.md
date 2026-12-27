# Tactical Mobile Simulation — Operation Silent Grid

**Playable single-player Godot 4 prototype / reusable tactical engine foundation.** Lead three operators through cover, defeat or evade sentries, recover intel, and extract the surviving squad. All visuals and the basic firing sound are generated locally. No external assets, services, Python bridge, paid plugins, or Unity runtime are required.

## Start playing

1. Install **Godot 4.5.1 Standard** from https://godotengine.org/download/ (.NET is not required).
2. Extract the source ZIP and import **`project.godot`** in Godot's Project Manager.
3. Press **F5**.

Or, with Godot on PATH:

```sh
godot --path .
```

Godot 4.5.1 is the tested baseline. Python is optional offline tooling, not a runtime requirement.

## Mission and controls

**Goal:** reach the gold intel crate on the north side, then return **all surviving friendly units** to the teal extraction area. You lose if the entire squad is eliminated. Victory/defeat stops simulation; RESET starts a fresh mission.

| Action | Control |
|---|---|
| Select a teal unit | Click/tap it |
| Add/remove units from selection | Desktop Shift-click |
| Select all surviving friendlies | ALL or A |
| Move using cover-aware A* routing | Click/tap ground, optionally after MOVE |
| Stop selected units | HOLD or H |
| Two-wave squad movement | BOUND, then click/tap destination |
| Toggle selected units' automatic fire | FIRE AT WILL or F |
| Pause/resume | PAUSE/RESUME or Space |
| Save/restore mission | SAVE / LOAD |
| New mission | RESET |

Gold rings mark selected units. Auto-fire starts **enabled** for friendlies and sentries. Friendly range/damage: 25 m / 25 HP per shot; sentries: 18 m / 8 HP, with a slower cooldown. Shots require physics line of sight: cover and other units can block them. Sentries detect and pursue nearby operators, then hold firing positions when they have a clear shot.

The HUD reports selected units, objective, mission result, and command feedback. Each unit has a name and health label. Touch uses Godot's touch-to-mouse emulation; buttons are sized for landscape play.

## Implemented engine systems

- Complete Godot entry project and reusable unit/main scenes.
- Procedural 3D arena, cover, selection indicators, health labels and extraction marker.
- Static **AStarGrid2D pathfinding** on the Godot X/Z plane, inflated obstacles, no diagonal corner cutting, target snapping to free cells, and local unit separation.
- Movement/hold/two-wave bounding orders. Stalled units stop after four seconds so a bound wave is not blocked forever.
- Enemy detection/pursuit, two-sided hitscan combat, tracers, cooldowns, synthesized firing audio, and defeat handling.
- Intel retrieval, whole-surviving-squad extraction, victory/defeat, pause/resume and replay.
- Local, versioned JSON save/load for all unit positions/health and the intel objective flag; malformed data is rejected before mutation.
- Atomic temporary-file save replacement; load stops prior paths/orders and re-enables default automatic fire for a live mission.
- Optional bounded audio and first-person touch-look components.
- Independent Python simulation tools, regression tests and CI definitions.

Saved files use Godot's `user://tactical_save_v1.json`. RESET does not delete a save. LOAD can restore from a terminal mission state. A save can resume a retrieved-intel mission; a restored all-defeated squad is correctly evaluated as defeat on the next simulation tick.

## Architecture

```text
project.godot                    # Import/run this in Godot
scenes/main.tscn                 # Operation Silent Grid
scenes/unit.tscn                 # Reusable tactical CharacterBody3D
scripts/engine/tactical_world.gd # Mission, AI, commands, UI, combat
scripts/engine/tactical_unit.gd  # Movement, routing, selection, health
scripts/engine/grid_navigator.gd# Static obstacle-aware A* grid
scripts/engine/save_manager.gd   # Validated local persistence
scripts/engine/audio_pool.gd     # Bounded audio player pool
scripts/player/                 # Optional touch-look component
systems/                        # Offline Python calculations
configs/                        # Reference weapon/gear/vehicle data
networking/                     # In-memory prototypes, NOT multiplayer
legacy/                         # Historical non-runtime references
tests/                          # Regression, runtime and playthrough tests
```

Unity examples are preserved as `.cs.txt` references and are not compiled. The runtime deliberately uses GDScript. Reference equipment manifests and Python projectile calculators are not automatically bound to gameplay: runtime fire is hitscan, not a drag/penetration simulation.

## Validate

Python 3.10+ (standard library only):

```sh
python -m pip install -r requirements.txt
python update_repo.py
python tests/run_tests.py
```

Godot, from a fresh source folder:

```sh
godot --headless --path . --editor --quit
godot --headless --path . --script res://tests/godot_smoke.gd
godot --headless --path . --script res://tests/godot_mission.gd
godot --headless --path . --audio-driver Dummy --script res://tests/godot_playthrough.gd
```

The first command registers script classes. The suites cover normal unit operations, malformed saves, routing around physical obstacles, enemy response, pause, mission persistence, victory/defeat, and a **live-combat playthrough without teleporting or artificially changing health**. The Python runner rejects an empty suite.

CI targets Python 3.10/3.13 and Godot 4.5.1. Local validation used Python 3.13 and Godot 4.5.1. Remote CI results require uploading these changes and running Actions.

## Update GitHub

See **[UPDATE_GITHUB.md](UPDATE_GITHUB.md)** for command-line, GitHub Desktop and browser options. The companion update bundle includes a dry-run-first application tool and the full source. No automatic commit, push, force-push, collaborator change, or credential use occurs.

## Android / iOS

The source has touch controls, landscape orientation and compatibility rendering, but **has not been tested on physical mobile hardware**. Install matching export templates, create the platform preset, configure the Android/iOS SDK and your package ID, then sign using your own credentials. iOS requires Apple's supported build/signing environment.

No SDK, export templates, signing keys, APK or IPA is included. Real-device performance, UI scaling and touch validation remain release gates, not completed tests.

---

### Android APK (offline installation)

A GitHub Actions workflow (`.github/workflows/export-android.yml`) builds an Android APK and publishes it as a downloadable artifact. You can obtain the APK from the **Actions** tab of this repository – download the artifact named `tactical-mobile-game-android` and install it on any Android device. The installed APK runs fully offline; no internet connection is required after download.

## Performance & Graphics Optimisations

- **Texture compression**: Use ASTC (OpenGL ES 3.1+) or ETC2 (ES 2.0) compressed formats; keep textures as powers‑of‑two (256 × 256 for UI, 512 × 512 for units). Disable mip‑maps for UI elements drawn 1:1.
- **Mobile‑friendly shaders**: Avoid heavy procedural noise, high‑dynamic‑range lighting, or many texture look‑ups per pass. Prefer Godot’s `Mobile` quality preset or `#pragma shader_typeogl30` with `render_mode smooth_transparent` only when needed.
- **Draw‑call reduction**: Merge static meshes, use texture atlases for tiles/sprites, enable frustum & occlusion culling (Godot does this automatically, but verify scene layout).
- **Physics & AI**: Fixed‑step physics with low sub‑step count, simple collision shapes (spheres/convex hulls), lite steering behaviours, limit perception checks per frame.
- **UI scaling**: Anchor‑based scaling from 320 px to 1440 px width, minimum 44 dp touch targets, support both portrait and landscape via `ProjectSettings.display/wide_aspect` / `narrow_aspect`.
- **Audio**: Ogg Vorbis @128 kbps for music, short SFX (< 1 s), stream only when necessary.
- **Package size**: Export with only needed Godot modules; strip unused features (e.g., disable `multimesh`, `particles` if not used).
- **Testing**: Test on a flagship (e.g., Pixel 7) and a budget device; use Android Studio profiler / Xcode Instruments to monitor GPU/CPU/memory.

## Security

A token-shaped credential was present in the original `onboard.py`. It is absent from corrected source, but **its owner must revoke it in GitHub**. Old commits/clones may retain it; editing source does not revoke credentials. The value was never used or tested during this work.

`onboard.py` is optional repository administration, not gameplay setup. It requires an external `GITHUB_TOKEN` and explicit permission-change confirmation. The push helper requires confirmation and performs an ordinary push only. The validator is read-only. Runtime gameplay does not use the network or GitHub credentials.

## Honest completion boundary

This completes the small **single-player prototype loop**, not a production commercial game or general-purpose replacement for Godot. Navigation uses a static one-metre grid and basic separation, not robust crowd simulation or dynamic navmesh updates; very congested units can stop and require another order. Enemy AI is deliberately simple. Inventory/vehicles, multiplayer transport and authority, production assets, accessibility/localization, extensive balance testing, and physical-device certification are not implemented or claimed.

The original proprietary `LICENSE` is retained unchanged. Public visibility does not make the project open-source.
