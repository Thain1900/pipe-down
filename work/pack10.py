import pathlib,zipfile,re
root=pathlib.Path('work/game')
out=pathlib.Path('outputs')
for name in ['Windows','Source']:
 dest=out/('Pipe Down '+name+'.zip')
 with zipfile.ZipFile(dest,'w',zipfile.ZIP_DEFLATED,compresslevel=2) as z:
  for file in ['How to play.txt','Credits.txt']:
   z.write(out/file,file)
  if name=='Windows':z.write(out/'Pipe Down.exe','Pipe Down.exe')
  else:
   for p in root.rglob('*'):
    rel=p.relative_to(root)
    if not p.is_file() or '.godot' in rel.parts:continue
    if p.name=='export_presets.cfg':
     s=re.sub('custom_template/release=.*','custom_template/release=""',p.read_text(encoding='utf-8-sig'))
     z.writestr(p.name,s)
    else:z.write(p,str(rel))
   for src in ['tailor.py','detail.py','bake.gd','portrait.gd','meshcount.gd','outfit.py','bake_uniform.gd','asphalt.py','forest.py','truck.py','showcase.gd','landscape.gd','tyre_sounds.py','quad.py','bake_map.gd','airframes.gd','flightbench.gd','culvert_preview.gd']:
    z.write('work/'+src,'authoring/'+src)
   for src in ['kestrel.py','mechanics13.py','yard.py','yard_signs.py','yard_view.gd','perf.gd','bake_lods.gd']:
    z.write('work/'+src,'authoring/'+src)
   z.writestr('Development.md' ,'''# PIPE DOWN! 0.16

Import project.godot into Godot 4.4.1 Standard. Use Forward+ with Vulkan.
Let the material textures finish importing before pressing F5.
Install the matching export templates for Windows and select the Windows Desktop preset.
Choose the destination folder when exporting. The .exe embeds all game data.

- debug_tools.gd manages local retry points and restores the original simulation, including AI navigation and the random generator state. Debug controls never enter the RPC command stream. debug_test.gd checks both rounds and all districts, plus LAN restrictions.
- main.gd handles ENet, synchronization, inputs, UI navigation and sound.
- front.gd and keyplate.gd render the menu system using weather.gdshader, ink.gdshader, the existing key art, material scans and the spinning Midge scene.
- culvert.gd renders the active bore and animates the prone rig. The other enclosed lanes are simulated separately.
- village_test.gd exercises foot saves, car requests, movement and collision of all disguises. culvert_test.gd checks both teams and samples clearance across the crawl cycle.
- Run village_test.gd, rules.gd and debug_test.gd with Godot --headless --path work/game --script res://village_test.gd or the corresponding test script.
- drip_city.gd assembles matching visual and collision data with drip_build.gd, drip_decor.gd, drip_land.gd and drip_render.gd. drip_data.gd contains district and address data.
- match.gd runs the authoritative simulation, map layout and bot decisions.
- models.gd assembles the characters, guns, cars, prop copies and drones.
- kestrel.py builds the rifle, moving parts and truck station with the existing truck.py mesh library. Run python work/kestrel.py and then Godot --headless --path work/game -s kestrel.gd to rebake them. The meshes are included in vehicle/. Run python work/mechanics13.py for the magazine effects. Use -- --screens --optics to capture the first-person sights and reload.
- cast/ holds the baked ArrayMesh resources and 2048 x 2048 texture packs.
- cast.gdshader uses vertex colors and local surface detail on the characters.

## Flight and scenery

- courtyards.gd places ten kinds of scenery around Dripton. The shared meshes and lettering in courts/ are ready for play. The shader uses the same surface maps as the village. To rebuild, follow the work/game layout below, install Pillow and NumPy on Windows, then run python work/yard.py, python work/yard_signs.py and godot --headless --path work/game -s yard_bake.gd in sequence. Use godot --path work/game --resolution 1440x810 -s ../yard_view.gd for the gallery. Check work/yard_bake for captures.

- flight.gd handles the assisted FPV controls, banking, drift and collision sweeps.
- contact.gd combines live movers, landscape volumes, foliage and the static geometry from map_volumes.res. Run Godot with --headless --path work/game -s ../bake_map.gd after changing solid scenery. The script reads geometry before the batching stage.
- receiver.gdshader applies FPV video effects. mine_display.gd draws only exposed local mines.
- quad/ contains the baked drone, articulated propellers and materials. Run python work/quad.py then Godot with --headless --path work/game -s quad.gd to rebuild. The authoring tool uses the truck.py mesh helpers and Arial Bold for the painted label on Windows. Run --editor --import afterwards to import new WAVs. The new audio loops are original synthesized motor and wind effects.
- For the still gallery, run the game in Godot with --resolution 1600x1000 -s ../airframes.gd. Copy the resulting micro.png into art/midge.png to update the launch card. flightbench.gd is an optional rendering benchmark using the same scene.

## Character authoring (optional)

All baked resources ship with this project. No Python dependencies are needed to play or run it in Godot. For mesh regeneration, place this extracted project in work/game, copy the authoring scripts into work/, then run from the folder containing work/. These scripts were built with Python 3.11, numpy, scipy, scikit-image, fast-simplification and trimesh. They use the work/atelier folder for intermediate geometry. To rebuild the face from changed sculpt functions, start in a fresh workspace without the cached .npz files. To replace texture packs, bake them into a fresh cast directory. The bake step skips existing textures.

    python work/tailor.py
    python work/detail.py
    godot --headless --path work/game -s ../bake.gd

The legacy tailor pass also builds the old clothing. Always run the uniform pass below after it to restore the current gear. outfit.py uses the mesh helpers from tailor.py and bakes into separate work/uniforms staging files. No heads are written by the uniform pass.

    python work/outfit.py
    godot --headless --path work/game -s ../bake_uniform.gd
    godot --headless --path work/game -s ../bake_lods.gd

The last step builds distance-dependent index buffers for the uniforms and heads using the Godot editor executable. Benchmark rendering with godot --path work/game --resolution 1440x810 --audio-driver Dummy -s ../perf.gd. The second pass uses warmed shaders and resources.

To regenerate the vehicle and road assets, install Pillow in the same environment. Run the following from the parent of work/. Only do this if changing those assets.

    python work/truck.py
    godot --headless --path work/game -s truck.gd
    python work/forest.py
    python work/asphalt.py
    godot --headless --path work/game --editor --import

For the in-engine v0.4 gallery including the vehicles, from the project folder run Godot at 1600x1000 with -s ../showcase.gd. The posed images are saved one folder up.

For the current road and vehicle scenes, use -s ../landscape.gd at 1600x1000. This includes a simulated puddle crossing and saves the captures to the parent of the game project. The old 0.4 gallery uses positions from that version. Regenerate the three road effect WAV files with python work/tyre_sounds.py from above work/.

- valley.gd defines the route, junctions, buildings, hazards and tree placement.
- handling.gd runs the four-contact vehicle model. tyres.gd renders grit and spray.
- valley_test.gd and traction_test.gd check road connectivity and driving dynamics.

The portrait and mesh count utilities are optional developer previews. For a character portrait, open the game folder and run Godot with -s ../portrait.gd at 1728x1080. The scripts assume the same work/game layout.

- scene.gd builds the village, renders the views and handles effects.
- wet.gdshader samples the reflected scene.
- hud.gd draws the match interface.
- rules.gd runs core rules checks and verify.gd simulates a complete bot match.
- journey.gd checks road length, travel time, all seats, automatic braking and forward spawns.

From this folder with Godot on PATH, run the following commands.

    godot --headless -s mixer_test.gd
    godot --headless -s lobby_test.gd
    godot --headless -s rules.gd
    godot --headless -s jump_test.gd
    godot --headless -s copy_test.gd
    godot --headless -s courtyard_test.gd
    godot --headless -s perf_test.gd
    godot --headless -s convoy.gd
    godot --headless -s traction_test.gd
    godot --headless -s valley_test.gd
    godot --headless -s culvert_test.gd
    godot --headless -s village_test.gd
    godot --headless -s debug_test.gd
    godot --headless -s air_test.gd
    godot --headless -s woodland_test.gd
    godot --headless -s journey.gd
    godot --headless -s verify.gd

The --screens argument following the Godot -- separator runs an automated camera test
and writes preview PNGs to the parent of this project. The --server-test and --client-test
arguments use UDP 27481 for a smoke test with one server and seven clients on localhost. The test checks moving exits and deliberately disconnects the last player to exercise bot takeover and roster updates.
Add --town-test on both server and clients to check disguise replication and the three flag stages (A + B, C + D, E). For normal matches launch without arguments. Only use with trusted LAN players.
''')
 with zipfile.ZipFile(dest) as z:
  assert z.testzip() is None
  print(dest,len(z.namelist()),dest.stat().st_size)


