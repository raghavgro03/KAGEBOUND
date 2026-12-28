KAGEBOUND   |   ECLIPSE TRIALS   |   0.4 prototype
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

The road is linear with narrow boundaries. Samurai are skinned meshes built
at run time by samurai.gd (16-bone rig, keyframed procedural animation).
Sky, terrain, grass, trees and weather come from scenery.gd. Buildings are
still simple shapes. wanderer.glb, champions.py and ren.py are no longer
loaded by the game and are kept for reference.

The project uses the Forward+ renderer. If it runs poorly, try F2, or start
with ./Launch.sh --rendering-method gl_compatibility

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

Android
Touch controls appear on phones (or pass --touch on desktop to preview).
Left side of the screen moves, push past the ring to sprint. Drag the right
side to look around. To rebuild, install the Godot 4.8 Android export
templates and Android SDK, then export the "Android" preset.
