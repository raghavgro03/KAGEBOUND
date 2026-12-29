"""Original modular scenery. Blender 4.3, metres, Z up. No external resources."""
import bpy, os, random
from math import sin, cos, pi
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(317)
r = random.uniform
V, F, C = [], [], []
wood, dark, pine, tile, red, brass, stone = '854931','422828','ae7250','303948','aa311d','e5ab51','68676b'

def face(indices, color, gain=1):
    F.append(indices)
    C.append(tuple((int(color[i:i+2],16)/255)**2.2*gain for i in (0,2,4))+(1,))

def beam(a,b,w,c,end=None,n=6,depth=1):
    d = Vector(b)-Vector(a)
    q = d.to_track_quat('Z','Y')
    k=len(V)
    for p,h in [(a,w),(b,end if end is not None else w)]:
        for i in range(n):
            t=i*2*pi/n
            V.append(Vector(p)+q@Vector((cos(t)*h,sin(t)*h*depth,0)))
    for i in range(n):
        j=(i+1)%n
        face([k+i,k+j,k+j+n,k+i+n],c,r(.68,1.08))
    face(list(range(k,k+n))[::-1],c)
    face(list(range(k+n,k+2*n)),c)

def box(x,y,z,w,d,h,c):
    k=len(V)
    for a in (-1,1):
        for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]:
            V.append((x+i*w/2,y+j*d/2,z+a*h/2))
    for ids in [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]:
        face([k+i for i in ids],c,r(.76,1.09))

def lump(x,y,z,w,d,h,c,n=8):
    k=len(V)
    for j in range(4):
        a=j*1.0-1.5
        for i in range(n):
            t=i*2*pi/n+j*.19
            f=r(.79,1.2)*cos(a)
            V.append((x+w*f*cos(t),y+d*f*sin(t),z+h*sin(a)*r(.78,1.12)))
            if j:
                m=k+j*n+i
                u=k+j*n+(i+1)%n
                face([m-n,u-n,u,m],c,r(.43,.81)+.11*j)
    face(list(range(k,k+n))[::-1],c)
    face(list(range(k+3*n,k+4*n)),c)

extent = {}
pairs = {'RoofFar':'Roof','CedarFar':'Cedar','Distant':'Spray','BarkFar':'Bark'}

def finish(name):
    # Fit each silhouette to the same local box to avoid culling gaps.
    limits = [(min(axis),max(axis)) for axis in zip(*V)]
    extent[name] = limits
    if name in pairs:
        target = extent[pairs[name]]
        for k,point in enumerate(V):
            V[k] = tuple(a+(v-lo)*(b-a)/(hi-lo)
                         for v,(lo,hi),(a,b) in zip(point,limits,target))
    m=bpy.data.meshes.new(name)
    m.from_pydata(V,[],F)
    col=m.color_attributes.new(name='Color',type='BYTE_COLOR',domain='CORNER')
    uv=m.uv_layers.new()
    for p,c in zip(m.polygons,C):
        for j in p.loop_indices:
            col.data[j].color=c
            v=V[m.loops[j].vertex_index]
            uv.data[j].uv=(v[0]+v[1],min(1,v[2]*.7) if name=='Silver' else min(1,v[2]*2) if name=='Sedge' else float(j!=p.loop_start) if name=='Spray' else v[2])
    ob=bpy.data.objects.new(name,m)
    bpy.context.collection.objects.link(ob)
    print(name,len(V),len(F))
    V.clear();F.clear();C.clear()

def panel(corners, color, tone=1):
    start=len(V)
    V.extend(corners)
    face(list(range(start,start+len(corners))),color,tone)

def facade(s,x,z,w,h,c,offset=2.54):
    panel([(x+i*w,s*offset,z+j*h) for i,j in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]],c)

