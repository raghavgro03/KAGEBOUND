# Looking Glass · graphics study

![Wide shot of the shrine at sunset](preview.jpg)
This standalone Three.js scene explores a sunset palette for KAGEBOUND. It has its own renderer and camera and does not depend on the game engine.

Use Node 22.12+ and a WebGL 2 browser. From this folder run `npm ci` and `npm run dev`. Open the printed local URL. Run `npm run build` for the production bundle.

The opening shot widens over ten seconds. Replay restarts the camera while preserving wind and wave time. Pause freezes all three. Reduced-motion users start on the final frame.

- `main.js` builds the instanced shrine, shoreline and trees, toon ramp, wind shader and camera track.
- `atmosphere.js` builds the sky, distance fog, lights and planar reflection shader. Reflections require a second scene render. The shadow map assumes static casters. Refresh it when adding moving shadow casters.
