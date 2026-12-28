import * as T from "three";
import { atmosphere } from "./atmosphere.js";
const renderer = new T.WebGLRenderer({ antialias: true });
renderer.shadowMap.enabled = true;
// Only static structures cast shadows.
renderer.shadowMap.autoUpdate = false;
renderer.shadowMap.needsUpdate = true;
renderer.shadowMap.type = T.PCFSoftShadowMap;
renderer.toneMapping = T.ACESFilmicToneMapping;
renderer.toneMappingExposure = 0.88;
document.body.prepend(renderer.domElement);
const scene = new T.Scene(),
  camera = new T.PerspectiveCamera(45, 1, 0.1, 400);
const time = { value: 0 };
atmosphere(scene, time);
let seed = 141;
function random() {
  seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
  return seed / 4294967296;
}

// Batch repeated geometry, retaining per-instance pigment and transform.
const cube = new T.BoxGeometry(),
  round = new T.CylinderGeometry(0.5, 0.5, 1, 16),
  rock = new T.DodecahedronGeometry(0.5),
  pine = new T.ConeGeometry(0.5, 1, 7);
const gradient = new T.DataTexture(
  new Uint8Array([54, 102, 185, 245]),
  4,
  1,
  T.RedFormat,
);
gradient.needsUpdate = true;
const ink = new T.MeshToonMaterial({ gradientMap: gradient });
const glow = new T.MeshBasicMaterial({ color: new T.Color(6, 1.8, 0.35) });
const batches = new Map();
function add(shape, x, y, z, w, h, d, color, rz = 0, ry = 0) {
  const key = color === null ? glow : shape;
  if (!batches.has(key)) batches.set(key, []);
  const matrix = new T.Matrix4()
    .makeRotationFromEuler(new T.Euler(0, ry, rz))
    .scale(new T.Vector3(w, h, d))
    .setPosition(x, y, z);
  batches.get(key).push({ matrix, color });
}
const box = (...args) => add(cube, ...args),
  post = (...args) => add(round, ...args);
const black = 0x241c2b,
  red = 0xb32c18,
  brass = 0xeea543,
  timber = 0x532a26;
// Curved tiled cap with a gilt lip, overlapping courses and raised end pieces.
function roof(x, y, z, width, depth) {
  for (let i = -10; i <= 10; i++) {
    const u = i / 10,
      X = x + (u * width) / 2,
      Y = y + 0.48 * u ** 4,
      angle = Math.atan((3.84 * u ** 3) / width);
    box(X, Y, z, width / 18, 0.22, depth, black, angle);
    box(X, Y - 0.12, z, width / 18, 0.047, depth + 0.03, brass, angle);
    box(X, Y + 0.14, z, width / 20, 0.12, depth + 0.07, 0x363042, angle);
    if (Math.abs(i) === 10)
      box(X, Y + 0.24, z, 0.15, 0.38, depth + 0.1, black, angle);
  }
}
function gate(x, z) {
  for (const s of [-1, 1]) {
    const X = x + s * 3;
    post(X, 3.5, z, 0.64, 7, 0.64, red);
    post(X, 0.59, z, 0.77, 1.36, 0.77, black);
    for (const y of [0.16, 1.25, 5.04, 6.48])
      post(X, y, z, 0.81, 0.09, 0.81, brass);
    box(X, 6.68, z, 1.1, 0.22, 0.94, black);
    for (const t of [-1, 1])
      box(X + t * 0.39, 6.35, z, 0.17, 1.1, 0.32, red, -t * 0.8);
  }
  box(x, 5.35, z, 8.55, 0.37, 0.48, red);
  box(x, 6.22, z, 0.48, 1.48, 0.46, red);
  box(x, 6.98, z, 9.42, 0.38, 0.79, red);
  roof(x, 7.36, z, 10.4, 1.33);
  box(x, 6.12, z + 0.32, 0.94, 1.55, 0.18, brass);
  box(x, 6.12, z + 0.43, 0.81, 1.43, 0.09, black);
  box(x, 6.12, z + 0.5, 0.4, 0.4, 0.05, brass, 0.785);
  for (let i = -24; i <= 24; i++) {
    const u = i / 24,
      Y = 4.48 + 0.53 * u * u;
    box(x + u * 3, Y, z + 0.34, 0.145, 0.079, 0.08, brass, 0.34 * u);
    if (i % 5 === 0)
      for (let j = 0; j < 3; j++)
        box(
          x + u * 3 + 0.07 * (j % 2),
          Y - 0.15 - j * 0.14,
          z + 0.34,
          0.14,
          0.22,
          0.036,
          0xffedd3,
          j % 2 ? 0.4 : -0.4,
        );
  }
}
gate(-1, -6);
for (let level = 0; level < 5; level++) {
  const w = 8 - level * 0.94,
    y = 4 + level * 2.6;
  box(-20, y, -34, w * 0.7, 2.9, w * 0.7, timber);
  for (let i = -3; i <= 3; i++)
    box(-18 + i * w * 0.09, y, -34 + w * 0.36, w * 0.054, 0.95, 0.05, null);
  for (let j = 0; j < 6; j++)
    roof(-20, y + 1 + j * 0.19, -34, w * (1 - j * 0.095), w * (1 - j * 0.095));
}
post(-20, 18, -34, 0.2, 6, 0.2, black);
for (let j = 0; j < 7; j++)
  post(-20, 18 + j * 0.32, -34, 1 - j * 0.1, 0.12, 1 - j * 0.1, brass);