# Posts sit on individual stone shoes. Use facing strips for thin kumiko,
# keeping deep profiles on the load-bearing sill and exposed tie ends.
for far in (False,True):
    box(0,0,1.55,5.92,4.9,2.94,'b38764')
    for s in (-1,1):
        if far:
            box(0,s*2.46,.21,6,.26,.42,stone)
        else:
            for i in range(10):
                box(-2.7+i*.6,s*2.46,.21,.585,.26,r(.38,.46),stone)
        for i in range(6):
            x=i-2.5
            facade(s,x,1.78,.94,1.59,'e4b16e' if i not in (2,3) else pine,2.5)
            for j in range(1 if far else 5):
                facade(s,x if far else x-.4+.2*j,1.78,.028,1.6,dark,2.52)
            for j in range(2 if far else 8):
                facade(s,x,1.27+j*(.87 if far else .18),.94,.026,dark,2.53)
        for i in range(7):
            x=i-3
            box(x,s*2.54,1.71,.13,.19,2.8,dark)
            if not far:
                box(x,s*2.7,2.92,.21,.78,.23,wood)
                beam((x,s*2.54,2.47),(x,s*3,2.96),.089,wood,n=4)
                box(x,s*2.78,2.82,.42,.4,.095,pine)
                facade(s,x,2.91,.128,.12,'ce8a4b',3.095)
                facade(s,x,2.91,.055,.054,dark,3.099)
        for z in (.48,.93,2.62,3):
            box(0,s*2.53,z,6.47,.22,.15,wood)
            box(s*3,0,z,.17,5.2,.16,dark)
        for i in range(12 if far else 36):
            d=5/(12 if far else 36)
            y=-2.5+(i+.5)*d
            panel([(s*3.04,y+j*d,.21+z) for j,z in [(-.5,0),(.5,0),(.5,2.87),(-.5,2.87)]],wood,r(.57,1.22))
        for i in range(3):
            box(0,s*(2.67+i*.29),.31-i*.12,2.4,.31,.18,stone)
    finish('CedarFar' if far else 'Cedar')

    # Continuous fluted sheets with swept corners. Only the fascia, ridge
    # and verge need solid profiles. All meshes share the house origin.
    for s in (-1,1):
        count=12 if far else 64
        rows=3 if far else 6
        def roof(i,t,drop=0):
            u=2*i/count-1
            flute=.062*(i%2) if not far else 0
            return (u*(3.38+.39*t),s*3.42*t,4.65-2.48*t+.97*t*t+(.16+.49*t)*u**6+flute-drop)
        for i in range(count):
            for j in range(rows):
                panel([roof(i+a,(j+b)/rows) for a,b in [(0,0),(1,0),(1,1),(0,1)]],
                      '3d4856' if i%2 else tile,.81+.04*j)
            panel([roof(i,1),roof(i+1,1),roof(i+1,1,.19),roof(i,1,.19)],dark)
            if not far and i%2:
                x,y,z=roof(i,1)
                beam((x,y,z-.083),(x,y+s*.045,z-.083),.068,'69717b',n=6)
        for edge in [0,count]:
            for j in range(rows):
                beam(roof(edge,j/rows),roof(edge,(j+1)/rows),.098,tile,n=5)
        beam((0,0,4.72),(s*3.75,0,4.99),.17,tile)
        beam((s*3.58,0,4.98),(s*3.86,0,5.31),.125,brass,.03)
    finish('RoofFar' if far else 'Roof')

for x in (-3,3):
    for side in (-1,1):
        beam((x,0,4.34),(x+side*.67,0,4.97),.095,wood,n=4)
        beam((x,side*.17,4.02),(x,side*.28,4.02),.11,brass,n=8)
    beam((x,0,0),(x,0,5.19),.26,red,.22,16)
    for z,w,h,c in [(0,.36,.84,dark),(.83,.31,.09,brass),(3.8,.27,.08,dark),(4.72,.34,.15,wood)]:
        beam((x,0,z),(x,0,z+h),w,c,n=12)
box(0,0,4,7.5,.33,.28,red)
box(0,0,4.53,.84,.35,.99,dark)
for j in range(3):
    beam((0,-.2,4.3+j*.22),(0,-.23,4.42+j*.22),.09,brass,n=4)
