# Forest asset provenance

## Human mesh

The source is MakeHuman hm08, downloaded from [makehumancommunity/makehuman, makehuman/data/3dobjs/base.obj](https://raw.githubusercontent.com/makehumancommunity/makehuman/master/makehuman/data/3dobjs/base.obj). The checked-in copy is hm08.obj. SHA-256 is `8e761e6624b8f54536409135d1636da63b32486a90d4897f84e121d144f6fb4c`. Its own header records the September 2020 [CC0 1.0 dedication](https://creativecommons.org/publicdomain/zero/1.0/) by Data Collection AB, Joel Palmius and Jonas Hauquier. It permits modification, commercial use and redistribution of source and derivatives. The original header is preserved. No MakeHuman program code is included.

The Blender builder reads the body, eye topology, UVs and joint landmarks. Helper geometry is excluded from the export. Clothing is tailored by displacing the surface, then drafting separate curved and pleated panels. Hair, straps, lacing, sword, skin assignments, animation curves, rig and texture maps were authored for KAGEBOUND in this workspace. The project may distribute these additions with its source and builds. This grants no rights to unrelated repository art. The palette and silhouettes reference project sheets 03, 09 and 14. No concept image pixels, third-party game assets or external animation recordings are embedded.

## Motion register

No redistributable sword motion capture with a documented license was present in the supplied materials. Source for all clips is the original hand-keyed motion.py plus an analytical two-link solve. IDs are Idle, Walk, Backstep, StrafeLeft, StrafeRight, Cut1, Cut2, Cut3, Parry, Dodge, Hit and Recovery. There are no external recording IDs or performers.

To replace a clip, first record the provider, source URL, take ID, license, attribution, redistribution terms for the baked action and whether raw redistribution is allowed. Keep restricted raw takes outside the repository. Normalize a legal take to meters and match the reference stance, using the anatomical joint landmarks for offsets. Convert source global rotations into the target bind frames. Remove horizontal root travel, preserving foot stance intervals and hip displacement. Sample the dominant grip and blade direction, solve the second wrist 123 mm down the grip, then bake at 60 Hz under the same action ID. Retain the gameplay timing contract and rerun the contact, orientation, cue and interrupted-blend tests before replacing both GLBs.
