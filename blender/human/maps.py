"""Create two cloth, lacquer and steel atlas resolutions for each costume."""

from pathlib import Path
import sys
from math import pi
import numpy as np
from PIL import Image

ROOT = Path(__file__).parent
# skin, eye, hair, indigo, linen, lacquer, bronze, steel, edge, cord, hide,
# midnight, silk, mask, hakama, brow
base = "c28a6c d8bfa2 191a23 26395a c7b897 263142 c4934c 8198aa eaf4ff b04d2c 50332a 101622 e69d29 594035 383443 271c19".split()
schemes = {
    "Ren": "182845 831c23 bd462c 252334",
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


def paint(name, shared=True):
    palette = base.copy()
    for j, c in zip([3, 5, 12, 14], schemes[name].split()):
        palette[j] = c
    if name in ("Aya", "Shion", "Akio"):
        palette[2] = "dad6c7"
    size = 2048
    y, x = np.indices((size, size))
    tile = 4 * (3 - y // 512) + x // 512
    rng = np.random.default_rng(319)
    fiber = rng.normal(0, 1, x.shape)
    weave = np.sin(x * 1.61) * np.cos(y * 1.54)
    metal = np.isin(tile, [6, 7, 8])
    fabric = np.isin(tile, [3, 4, 9, 11, 12, 14])
    # Warp-aligned damask, hand-rubbed lacquer and a directional polish.
    u = np.clip(((x % 512) / 512 - 0.02) / 0.96, 0, 1)
    v = np.clip((1 - (y % 512) / 512 - 0.02) / 0.96, 0, 1)
    border = np.minimum.reduce((u, 1 - u, v, 1 - v))
    scratches = np.maximum(0, np.sin(111 * u + 7 * v + np.sin(14 * v))) ** 28
    wear = np.exp(-border * 43) * np.clip(
        0.55 + 0.3 * np.sin(42 * u + 7 * v) + 0.22 * fiber, 0, 1
    )
    stripe = np.sin(138 * v + 3 * np.sin(19 * u))
    brocade = np.cos(52 * u) * np.cos(34 * v)
    grain = np.where(
        fabric, 4.5 * weave + 2 * fiber + 4 * brocade + 1.8 * stripe, 1.5 * fiber
    )
    grain += np.where(tile == 2, 8 * np.sin(x * 0.87 + y * 0.06), 0)
    grain += np.where(tile == 5, 2 * stripe + 7 * np.sin(pi * v) + 4 * scratches, 0)
    grain += np.where(metal, 6 * stripe + 8 * np.sin(v * 17) + 13 * scratches, 0)
    color = (
        np.array([list(bytes.fromhex(c)) for c in palette])[tile] + grain[:, :, None]
    )

    def tint(mask, rgb):
        color[:] += mask[:, :, None] * np.array(rgb)

    tint((tile == 5) * wear, [143, 107, 61])
    tint((tile == 10) * wear, [58, 34, 21])
    tint((tile == 7) * np.exp(-(((v - 0.8) / 0.076) ** 2)), [36, 38, 38])
    tint((tile == 8) * (0.61 + 0.38 * np.sin(pi * u)), [14, 12, 6])

    # Face tile in frontal projection. Define sockets, cheek flush and lower lip.
    def feature(x0, z, w, h):
        return np.exp(-(((abs(u - 0.5) - x0) / w) ** 2) - ((v - z) / h) ** 2) * (
            tile == 0
        )

    scar = np.exp(-((abs(u-.5)-.19+.14*(v-.55))/.007)**2)*np.exp(-((v-.53)/.12)**2)
    tint(scar*(tile==0)*(u>.5),[21,-20,-18])
    temper = np.maximum(0,np.cos(27*u+8*np.sin(v*6.28)))**18
    tint(temper*(tile==5),[14,7,4])
    tint(fabric*np.maximum(0,.25-v)*np.abs(fiber),[-28,-22,-14])
    tint(feature(0.15, 0.55, 0.10, 0.041), [-45, -32, -24])
    tint(feature(0.19, 0.402, 0.125, 0.067), [20, -5, -4])
    tint(feature(0.015, 0.48, 0.037, 0.11), [17, 15, 11])
    tint(feature(0.0, 0.277, 0.092, 0.022), [4, -38, -33])
    tint(feature(0.0, 0.181, 0.185, 0.062), [-15, -10, -9])
    height = grain * 0.009 + wear * 0.65 * (tile == 5) + 0.14 * brocade * fabric
    dy, dx = np.gradient(height)
    normal = np.stack((-dx, dy, np.ones_like(dx)), axis=-1)
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    rough = (
        np.where(metal, 73, np.where(tile == 5, 55, np.where(fabric, 185, 139))) + grain
    )
    rough += np.where(tile == 7, 14 * stripe - 28 * v, 0)
    rough += np.where(tile == 8, -28, 0) + wear * (tile == 5) * 74
    metallic = np.where(metal, 244, np.where(tile == 5, wear * 143, 0))
    for key, data in dict(
        albedo=color,
        normal=127.5 * (normal + 1),
        roughness=rough,
        metallic=metallic,
        orm=np.stack((x * 0 + 255, rough, metallic), axis=2),
    ).items():
        if not shared and key != "albedo":
            continue
        im = Image.fromarray(np.clip(data, 0, 255).astype("uint8"))
        folder = ROOT / "maps" / (name if key == "albedo" else "shared")
        folder.mkdir(parents=True, exist_ok=True)
        for s in [2048, 512]:
            im.resize((s, s), Image.Resampling.LANCZOS).save(folder / f"{key}{s}.png")


if __name__ == "__main__":
    for i, name in enumerate(sys.argv[1:] or schemes):
        paint(name, i == 0)