for i in range(32):
    def cap(t):
        return (t,0,5.05+.46*(t/4.8)**4)
    a,b=cap((i-16)*.3),cap((i-15)*.3)
    beam(a,b,.33,red,n=4)
    beam(Vector(a)+Vector((0,0,.27)),Vector(b)+Vector((0,0,.27)),.43,tile,n=4,depth=.56)
    def rope(t):
        return (t,-.28,3.52+.38*(t/3)**2)
    a,b=rope((i-16)*.1875),rope((i-15)*.1875)
    beam(a,b,.06,brass if i%2 else pine)
    if i%4==2:
        for j in range(3):
            box(a[0]+j*.04,a[1],a[2]-.08-j*.108,.115,.037,.14,'fff6d9')
# Carved ridge caps and lichen clustered on the stone shoes.
for side in [-1,1]:
    for j in range(22):
        a=j*2.4
        lump(side*3+.34*cos(a),.34*sin(a),.07+r(.01,.3),.057,.061,.046,'64713c',5)
    for j in range(11):
        x=side*(.5+j*.4)
        beam((x,-.29,5.48+.46*(x/4.8)**4),(x,.29,5.48+.46*(x/4.8)**4),.055,tile,n=7)
finish('Torii')
for z,w,h,c in [(0,.3,.24,stone),(.24,.12,1.25,dark),(1.46,.36,.13,wood),(1.59,.27,.65,'ffc45e'),(2.24,.4,.11,red)]:
    beam((0,0,z),(0,0,z+h),w,c,n=8)
for i in range(8):
    x,y=.27*cos(i*pi/4),.27*sin(i*pi/4)
    beam((x,y,1.55),(x,y,2.3),.027,dark)
beam((0,0,2.32),(0,0,2.68),.55,tile,.05,8)
lump(0,0,2.7,.085,.085,.12,brass)
for j in range(17):
    a=j*2.4
    lump(.29*cos(a),.29*sin(a),r(.02,.17),.062,.064,.046,"677135",5)
finish('Lamp')
for i in range(24):
    y=(i-11.5)*.25
    box(0,y,-.03,5.98,.243,r(.126,.155),random.choice([pine,wood,'91624a']))
    for j in range(4):
        box(r(-1,1),y+r(-.1,.1),.049,r(.3,3),.009,.003,wood)
    for x in (-2.62,2.62):
        beam((x,y,.035),(x,y,.056),.028,dark)
for x in (-3,3):
    for z in (.42,1.06):
        box(x,0,z,.21,6,.14,red)
    for y in (-3,-1.5,0,1.5,3):
        box(x,y,.66,.26,.26,1.32,dark)
        lump(x,y,1.36,.149,.149,.19,brass)
for x in (-3,3):
    for i in range(20):
        box(x,-2.85+i*.3,.71,.051,.05,.64,wood)
finish('Deck')
# Shared branch scaffold and crown lobes. The distant canopy drops leaf
# cards, while keeping every primary mass at the same height and azimuth.
tips=[]
forks=[]
def trunk(t):
    return (.23*sin(t),.1*t,t*.84)
for i in range(12):
    a=i*2.4
    base=trunk(3+i%3)
    elbow=(1.34*cos(a),1.34*sin(a),base[2]+1)
    ends=[]
    for s in (-1,1):
        t=a+s*.32
        ends.append((2.31*cos(t),2.31*sin(t),elbow[2]+r(.65,1.65)))
    forks.append((base,elbow,ends))
    tips.extend(ends)
