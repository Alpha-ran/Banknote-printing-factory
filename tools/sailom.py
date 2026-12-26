"""Material and joinery library for the two views of the same listening bar."""
import numpy as np
from math import pi, sin, cos
from workshop import (bpy, bmesh, Matrix, Vector, geom, box, rod, ring, pipe,
                      surface, ink, brass, jade, iron, steel, N, noise, grain, scale)


def texture(mat, label, rgb, data=False):
    img=bpy.data.images.new(mat.name+'_'+label,N,N,alpha=False)
    if data:
        img.colorspace_settings.name='Non-Color'
    buf=np.ones((N,N,4),dtype=np.float32)
    buf[:,:,:3]=np.clip(rgb,0,1)
    img.pixels.foreach_set(buf.ravel())
    img.update()
    img.pack()
    node=mat.node_tree.nodes.new('ShaderNodeTexImage')
    node.image=img
    node.location=(-775,{'colour':340,'orm':0,'normal':-330}[label])
    return node.outputs['Color']


def relief(name,colour,rough,kind,metal=0):
    """Tileable height in mm. Export RGB tangent normals and glTF packed roughness."""
    mat=surface(name,colour,metal,rough)
    tree=mat.node_tree
    bs=tree.nodes.get('Principled BSDF')
    v,u=np.indices((N,N))/N
    broad=noise(6)-.5
    fine=grain-.5
    fleck=noise(96)-.5
    field=scale-.5
    stain=field*1.8+broad*.6
    tint=np.zeros((N,N,3))
    if kind=='wood':
        phase=v*34+.54*broad+.29*field+.16*np.sin(u*4*pi)
        veins=np.sin(phase*2*pi)*.4+np.sin(phase*6*pi)*.18
        lines=np.power(.5+.5*np.cos(phase*2*pi),7)
        stain+=veins*.26-.32*lines+.17*fine
        height=field*.73+veins*.32+fine*.13
    elif kind=='weave':
        a,b=2*pi*32*u,2*pi*32*v
        cross=np.maximum(np.cos(a*2)+.63*np.cos(b)*np.cos(a),
                         np.cos(b*2)-.63*np.cos(b)*np.cos(a))
        stain+=.4*cross-.34
        height=cross*1.45+.31*field
    elif kind=='asphalt':
        height=.91*fine+1.4*fleck+field
        stain+=fine*.94+fleck*.45
        wet=np.clip(broad*2+field*3-.18,0,1)
        rough=rough-wet*.53
        stain-=wet*.37
    else:
        pits=np.clip((-field-.18)*8,0,1)
        height=.47*fine+fleck*.59+1.73*field-1.64*pits
        stain=.26*stain+fine*.048-pits*.119
        height*=.36
        tint[:,:,0]=pits*.029
    base=np.array([int(colour[i:i+2],16) for i in (0,2,4)])/255
    if kind=='asphalt':
        stain*=.57
    if kind=='wood':
        stain=stain*.63-.046
    rgb=base*np.clip(1+stain*.72,.28,1.53)[:,:,None]+tint
    tree.links.new(texture(mat,'colour',rgb),bs.inputs['Base Color'])
    packed=np.ones_like(rgb)
    packed[:,:,1]=np.clip(rough+field*.38+fine*.11,.14,1)
    packed[:,:,2]=metal
    sep=tree.nodes.new('ShaderNodeSeparateColor')
    sep.location=(-445,0)
    tree.links.new(texture(mat,'orm',packed,True),sep.inputs[0])
    tree.links.new(sep.outputs[1],bs.inputs['Roughness'])
    tree.links.new(sep.outputs[2],bs.inputs['Metallic'])
    normal=np.ones_like(rgb)
    for i in (0,1):
        normal[:,:,i]=(np.roll(height,1,1-i)-np.roll(height,-1,1-i))*.29
    normal/=np.linalg.norm(normal,axis=2,keepdims=True)
    node=tree.nodes.new('ShaderNodeNormalMap')
    node.location=(-445,-330)
    tree.links.new(texture(mat,'normal',normal*.5+.5,True),node.inputs['Color'])
    tree.links.new(node.outputs['Normal'],bs.inputs['Normal'])
    return mat


def lit(name,colour,emit,power):
    mat=surface(name,colour,.07,.28)
    b=mat.node_tree.nodes.get('Principled BSDF')
    (b.inputs.get('Emission Color') or b.inputs.get('Emission')).default_value=(*emit,1)
    b.inputs['Emission Strength'].default_value=power
    return mat


teak=relief('Sailom teak','733e26',.39,'wood')
walnut=relief('Smoked walnut','402320',.49,'wood')
cane=relief('Rattan screen','ba8244',.66,'weave')
wine=surface('House burgundy','682433',.04,.54,2)
enamel=surface('Sailom deep green','133f39',.23,.35,2)
ivory=surface('Old ivory tile','d9c190',.05,.37,2)
filament=lit('Siam opal','ffdc93',(1,.47,.15),1.72)
tube=lit('Rubine glass','ff8291',(1,.056,.093),1.22)
mint=lit('Jade glass','86f7d5',(.05,.78,.54),1.03)


