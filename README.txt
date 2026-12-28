KAGEBOUND   |   ECLIPSE TRIALS   |   0.5 prototype
Run ./Launch.sh with Godot 4.8. Enter starts or resumes. Esc pauses or exits.
Use WASD and mouse look. Left click for a three-hit sequence. Space dodges.
F parries before impact. Red is health, blue spirit, gold ultimate charge.
Q spends 40 spirit. R at full charge strikes within 9 m and heals 14 HP.

Switch during play with number keys while outside a swing or dodge.
1 Ren     Storm     Area strike
2 Aya     Tide      Strike and heal 12
3 Goro    Ember     Heavy damage
4 Sora    Wind      Knockback and spirit refund
5 Yuki    Frost     Interrupt and freeze
6 Daichi  Stone     Three seconds of protection
7 Hana    Bloom     Heal 20 and strike
8 Akio    Light     Gain extra ultimate charge

Use E near the elder in regions one and five, the gold charm on the
right side of the road, then the elder again. Errands last for the session.
Defeat both sentries to expose each boss. Keep going past the second gate
after victory. You can return along cleared sections before the next fight.
The original checkpoint file records the next region. Shion resets it.
G opens the concept collection. M shows the illustrated map.
Use arrows to browse and Esc to close. Art includes alternate designs.

The road is linear with narrow boundaries. Environments and foes are
stylized primitives. Heroes share a nine-bone model with procedural poses.
Rebuild the supplied wanderer.glb from the project directory with
blender -b --factory-startup --python champions.py
Keep ren.py as the source for the torso. Original GLBs are retained.

Automated checks (look for PASS in output)
./Launch.sh --headless --quit-after 90 -- --test
./Launch.sh --headless --quit-after 90 -- --campaign
./Launch.sh --headless --quit-after 90 -- --road
Campaign runs simulated inputs. Road uses forced kills to isolate travel.
On a graphical desktop run ./Launch.sh -- --capture for nine PNGs
in Godot user data. The game prints paths and FPS, then exits.

Cloud development
Use Godot 4.8 on PATH. From the repository root run ./check-game.sh
to test all four suites with temporary saves. Blender is optional.
Use ./Launch.sh on a graphical desktop. Use separate branches for
concurrent changes and review changes before merging shared files.

0.4 controls
Hold Shift to sprint. Scroll to zoom. C faces north and resets the camera.
F2 switches between native resolution with shadows and 72% 3D resolution
without shadows. The HUD stays at native resolution. Performance mode is
the default on Intel adapters. Pass --low to request it on other hardware.
F3 toggles sound. These settings last for the session.
./Launch.sh -- --benchmark runs a short village orbit test on a graphical
desktop. It freezes simulation and measures 60 frames after 12 warmup
frames. This measures rendering only. It does not write campaign progress.

0.5 integrated journey
Use ./Launch.sh from a clean checkout. Godot 4.8 imports models on first
launch. J at the title opens the new journey. Enter still opens the existing
road trials. Each mode has its own progress. The old checkpoint is retained.

Start in Hana Village. F9 loads your last open-world snapshot. F5 saves.
WASD walks, Shift runs, mouse turns, wheel zooms. Use 1–8 to change heroes
outside battle. E interacts. Dialogue choices and map travel take precedence
over switching. J opens your pack. C brews a tonic, H drinks it and I equips
Stormfang. M opens the map. Use a numbered bound shrine to fast travel.
F2 cycles visual quality. F3 mutes effects. Esc closes the map or returns
to the title. Save before exiting. The selected hero resets to Ren on entry.

Walk west to Bell Temple and turn north to the Forest of Lost Souls. Cross
the bridge beyond the shrine. E at Kuroha starts a duel. Clear the seals
in order. Only winning awards a seal. Left/right mouse attacks, F blocks
or parries, C counters, Space dodges, L toggles lock, Q casts and R spends
full charge. Esc retreats to the checkpoint. Use F5 after winning.
The standalone world/explore.tscn is still a separate developer sandbox.

Verification after godot --headless --import
./check-game.sh
./tests/world/verify.sh
godot --headless -s tests/combat/run.gd
godot --headless --fixed-fps 60 --quit-after 300 -- --journey-test
The integration test checks all seal transitions with automated combat inputs.
Graphical tests require a display.
godot --audio-driver Dummy -s tests/animations/validate.gd
godot --resolution 800x450 tests/graphics/demo.tscn -- --bench
./Launch.sh -- --journey-capture
The last command saves hana.png and duel.png under Godot user data.