for low in (False,True):
    if not low:
        for i in range(8):
            a=i*2.4
            beam((0,0,.57),(1.3*cos(a),1.3*sin(a),.01),.23,dark,.03,4)
    for j in range(6):
        beam(trunk(j),trunk(j+1),.41-j*.045,dark,.365-j*.045,5 if low else 9)
    for base,elbow,ends in forks:
        beam(base,elbow,.15,dark,.083,4)
        for tip in ends[:1 if low else 2]:
            beam(elbow,tip,.09,dark,.019,3)
    finish('BarkFar' if low else 'Bark')
    for i,(x,y,z) in enumerate(tips):
        # Layers of leaves form broken edges. Far clusters retain the crown shape.
        for j in range(7 if low else 24):
            angle=j*2.4+i*.4
            radius=1.5*((j+.5)/(7 if low else 24))**.5
            cx=x+radius*cos(angle); cy=y+radius*sin(angle)
            cz=z+.45-radius*.37+.34*sin(2*j+i)
            count=7 if low else 12
            rr=.84 if low else .56
            rim=[]
            for k in range(count):
                rad=rr*(1. if k%2 else .63)
                a=k*2*pi/count+angle
                rim.append((cx+rad*cos(a),cy+rad*sin(a),cz+r(-.21,.08)))
            for k,pt in enumerate(rim):
                panel([pt,rim[(k+1)%count],(cx,cy,cz+.17)],'fff1cb',r(.58,1.24))
            if not low:
                for k in range(3):
                    o=Vector(rim[k*4]); d=Vector((cos(angle+k),sin(angle+k),-.8))*.23
                    b=Vector((-d.y,d.x,.02))*.45
                    for f in range(-2,3):
                        tip=o+d*(1.-.14*abs(f))+b*f*.82
                        panel([o,tip+b*.32,tip+d*.29,tip-b*.32],'ffe3ae',r(.62,1.42))
    finish('Distant' if low else 'Spray')
for i in range(28):
    a=r(0,6.28);x=r(-.5,.5);y=r(-.5,.5)
    beam((x,y,0),(x+.25*sin(a),y+.25*cos(a),r(.18,.65)),.036,'edf7bd',.002,3)
finish('Sedge')
for i in range(3):
    x=r(-.55,.55);y=r(-.44,.44);h=r(.3,.85)
    lump(x,y,0,.62,.67,h,'565461')
    lump(x,y,h*.71,.47,.47,h*.3,'687543')
    for i in range(7):
        a=i*2.4
        u=x+.39*sin(a);v=y+.39*cos(a)
        panel([(u-.11,v,h*.7),(u+.09,v,h*.73),(u+.14*sin(a),v+.14*cos(a),h*r(.13,.48))],'8a963e',r(.55,.95))
finish('Crag')
for i in range(27):
    x=i*.22-2.86
    beam((x,0,9.6),(x+r(-.17,.17),-.31,0),r(.12,.24),random.choice(['b4e2e7','669faa','c6fbff']),.2,5)
    lump(x,-.42,0,.57,.74,r(.2,.66),'e0ffff')
finish('Falls')
for i in range(27):
    x=r(-2.47,2.47);y=r(-1.9,1.9)
    lump(x,y,0,.066,.037,.013,'fff6cb',4)
for x in (-1.29,1.29):
    for j in range(6):
        box(x+r(-.055,.055),-1.67+j*.667,.001,r(.08,.17),r(.43,.67),.005,'a28468')
finish('Track')
for i in range(6):
    box(r(-.06,.06),(i-2.5)*.37,0,r(1.95,2.29),.357,r(.077,.115),stone)
finish('Steps')
for j in range(6):
    x,y=r(-.42,.42),r(-.38,.38)
    h=1 if j==0 else r(.41,.91)
    beam((x,y,-.14),(x+.12,y+.04,h),.64,'454757',.095,7)
    lump(x+.05,y+.02,h*.59,.36,.38,h*.31,'545264',6)
    lump(x+.12,y+.04,h*.91,.165,.18,h*.119,'aca5a1',5)
finish('Ridge')
for i in range(10):
    beam((0,0,0),(0,0,1.18),.178,'73924a',.154,8)
    beam((0,0,.91),(0,0,1),.206,'485a27',.192,8)
    for a in [-1,1]:
        beam((0,0,.94),(a*.94,.27,.99),.047,'879654',.005,4)
    V[:]=[(v[0],v[1],v[2]+1.18) for v in V]
V[:]=[(x,y,z-1.18) for x,y,z in V]
finish('Bamboo')