def runner(start,rows,z):
    # Same inlaid cement squares on either side of the threshold.
    for j in range(rows):
        for i in range(6):
            x=-1.05+.42*i
            y=start+j*.42
            box((x,y,z-.009),(.413,.413,.018),ivory if (i+j)%2 else jade,.002)
            box((x,y,z+.002),(.122,.122,.004),walnut,0,(0,0,pi/4))
    for s in (-1,1):
        box((s*1.28,start+(rows-1)*.21,z),(.031,.42*rows,.014),brass,.002)


def face(x,y,z,angle=0):
    # Work in the tilted sign's own plane, +depth towards the pavement.
    def at(a,b,d=0):
        return (x+a,y+b*sin(angle)-d*cos(angle),z+b*cos(angle)+d*sin(angle))
    return at


def roundel(x,y,z,r,angle=0):
    at=face(x,y,z,angle)
    rod(at(0,0),at(0,0,r*.11),r,ink,56)
    for d,m,w in [(1,brass,.037),(.86,mint,.021),(.57,brass,.014),(.48,brass,.01)]:
        points=[at(r*d*cos(i*pi/24),r*d*sin(i*pi/24),r*.14) for i in range(49)]
        for a,b in zip(points,points[1:]):
            rod(a,b,r*w,m,7)
    rod(at(0,0,.12*r),at(0,0,.155*r),r*.36,wine,36)
    for k in range(8):
        a=k*pi/4
        rod(at(.09*r*cos(a),.09*r*sin(a),.18*r),
            at(.29*r*cos(a),.29*r*sin(a),.18*r),.018*r,filament,6)


def marquee(x,y,z,size):
    """Bent glass letters with bronze clips, stepped frame and a record medallion."""
    angle=.38
    at=face(x,y,z,angle)
    def panel(a,b,d,w,h,t,m,bev=.009):
        box(at(a*size,b*size,d*size),(w*size,t*size,h*size),m,bev,(-angle,0,0))
    panel(0,0,0,5.34,1.02,.19,walnut,.045)
    panel(0,0,.11,5.22,.94,.043,brass)
    panel(0,0,.139,5.14,.872,.027,enamel)
    for side in (-1,1):
        panel(0,side*.37,.164,4.99,.014,.018,brass,0)
        for j in range(21):
            if j%5==0:
                rod(at((j-10)*.246*size,side*.373*size,.17*size),
                    at((j-10)*.246*size,side*.373*size,.19*size),.012*size,steel,8)
    roundel(*at(-2.03*size,0,.16*size),.331*size,angle)
    glyphs=[
        (-1.24,[(.20,.18),(.13,.26),(-.12,.26),(-.20,.18),(-.20,.08),(-.11,.013),(.12,-.018),(.20,-.09),(.20,-.18),(.12,-.26),(-.13,-.26),(-.20,-.19)]),
        (-.60,[(.195*cos(i*pi/14),.26*sin(i*pi/14)) for i in range(29)]),
        (-.13,[(0,.26),(0,-.26)]),
        (-.13,[(-.104,.26),(.104,.26)]),(-.13,[(-.104,-.26),(.104,-.26)]),
        (.441,[(-.14,.13),(.016,.26),(.016,-.26)]),
        (.457,[(-.126,-.26),(.126,-.26)]),
        (.91,[(-.196,.259),(.21,.259),(-.052,-.26)])]
    for shift,line in glyphs:
        for k in (0,len(line)//2,-1):
            u,v=line[k]
            rod(at((shift+u)*size,v*size,.149*size),at((shift+u)*size,v*size,.226*size),.021*size,brass,8)
        pipe([at((shift+u)*size,v*size,.225*size) for u,v in line],.024*size,tube)
    panel(1.384,0,.18,.016,.51,.026,brass,.003)
    for b in [-.257,.257]:
        panel(1.95,b,.188,.81,.013,.019,filament,0)

def frond(x,y,z,s,angle,length,rise,fall,green,pale):
    """A curved areca stem with tapered leaflets, a folded midrib and drooping tips."""
    u=Vector((cos(angle),sin(angle),0))
    v=Vector((-sin(angle),cos(angle),0))
    up=Vector((0,0,1))
    def axis(t):
        return Vector((x,y,z))+s*(u*length*t*t+up*(rise*t-fall*t*t))
    for j in range(10):
        t=j*.1
        rod(axis(t),axis(t+.1),.008*s,pale,5)
        if j<3: continue
        for d in (-1,1):
            a=axis(t+.021*d)
            w=(.095+.123*sin(pi*t))*s
            end=a+(d*v*.84+u*(.47+.78*t)-up*(.22+.50*t))*w
            mid=(a+end)*.5+up*.042*s
            half=(u*.86-v*d*.47)*(.026*s)
            bm=geom(green if (j+d)%4 else pale,0)
            pts=[a,mid-half,mid+up*.009*s,mid+half,end]
            o,b,c,e,f=[bm.verts.new(p) for p in pts]
            for face in [(o,b,c),(o,c,e),(b,f,c),(c,f,e)]:
                bm.faces.new(face)
