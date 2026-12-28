# Layout survey at 5674d39c50ee22dfb5a5498be36fe8f0aae7516c

All distances are meters. Y is up and north is −Z. See tests/world/layout.json for
the original tile and marker transforms and SHA-256 of the ordered collider
transforms, sizes and ridge faces. The survey runs before resident scheduling.

- Grid centers and IDs follow INTEGRATION.md. Player starts at (0,.2,6).
  Crossroads are local (0,0,0). The 5 m roads reach ±40. The floor spans
  Z −40 to −22 and −16 to +40. The river crossing at Z −19 is 6 m wide,
  with rails at X ±3 and bank barriers centered at X ±21.5. The perimeter
  walls are 1 m thick at global ±120. Ridge collision covers |X| 9–33, Z 25–37.
- Navigation uses static bodies only, radius .5, height 1.75, climb .25.
  Links span the 38–42 m seam at Y .5. Stream thresholds are 72/82 m.
  Hana → west to Bell → north to Forest. From center go north to the right
  post (3,0,−11), cross to the boss (0,0,−31). Return at (0,.25,−9).
  Herb (9,0,2), ronin (−4,0,−26), Forest cave (17,0,17), Bell and Citadel
  vaults (−10,0,20). NPC homes, other caches and enemy points are in the fixture.
- Campaign road in world.gd and dev/testing d9aaaf7b uses eight roots at
  Z −41.76 × stage and land offset +41.76 × active stage. Floor center
  (0,−.21,−9.8), size (140,.4,41.76). Hero (0,0,7), X ±3.85, Z −30.88
  to 10.88, enemies (−1,0,0), (2,0,−10), (0,0,−22), X ±4, Z −29 to 10.
  Gates Z −6 and −25, posts X ±4.7. Resident (−3,0,6), token (3,1,−14)
  in stages 0 and 4. These use scripted proximity and clamps, no nav bake.