# Regional landmarks and botanical silhouettes.
for i in range(48):
    def ring(j):
        a=j*pi/24
        return (cos(a),0,sin(a))
    beam(ring(i),ring(i+1),.05,brass)
    if i%4==0:
        beam(ring(i),Vector(ring(i))*1.22,.063,red,.005)
finish('Halo')
bronze='826344'
beam((0,0,0),(0,0,2.25),1.46,bronze,1.12,24)
beam((0,0,2.25),(0,0,2.68),1.12,bronze,.49,24)
for z,w in [(0,1.64),(.21,1.49),(.49,1.43),(1.51,1.27),(2.18,1.19)]:
    beam((0,0,z),(0,0,z+.086),w,brass,n=24)
for j in range(16):
    a=j*pi/8
    for i in range(3):
        lump(1.18*cos(a),1.18*sin(a),1.68+.17*i,.104,.104,.107,brass,4)
beam((0,0,2.6),(0,0,3.8),.24,dark)
finish('Bell')
for i in range(9):
    a=i*2.4
    x,y=.68*cos(a),.92*sin(a)
    h=10 if i==0 else r(4.4,8.9)
    beam((x*.5,y*.6,0),(x,y,h*.81),.49,'71a6cd',.34)
    beam((x,y,h*.81),(x*1.14,y*1.12,h),.34,'d7fbff',.003)
finish('Ice')
for i in range(14):
    a=i*2.4
    x,y=2.15*cos(a),1.84*sin(a)
    for j in range(6+i%5):
        lump(x+.07*sin(j),y,4.84-j*.31,.24,.27,.39,'cb88ec',4)
finish('Wisteria')
for i in range(6):
    h=3.7-.43*i
    a=i*2.4
    beam((.11*cos(a),.11*sin(a),h),(.34*cos(a),.34*sin(a),h+1.55),1.54-i*.14,'384d36',.04,9)
beam((0,0,0),(0,0,4.5),.24,wood,.08)
finish('Fir')
for i in range(9):
    x,y=r(-1.8,1.8),r(-1.8,1.8)
    beam((x,y,r(-4,-1)),(x,y,0),.02,'675463',1.52,7)
lump(0,0,0,3,3,.55,'798042')
for x in (-1.55,1.55):
    beam((x,0,.15),(x,0,3.96),.26,brass)
box(0,0,3.87,4.54,.54,.31,stone)
finish('Isle')
for i in range(8):
    x=i*1.32-4.62
    z=5.54+x*x*.047
    beam((x-.66,0,5.54+(x-.66)**2*.047),(x+.66,0,5.54+(x+.66)**2*.047),.027,dark)
    beam((x,0,z),(x,0,z-.41),.024,brass)
    lump(x,0,z-.61,.25,.25,.39,'ed4222')
    beam((x,0,z-.99),(x,0,z-1.28),.063,brass,.019)
finish('String')

for side in (-1,1):
    x=side*6
    box(x,0,5.84,.71,13,.47,wood)
    for y in (-5,0,5):
        beam((x,y,0),(x,y,6),.428,red,n=12)
        for h,d,c in [(0,.53,stone),(.44,.48,dark),(.64,.45,brass),(4.51,.46,brass),(5.6,.54,wood)]:
            beam((x,y,h),(x,y,h+.18),d,c,n=12)
        beam((x,y,4.7),(x-side*1.43,y,5.77),.19,wood,n=4)
        for j in range(3):
            box(x,y,5.21+j*.21,1.02+.66*j,.78,.2,dark if j==1 else wood)
    for j in range(24):
        y=-3.83+j/3
        box(x,y,1.97,.53,.326,3.94,wood if j%3 else dark)
    for z in (.21,.72,2.91,3.89):
        box(x,0,z,.63,8.12,.18,dark)
    for y in (-4,4):
        x0=side*4.65
        beam((x0,y,4.28),(x0,y,5.98),.03,brass)
        lump(x0,y,3.89,.38,.38,.63,'ffad51',10)
        for h in (3.31,4.39):
            beam((x0,y,h),(x0,y,h+.09),.28,dark,n=8)
        beam((x0,y,3.31),(x0,y,2.86),.068,red,.037)