for (let row = 0; row < 4; row++)
  for (let i = -16; i <= 16; i++) {
    const z = -32 - row * 17 + random() * 6,
      x = i * 6;
    const height =
      (5 + row * 6 + random() * 13) *
      (0.39 + 0.61 * Math.min(1, Math.abs(x + 3) / 26));
    add(
      rock,
      x,
      -2,
      z,
      17 + random() * 11,
      height * 2,
      19,
      0x403750,
      random() * 0.42,
      random() * 4,
    );
  }
for (let i = 0; i < 170; i++) {
  const s = random() < 0.5 ? -1 : 1,
    x = s * (12 + random() * 35),
    z = -25 + random() * 22,
    y = random() * 3;
  add(rock, x, 0, z, 8, y * 2 + 1, 7, 0x383045, random() * 0.5);
  const h = random() * 6 + 2;
  post(x, y + h * 0.38, z, 0.24, h, 0.24, black);
  for (let j = 0; j < 5; j++)
    add(
      pine,
      x,
      y + h * (0.4 + j * 0.14),
      z,
      h * (0.6 - j * 0.095),
      h * 0.31,
      h * (0.6 - j * 0.095),
      0x123032,
      0.06,
      random(),
    );
  // Offset branch tips interrupt the straight cone silhouette.
  for (let j = 0; j < 19; j++) {
    const a = j * 2.4 + i,
      t = j / 19,
      r = h * (0.24 - 0.18 * t);
    add(
      pine,
      x + Math.cos(a) * r,
      y + h * (0.31 + 0.62 * t),
      z + Math.sin(a) * r,
      r * 1.1,
      r * 0.87,
      r * 1.1,
      0x1b3837,
      0.45,
      a,
    );
  }
}
// Staggered planks, nail heads and stone lanterns
for (let i = 0; i < 49; i++) {
  const z = 17 - i * 0.56;
  box(
    -1,
    0.4,
    z,
    3.5 + random() * 0.11,
    0.24,
    0.54,
    new T.Color(timber).multiplyScalar(0.6 + random() * 0.8),
    0,
    (random() - 0.5) * 0.012,
  );
  for (const s of [-1, 1])
    post(-1 + s * 1.46, 0.52, z, 0.058, 0.017, 0.058, black);
}
const canvas = document.createElement("canvas");
canvas.width = canvas.height = 128;
const ctx = canvas.getContext("2d"),
  halo = ctx.createRadialGradient(64, 64, 0, 64, 64, 64);
halo.addColorStop(0, "#ffbd6e");
halo.addColorStop(0.24, "#ff652855");
halo.addColorStop(1, "#ff380000");
ctx.fillStyle = halo;
ctx.fillRect(0, 0, 128, 128);
const ember = new T.SpriteMaterial({
  map: new T.CanvasTexture(canvas),
  blending: T.AdditiveBlending,
  depthWrite: false,
});
for (const z of [-8, -2, 4, 10, 16])
  for (const s of [-1, 1]) {
    const x = -1 + 1.74 * s;
    post(x, 0.69, z, 0.34, 1.53, 0.34, black);
    box(x, 1.41, z, 0.64, 0.13, 0.64, black);
    box(x, 1.78, z, 0.43, 0.65, 0.43, null);
    for (const a of [-0.23, 0.23])
      for (const b of [-0.23, 0.23])
        box(x + a, 1.78, z + b, 0.05, 0.69, 0.05, timber);
    for (let j = 0; j < 4; j++)
      box(x, 2.13 + 0.077 * j, z, 0.8 - j * 0.16, 0.084, 0.8 - j * 0.16, black);
    post(x, 2.47, z, 0.094, 0.19, 0.094, brass);
    const sprite = new T.Sprite(ember);
    sprite.position.set(x, 1.78, z + 0.27);
    sprite.scale.setScalar(3);
    scene.add(sprite);
    if (z === 4 || z === 10) {
      const light = new T.PointLight(0xff7023, 6, 4);
      light.position.set(x - s * 0.3, 1.53, z);
      scene.add(light);
    }
  }
