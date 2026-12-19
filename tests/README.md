# Tabletop Club Custom Feature Tests

Automated GDScript regression tests covering the custom gameplay, physics, rendering, and selector UI changes on this branch:

- **Card Mesh & Texture Caching:** Rounded-corner `Card.gd` geometry/UV bounds and `ResourceManager` sharp shader material creation.
- **Auto-Shuffle on Fresh Load:** Preset vs. save-file path guard, distinct face-down deck classifier, and multiset-preserving randomization (`Game.gd`).
- **Room & Container Rules:** Tilted-basis flattening for face-up and face-down cards, and infinite vs. finite supply bowl classification (`Room.gd`).
- **Interactive Selectors:** Mounting and UV hit-testing for `RootSelector`, `HereToSlaySelector`, `HegemonySelector`, and `ArkNovaSelector` (`GameUI.gd`).

## Running the Tests

From the repository root, run with Godot 3.6 (or a Tabletop Club 0.1.5 executable):

```powershell
TabletopClub.exe --path game --script ..\tests\test_custom_features.gd
```

The script exits with code `0` when all checks pass and `1` on any failure.
