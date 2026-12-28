"""Create two cloth, lacquer and steel atlas resolutions for each costume."""

from pathlib import Path
import sys
import numpy as np
from PIL import Image

ROOT = Path(__file__).parent
# skin, eye, hair, indigo, linen, lacquer, bronze, steel, edge, cord, hide,
# midnight, silk, mask, hakama, brow
base = "c28a6c d8bfa2 191a23 26395a c7b897 263142 c4934c 8198aa eaf4ff b04d2c 50332a 101622 e69d29 594035 383443 271c19".split()
schemes = {
    "Ren": "26395a 263142 e69d29 383443",
    "Ronin": "443631 332e29 786345 332921",
    "Warden": "483b38 372832 c96032 30272b",
    "Sentry": "4b3531 31262a 953329 282125",
    "Aya": "206e72 23484d 8dd6ba 223c44",
    "Goro": "962d23 512028 cf4d21 412a28",
    "Sora": "466c50 253635 aeb878 3b4542",
    "Yuki": "a1bacf 536689 f4f6ff 415377",
    "Daichi": "805332 493633 dca146 372d28",
    "Hana": "a34569 58293f f29aab 46283c",
    "Akio": "d7c797 30385c f3c556 302938",
    "Kuroha": "27223a 161429 725486 24212a",
    "Suzu": "a74337 602328 db7642 381f2b",
    "Ibara": "425935 253521 96b24b 29352a",
    "Kagami": "bcd8e4 608091 b6fcff 597395",
    "Nuime": "6c2031 291a23 df4731 251622",
    "Sakuya": "773476 3a294d d899ef 392543",
    "Rengan": "654139 322728 f89c29 322c2e",
    "Shion": "503172 211538 b486de 362747",
}


def paint(name):
    palette = base.copy()
    for j, c in zip([3, 5, 12, 14], schemes[name].split()):
        palette[j] = c
    if name in ("Aya", "Shion", "Akio"):
        palette[2] = "dad6c7"
    size = 1024
    y, x = np.indices((size, size))
    tile = 4 * (3 - y // 256) + x // 256
    rng = np.random.default_rng(319)
    fiber = rng.normal(0, 1, x.shape)
    weave = np.sin(x * 1.61) * np.cos(y * 1.54)
    stripe = np.cos(0.22 * (x + y) + np.sin(y * 0.08))
    metal = np.isin(tile, [6, 7, 8])
    fabric = np.isin(tile, [3, 4, 9, 11, 12, 14])
    grain = np.where(
        metal,
        np.sin(x * 0.04 + np.sin(y * 0.025)) * 3 + fiber * 2,
        np.where(fabric, 7 * weave + 3 * fiber + 3 * stripe, 2 * fiber),
    )
    grain += np.where(tile == 2, 6 * np.sin(x * 0.87 + y * 0.06), 0)
    color = (
        np.array([list(bytes.fromhex(c)) for c in palette])[tile] + grain[:, :, None]
    )
    dy, dx = np.gradient(grain * 0.022)
    normal = np.stack((-dx, dy, np.ones_like(dx)), axis=-1)
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    rough = (
        np.where(metal, 64, np.where(tile == 5, 85, np.where(fabric, 202, 149))) + grain
    )
    metallic = np.where(metal, 241, 0)
    for key, data in dict(
        albedo=color,
        normal=127.5 * (normal + 1),
        roughness=rough,
        metallic=metallic,
        orm=np.stack((x * 0 + 255, rough, metallic), axis=2),
    ).items():
        if key != "albedo" and (ROOT / "maps" / "shared" / (key + "1024.png")).exists():
            continue
        im = Image.fromarray(np.clip(data, 0, 255).astype("uint8"))
        folder = ROOT / "maps" / (name if key == "albedo" else "shared")
        folder.mkdir(parents=True, exist_ok=True)
        for s in [1024, 512]:
            im.resize((s, s), Image.Resampling.LANCZOS).save(folder / f"{key}{s}.png")


if __name__ == "__main__":
    for name in sys.argv[1:] or schemes:
        paint(name)
