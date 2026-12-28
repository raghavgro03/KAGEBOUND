"""Seed import settings before the first editor scan of a fresh forest model."""
from pathlib import Path
import sys

folder = Path(sys.argv[1]) if len(sys.argv)>1 else Path('assets/characters/forest')
for path in folder.glob('*.glb'):
    settings = path.with_suffix('.glb.import')
    if not settings.exists():
        settings.write_text('''[remap]

importer="scene"
type="PackedScene"

[params]

animation/fps=60
_subresources={
"nodes": {
"PATH:AnimationPlayer": {
"optimizer/enabled": false
}
}
}
gltf/embedded_image_handling=3
''')