for i in range(17):
    y=i*.78-6.24
    box(0,y,5.91,13.2,.23,.31,wood)
    if i%4==0:
        box(0,y,5.66,13.6,.32,.32,dark)
        box(0,y,5.5,13.6,.33,.044,brass)
finish('Hall')
beam((0,0,0),(0,0,.073),3,'53454a',n=40)
for i in range(48):
    def seal(j,d,z):
        return (d*cos(pi*j/24),d*sin(pi*j/24),z)
    for radius in (1.83,2.69,2.86):
        beam(seal(i,radius,.079),seal(i+1,radius,.079),.023,brass,n=4)
    if i%4==0:
        beam(seal(i,1.96,.08),seal(i,2.56,.08),.105,brass,.003,n=4,depth=.18)
    if i%8==0:
        for k in (-1,1):
            beam(seal(i,1.68,.083),seal(i+4*k,.58,.083),.059,brass,n=4,depth=.2)
finish('Seal')

# Cross-braced watchtower, covered gallery and four pitched eaves.
for x in (-1.42,1.42):
    for y in (-1.42,1.42):
        beam((x,y,0),(x*.87,y*.87,9),.176,wood,.103,8)
        beam((x,y,0),(x,y,.64),.3,stone,.24,7)
        for z in [1.,3.45]:
            beam((x*.95,y*.95,z),(-x*.93,y*.93,z+2.38),.074,pine)
            beam((x*.95,y*.95,z),(x*.93,-y*.93,z+2.38),.074,pine)
for h,w in [(3.4,3.05),(5.96,4.1),(8.48,4.65)]:
    box(0,0,h,w,w,.18,dark)
for i in range(4):
    a=i*pi/2
    def at(x,y,z): return (x*cos(a)-y*sin(a),y*cos(a)+x*sin(a),z)
    for z in (6.2,7.02):
        beam(at(-1.94,1.94,z),at(1.94,1.94,z),.078,red,n=4)
    for j in range(15):
        x=j*.27-1.9
        beam(at(x,1.94,6),at(x,1.94,7.02),.045,wood,n=4)
        beam(at(x*1.24,2.4,8.57+.19*(x/2)**4),at(x*.12,.24,10.),.113,tile,n=7)
    panel([at(-2.4,2.4,8.58),at(2.4,2.4,8.58),(0,0,10.14)],tile)
    beam(at(-2.4,2.4,8.51),at(-.06,.06,10.2),.124,dark)
beam((0,0,9.94),(0,0,10.97),.14,brass,.015)
finish('Lookout')
for i in range(6):
    beam((i*.9,0,0),(i*.9,0,1.03),.065,wood,.059,6)
for h in (.28,.74):
    beam((0,0,h),(4.5,0,h),.065,pine,n=6)
finish('Fence')
# Tall silvergrass. UV.y encodes bend, red/green distinguish straw and plumes.
for j in range(7):
    a=j*2.4
    side=Vector((cos(a),sin(a),0))
    w=Vector((-sin(a),cos(a),0))
    h=r(.74,1.34)
    def blade(t): return side*(.04+.32*t*t)+Vector((0,0,h*t))
    for i in range(4):
        p=blade(i*.25);q=blade((i+1)*.25)
        panel([p-w*.014,p+w*.014,q+w*.011,q-w*.011],'a9af5d')
    if j%2: continue
    for dx in [w,side]:
        for i in range(5):
            p=blade(.76+.06*i);q=blade(.86+.06*i)
            width=(.048-i*.006)*dx
            panel([p,p+width+Vector((0,0,.056)),q,p-width+Vector((0,0,.056))],'fff1d8',r(.86,1.05))
finish("Silver")
bpy.ops.export_scene.gltf(filepath=os.path.abspath('integration/cedar/cedar.glb'),export_format='GLB',export_materials='NONE',export_vertex_color='ACTIVE')
