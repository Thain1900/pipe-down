# Pipe Down!

A 3D multiplayer game for up to eight players, made with Godot 4.4.1. Five orcs drive across the valley and crawl through the drains to reach Dripton. Three pigs defend the town with drones and disguises. The fastest team to raise all five flags wins.

![The active flag at Washhouse Row](outputs/Village.png)

## Playtest 0.16

Capture A and B in either order, then C and D, then E. Each flag needs 15 seconds. Progress saves every two seconds. Orcs return 15 seconds after elimination. Pigs move at double speed, even in disguise. Drone cooldowns are four seconds on the road and ten in town.

For controls, hosting and joining, see [How to play](outputs/How%20to%20play.txt). Use the same build on every PC. The Windows ZIP contains the executable, play guide and [credits](outputs/Credits.txt).

## Run from source

1. Clone the repository and open `work/game/project.godot` in Godot 4.4.1 Standard with Forward+ and Vulkan.
2. Let Godot finish importing the textures and sounds. The baked meshes and game assets are included.
3. Press **F5** and select **Play with Bots** or **Host LAN**.

## Check a checkout

Run these commands from the repository root with the Godot executable on PATH as `godot`.

```powershell
godot --headless --path work/game --import
godot --headless --path work/game -s rules.gd
godot --headless --path work/game -s courtyard_test.gd
godot --headless --path work/game -s copy_test.gd
godot --headless --path work/game -s perf_test.gd
godot --headless --path work/game -s verify.gd
```

`verify.gd` simulates both runs with bots. On Windows, `python work/nettown9.py` starts one local server and seven clients using the Godot console executable in `work/engine/`. Add `release` to test the exported executable instead.

## Check rendering performance

Run `godot --path work/game --resolution 1440x810 --audio-driver Dummy -s ../perf.gd` on the GPU. Compare the second pass with the same hardware and resolution. The benchmark measures the 3D scene and excludes network traffic, live bot decisions and the HUD. Add `-- --pictures` to capture the seven camera views in `work/`.

After regenerating character meshes, run `godot --headless --path work/game -s ../bake_lods.gd` with the Godot editor executable. This adds lighter index buffers for distant views while keeping the full meshes for close-ups.

## Build for Windows

Use the matching Godot 4.4.1 export templates. Place the official `windows_release_x86_64.exe` in `work/templates/` for the checked-in Windows Desktop preset. Alternatively, install the templates in Godot and clear the custom release template in the export dialog.

```powershell
New-Item -ItemType Directory -Force -Path work/build
godot --headless --path work/game --export-release "Windows Desktop" "../build/Pipe Down.exe"
Copy-Item -LiteralPath "work/build/Pipe Down.exe" -Destination "outputs/Pipe Down.exe"
python work/pack10.py
```

Run the export after the initial import. Packaging uses Python 3 and checks both archives. Distribute `outputs/Pipe Down Windows.zip` to players. The source ZIP includes the optional model and texture generation scripts and their instructions.

## Project layout

| Path | Contents |
| --- | --- |
| `work/game/match.gd` | Host simulation, round rules and bots |
| `work/game/main.gd` | Multiplayer, input and screen changes |
| `work/game/drip_*.gd` | Dripton buildings, movement and disguises |
| `work/game/scene.gd`, `work/game/hud.gd` | Rendering and player interface |
| `work/*.py`, `work/*.gd` | Asset generators, previews, multiplayer checks and packaging |

Keep game source, baked resources, import metadata and asset credits in Git. Build outputs, caches, local tools, credentials and older playtest snapshots stay on the development PC. When adding an authoring tool directly under `work/`, include it in the allowlist in `.gitignore`.