// World-space gusts propagate across clumps. Height weights pin each root.
const blades = [],
  colors = [];
for (let i = 0; i < 58; i++) {
  const s = i % 2 ? 1 : -1,
    x = -1 + s * (2.55 + random() * 7),
    z = 5 + random() * 12;
  add(rock, x, -0.13, z, 2.6, 1.13, 2.5, 0x383040, random() * 0.32, random());
  for (let j = 0; j < 130; j++) {
    const X = x + random() * 1.8 - 0.9,
      Z = z + random() * 1.8 - 0.9,
      h = 0.32 + random() ** 2 * 1.28,
      l = random() * 0.55 - 0.275;
    const color = new T.Color(h > 1.32 ? 0xffdfaa : 0xcf792a).multiplyScalar(
      0.35 + random() * 0.8,
    );
    blades.push(X - 0.026, 0.18, Z, X + 0.026, 0.18, Z, X + l, h + 0.18, Z);
    colors.push(0.05, 0.023, 0.03, 0.05, 0.023, 0.03, ...color.toArray());
  }
}
const grass = new T.BufferGeometry();
grass.setAttribute("position", new T.Float32BufferAttribute(blades, 3));
grass.setAttribute("color", new T.Float32BufferAttribute(colors, 3));
scene.add(
  new T.Mesh(
    grass,
    new T.ShaderMaterial({
      side: T.DoubleSide,
      vertexColors: true,
      uniforms: { time },
      vertexShader: `uniform float time; varying vec3 pigment;
void main(){
 vec3 p=position;
 float gust=sin(p.x*.82+p.z*.54-time*2.)+.43*sin(p.z*2.2-time*3.8+p.x);
 p.x+=pow(max(0.,p.y-.18),2.)*(.135+.098*gust);
 pigment=color*(1.+.18*gust);
 gl_Position=projectionMatrix*viewMatrix*vec4(p,1.);
}`,
      fragmentShader: `varying vec3 pigment;
void main(){
 gl_FragColor=vec4(pigment,1.);
 #include <tonemapping_fragment>
 #include <colorspace_fragment>
}`,
    }),
  ),
);
for (const [key, items] of batches) {
  const mesh = new T.InstancedMesh(
    key === glow ? cube : key,
    key === glow ? glow : ink,
    items.length,
  );
  items.forEach(({ matrix, color }, i) => {
    mesh.setMatrixAt(i, matrix);
    if (color !== null) mesh.setColorAt(i, new T.Color(color));
  });
  mesh.castShadow = mesh.receiveShadow = key !== glow;
  scene.add(mesh);
}
let dirty = true;
function resize() {
  dirty = true;
  camera.aspect = innerWidth / innerHeight;
  renderer.setPixelRatio(Math.min(devicePixelRatio, 1.5));
  renderer.setSize(innerWidth, innerHeight);
  camera.updateProjectionMatrix();
}
resize();
window.addEventListener("resize", resize);
const reduced = matchMedia("(prefers-reduced-motion: reduce)").matches;
let paused = reduced,
  shot = reduced ? 10 : 0,
  last = performance.now();
const motion = document.querySelector("#motion");
function setPaused(value) {
  paused = value;
  motion.textContent = paused ? "Resume" : "Pause";
}
setPaused(paused);
motion.onclick = () => setPaused(!paused);
document.querySelector("#replay").onclick = () => {
  shot = 0;
  setPaused(false);
};
function frame(now) {
  if (paused && !dirty) return;
  dirty = false;
  const dt = Math.min(0.1, (now - last) / 1000);
  last = now;
  if (!paused) {
    time.value += dt;
    shot += dt;
  }
  const t = T.MathUtils.smootherstep(shot, 0, 10);
  const narrow = Math.max(0, 1.25 - camera.aspect);
  camera.position.set(-0.9 + t * 2, 2.08 + t * 1.15, 6.6 + 9 * t + 9 * narrow);
  camera.fov = 43 + t * 5;
  camera.updateProjectionMatrix();
  camera.lookAt(-1 + (1.9 - narrow * 2) * t, 3.7 - t * 0.62, -6);
  renderer.render(scene, camera);
}
renderer.setAnimationLoop(frame);
