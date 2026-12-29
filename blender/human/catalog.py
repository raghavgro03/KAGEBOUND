"""Validate the generated cast and refresh the runtime manifest."""
from pathlib import Path
import json, struct, hashlib, ast

folder=Path('integration/cast')
manifest=folder/'forest_manifest.json'
doc=json.loads(manifest.read_text())
source=ast.parse(Path(__file__).with_name('forest.py').read_text())
heights=next({kw.arg:kw.value.value for kw in a.value.keywords} for a in ast.walk(source)
             if isinstance(a,ast.Assign) and getattr(a.targets[0],'id','')=='heights')
doc.update(version=4,body_height_m=heights)
roam_clips = ['RoamIdle','RoamWalk','RoamJog','RoamSprint']
doc['exploration']={'actors':['Ren','Aya','Goro','Sora','Yuki','Daichi','Hana','Akio'],
                    'loops':roam_clips,'dash':[f'RoamDash{i}' for i in range(8)],
                    'stance':'sheathed at left hip, independent arm swing'}
doc['adapter_motions'].update(Jog='Jog',Sprint='Sprint',Draw='Draw',Death='Fall',
    RollForward='Dash0',RollBack='Dash4',DodgeLeft='Dash6',DodgeRight='Dash2',Transform='Rise',Victory='Sheathe')
doc['adapter_motions']['*Ultimate']='Finish'
for entry in doc['assets']:
    data=Path(entry['destination']).read_bytes()
    record=json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    p=record['meshes'][0]['primitives'][0]
    accessor=record['accessors']
    assert len(record['skins'][0]['joints'])==57
    clips={a['name']:a for a in record['animations']}
    assert all(f'Dash{i}' in clips for i in range(8)) and 'Sprint' in clips
    if entry['name'] in doc['exploration']['actors']:
        assert all(key in clips for key in roam_clips+doc['exploration']['dash'])
    for key,clip in clips.items():
        length=max(accessor[s['input']]['max'][0] for s in clip['samplers'])
        doc['clips'].setdefault(key,{}).update(seconds=round(length,5),loop=key in ['Walk','Backstep','Idle','StrafeLeft','StrafeRight','Jog','Sprint']+roam_clips)
    entry.update(sha256=hashlib.sha256(data).hexdigest(),atlas_px=2048 if entry['lod']=='high' else 512,
                 vertices=accessor[p['attributes']['POSITION']]['count'],triangles=accessor[p['indices']]['count']//3,
                 source='blender/human/forest.py')
manifest.write_text(json.dumps(doc,indent=2)+'\n')
