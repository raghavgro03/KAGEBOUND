"""Run from repository root with blender -b -P blender/forge.py -- Ren"""
import bpy, sys, os, math, random
from math import sin, cos, pi, radians
from mathutils import Vector

def build(name, low=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(72)
    scene=bpy.context.scene
    # coat, lining, silk, hair, gem, height, breadth, train length
    coat,lining,silk,hair,gem,H,W,L=profiles[name]
    boss=name in list(profiles)[8:]
    gold,ink,ivory='dca458','201e2e','ffebc6'
    skin='bf7652' if name in ('Goro','Daichi','Rengan') else 'f2b88e' if not boss else 'd7bbba'
    bones={}
    verts=[]; faces=[]; mats={}; colors=[]; weights=[]; uvs=[]
    def joint(b,p,x,y,z):
        bones[b]=(p,(x,y,z))
    def tube(b,c,path,n=12,axis=2):
        # Each section contains centre xyz and two radii. Duplicate seam UVs per loop.
        n=max(4,n//2) if low else n
        if c not in mats:
            m=bpy.data.materials.new(c)
            m.diffuse_color=tuple((int(c[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
            m.metallic=.68 if c==gold else .4 if c==gem else .03
            m.roughness=.28 if c in (gold,gem) else .66
            mats[c]=m
        start=len(verts)
        def face(f,uv):
            faces.append(f);colors.append(list(mats).index(c));uvs.extend(uv)
        for i,(x,y,z,w,d) in enumerate(path):
            for j in range(n):
                a=j*2*pi/n
                v=[0,0,0];v[(axis+1)%3]=w*cos(a);v[(axis+2)%3]=d*sin(a)
                verts.append((x+v[0],y+v[1],z+v[2]))
                weights.append(b[i] if isinstance(b,list) else b)
                if i:
                    k=start+i*n+j;l=start+i*n+(j+1)%n
                    face((k-n,l-n,l,k),[(u/n,t/(len(path)-1)) for u,t in ((j,i-1),(j+1,i-1),(j+1,i),(j,i))])
        for row,order in ((0,reversed(range(n))),(len(path)-1,range(n))):
            ids=list(order)
            face([start+row*n+j for j in ids],[(.5+.5*cos(2*pi*j/n),.5+.5*sin(2*pi*j/n)) for j in ids])
    def oval(b,c,x,y,z,w,d,h):
        tube(b,c,[(x,y,z+h*sin(a),w*cos(a),d*cos(a)) for a in [-1.53,-1,-.5,0,.5,1,1.53]])
    def band(b,c,x,z,w,d,h,y=0):
        tube(b,c,[(x,y,z-h/2,w,d),(x,y,z+h/2,w,d)])
    def cord(b,c,A,B,r,t=None):
        ax=max(range(3),key=lambda i:abs(A[i]-B[i]))
        parts=[(*A,r,r),(*B,t if t!=None else r,t if t!=None else r)]
        tube(b,c,sorted(parts,key=lambda p:p[ax]),8,ax)
    joint('Root',None,0,0,0)
    joint('Hips','Root',0,0,.9)
    joint('Chest','Hips',0,0,1.04)
    joint('Head','Chest',0,0,1.49)
    joint('Eyes','Head',0,-.1,1.637)
    joint('Brow','Head',0,-.1,1.67)
    joint('Hair','Head',0,.09,1.73)
    joint('Silk','Chest',0,.09,1.44)
    joint('Mantle','Chest',0,.08,1.34)
    joint('Weapon','Hand.R',-.39,-.15,.87)
    tube(['Hips','Hips',{'Hips':.55,'Chest':.45},'Chest','Chest','Chest'],coat,
         [(0,0,z,w,d) for z,w,d in [(.82,.2,.14),(.94,.17,.12),(1.04,.157,.116),(1.26,.214,.145),(1.38,.24,.126),(1.46,.09,.08)]],20)
    band('Chest',skin,0,1.48,.068,.064,.2)
    for s in [-1,1]:
        for i,c in enumerate([lining,ivory,gold]):
            cord('Chest',c,(s*(.112-i*.013),-.065,1.444),(-s*(.13+i*.014),-.138,1.066),[.042,.018,.006][i])
    for i,c in enumerate([gold,ink,lining,silk,ink,gold]):
        band('Hips',c,0,.944+i*.022,.19,.141,.024)
    for i in range(13):
        a=(i-6)*.21
        oval('Hips',gold,.19*sin(a),-.142*cos(a),1,.008,.008,.009)
    oval('Hips',gold,0,-.15,1,.045,.018,.045)
    oval('Hips',gem,0,-.167,1,.026,.009,.026)
    for s in (-1,1):
        for i,c in enumerate((lining,ivory,gold)):
            cord('Chest',c,(s*(.128-i*.019),-.135,1.418),(-s*(.092+i*.018),-.155,1.07),(.034,.015,.005)[i])
        for i in range(4):
            z=1.095+i*.054
            oval('Chest',coat,s*.119,-.115,z,.068,.026,.036)
            oval('Chest',gold,s*.135,-.14,z,.007,.007,.007)
        for i in range(1 if name=='Ren' else 3):
            x=s*(.048+.063*i)
            z=.52+.07*i+(.06 if s==1 else 0)-.45*L
            tube('Hips',coat if i!=1 else lining,[(x*1.56,-.21,z,.048,.012),(x*1.25,-.205,.72,.055,.026),(x,-.116,.96,.041,.022)],8)
            cord('Hips',gold,(x*1.56,-.222,z+.01),(x,-.148,.94),.004)
    jaw = .087 * W**.65
    # Tapered jaw and swept fringe
    tube('Head',skin,[(0,y,z,w,d) for z,y,w,d in [(1.5,-.064,.034,.041),(1.545,-.03,jaw,.093),(1.61,0,.116,.129),(1.7,.004,.122,.124),(1.78,0,.08,.08)]],24)
    cord('Head',skin,(0,-.126,1.64),(0,-.147,1.594),.007,.014)
    oval('Head','8d4044',0,-.124,1.564,.026,.004,.003)
    oval('Head',hair,0,.023,1.708,.144,.144,.132)
    for s in [-1,1]:
        oval('Head',skin,s*.115,0,1.61,.022,.022,.038)
        oval('Head',gold,s*.126,-.012,1.574,.009,.01,.017)
        x=s*(.049+.012*(1-W))
        oval('Eyes',ink,x,-.119,1.637,.037,.011,.014)
        oval('Eyes',ivory,x,-.122,1.634,.032,.011,.01)
        oval('Eyes',gem,x,-.132,1.636,.011,.005,.011)
        oval('Eyes',ink,x,-.136,1.637,.005,.003,.008)
        cord('Brow',hair,(s*.019,-.126,1.655),(s*.084,-.104,1.674+.018*(W-1)),.007,.004)
        for i in range(10):
            a=i*.31
            x=s*.135*cos(a);y=.016+.135*sin(a)
            tube('Head',hair,[(x*1.24,y*1.21,1.46+random.random()*.14,.001,.001),(x,y,1.68,.042,.042),(x*.46,y*.58,1.805,.038,.036)],8)
    for i in range(-5,6):
        x=i*.023
        tube('Head',hair if i%3 else lining,[(x-.046,-.139+abs(x)*.29,1.65+random.random()*.055,.001,.001),(x,-.119+abs(x)*.25,1.742,.034,.024),(x+.03,-.047,1.804,.026,.026)],8)
    oval('Hair',gold,0,.109,1.79,.068,.067,.064)
    for i in range(12):
        a=i*pi/6
        tube('Hair',hair,[(.04*sin(a),.095,1.79,.04,.04),(.09*sin(a),.21,1.79+.097*cos(a),.057,.057),(.131*sin(a),.283,1.69+.08*cos(a),.04,.038),(.19*sin(a)+.08,.31+random.random()*.12,1.52-L+random.random()*.21,.002,.002)],8,1)
    for i in range(3):
        oval('Chest',silk,0,0,1.421+i*.031,.183-i*.01,.157,.048)
    for s in [-1,1]:
        tube('Silk',silk,[(.06*s+t*(.24*s-.11),.09+t*(.5+.1*s),1.45+.068*sin(7*t+s)-t*(.14+L),.055*(1-.55*t),.013) for t in [i/12 for i in range(13)]],8,1)
        side='.R' if s<0 else '.L'
        arm,elbow,hand,leg,knee,foot=[a+side for a in ('Arm','Elbow','Hand','Leg','Knee','Foot')]
        x=s*.116
        joint(leg,'Hips',x,0,.9);joint(knee,leg,x,-.025,.47);joint(foot,knee,x,0,.13)
        joint(arm,'Chest',s*.238,0,1.36);joint(elbow,arm,s*.356,0,1.1);joint(hand,elbow,s*.39,-.15,.87)
        tube([knee,knee,{knee:.6,leg:.4},leg,leg,leg],lining,[(x,0,z,w,w*1.1) for z,w in [(.36,.069),(.43,.094),(.47,.11),(.55,.133),(.76,.119),(.935,.103)]])
        if name!='Ren':tube(leg,coat,[(x*1.35,0,.61-L*.48,.154,.2),(x,0,.88,.137,.157),(x,0,.98,.089,.126)])
        for i,c in enumerate([] if name=="Ren" else [gold,silk]):
            band(leg,c,x*1.35,.62-L*.48+i*.019,.156,.203,.011)
        band(knee,ink,x,.279,.078,.086,.33)
        for i in range(7):
            band(knee,gold if i in (0,6) else lining,x,.15+.044*i,.081,.089,.018)
        oval(foot,ink,x,-.055,.089,.087,.154,.081)
        band(foot,lining,x,.036,.09,.157,.04,-.055)
        cord(arm,coat,(s*.22,0,1.36),(s*.355,0,1.08),.105,.118)
        oval(arm,coat,s*.235,0,1.353,.116,.12,.094)
        for i in range(0 if name=="Ren" else 3 if W<1.13 else 5):
            for dz,c in [(0,gold),(.013,lining)]:
                band(arm,c,s*(.265+i*.022),1.369-i*.045+dz,.119,.139,.029)
            for j in [-1,1]:
                oval(arm,gold,s*(.265+i*.022)+.048*j,-.129,1.38-i*.045,.009,.009,.009)
        A=Vector((s*.356,0,1.1));B=Vector((s*.39,-.15,.87))
        cord(elbow,ink,A,B,.081,.047)
        for i in range(6):
            p=A.lerp(B,.2+i*.14)
            band(elbow,gold if i%4==1 else lining,p.x,p.z,.081-i*.005,.093-i*.005,.024,p.y)
        oval(hand,skin,*B,.054,.062,.063)
        for i in range(4):
            oval(hand,skin,B.x-s*.02,-.195,.834+.022*i,.036,.023,.012)
        oval(hand,skin,B.x-s*.04,-.162,.895,.023,.037,.02)
    if name == 'Ren':
        linen, leather = 'dac19a', '55342b'
        # Crossed linen underlayer and short open haori.
        tube('Chest',linen,[(0,-.057,1.057,.167,.104),(0,-.042,1.21,.183,.136),(0,-.018,1.39,.14,.132)])
        for s in [-1,1]:
            tube('Chest',coat,[(s*.202,-.028,1.076,.096,.148),(s*.181,-.048,1.214,.087,.144),(s*.134,-.034,1.386,.106,.121)])
            for i in range(2):
                cord('Chest',ink if not i else gold,(s*(.071+i*.013),-.164,1.39),(s*(.121+i*.015),-.185,1.085),.016 if not i else .004)
            for j in range(3):
                a=j*2*pi/3
                oval('Chest',gold,s*.156+.017*sin(a),-.189,1.316+.017*cos(a),.012,.008,.013)
            arm='Arm.R' if s<0 else 'Arm.L'
            shin='Knee.R' if s<0 else 'Knee.L'
            leg='Leg.R' if s<0 else 'Leg.L'
            # Wide sleeves with a wave pattern at the cuff.
            tube(arm,coat,[(s*.339,0,1.137,.171,.177),(s*.299,0,1.232,.152,.162),(s*.245,0,1.386,.117,.127)])
            for i in range(36):
                a=i*pi/18
                oval(arm,linen,s*.333+.162*cos(a),.169*sin(a),1.18+.016*sin(6*a),.018,.017,.009)
            band(arm,linen,s*.341,1.13,.173,.179,.016)
            # Pleated trousers and helical gaiter wraps.
            tube(leg,lining,[(s*.116,0,.433,.089,.098),(s*.136,0,.513,.144,.156),(s*.141,0,.78,.154,.177),(s*.11,0,.934,.123,.129)])
            for i in range(64):
                def wrap(j):
                    a=j*pi/8
                    return (s*.116+.09*cos(a),.098*sin(a),.163+.0043*j)
                cord(shin,linen,wrap(i),wrap(i+1),.017)
            for j in range(3):
                band(shin,leather,s*.116,.163+.021*j,.106,.112,.014)
            for i in range(7):
                tube('Hair',hair,[(s*(.13+.015*i),.27,1.72+.021*i,.001,.001),(s*.129,.213,1.879,.032,.029),(s*.065,.165,1.943,.024,.021),(0,.105,1.799,.008,.008)],8,1)
        for i in range(3):
            cord('Chest',leather if i==0 else linen,(-.096,-.176,1.382-i*.037),(.094,-.186,1.21-i*.037),.008)
        for j in range(4):
            band('Hips',linen if j%2 else leather,0,.968+j*.024,.212,.166,.022)
        oval('Hips',leather,-.201,-.142,.91,.074,.059,.088)
        oval('Hips','a57746',-.201,-.17,.921,.069,.044,.06)
        oval('Hips',gold,-.201,-.215,.92,.014,.008,.014)
        # Lacquered saya, bound to the belt.
        def sheath(t):
            return (.229+.076*t,-.145+.91*t,.996-.512*t)
        cord('Hips',ink,sheath(0),sheath(1),.036,.028)
        for t in (0,.033,.12,.15,.95,.98):
            cord('Hips',gold,sheath(t),sheath(t+.017),.037 if t<.2 else .03)
    # Silhouette and ornaments
    if name in ('Goro','Daichi'):
        for i in range(-6,7):
            x=i*.013
            cord('Head',hair,(x,-.102,1.55),(x*.76,-.085,1.45+.011*abs(i)),.023,.002)
        if name=='Daichi':
            for j in range(23):
                a=j*pi/11.5
                oval('Chest','502b20',.215*sin(a),-.195*cos(a),1.4-.126*cos(a),.031,.031,.032)
        else:
            for j in range(10):
                cord('Head','bf4627',(0,.012*j,1.78),(.05*sin(j),.09+.02*j,1.98-.009*j),.052,.002)
    if name in ('Hana','Suzu','Aya'):
        for s in [-1,1]:
            x=s*.14
            if name!='Aya':oval('Head',hair,x,.04,1.784,.082,.084,.086)
            for j in range(6):
                a=j*pi/3
                oval('Head',silk,x+.036*sin(a),-.061,1.75+.036*cos(a),.025,.022,.025)
            oval('Head',gold,x,-.085,1.75,.018,.018,.019)
            for j in range(7):
                oval('Head',gold,x,-.054,1.715-j*.025,.009,.009,.013)
            if name=='Aya':
                for j in range(5):
                    tube('Hair',hair,[(s*(.16+.024*j+.066*sin(t*7)),.13+t*.21,1.72-t*(1-.06*j),.033*(1-t),.029*(1-t)) for t in [i/13 for i in range(12,-1,-1)]])
    if name in ('Yuki','Akio'):
        for s in [-1,1]:
            for i in range(5):
                cord('Head',gold if name=='Akio' else gem,(s*.108,0,1.7),(s*(.15+i*.018),.07,1.97-.056*i),.023,.001)
            tube('Silk',coat,[(s*.235,.26,.17,.21,.022),(s*.175,.2,1,.172,.04),(s*.124,.07,1.44,.132,.065)])
    if name=='Sora':
        for j in range(7):
            cord('Head',hair,(-.06,0,1.76),(.29,.09+j*.023,1.94-j*.036),.064,.001)
        for j in range(3):
            cord('Chest',lining,(-.26,.14,1.17),(.36,.15,1.58+j*.04),.027)
    if name=='Hana':
        for j in range(13):
            a=j*pi/6.5
            x=.248*sin(a);y=.2*cos(a)
            tube('Hips',silk,[(x*1.46,y*1.46,.48+.1*cos(5*a),.005,.005),(x*1.3,y*1.3,.65,.079,.056),(x*.66,y*.66,.99,.04,.03)])
    weapon(name,cord,tube,oval,gold,ink,gem)
    if boss: transform(name,joint,cord,tube,oval,gold,coat,silk,gem)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    obj=bpy.data.objects.new(name,mesh);scene.collection.objects.link(obj)
    for m in mats.values():mesh.materials.append(m)
    for p,c in zip(mesh.polygons,colors):p.material_index=c;p.use_smooth=len(p.vertices)==4
    uv=mesh.uv_layers.new()
    for loop,v in zip(uv.data,uvs):loop.uv=v
    bpy.ops.object.armature_add(enter_editmode=True)
    rig=bpy.context.object;rig.name='Shrine'
    ed=rig.data.edit_bones;ed.remove(ed[0])
    for b,(parent,pos) in bones.items():
        bone=ed.new(b);bone.head=pos;bone.tail=Vector(pos)+Vector((0,0,.08))
        obj.vertex_groups.new(name=b)
    for b,(parent,pos) in bones.items():
        if parent:ed[b].parent=ed[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    for i,w in enumerate(weights):
        for b,f in (w if isinstance(w,dict) else {w:1}).items():obj.vertex_groups[b].add([i],f,'REPLACE')
    obj.parent=rig;obj.modifiers.new('Skin','ARMATURE').object=rig
    rig.scale=(W,W,H)
    animate(rig,name,boss)
    path=os.path.abspath('assets/characters/'+name+('_low' if low else '')+'.glb')
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',export_force_sampling=False,export_animation_mode='ACTIONS')
    if not low:render(scene,name)

def weapon(name,cord,tube,oval,g,k,c):
    for s in ([-1,1] if name=='Aya' else [-1]):
        b='Weapon' if s<0 else 'Hand.L'
        x=s*.39
        def line(y,end,r,col):
            cord(b,col,(x,y,.87),(x,end,.87),r)
        line(.065,-.285,.02,k)
        for i in range(9):line(.064-.038*i,.057-.038*i,.021,g)
        line(-.28,-.303,.078,g);line(-.302,-.309,.056,c)
        if name=='Ren':
            for i in range(18):
                t=i/18
                cord(b,'faf9ed',(x,-.31-.92*t,.854+.115*t*t),(x,-.31-.92*(t+1/18),.854+.115*(t+1/18)**2),.005)
            for i in range(8):
                a=pi*i/4
                oval(b,g,x+.081*sin(a),-.293,.87+.081*cos(a),.017,.012,.017)
        if name=='Daichi':
            line(-.3,-.9,.03,k)
            for z in [.72,.79,.87,.95,1.02]:
                oval(b,g if z in (.79,.95) else k,x,-.86,z,.112,.128,.077)
        elif name=='Sora':
            line(-.3,-.78,.021,g)
            for i in range(14):
                def pt(t):return (x,-.78-.17*sin(t),.7+.17*cos(t))
                cord(b,c,pt(i*.24),pt((i+1)*.24),.045-i*.0028)
        else:
            length=.57 if name=='Aya' else .92
            for dz,col,w in [(0,c,.058 if name=='Goro' else .029),(.026,g,.006)]:
                tube(b,col,[(x,-.31-length*t,.87+dz+.115*t*t,w*(1-.99*t**10),.01*(1-.9*t)) for t in [i/20 for i in range(20,-1,-1)]],4,1)
        for i in range(8):
            a=i*pi/4
            oval(b,c,x+.065*sin(a),-.302,.87+.065*cos(a),.016,.017,.016)

def transform(name,joint,cord,tube,oval,gold,coat,silk,gem):
    b='Mantle'
    def arc(x,y,z,r,c,w):
        def pt(i):
            a=i*pi/16
            return (x+r*sin(a),y,z+r*cos(a))
        for i in range(32):
            cord(b,c,pt(i),pt(i+1),w)
    def eye(x,y,z,r):
        oval(b,gold,x,y,z,r,.025,r*.64)
        oval(b,gem,x,y-.025,z,r*.73,.016,r*.5)
        oval(b,'170d23',x,y-.041,z,r*.19,.009,r*.42)
    if name in ('Shion','Rengan','Kagami'):
        arc(0,.3,1.55,.44,gold,.016)
        for i in range(12):
            a=i*pi/6
            x=.45*sin(a);z=1.55+.45*cos(a)
            if name=='Kagami':
                tube(b,gem,[(x,.23,z-.13,.002,.002),(x,.23,z,.074,.033),(x,.23,z+.13,.002,.002)],4)
            elif name=='Rengan':
                eye(x,.24,z,.081)
            else:
                cord(b,coat,(x,.29,z),(1.55*x,.28,1.55+.71*cos(a)),.061,.001)
        if name=='Shion':
            oval(b,'150b25',0,.26,1.95,.16,.07,.16)
            arc(0,.2,1.95,.17,gem,.011)
    for s in (-1,1):
        if name=='Kuroha':
            for i in range(15):
                t=i/14
                tube(b,coat if i%3 else silk,[(s*(.36+.44*t),.18,1.07+.94*t,.001,.002),(s*(.24+.31*t),.2,1.47+.31*t,.073,.042),(s*.12,.14,1.38,.034,.031)],8)
        elif name=='Sakuya':
            for j in [-1,1]:
                for i in range(12):
                    a=i*.15
                    x=s*(.17+.43*sin(a))
                    z=1.44+j*(.045+.46*cos(a))
                    cord(b,silk,(s*.1,.17,1.42),(x,.19,z),.041,.025)
                    oval(b,gem,x,.153,z,.021,.016,.022)
                eye(s*.36,.12,1.43+j*.23,.085)
        elif name=='Nuime':
            for i in range(4):
                a=(s*.12,.12,1.38)
                m=(s*(.37+.095*i),.18,1.93-.29*i)
                end=(m[0]+s*.15,.04,m[2]-.48)
                cord(b,coat,a,m,.04,.031)
                oval(b,gold,*m,.044,.044,.044)
                cord(b,coat,m,end,.047,.002)
                cord(b,gem,end,(s*.19,.03,1.1),.003)
        elif name=='Ibara':
            for j in range(5):
                path=[]
                for i in range(13):
                    t=i/12
                    x=s*(.12+.13*j*t+.074*sin(7*t+j))
                    z=1.36+t*(.74-.35*j)
                    path.append((x,.14,z,.046*(1-t)+.003,.04*(1-t)+.003))
                    if i%2:cord(b,silk,(x,.14,z),(x+s*.088,.1,z+.11),.025,.001)
                tube(b,coat,path)
        elif name=='Suzu':
            for i in range(5):
                x=s*(.2+.09*i);z=1.14+.13*i
                cord(b,silk,(s*.13,.11,1.5),(x,.12,z+.18),.012)
                tube(b,gold,[(x,.12,z,.092,.092),(x,.12,z+.035,.073,.074),(x,.12,z+.135,.053,.053),(x,.12,z+.16,.009,.009)])
                oval(b,gem,x,.12,z,.03,.03,.03)
        elif name=='Shion':
            for i in range(6):
                tube(b,silk if i%2 else coat,[(s*(.13+.056*i+.08*sin(t*7+i)),.12,1.48-t,.044*t+.002,.025) for t in [k/16 for k in range(16,-1,-1)]])

def animate(rig,name,boss):
    rig.animation_data_create()
    clips=dict(Idle=72,Walk=28,Jog=20,Sprint=16,Jump=24,Land=12,TurnLeft=18,TurnRight=18,
               StrafeLeft=24,StrafeRight=24,Backstep=22,Draw=24,Sheathe=24,Light=14,Heavy=32,
               Combo=48,Block=24,PerfectParry=14,DodgeLeft=16,DodgeRight=16,RollForward=24,
               RollBack=24,Hit=14,Stagger=28,Death=36,Revive=36,Cast=36,Victory=54)
    clips[name+'Ultimate']=60
    if boss:clips['Transform']=60
    for clip,duration in clips.items():
        action=bpy.data.actions.new(clip);action.use_fake_user=True
        rig.animation_data.action=action
        for i in range(17):
            t=i/16
            wave=sin(t*pi*2);pulse=sin(t*pi)**2
            angles={};scales={};lift=0;offset=0
            def rot(b,x=0,y=0,z=0):angles[b]=(x,y,z)
            rot('Chest',2*wave);rot('Head',-2*wave,3*wave)
            rot('Hair',8*sin(t*2*pi+.5));rot('Silk',10*wave,12*wave)
            scales['Eyes']=(1,.06 if i==11 else 1,1)
            rot('Weapon',28)
            if clip in ['Walk','Jog','Sprint','StrafeLeft','StrafeRight','Backstep']:
                power={'Jog':42,'Sprint':59}.get(clip,27)
                side=1 if clip=='StrafeLeft' else -1 if clip=='StrafeRight' else 0
                lift=.035*wave**2
                rot('Chest',-power*.24,7*wave)
                for s,d in [(-1,'.R'),(1,'.L')]:
                    a=s*wave*(-1 if clip=='Backstep' else 1)
                    rot('Leg'+d,-power*a*(1-abs(side)*.8)-10,0,side*a*27)
                    rot('Knee'+d,12+power*max(0,-s*cos(t*pi*2)))
                    rot('Arm'+d,power*a*.7);rot('Elbow'+d,-power*.63)
            elif clip in ('Jump','Land','DodgeLeft','DodgeRight'):
                lift=(.34 if clip=='Jump' else -.13)*pulse
                offset=(.44 if clip=='DodgeLeft' else -.44 if clip=='DodgeRight' else 0)*pulse
                for d in ['.R','.L']:
                    rot('Leg'+d,-47*pulse);rot('Knee'+d,76*pulse);rot('Arm'+d,34*pulse)
                rot('Chest',-24*pulse)
            elif clip.startswith('Turn'):rot('Hips',0,(65 if clip.endswith('Left') else -65)*pulse)
            elif clip.startswith('Roll'):
                rot('Hips',360*t*(1 if clip.endswith('Back') else -1));lift=-.18*pulse
                for d in ['.R','.L']:
                    rot('Leg'+d,-94*pulse);rot('Knee'+d,120*pulse)
                rot('Chest',-54*pulse);rot('Weapon',28+65*pulse)
            elif clip in ('Death','Revive'):
                f=t if clip=='Death' else 1-t
                rot('Hips',88*f);lift=-.76*f;scales['Eyes']=(1,1-.97*f,1)
            elif clip in ('Draw','Sheathe'):
                f=(1-t if clip=='Draw' else t)
                rot('Arm.R',-8*f,0,-57*f);rot('Weapon',28+147*f)
                rot('Chest',0,22*f)
            elif clip in ('Hit','Stagger'):
                rot('Chest',(24 if clip=='Hit' else -49)*pulse,14*wave);rot('Head',22*pulse)
            elif clip!='Idle':
                strike=clip in ('Combo','Heavy','Light')
                f=sin(pi*t*(3 if clip=='Combo' else 1))**2
                twist=sin(t*pi*(6 if clip=='Combo' else 2))
                if strike:
                    rot('Chest',-14*f,twist*(51 if clip=='Heavy' else 34))
                    rot('Arm.R',-f*(138 if clip=='Heavy' else 85),0,28*twist)
                    rot('Weapon',-25+56*twist+66*f)
                    rot('Arm.L',32*f)
                elif clip in ('Block','PerfectParry'):
                    u=min(1,pulse*4) if clip=='Block' else pulse
                    rot('Arm.R',-52*u,0,-24*u);rot('Weapon',-25+32*u,0,48*u)
                    rot('Arm.L',-62*u)
                else:
                    idx=list(profiles).index(name)
                    ultimate=clip.endswith('Ultimate')
                    rot('Chest',-12*wave,(360*t if ultimate and idx%2==0 else 33*wave))
                    rot('Arm.R',-(146 if clip=='Victory' else 96)*pulse,0,(idx*11 if ultimate else 25)*pulse)
                    rot('Arm.L',-98*pulse if clip!='Victory' else 0,0,-47*pulse)
                    rot('Weapon',-25+85*pulse)
                    if ultimate:lift=.06*idx*pulse
                    if clip=='Transform':
                        phase=list(profiles).index(name)-8
                        u=t*t*(3-2*t)
                        scales['Mantle']=(1+1.56*u,1+.54*u,1+.45*u)
                        rot('Mantle',pulse*(phase-4)*6,phase*wave*4,18*wave)
                        rot('Arm.L',-52*pulse,0,-71*u)
                        rot('Arm.R',-52*pulse,0,71*u)
                        lift=.19*pulse
                rot('Brow',0,0,13*f)
            for b in rig.pose.bones:
                b.rotation_mode='XYZ'
                b.rotation_euler=[radians(v) for v in angles.get(b.name,(0,0,0))]
                b.scale=scales.get(b.name,(1,1,1))
                b.location=(offset,lift,0) if b.name=='Hips' else (0,0,0)
                for prop in ('rotation_euler','location','scale'):
                    if prop=='location' and b.name!='Hips':continue
                    if prop=='scale' and b.name not in ('Eyes','Mantle'):continue
                    b.keyframe_insert(prop,frame=1+round(duration*t))
    rig.animation_data.action=bpy.data.actions['Idle']
    bpy.context.scene.frame_set(1)

def render(scene,name):
    scene.render.engine='CYCLES';scene.cycles.samples=8;scene.cycles.use_denoising=False
    scene.render.resolution_x=640;scene.render.resolution_y=800
    scene.world=bpy.data.worlds.new('Sky');scene.world.color=(.23,.25,.34)
    for loc,power in [((-3,-4,5),480),((2,2,3),580)]:
        bpy.ops.object.light_add(type='AREA',location=loc)
        light=bpy.context.object;light.data.energy=power;light.data.size=3
        light.rotation_euler=(Vector((0,0,1))-light.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(-2,-5,2.25))
    cam=scene.camera=bpy.context.object
    cam.rotation_euler=(Vector((0,0,1))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.type='ORTHO';cam.data.ortho_scale=3.25 if name in list(profiles)[8:] else 2.65
    os.makedirs('characters/previews',exist_ok=True)
    scene.render.filepath=os.path.abspath('characters/previews/'+name+'.png')
    bpy.ops.render.render(write_still=True)

profiles = {
    'Ren': ('2b3656','675049','ed9e23','181b32','64dcff',1,1,0),
    'Aya': ('207979','e3f7e9','4fdaca','f6eed6','50ffff',.95,.84,.57),
    'Goro': ('9d3020','412524','ea5526','4b211e','ff7627',1.08,1.28,.1),
    'Sora': ('397562','393632','b5dc97','243233','9cffae',.96,.85,.03),
    'Yuki': ('c7def7','384376','aebdec','22203f','8beeff',.95,.83,.67),
    'Daichi': ('744939','342a28','de912c','352324','ffb946',1.04,1.4,.2),
    'Hana': ('c94458','69323e','ffbac0','482936','ff94b7',.91,.8,.48),
    'Akio': ('fff0cc','304378','ddb454','eee2ba','fff993',1.06,.99,.56),
    'Kuroha': ('252139','171526','63529a','191525','976fff',1.09,1.1,.5),
    'Suzu': ('ac302d','442537','ffa894','392234','ff9282',.94,.86,.6),
    'Ibara': ('415330','241d1b','79a356','323326','bbf279',1.14,1.23,.42),
    'Kagami': ('dee0ee','55547a','b5caff','fafafa','c5ffff',1.06,.86,.62),
    'Nuime': ('813031','281b27','d45644','181526','ff4633',1.08,.91,.71),
    'Sakuya': ('643887','312543','d090f8','e6d0fa','ffaded',1.02,.89,.58),
    'Rengan': ('413329','1c1925','c48a39','241b27','ffcb52',1.18,1.31,.46),
    'Shion': ('493571','1b1325','af80de','e1ceff','e6baff',1.15,.99,.8),
}

for name in sys.argv[sys.argv.index('--')+1:] or profiles:
    for low in (False,True):build(name,low)
