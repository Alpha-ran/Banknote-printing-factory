"""Build the authored Soi 17 set and export rigged rigid parts. Run with Blender --background."""
import bpy, bmesh, math, os, sys
from pathlib import Path
from mathutils import Vector, Matrix, Euler
import numpy as np
from math import sin, cos, pi
root=Path(__file__).resolve().parents[1]
out=root/'build'/'models'
out.mkdir(parents=True,exist_ok=True)
assets=root/'models'
assets.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
rng=np.random.default_rng(1717)
N=512
def noise(s):
    a=rng.random((s,s))
    q=np.arange(N)*s/N
    k=q.astype(int)
    f=q-k
    f=f*f*(3-2*f)
    a=a[:,k]*(1-f)+a[:,(k+1)%s]*f
    return a[k]*(1-f[:,None])+a[(k+1)%s]*f[:,None]
grain=noise(N)
scale=noise(7)*.29+noise(20)*.29+noise(60)*.21+noise(120)*.12+grain*.09
def surface(name,hexcolor,metal,rough,wear=0):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    c=np.array([int(hexcolor[i:i+2],16) for i in (0,2,4)])/255
    bs=m.node_tree.nodes.get("Principled BSDF")
    bs.inputs['Metallic'].default_value=metal
    bs.inputs['Roughness'].default_value=rough
    bs.inputs['Base Color'].default_value=(*np.power(c,2.2),1)
    if wear:
        pat=np.roll(scale,len(name)*47,axis=1)
        tone=np.clip(.77+.43*(pat-.5)+.25*grain,.22,1.25)
        pix=c*tone[:,:,None]
        if wear==1:
            flake=np.clip((pat+.08*grain-.687)*20,0,1)[:,:,None]
            pix=pix*(1-flake)+flake*np.array([.38,.285,.20])
            mask=np.clip((pat-.718)*39,0,1)[:,:,None]
            pix=pix*(1-mask)+mask*np.array([.6,.59,.54])
        if wear==2:
            pix*=np.clip(.94+.5*(pat-.5)+.18*(grain-.5),.34,1.25)[:,:,None]
        for j in range(80 if wear==1 else 28):
            x,y=rng.integers(0,N,2)
            pix[y:y+1,x:x+rng.integers(3,39)]*=rng.uniform(.42,1.68)
        if name in ["Petrol cotton","Woven trim","Indigo twill"]:
            pix=c*.62+pix*.38
        if name in ["Petrol cotton","Indigo twill","Woven trim"]:
            fade=np.clip((pat-.584)*3.2,0,.26)[:,:,None]
            grease=np.clip((.35-pat)*3.8,0,.32)[:,:,None]
            pix=pix*(1-grease)*(1-fade)+fade*np.array([.42,.445,.373])
            pix*=1+.038*np.sin(np.arange(N)[:,None,None]*2.62)
        if name.endswith((" garment"," trousers")):
            pix=c*.81+pix*.19
        if wear==3:
            pix=c*(.973+.084*(pat-.5)+.052*(grain-.5))[:,:,None]
            pix[:,:,0]+=.011*(pat-.5)
        im=bpy.data.images.new(name+'_worn',N,N,alpha=False)
        rgba=np.ones((N,N,4),dtype=np.float32)
        rgba[:,:,:3]=np.clip(pix,0,1)
        im.pixels.foreach_set(rgba.ravel())
        im.update()
        im.pack()
        tex=m.node_tree.nodes.new('ShaderNodeTexImage')
        tex.image=im
        tex.location=(-510,300)
        m.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
        bump=m.node_tree.nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value=.27
        bump.inputs['Distance'].default_value=.026 if wear==2 else .007
        bump.location=(-260,-220)
        m.node_tree.links.new(tex.outputs['Color'],bump.inputs['Height'])
        m.node_tree.links.new(bump.outputs['Normal'],bs.inputs['Normal'])
    return m
steel=surface("Brushed steel","acb6b7",.78,.29,1)
iron=surface("Black oxide","30383d",.48,.5,1)
jade=surface("Aged jade enamel","31776a",.31,.39,1)
red=surface("Oxblood enamel","a44030",.29,.38,1)
brass=surface("Patinated bronze","be8442",.61,.4,1)
floor=surface("Pitted cement","767568",.015,.83,2)
plaster=surface("Lime wash","a19577",0,.87,2)
leather=surface("Bench vinyl","355753",.02,.51,2)
wood=surface("Oak","905635",.01,.67,2)
card=surface("Kraft","c1935a",0,.84,2)
paper=surface("Stock","e3d6b4",0,.68)
gold=surface("Signal yellow","e8ad3e",.12,.52,1)
ink=surface("Carbon","141c22",.09,.59)
blue=surface("Wired glass","487783",.29,.26)
lamp=surface("Porcelain","d2f4dc",.09,.26)
sp=lamp.node_tree.nodes.get("Principled BSDF")
(sp.inputs.get("Emission Color") or sp.inputs.get("Emission")).default_value=(.44,.85,.74,1)
sp.inputs['Emission Strength'].default_value=1.4
parts={}
group='Architecture'
def obj(name,mesh=None):
    o=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(o)
    return o
def pivot(name,pos):
    global group
    group=name
    parts[name]=(obj(name),{})
    parts[name][0].location=pos
def geom(mat,bev):
    batches=parts[group][1]
    key=(mat,bev)
    if key not in batches:batches[key]=bmesh.new()
    return batches[key]
def box(p,d,m=iron,b=.012,rot=(0,0,0)):
    bm=geom(m,min(b,min(d)*.31))
    tr=Matrix.Translation(p)@Euler(rot).to_matrix().to_4x4()@Matrix.Diagonal((*d,1))
    bmesh.ops.create_cube(bm,size=1,matrix=tr,calc_uvs=False)
def rod(p,q,r,m=steel,n=24):
    v=Vector(q)-Vector(p)
    bm=geom(m,0)
    tr=Matrix.Translation(Vector(p)+v*.5)@v.to_track_quat('Z','Y').to_matrix().to_4x4()
    bmesh.ops.create_cone(bm,cap_ends=True,cap_tris=False,segments=n,radius1=r,radius2=r,depth=v.length,matrix=tr,calc_uvs=False)
def ring(cx,cy,cz,r,w,depth,m,n=48):
    bm=geom(m,0)
    rows=[]
    for i in range(n):
        t=i*2*pi/n
        rows.append([bm.verts.new((cx+a*cos(t),cy+y,cz+a*sin(t))) for a,y in [(r,-depth/2),(r,depth/2),(r-w,depth/2),(r-w,-depth/2)]])
    for i,row in enumerate(rows):
        for k in range(4):
            j=(k+1)%4
            bm.faces.new((row[k],row[j],rows[i-1][j],rows[i-1][k]))
def pipe(points,r,m):
    for p,q in zip(points,points[1:]):rod(p,q,r,m,16)
    for p in points[1:-1]:
        bmesh.ops.create_icosphere(geom(m,0),subdivisions=2,radius=r*1.06,matrix=Matrix.Translation(p))
def dial(x,y,z):
    rod((x,y,z),(x,y-.11,z),.177,brass)
    rod((x,y-.11,z),(x,y-.13,z),.145,paper)
    for j in range(9):
        t=j*pi/8
        box((x+.117*cos(t),y-.135,z+.117*sin(t)),(.032,.011,.008),ink,0,(0,-t,0))
    rod((x,y-.15,z),(x+.058,y-.15,z+.083),.011,red)
def console(x,y,z):
    box((x,y,z),(.4,.26,.52),iron,.04)
    box((x,y-.14,z+.09),(.31,.035,.16),ink)
    box((x,y-.16,z+.09),(.22,.013,.072),lamp)
    for i,col in enumerate([red,gold,jade]):
        rod((x-.12+.12*i,y-.13,z-.11),(x-.12+.12*i,y-.205,z-.11),.044,col)
def base(x,w,m):
    for t in [-1,1]:
        box((x+t*(w*.5-.2),0,.12),(.29,1.65,.23),iron,.04)
    box((x,0,.26),(w+.12,1.61,.15),iron,.038)
    box((x,0,.56),(w,1.4,.59),m,.059)
    box((x,0,.87),(w+.09,1.5,.088),steel,.02)
    for t in [-1,1]:
        xx=x+t*w*.239
        box((xx,-.71,.565),(w*.419,.045,.39),iron)
        for j in range(5):
            box((xx,-.742,.42+j*.068),(w*.355,.044,.034),m,.008,(-.24,0,0))
        for r in [-1,1]:
            for z in [.41,.711]:
                rod((xx+r*w*.185,-.719,z),(xx+r*w*.185,-.77,z),.024,steel,6)
def export_set(model, animate_face=False):
    # Planar coordinates are scaled per metre. Preserve editable bevel modifiers in the blend.
    for tag,(parent,groups) in parts.items():
        for (mat,bev),bm in groups.items():
            bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
            bm.normal_update()
            uv=bm.loops.layers.uv.new("UVMap")
            for face in bm.faces:
                axis=max(range(3),key=lambda j:abs(face.normal[j]))
                for loop in face.loops:
                    v=loop.vert.co
                    if tag=="Portrait":
                        loop[uv].uv=(.5+v.x*5,v.z/.26)
                        continue
                    loop[uv].uv=(v[(axis+1)%3]*.68+.31,v[(axis+2)%3]*.68+.53)
            mesh=bpy.data.meshes.new(tag+"_"+mat.name)
            bm.to_mesh(mesh)
            bm.free()
            mesh.update()
            if hasattr(mesh,"use_auto_smooth"):
                mesh.use_auto_smooth=True
                mesh.auto_smooth_angle=math.radians(46)
            for poly in mesh.polygons: poly.use_smooth=True
            o=obj(mesh.name,mesh)
            o.parent=parent
            mesh.materials.append(mat)
            if animate_face and tag=="Portrait":
                from portrait import expression
                expression(o)
            if bev>.002:
                mesh.materials.append(steel if mat in (jade,red,iron,brass) else mat)
                mod=o.modifiers.new("Edge break","BEVEL")
                mod.width=bev
                mod.segments=3
                mod.material=1
                mod.harden_normals=True
                o.modifiers.new("Face normals","WEIGHTED_NORMAL")
    bpy.context.view_layer.update()
    # A Blender bump height field is not a tangent-space RGB normal.
    # Keep bump for Cycles, export albedo and metal/roughness independently.
    links=[]
    for material in bpy.data.materials:
        if not material.use_nodes: continue
        t=material.node_tree
        for link in list(t.links):
            if link.from_node.type=="BUMP" and link.to_socket.name=="Normal":
                links.append((t,link.from_socket,link.to_socket))
                t.links.remove(link)
    bpy.ops.export_scene.gltf(filepath=str(assets/(model+'.glb')),export_format='GLB',export_apply=not animate_face,export_morph=True,export_yup=True,export_cameras=False,export_lights=False)
    for t,src,dst in links: t.links.new(src,dst)
    import json
    with (assets/(model+'.glb')).open('rb') as stream:
        stream.seek(12)
        size=int.from_bytes(stream.read(4),'little')
        stream.read(4)
        materials=json.loads(stream.read(size))['materials']
        if model in ('Bar','Frontage','Penang'):
            for name in ('Sailom teak','Smoked walnut','Rattan screen'):
                mat=next(m for m in materials if m['name']==name)
                assert 'normalTexture' in mat, name+' missing tangent normals'
                assert 'metallicRoughnessTexture' in mat['pbrMetallicRoughness'], name+' missing roughness'
        else:
            assert not any('normalTexture' in m for m in materials)
        assert any('baseColorTexture' in m['pbrMetallicRoughness'] for m in materials)

def area(name,at,power,color,scale):
    a=bpy.data.lights.new(name,'AREA')
    a.energy=power
    a.size=scale
    a.color=color
    l=bpy.data.objects.new(name,a)
    scene.collection.objects.link(l)
    l.location=at
    l.rotation_euler=(Vector((0,1,.5))-l.location).to_track_quat('-Z','Y').to_euler()
if __name__ == "__main__":
    pivot("JadeHull",(-2.35,4.02,0))
    base(0,2.65,jade)
    for s in [-1,1]:
        x=s*1.035
        box((x,.055,1.23),(.377,1.31,.77),jade,.09)
        box((x,.065,1.67),(.405,1.19,.134),iron,.038)
        box((x,.065,1.77),(.36,1.08,.128),jade,.055)
        for j in [-.36,.46]:
            rod((x,j,1.8),(x,j,1.885),.069,steel,6)
        for j in range(5):
            box((x,-.61,1.18+j*.072),(.33,.061,.029),steel,.006)
        pipe([(x,.61,1.86),(x,.8,1.98),(s*.78,.82,2),(s*.78,.82,1.21)],.027,brass)
    for y,z,r,m in [(.53,1.38,.145,ink),(-.41,1.27,.137,iron)]:
        rod((-.9,y,z),(.9,y,z),r,m,38)
    box((.17,-.56,.987),(1.35,.67,.09),iron,.02,(.14,0,0))
    for i in range(5):
        box((.17,-.61,1.02+.018*i),(1.01,.47,.015),paper,.003,(.14,0,0))
    for j in range(4):
        box((-.22+.255*j,-.61,1.115),(.202,.34,.009),blue,0,(.14,0,0))
        box((-.22+.255*j,-.61,1.13),(.104,.13,.009),brass,0,(.14,0,0))
    dial(-1.04,-.39,1.98)
    console(1.08,-.686,1.51)
    pivot("MainDrum",(-2.35,4.08,1.482))
    rod((-.91,0,0),(.91,0,0),.291,steel,64)
    for x in [-.802,-.726,.726,.802]:rod((x-.022,0,0),(x+.022,0,0),.305,brass,48)
    box((0,0,.289),(1.36,.017,.01),iron,0)
    pivot("Flywheel",(-3.29,3.17,.98))
    for r,w,d,m in [(.554,.075,.138,red),(.478,.032,.117,steel),(.197,.08,.137,brass)]:ring(0,0,0,r,w,d,m)
    for i in range(4):
        box((0,0,0),(.976,.081,.068),red,.018,(0,i*pi/4,0))
    for j in range(32):
        t=2*pi*j/32
        box((.564*cos(t),.037,.564*sin(t)),(.073,.075,.069),iron,.009,(0,-t,0))
    rod((0,-.144,0),(0,.27,0),.119,steel,12)
    rod((0,-.18,0),(0,-.137,0),.069,iron,6)
    rod((.376,0,0),(.376,-.233,0),.041,brass)
    pivot("CoralHull",(1.8,4.02,0))
    base(0,1.71,red)
    box((0,.405,1.38),(1.66,.563,1.07),red,.083)
    for x in [-.67,.67]:
        rod((x,-.406,.9),(x,-.406,1.92),.077,steel)
        for z in [.94,1.756]:rod((x,-.406,z),(x,-.406,z+.107),.113,brass)
        box((x,.015,1.37),(.265,.33,.94),iron,.037)
    box((0,.017,1.956),(1.79,1.34,.418),red,.097)
    box((0,.081,2.184),(1.42,.86,.086),iron,.021)
    for j in range(10):
        box((-.599+j*.132,.081,2.246),(.053,.71,.064),steel,.013)
    for x in [-.67,.67]:
        rod((x,-.662,1.962),(x,-.711,1.962),.069,steel,6)
    box((0,-.459,.962),(1.157,.665,.106),steel)
    for j in range(3):
        box((-.31+.31*j,-.463,1.027),(.236,.43,.027),paper)
        box((-.31+.31*j,-.463,1.05),(.17,.224,.013),blue)
    dial(-.412,-.648,1.983)
    console(.694,-.66,1.684)
    pivot("Platen",(1.8,3.61,1.49))
    rod((0,0,0),(0,0,.552),.158,steel)
    box((0,0,0),(1.18,.708,.165),iron,.025)
    for j in range(7):
        box((-.482+j*.16,-.363,0),(.083,.028,.159),gold,.004,(0,.316,0))
    pivot("Masonry",(0,0,0))
    box((0,-1,-.229),(24.24,14.24,.377),iron,.035)
    for i in range(24):
        for j in range(14):
            box((i-11.5,j-7.5,-.04),(.993,.993,.079),floor,.008)
    pivot("RearWall",(0,2,0))
    box((0,4,1.61),(24.21,.24,3.34),plaster)
    box((0,3.84,.69),(24,.142,1.38),jade)
    for x in [-11.86,-9.34,-5.8,-3.91,-.34,3.24,5.82,9.34,11.86]:
        box((x,3.612,1.67),(.25,.437,3.35),iron)
        for z in [.19,2.94]:
            box((x,3.6,z),(.35,.5,.266),steel)
    for x in [-7.57,-2.12,1.49,7.57]:
        box((x,3.716,2.154),(3.12,.15,1.408),iron)
        for i in range(6):
            box((x-1.27+.506*i,3.611,2.154),(.462,.06,1.3),blue)
        for j in range(4):
            box((x,3.54,1.579+j*.373),(3.03,.126,.038),steel)
        box((x,3.17,2.895),(2.31,.38,.15),iron)
        rod((x-1.056,2.958,2.849),(x+1.056,2.958,2.849),.047,lamp)
    for z in [3.12,3.34]:
        rod((-11.84,3.53,z),(11.84,3.53,z),.078,brass)
        for i in range(9):
            x=-5.44+i*.999
            rod((x,3.53,z),(x+.067,3.53,z),.101,steel)
    box((-.327,2.903,2.52),(1.936,.113,.588),ink)
    for z in [2.26,2.78]:box((-.327,2.84,z),(1.86,.029,.02),red)
    box((-4.894,3.58,2.08),(1.49,.32,1.59),ink)
    ring(-4.894,3.31,2.08,.661,.069,.17,steel)
    for i in range(7):
        rod((-5.41+i*.169,3.192,1.63),(-5.41+i*.169,3.192,2.51),.011,iron)
    pivot("FanRotor",(-4.894,5.307,2.08))
    for j in range(6):
        t=j*pi/3
        box((.312*cos(t),0,.312*sin(t)),(.49,.037,.182),steel,.011,(.42,-t,0))
    rod((0,-.099,0),(0,.15,0),.113,brass)
    pivot("Sides",(0,0,0))
    for x in [12]:
        box((x,-1,1.638),(.172,14,3.29),plaster)
        box((x,-1,3.315),(.23,14,.099),iron)
    pivot("ServiceBays",(0,0,0))
    # Aisles link two loading bays, a paper store and the work floor.
    for side in [-1,1]:
        for x in [5.92,9.63]:
            box((side*x,-1.9,.005),(.044,13.3,.009),gold,0)
        for y in [4.65,-.28,-4.62,-8.55]:
            for x in [6.28,9.27]:
                box((side*x,y,.006),(.73,.055,.01),gold,0)
        for y in ([-6.82,1.32,3.42] if side==1 else [3.42]):
            x=4.56 if side>0 and y>0 else side*11.014
            for dx in [-.63,.63]:
                for dy in [-.88,.88]:
                    box((x+dx,y+dy,1.07),(.082,.082,2.14),jade)
            for tier in range(3):
                z=.12+tier*.75
                box((x,y,z),(1.42,1.88,.104),iron)
                box((x,y-.91,z), (1.43,.055,.084),brass)
                for col in [-.325,.325]:
                    for dy in [-.4,.4]:
                        box((x+col,y+dy,z+.32),(.59,.74,.51),card if side==1 else paper)
                        box((x+col,y+dy,z+.32),(.07,.75,.52),paper if side==1 else wood)
        for j in range(3):
            x=side*9.618 if side<0 else 5.78
            yy=3.983-j*.772
            rod((x,yy,0),(x,yy,.94),.324,[jade,red,steel][j])
            for z in [.05,.5,.91]:
                rod((x,yy,z),(x,yy,z+.045),.339,iron)
            rod((x+.17,yy,.94),(x+.17,yy,.988),.056,brass)
        if side>0:
            for z in [1.6,2.08]:
                rod((11.66,.21,z),(11.66,-7.82,z),.095,brass)
    box((10.65,4.61,.945),(1.94,1.83,1.89),iron)
    box((10.65,4.61,1.91),(1.94,1.83,.05),steel)
    pivot("Stair",(10.65,0,0))
    for i in range(8):
        h=(i+1)*.237
        box((0,1.03+i*.34,h*.5),(1.94,.337,h),iron)
        box((0,1.03+i*.34,h),(1.97,.338,.052),steel)
        box((0,.88+i*.34,h+.031),(1.977,.041,.034),gold)
    for x in [-1,1]:
        for i in range(4):
            rod((x,1+i*.72,.2+i*.5),(x,1+i*.72,1.168+i*.5),.039,steel)
        rod((x,.88,1.086),(x,3.42,2.85),.053,brass)
    pivot("FloorDetails",(0,0,0))
    for x in [-2.35,1.8]:
        box((x,3.98,.011),(3.1,2.17,.022),iron)
        for i in range(15):
            box((x-1.41+i*.2,2.99,.029),(.093,.147,.009),gold,0,(0,0,-.38))
        for s in [-1,1]:
            box((x+1.59*s,3.671,.009),(.045,2.644,.013),gold)
    for i in range(3):
        x=-2.71+i*2.71
        box((x,-3.419,.008),(2.66,.32,.014),ink)
        for j in range(24):
            box((x-1.249+j*.108,-3.419,.023),(.052,.303,.029),steel)
    pivot("SupplyRack",(-4.95,3.88,0))
    for x in [-.526,.526]:
        for y in [-.798,.798]:
            box((x,y,.957),(.065,.061,1.91),steel)
    for i in range(3):
        z=.183+i*.623
        box((0,0,z),(1.16,1.72,.07),iron)
        for y in [-.379,.38]:
            for j in range(6):box((0,y,z+.075+j*.062),(.91,.678,.056),card if j==0 else paper)
    for j in range(3):
        x=-.42+j*.424
        rod((x,-1.64,0),(x,-1.64,.585),.187,[brass,jade,red][j])
        for z in [.055,.56]:rod((x,-1.64,z),(x,-1.64,z+.039),.2,steel)
    pivot("BreakArea",(-4.85,-2.49,0))
    box((0,0,.32),(1.09,2.173,.456),wood,.09)
    for i in range(3):
        y=-.68+i*.68
        box((0,y,.602),(.925,.671,.25),leather,.079)
        box((-.442,y,.94),(.232,.654,.793),leather,.071)
    rod((.92,-.72,0),(.92,-.72,.535),.257,red)
    rod((.92,-.72,.535),(.92,-.72,.6),.365,wood)
    rod((.706,-.72,.6),(.706,-.72,1.04),.085,red)
    rod((.706,-.72,1.04),(.706,-.72,1.11),.092,steel)
    pivot("Cart",(7.73,-6.71,0))
    for x in [-.74,.74]:
        for y in [-.67,.67]:rod((x,y,.151),(x+.104,y,.151),.146,ink)
    box((0,0,.32),(1.9,1.725,.12),steel)
    for i in range(2):
        for j in range(2):
            for k in range(1+(i+j)%2):
                x,y,z=-.444+i*.87,-.42+j*.84,.668+k*.565
                box((x,y,z),(.817,.784,.548),card,.018)
                box((x,y,z),(.079,.793,.562),paper)
                box((x+.21,y-.398,z),(.204,.012,.142),paper)
    pipe([(.91,-.687,.36),(.91,-.687,1.37),(.91,.687,1.37),(.91,.687,.36)],.041,iron)
    # Workshop bench, tool drawers, pegboard, looped hoses and switchgear.
    for s in [-1,1]:
        pivot("Maintenance" if s<0 else "BenchEast",(0,3.04,0))
        x=s*7.78
        for dx in [-1.16,1.16]:
            for dy in [-.38,.38]:
                box((x+dx,1.68+dy,.45),(.095,.094,.9),iron)
                box((x+dx,1.68+dy,.057),(.145,.144,.112),steel)
        box((x,1.68,.943),(2.62,1.02,.119),wood,.025)
        box((x,2.143,1.73),(2.52,.12,1.4),iron,.025)
        for j in range(11):
            xx=x-1.05+.21*j
            box((xx,2.06,1.73),(.036,.036,1.29),steel)
            if j<5:
                h=.31+.054*j
                rod((xx,1.98,2.19),(xx,1.98,2.19-h),.024,steel,8)
                ring(xx,1.98,2.21,.06,.021,.035,steel,16)
                box((xx,1.98,2.19-h),(.079,.061,.112),red if j%2 else brass)
        box((x,1.96,2.45),(2.61,.438,.118),jade)
        box((x,1.855,2.38),(2.36,.11,.046),lamp)
        for j in range(4):
            box((x-.59,1.653,.17+j*.199),(1.011,.771,.175),red,.022)
            box((x-.59,1.243,.19+j*.199),(.562,.045,.041),steel)
        for j in range(4):
            ring(x+.62,1.93-.027*j,1.79,.404-j*.045,.034,.044,brass if s==1 else red,32)
        pipe([(x+.88,1.92,1.78),(x+1.03,1.66,1.36),(x+.95,1.41,1.044),(x+.68,1.38,1.044)],.018,ink)
        for j in range(3):
            xx=x-.86+j*.244
            rod((xx,1.77,1.001),(xx,1.77,1.293),.094,[jade,red,steel][j])
            rod((xx,1.77,1.25),(xx,1.77,1.266),.097,paper)
        box((x+.13,1.46,1.019),(.412,.343,.033),paper,.002,(0,0,.23))
        box((x+.13,1.46,1.041),(.276,.023,.022),ink,.003,(0,0,.56))
        # Swivelling bench vise with two steel jaws and sliding screw handle.
        vx=x+.57
        rod((vx,1.39,1.004),(vx,1.39,1.091),.171,iron)
        box((vx,1.39,1.155),(.508,.151,.145),jade,.029)
        for dx in [-.127,.063]:
            box((vx+dx,1.39,1.261),(.103,.291,.215),jade,.019)
            box((vx+dx,1.39,1.352),(.118,.304,.042),steel,.007)
        rod((vx-.407,1.39,1.155),(vx-.214,1.39,1.155),.033,steel)
        rod((vx-.371,1.268,1.027),(vx-.371,1.525,1.302),.013,steel)
        for j in range(5):
            box((x-.019,1.338+j*.051,1.04),(.17,.006,.003),iron,0,(0,0,.23))
        for j in range(3):
            xx=x-.956+j*.261
            rod((xx,1.25,1.026),(xx+.157,1.361,1.026),.026,red if j==1 else brass)
            rod((xx+.157,1.361,1.026),(xx+.301,1.46,1.026),.009,steel)
        pivot("ServiceCartWest" if s<0 else "ServiceCartEast",(-.913 if s<0 else .913,6.414,0))
        # Upright gas-free hydraulic service trolley with removable trays.
        for dx in [-.48,.48]:
            for dy in [-.28,.28]:
                xx=x+dx;yy=-3+dy
                rod((xx-.04,yy,.13),(xx+.04,yy,.13),.128,ink)
                rod((xx,yy,.221),(xx,yy,1.019),.031,steel)
        for z in [.27,.624,.989]:
            box((x,-3,z),(1.114,.719,.095),jade if s==1 else red,.023)
            box((x,-3,z+.05),(1.041,.645,.017),iron)
        pipe([(x+.51,-3.29,.95),(x+.68,-3.29,1.156),(x+.68,-2.71,1.156),(x+.51,-2.71,.95)],.027,steel)
        for j in range(3):
            box((x-.29+j*.295,-3,1.084),(.232,.441,.064),[red,steel,brass][j])
        pivot('LockerWest' if s<0 else 'LockerEast',(0,0,0))
        for j in range(3):
            xx=s*(9.92+j*.67) if s<0 else 4.01+j*.65
            box((xx,5.17,1.25),(.623,.74,2.49),iron)
            box((xx,4.774,1.257),(.574,.068,2.377),leather,.014)
            for z in [.35,2.16]:
                for a in range(4):box((xx,4.72,z+a*.053),(.368,.041,.024),iron)
            box((xx+.189,4.694,1.236),(.034,.087,.235),brass)
            box((xx,4.731,1.929),(.184,.028,.083),paper)
        # conduit, junctions, wall gauges
        xx=s*2.111
        for i in range(3):
            pipe([(xx+.099*i,5.34,.08),(xx+.099*i,5.34,.477),(xx+.34+.099*i,5.34,.76),(xx+.34+.099*i,5.34,1.173)],.031,steel)
        box((xx+.415,5.268,.941),(.634,.26,.83),iron)
        dial(xx+.411,5.124,1.032)
    # Filing shelf, time clock and framed notices behind the break area.
    pivot("TimeClock",(15.62,0,0))
    box((-7.81,-5.889,.74),(2.83,.958,1.482),wood,.053)
    for j in range(3):
        xx=-8.693+j*.87
        for k in range(3):
            z=.266+k*.466
            box((xx,-6.38,z),(.806,.068,.41),iron)
            box((xx,-6.421,z+.03),(.211,.04,.081),paper)
            box((xx,-6.47,z-.084),(.318,.056,.044),brass)
    box((-7.81,-5.54,2.17),(2.733,.125,1.373),wood)
    box((-7.81,-5.62,2.17),(2.561,.066,1.198),leather)
    for j in range(4):
        xx=-8.746+j*.42
        box((xx,-5.665,2.22),(.361,.021,.65),paper,.002,(0,.101*sin(j*3.76),0))
        box((xx,-5.689,2.31),(.245,.007,.004),iron)
        rod((xx,-5.693,2.493),(xx,-5.732,2.493),.026,red)
    ring(-6.94,-5.694,2.3,.293,.032,.092,brass)
    rod((-6.94,-5.704,2.3),(-6.94,-5.746,2.3),.263,paper)
    for k in range(12):
        t=k*pi/6
        box((-6.94+.223*sin(t),-5.75,2.3+.223*cos(t)),(.014,.012,.049),iron,0,(0,t,0))
    for k in range(4):
        box((-8.83,-6.075,1.502+.038*k),(.492,.397,.036),paper,.006,(0,0,k*.107))
    pivot("CoolerCabinet",(1.747,-.818,0))
    # Break cooler and stacked returnable water bottles.
    box((7.65,-6.079,.682),(1.59,1.146,1.36),leather,.051)
    box((7.65,-6.679,.68),(1.49,.088,1.23),jade,.027)
    box((7.65,-6.73,.93),(1.34,.022,.102),ink)
    for xx in [7.353,7.958]:
        rod((xx,-6.199,1.36),(xx,-6.199,1.978),.239,blue)
        rod((xx,-6.199,1.977),(xx,-6.199,2.079),.111,steel)
        for z in [1.452,1.79,1.931]:rod((xx,-6.199,z),(xx,-6.199,z+.031),.248,iron)
    pivot("Safety",(0,0,0))
    for xx in [-.68,3.38]:
        box((xx,5.189,.607),(.44,.441,1.23),iron)
        rod((xx,4.924,.101),(xx,4.924,.836),.178,red)
        rod((xx,4.924,.41),(xx,4.924,.64),.18,paper)
        box((xx,4.924,.932),(.37,.071,.051),brass)
        pipe([(xx,4.924,.84),(xx+.234,4.886,1.034),(xx+.254,4.781,.489)],.027,ink)
    # Soi 17 staff corner. Each enamel layer, lid, spoon and condiment is a mesh.
    pivot("Supper",(0,0,0))
    rice=surface("Jasmine rice","fff3cc",0,.83)
    basil=surface("Basil","397638",0,.68)
    curry=surface("Stir fry","833719",0,.56)
    mango=surface("Egg yolk","f49c15",0,.33)
    enamel=surface("Enamel","c3e4d6",.13,.26)
    def dish(x,y,z,r,h,m,n=24):
        rod((x,y,z),(x,y,z+h),r,m,n)
    def bead(x,y,z,rx,ry,rz,m):
        bmesh.ops.create_icosphere(geom(m,0),subdivisions=2,radius=1,matrix=Matrix.Translation((x,y,z))@Matrix.Diagonal((rx,ry,rz,1)))
    import random
    food=random.Random(158)
    tx,ty=-2.94,-3.66
    for dx in [-.83,.83]:
        for dy in [-.373,.373]:
            rod((tx+dx,ty+dy,.021),(tx+dx,ty+dy,.746),.036,steel)
            dish(tx+dx,ty+dy,0,.045,.059,ink)
        rod((tx+dx,ty-.373,.276),(tx+dx,ty+.373,.276),.026,steel)
    box((tx,ty,.756),(1.953,.954,.087),wood,.026)
    box((tx,ty,.801),(1.904,.917,.01),leather,.003)
    # Woven plaid lunch cloth
    for i in range(16):
        box((tx-.897+i*.12,ty,.809),(.024,.909,.004),red if i%3==0 else jade,0)
    for i in range(8):
        box((tx,ty-.416+i*.12,.811),(1.907,.021,.003),paper if i%3==0 else jade,0)
    for xx in [tx-.532,tx+.389]:
        yy=ty-.144
        for r,z,h,m in [(.18,.814,.022,enamel),(.216,.836,.018,blue),(.208,.854,.008,paper)]:
            dish(xx,yy,z,r,h,m,48)
        bead(xx-.053,yy,.869,.104,.139,.057,rice)
        for j in range(105):
            a=food.uniform(0,2*pi)
            r=food.random()**.5
            bead(xx-.056+.1*r*cos(a),yy+.131*r*sin(a),.874+.05*math.sqrt(max(0,1-r*r)),.01,.005,.006,rice if j%4 else paper)
        for j in range(148):
            a=food.uniform(0,2*pi)
            r=food.random()**.5
            bead(xx+.082+.075*r*cos(a),yy+.123*r*sin(a),.876+.035*(1-r)+food.random()*.009,food.uniform(.007,.018),food.uniform(.007,.015),food.uniform(.006,.015),[basil,curry,curry,wood,curry,curry,red][j%7])
        for j in range(7):
            a=j*pi/3.5
            bead(xx+.082+cos(a)*.044,yy+.07*sin(a),.92,.021,.009,.006,basil)
        for j in range(3):
            dish(xx+(j-1)*.046,yy+.156,.871+.004*j,.036,.008,basil)
            dish(xx+(j-1)*.046,yy+.156,.879+.004*j,.031,.002,enamel)
        for j in range(8):
            t=j*pi/4
            bead(xx-.054+.042*cos(t),yy+.014+.049*sin(t),.927,.048,.041,.009,rice)
        bead(xx-.054,yy+.014,.932,.045,.047,.023,mango)
        for dx in [-.25,.25]:
            rod((xx+dx,yy-.131,.829),(xx+dx,yy+.078,.829),.009,steel)
            if dx<0:
                for dd in [-.018,-.006,.006,.018]:
                    rod((xx+dx+dd,yy+.071,.829),(xx+dx+dd,yy+.127,.829),.003,steel)
                box((xx+dx,yy+.072,.829),(.044,.025,.008),steel)
            else:bead(xx+dx,yy+.102,.83,.029,.046,.009,steel)
    # Steel condiment rack, chilli flakes, vinegar, fish sauce, sugar.
    box((tx,ty+.226,.835),(.597,.177,.031),steel)
    for j,m in enumerate([red,brass,curry,rice]):
        xx=tx-.225+j*.15
        dish(xx,ty+.226,.85,.062,.114,m)
        dish(xx,ty+.226,.949,.068,.022,steel)
        bead(xx,ty+.226,.983,.015,.015,.014,ink)
        rod((xx+.046,ty+.226,.939),(xx+.071,ty+.205,1.044),.006,steel)
    pipe([(tx-.321,ty+.226,.857),(tx-.321,ty+.226,1.086),(tx+.321,ty+.226,1.086),(tx+.321,ty+.226,.857)],.009,steel)
    xx,yy=tx-.741,ty+.19
    for j in range(3):
        dish(xx,yy,.813+j*.114,.119,.115,[enamel,jade,enamel][j])
        dish(xx,yy,.913+j*.114,.123,.018,iron)
    dish(xx,yy,1.157,.124,.025,jade)
    pipe([(xx-.129,yy,.849),(xx-.129,yy,1.246),(xx+.129,yy,1.246),(xx+.129,yy,.849)],.011,steel)
    # Small radio with a grooved tuner, speaker slats and telescopic antenna
    xx,yy=tx+.697,ty+.21
    box((xx,yy,.976),(.422,.16,.306),iron,.022)
    box((xx,yy-.085,.976),(.397,.022,.277),wood)
    for j in range(10):box((xx-.073,yy-.099,.877+j*.022),(.216,.011,.012),ink,.002)
    for j in range(2):rod((xx+.126,yy-.099,.926+j*.096),(xx+.126,yy-.125,.926+j*.096),.035,steel)
    box((xx+.12,yy-.1,1.066),(.131,.008,.029),paper)
    rod((xx+.13,yy,1.1),(xx+.287,yy,1.526),.006,steel)
    for xx in [tx-.53,tx+.39]:
        for dx in [-1,1]:
            for dy in [-1,1]:
                rod((xx+.166*dx,-4.457+.166*dy,0),(xx+.109*dx,-4.457+.109*dy,.398),.036,red)
        dish(xx,-4.457,.389,.229,.074,red)
        dish(xx,-4.457,.465,.054,.003,ink)
    # Freestanding enamel fan with separate driven impeller.
    pivot("Pedestal",(0,0,0))
    fx,fy=-5.32,-.786
    dish(fx,fy,0,.306,.092,jade)
    dish(fx,fy,.092,.224,.042,leather)
    dish(fx,fy,.134,.063,.791,jade)
    dish(fx,fy,.925,.038,.528,steel)
    rod((fx,fy+.162,1.48),(fx,fy-.131,1.48),.173,jade)
    for r in [.184,.293,.462]:
        ring(fx,fy-.273,1.48,r,.009,.016,steel,64)
    ring(fx,fy-.157,1.48,.465,.016,.136,jade,64)
    for j in range(36):
        t=j*pi/18
        rod((fx,fy-.279,1.48),(fx+.466*cos(t),fy-.266,1.48+.466*sin(t)),.005,steel,6)
    rod((fx,fy-.26,1.48),(fx,fy-.316,1.48),.086,brass)
    pivot("CoolRotor",(fx,fy-.17,1.48))
    for j in range(4):
        a=pi*j/2
        box((.216*cos(a),0,.216*sin(a)),(.383,.042,.159),leather,.022,(.28,-a,0))
    # Handwritten sign and ticket rack. Text and clock hands are set at runtime.
    pivot("ShiftBook",(15.62,0,0))
    box((-7.81,-5.527,2.996),(2.74,.12,.324),iron)
    box((-7.81,-5.601,2.996),(2.615,.019,.249),leather)
    for j in range(5):
        box((-7.731+.21*j,-6.044,1.527),(.192,.309,.065),[paper,jade,wood,red,paper][j],.004,(0,0,.092*j))
    pivot("EnamelCups",(1.747,-.818,0))
    for j in range(3):
        xx=7.16+.38*j
        dish(xx,-6.536,1.367,.062,.131,enamel)
        dish(xx,-6.536,1.499,.054,.006,ink)
    for name,h,w,y,m in [("MinuteNeedle",.211,.01,-5.783,ink),("HourNeedle",.145,.013,-5.796,red)]:
        pivot(name,(8.68,y,2.3))
        rod((0,0,-.038),(0,0,h),w,m)
    # Cutaway staff room and a flush service exit to the south.
    sheet=surface("Washed cotton","99b8ac",0,.91,2)
    blanket=surface("Indigo blanket","354969",0,.89,2)
    cement=surface("Asphalt","36393d",0,.94,2)
    linen=surface("Unbleached linen","dacbac",0,.92,2)
    bluecoat=surface("Ocean blue lacquer","2c677e",.56,.25,1)
    window=surface("Smoked windshield","253a49",.37,.16)
    tire=surface("Tread","1e2123",.02,.86)
    def soft(c,r,m):
        bmesh.ops.create_uvsphere(geom(m,0),u_segments=24,v_segments=12,radius=1,matrix=Matrix.Translation(c)@Matrix.Diagonal((*r,1)),calc_uvs=False)
    # Exterior service strip and louvered condensers along the west masonry.
    pivot("WestServices",(0,0,0))
    box((-15.1,-.86,-.123),(6.21,14.12,.223),cement)
    for j in range(6):
        x=-12.216-.194*j
        rod((x,5.93,.17),(x,-7.81,.17),.079,iron if j%2 else steel)
        for t in range(7):
            rod((x,5.23-t*1.89,.17),(x,5.146-t*1.89,.17),.103,brass)
    for j in range(5):
        y=4.79-2.647*j
        box((-14.079,y,.537),(1.337,1.81,1.072),iron,.064)
        box((-14.079,y,1.079),(1.248,1.66,.112),steel,.047)
        rod((-14.079,y,1.127),(-14.079,y,1.146),.531,ink,40)
        for t in range(6):
            a=t*pi/3
            box((-14.079+.276*cos(a),y+.276*sin(a),1.151),(.402,.12,.022),steel,.01,(0,0,a+.22))
        for t in range(13):box((-14.079,y-.51+t*.085,1.198),(1.092,.025,.027),iron)
    # Night clerk's station. All dimensions are local to the east wall.
    pivot("NightDesk",(11.74,-3.98,0))
    parts["NightDesk"][0].rotation_euler.z=-pi/2
    amber=surface("Tungsten diffuser","ffba63",.04,.32)
    bs=amber.node_tree.nodes.get("Principled BSDF")
    (bs.inputs.get("Emission Color") or bs.inputs.get("Emission")).default_value=(1,.26,.054,1)
    bs.inputs["Emission Strength"].default_value=2.1
    box((0,.177,1.68),(3.27,.093,3.36),leather)
    for j in range(17):
        box((-1.596+.199*j,.104,1.682),(.031,.053,3.345),iron)
    for s in [-1,1]:
        box((s*1.57,-.12,1.68),(.08,.486,3.371),iron)
    box((0,-.271,3.362),(3.28,.807,.084),iron)
    box((0,-.587,3.281),(2.044,.162,.106),brass)
    rod((-.904,-.58,3.201),(.904,-.58,3.201),.043,amber)
    # Wall phone with coiled cord and a rotary dial.
    box((-1.353,-.247,1.927),(.341,.197,.504),ink,.05)
    rod((-1.353,-.334,1.904),(-1.353,-.376,1.904),.129,brass,32)
    for i in range(10):
        a=i*.516
        rod((-1.353+.091*cos(a),-.377,1.904+.091*sin(a)),(-1.353+.091*cos(a),-.39,1.904+.091*sin(a)),.018,ink,10)
    box((-1.353,-.396,2.159),(.438,.097,.092),red,.032)
    for s in [-1,1]:box((-1.353+s*.171,-.39,2.121),(.096,.149,.118),red,.028)
    pipe([(-1.534-.021*cos(i*.96),-.386+.02*sin(i*.96),2.121-.009*i) for i in range(53)],.007,ink)
    # Folded betting sheets, desktop radio, antenna and brass keys.
    box((.986,-.67,1.666),(.56,.249,.353),wood,.039)
    box((.986,-.806,1.666),(.499,.033,.297),ink)
    for j in range(13):
        box((.781+j*.021,-.833,1.664),(.009,.02,.226),steel)
    box((1.148,-.837,1.73),(.135,.02,.052),amber)
    for j in range(2):rod((1.11+j*.08,-.851,1.61),(1.11+j*.08,-.877,1.61),.03,brass)
    rod((1.23,-.637,1.78),(1.397,-.632,2.43),.009,steel)
    for i in range(4):
        xx=-.84+.119*i
        ring(xx,-.246,1.982,.036,.007,.012,brass,16)
        box((xx,-.383,1.897),(.017,.019,.11),brass)
        box((xx+.016,-.253,1.853),(.041,.018,.029),brass)
    # Old boxing bills, fluorescent housings and wall wiring behind the presses.
    pivot("SoiBills",(0,0,0))
    for s in [-1,1]:
        x=s*2.14
        box((x,5.418,1.947),(1.427,.057,1.325),wood)
        for i in range(3):
            xx=x+(i-1)*.453
            box((xx,5.374,1.951),(.428,.024,1.202),[paper,card,paper][i])
            box((xx,5.35,2.363),(.395,.018,.279),[red,jade,ink][i])
            for t in [-1,1]:
                if i==1:continue
                rod((xx+t*.091,5.334,2.028),(xx+t*.091,5.318,2.028),.061,ink,16)
                box((xx+t*.091,5.322,1.872),(.131,.019,.188),red if i==2 and t<0 else ink,.004,(0,t*.26,0))
                for q in [-1,1]:
                    rod((xx+t*.091+q*.061,5.307,1.977),(xx+t*.091+q*.061,5.292,1.977),.034,red,10)
            if i==1:
                ring(xx,5.306,1.948,.168,.021,.018,red,32)
                for t in [-1,1]:
                    box((xx+.055*t,5.301,1.936),(.081,.02,.143),red,.008,(0,.22*t,0))
                    rod((xx+.052*t,5.303,1.977),(xx+.052*t,5.279,1.977),.057,red,16)
            for j in range(5):
                box((xx,5.344,1.451+j*.061),(.34-.039*((j+i)%3),.012,.012),red if j==0 else ink)
        for j in range(3):
            pipe([(s*.73,5.267,3.07+j*.046),(s*1.16,5.281,2.77+j*.051),(s*2.91,5.27,2.984+j*.038),(s*3.064,5.264,1.226)],.014,ink)
    # Scalloped red sign over the night shift. Braided flower garlands.
    box((-.327,4.824,2.525),(2.014,.114,.647),red)
    box((-.327,4.751,2.525),(1.926,.063,.575),ink)
    for s in [-1,1]:
        x=-.327+s*1.092
        for j in range(22):
            a=pi*j/21
            soft((x+.111*cos(a),4.739,2.783-.364*sin(a)),(.035,.032,.043),gold if j%4 else paper)
        for j in range(7):
            soft((x,4.739,2.419-.045*j),(.043,.042,.034),red if j>4 else paper)
    # Cage lights and conduit along the east and west racks.
    for s in [-1,1]:
        x=s*9.609 if s<0 else 5.78
        for j in range(3):
            xx=x+s*(j-.98)*.081
            rod((xx,5.427,2.951),(xx,1.929,2.951),.024,brass)
        for y in [2.1,3.77]:
            rod((x,y,2.95),(x,y,2.764),.066,iron)
            rod((x,y,2.764),(x,y,2.69),.204,jade)
            rod((x,y,2.689),(x,y,2.427),.102,amber)
            for j in range(8):
                a=pi*j/4
                rod((x+.137*cos(a),y+.137*sin(a),2.695),(x+.137*cos(a),y+.137*sin(a),2.406),.012,iron)
            rod((x,y,2.406),(x,y,2.389),.151,iron)
    pivot("Dormitory",(0,0,0))
    # Four bunks in two banks. Continuous aisle to the south, factory access east.
    porcelain=surface("Glazed ceramic","d8e1d8",.04,.24)
    ochre=surface("Saffron cotton","b2733c",0,.93,2)
    moss=surface("Olive blanket","55674c",0,.91,2)
    for j in range(19):
        box((-8.83,-2.924-j*.26,.04),(6.07,.256,.078),wood,.003)
    for x in [-11.91,11.91]:
        box((x,.95,.48),(.15,13.9,.96),plaster)
        box((x,.95,.99),(.18,13.9,.07),jade)
    box((-8.83,-2.77,1.02),(6.16,.14,2.04),plaster)
    box((-8.83,-2.86,.61),(6.16,.05,1.18),jade)
    for h in [.18,1.19,2.04]:box((-8.83,-2.91,h),(6.16,.08,.05),wood)
    for x in [-10.63,-7.03]:
        box((x,-2.93,1.58),(1.48,.08,.65),iron)
        for j in range(5):box((x,-2.99,1.35+j*.106),(1.4,.09,.087),steel,.007,(-.36,0,0))
        box((x,-3.08,1.947),(1.03,.12,.055),lamp)
    for y in [-3.58,-6.87]:
        box((-5.76,y,.492),(.12,1.69,.984),plaster)
        box((-5.76,y,1.006),(.155,1.69,.06),wood)
    for j in range(4):
        s=-1 if j%2==0 else 1
        x=-8.83+s*1.715
        y=-3.69 if j<2 else -6.63
        approach=-1 if j<2 else 1
        pivot("Bunk"+str(j+1),(x,y,0))
        for u in [-1,1]:
            for v in [-1,1]:
                rod((u*1.007,v*.466,.08),(u*1.007,v*.466,1.922),.031,iron)
                soft((u*1.007,v*.466,1.918),(.034,.034,.039),brass)
            for h in [.51,1.56,1.716,1.873]:
                rod((u*1.008,-.46,h),(u*1.008,.46,h),.021,steel)
        for tier,h in enumerate([.343,1.383]):
            m=[blanket,ochre,jade,moss][(j+tier)%4]
            for r in range(10):box((-.9+r*.2,0,h),(.157,.89,.034),wood,.004)
            for v in [-1,1]:
                box((0,v*.464,h),(2.01,.049,.08),iron)
                if tier:
                    for z in [1.73,1.86]:
                        rod((s*.99,v*.466,z),(-s*.53,v*.466,z),.02,iron)
                    rod((-s*.53,v*.466,h),(-s*.53,v*.466,1.86),.022,iron)
            box((0,0,h+.095),(1.975,.89,.159),linen if tier else sheet,.047)
            soft((s*.708,.026*cos(j),h+.231),(.244,.376,.103),paper if j!=2 else sheet)
            box((-s*.448,0,h+.221),(.922,.899,.104),m,.037,(0,0,.023*sin(j)))
            for a in range(6):
                box((-s*(.114+.043*a),0,h+.275),(.014,.863,.005),linen if a%3 else brass,0)
            # Draped edge, one continuous curved textile surface.
            bm=geom(m,0)
            last=None
            for ii in range(49):
                u=ii/48
                xx=-s*(.012+.873*u)
                row=[]
                for jj in range(13):
                    v=jj/12
                    angle=min(1,v*3)*pi/2
                    ripple=.014*sin(6*pi*u+.83*v+j)+.007*sin(11*pi*u-v)
                    yy=approach*(.39+.078*sin(angle)+ripple*v)
                    zz=h+.278-.064*(1-cos(angle))-max(0,v-.333)*(.226+.034*sin(3*pi*u+j)+ripple)
                    row.append(bm.verts.new((xx,yy,zz)))
                if last:
                    for q in range(12):bm.faces.new((last[q],last[q+1],row[q+1],row[q]))
                last=row
        for u in [.576,.941]:
            rod((-s*u,approach*.49,.08),(-s*u,approach*.49,1.855),.022,steel)
        for r in range(6):
            h=.26+r*.264
            rod((-s*.576,approach*.49,h),(-s*.941,approach*.49,h),.022,brass)
        box((s*.34,0,.194),(.765,.8,.208),leather,.034)
        box((s*.34,approach*.406,.21),(.21,.055,.046),steel)
        for u in [-1,1]:
            xx=s*.18+u*.094; yy=approach*.703
            soft((xx,yy,.107),(.076,.151,.023),ink)
            pipe([(xx-.058,yy,.118),(xx,yy+.051,.156),(xx+.058,yy,.118)],.014,red if j%2 else jade)
        # Individually vented lockers against the outer ends.
        xx=s*1.246
        box((xx,0,.89),(.371,.841,1.62),iron)
        for q in range(2):
            z=.505+q*.777
            box((xx,approach*.433,z),(.328,.031,.74),jade if q else leather)
            for a in range(3):box((xx,approach*.457,z+.182+a*.039),(.231,.029,.015),steel)
            box((xx+.096,approach*.467,z),(.034,.061,.117),brass)
        box((s*1.235,0,1.838),(.334,.68,.266),m,.074)
        box((s*1.235,0,1.986),(.053,.236,.061),ink,.016)
    pivot("DormDetails",(0,0,0))
    for i in range(3):
        xx=-9.24+i*.408
        box((xx,-2.944,1.48),(.369,.052,.587),wood)
        box((xx,-2.983,1.48),(.327,.036,.54),paper)
        box((xx,-3.01,1.566),(.306,.023,.318),[red,blue,moss][i])
        for row in range(3):box((xx,-3.011,1.256+row*.041),(.256,.02,.011),ink)
    # Worn rugs at the two thresholds.
    for xx,yy,ww,dd in [(-8.83,-7.182,1.215,.612),(-6.413,-5.12,.62,1.235)]:
        box((xx,yy,.089),(ww,dd,.021),moss,.007)
        for j in range(2):
            for s in [-1,1]:box((xx+s*(ww*.5-.061-j*.052),yy,.102),(.024,dd,.006),linen,0)
    # Sliding shutter, recessed threshold, clear opening of 1.36 m.
    for x in [-10.71,-6.95]:
        box((x,-7.741,.397),(2.38,.145,.795),plaster)
        box((x,-7.741,.798),(2.39,.184,.07),jade)
    for x in [-9.51,-8.15]:
        box((x,-7.732,1.121),(.117,.166,2.244),iron)
        box((x,-7.732,2.246),(.148,.201,.063),lamp)
    box((-10.256,-7.88,1.072),(1.314,.081,2.142),jade)
    for j in range(7):box((-10.82+j*.187,-7.93,1.061),(.043,.047,2.061),steel)
    box((-8.83,-7.77,.088),(1.329,.27,.041),brass)
    # Separate tiled WC with east entrance behind a privacy return.
    pivot("Washroom",(0,0,0))
    for i in range(8):
        for j in range(11):
            box((-11.689+i*.294,.43-j*.297,.038),(.288,.291,.074),sheet if (i+j)%2 else porcelain,.003)
    box((-10.67,.663,1.087),(2.463,.15,2.174),jade)
    for i in range(8):
        for j in range(6):
            box((-11.701+i*.297,.573,.19+.292*j),(.289,.044,.283),porcelain if j!=4 else blue,.003)
    for x,y,d in [(-9.483,-.071,1.47),(-9.483,-2.286,.94),(-10.378,-.932,1.74)]:
        box((x,y,.827),(.088,d,1.647),jade)
        box((x,y,1.66),(.115,d,.058),steel)
    box((-9.54,-2.278,.966),(.041,.901,1.922),wood)
    box((-11.151,.356,.628),(.572,.271,.866),porcelain,.069)
    box((-11.151,.352,1.069),(.598,.299,.058),paper,.017)
    rod((-11.153,.362,1.099),(-11.153,.362,1.129),.038,steel)
    soft((-11.153,-.134,.291),(.252,.394,.26),porcelain)
    soft((-11.153,-.161,.487),(.279,.416,.067),paper)
    soft((-11.153,-.161,.527),(.194,.313,.04),ink)
    soft((-11.153,-.161,.539),(.172,.293,.034),blue)
    pipe([(-11.647,.512,.56),(-11.647,.161,.179),(-11.722,-.276,.23),(-11.722,-.261,.834)],.017,steel)
    rod((-11.724,-.263,.831),(-11.645,-.308,.987),.029,steel)
    box((-10.013,.451,1.474),(.635,.074,.844),iron)
    box((-10.013,.396,1.474),(.573,.051,.783),window)
    box((-10.013,.264,.819),(.691,.507,.211),porcelain,.066)
    soft((-10.013,.228,.917),(.247,.149,.026),steel)
    pipe([(-10.012,.44,.903),(-10.012,.44,1.131),(-10.012,.247,1.131),(-10.012,.247,1.061)],.024,steel)
    rod((-10.01,.272,.081),(-10.01,.272,.746),.071,steel)
    rod((-9.762,.335,.918),(-9.762,.335,1.082),.054,ochre)
    box((-10.7,.403,2.08),(1.55,.168,.075),lamp)
    box((-11.364,-2.193,.083),(.292,.297,.02),iron)
    for i in range(6):box((-11.48+.046*i,-2.193,.102),(.022,.279,.022),steel)
    rod((-11.503,-1.414,.083),(-11.503,-1.414,.419),.178,blue)
    rod((-11.503,-1.414,.42),(-11.503,-1.414,.431),.149,ink)
    # Standard service envelopes match the width and depth of the largest current press.
    # Client lounge, east of the work aisle, clear of the upstairs landing,
    # wall desk, south warehouse cart and all three future machine footprints.
    pivot("PartnerLounge",(7.05,-1.86,0))
    hide=surface("Cigar brown hide","663326",.035,.52,2)
    hide_hi=surface("Rubbed seat grain","894832",.018,.47,2)
    clay=surface("Glazed celadon","73a89a",.09,.22)
    border=surface("Faded kilim","682d2c",0,.98,2)
    reed=surface("Kilim thread","c49a5e",0,.87,2)
    box((0,0,.019),(4.24,2.85,.022),border,.004)
    for side in [-1,1]:
        for j in range(3):
            box((0,side*(1.24+.041*j),.032),(4.16,.014,.007),reed,0)
        for i in range(25):
            box((-1.925+.16*i,1.146*side,.033),(.076,.076,.006),reed,0,(0,0,pi/4))
        x=1.625*side
        for dx in [-.36,.36]:
            for y in [-.96,.96]:
                rod((x+dx,y,.029),(x+dx,y,.207),.053,wood)
                rod((x+dx,y,.044),(x+dx,y,.082),.057,brass)
        box((x,0,.252),(.996,2.31,.205),hide,.062)
        box((x+.413*side,0,.623),(.233,2.34,.854),hide,.072)
        box((x-.487*side,0,.208),(.045,2.27,.044),wood)
        for j in range(3):
            y=(j-1)*.642
            box((x-.113*side,y,.43),(.762,.629,.204),hide_hi,.066)
            box((x+.225*side,y,.764),(.246,.629,.564),hide,.074,(0,.113*side,0))
            for off in [-.138,.138]:
                for z in [.701,.872]:
                    rod((x+.066*side,y+off,z),(x+.121*side,y+off,z),.022,wood,10)
            for z in [.395,.482]:
                rod((x-.495*side,y-.262,z),(x-.495*side,y+.262,z),.006,reed,8)
        for y in [-1.059,1.059]:
            box((x,y,.462),(.98,.21,.438),hide,.064)
            rod((x-.39,y,.704),(x+.392,y,.704),.132,hide_hi)
            for j in range(6):
                rod((x-.485*side,y,.303+.058*j),(x-.504*side,y,.303+.058*j),.011,brass,10)
    for x in [-.32,.32]:
        for y in [-.618,.618]:
            rod((x,y,.032),(x,y,.445),.039,wood)
            rod((x,y,.045),(x,y,.101),.042,brass)
    box((0,0,.17),(.695,1.33,.052),wood,.013)
    box((0,0,.45),(.873,1.574,.105),wood,.032)
    box((0,0,.507),(.783,1.48,.016),leather,.004)
    for i in range(4):
        box((.033+i*.009,.36,.527+.01*i),(.31,.45,.01),paper,.002,(0,0,.07*i))
    box((.085,.39,.569),(.24,.37,.019),jade,.005,(0,0,.146))
    rod((-.192,.17,.527),(-.263,.478,.527),.013,brass)
    for side in [-1,1]:
        xx=.247*side
        rod((xx,-.31,.517),(xx,-.31,.541),.107,clay)
        rod((xx,-.31,.54),(xx,-.31,.65),.066,clay)
        rod((xx,-.31,.65),(xx,-.31,.653),.057,wood)
    rod((.016,-.559,.516),(.016,-.559,.739),.117,clay)
    rod((.016,-.559,.739),(.016,-.559,.754),.126,brass)
    rod((.016,-.559,.753),(.016,-.559,.81),.029,wood)
    pipe([(-.056,-.559,.578),(-.167,-.559,.642),(-.209,-.559,.751)],.026,clay)
    pivot("Expansion",(0,0,0))
    for k in range(3):
        x=-3.52+3.79*k
        for s in [-1,1]:
            box((x+1.643*s,-6.35,.012),(.046,3.23,.018),gold,0)
            for d in [-1,1]:
                box((x+d*1.313,-6.35+s*1.588,.012),(.694,.06,.018),gold,0)
            for t in range(6):
                box((x-.758+.302*t,-6.35+s*1.588,.013),(.165,.036,.016),brass,0)
        # Flush, capped utility connections at back edge
        box((x,-7.671,.017),(.786,.247,.028),iron,.004)
        for t in range(3):
            rod((x-.212+t*.212,-7.671,.031),(x-.212+t*.212,-7.671,.044),.072,brass if t==1 else steel,12)
    pivot("LoadingLane",(0,0,0))
    box((0,-12.98,-.12),(36.2,10.17,.224),cement,.004)
    for i in range(44):
        x=-17.2+i*.8
        box((x,-8.328,.031),(.789,.728,.082),floor,.005)
        box((x,-8.771,.029),(.793,.153,.084),red if i%2 else paper,.004)
        if i%3:box((x,-12.38,.001),(.792,.065,.01),linen,0)
        if i%7==0:
            box((x,-9.161,.009),(.684,.436,.021),iron,.005)
            for t in range(10):box((x-.295+t*.065,-9.161,.024),(.033,.397,.016),steel)
    for x in [-3.51,3.63,10.45,-14.492]:
        box((x,-7.894,.382),(7.08,.138,.788),plaster)
        box((x,-7.921,.783),(7.1,.143,.061),jade)
    pivot("SoiMarket",(0,0,0))
    wet=surface("Rain slick","303e42",.23,.185,2)
    melon=surface("Papaya","f99428",0,.63)
    leaf=surface("Basil leaves","456e37",0,.71)
    chili=surface("Chilli lacquer","b93421",.09,.328)
    stripe=surface("Faded awning","ad3c32",0,.87,2)
    # Uneven wet patches and broken paving, two clear wheel tracks.
    for j in range(19):
        x=-14+(j*3.819)%13
        y=-9.1-(j*1.177)%4.17
        bm=geom(wet,0)
        center=bm.verts.new((x,y,-.003))
        edge=[]
        for i in range(61):
            a=2*pi*i/61
            r=.82+.18*sin(3*a+j)+.14*cos(7*a+j)+.089*sin(11*a)+.051*cos(19*a)
            edge.append(bm.verts.new((x+r*(.42+.51*sin(j)**2)*cos(a),y+r*(.086+.24*cos(j)**2)*sin(a),-.003)))
        for i in range(len(edge)):bm.faces.new((center,edge[i-1],edge[i]))
    pivot("LaneFront",(0,0,0))
    for x,width in [(-13.803,8.53),(4.947,26.146)]:
        box((x,-7.785,2.34),(width,.171,4.68),plaster)
        box((x,-7.891,.784),(width,.084,1.567),jade)
        box((x,-7.922,1.577),(width,.093,.084),wood)
    box((-8.838,-7.789,3.412),(1.47,.175,2.538),plaster)
    box((-8.84,-7.958,2.173),(1.614,.343,.134),iron)
    box((-8.84,-8.001,2.096),(.914,.068,.055),lamp)
    for x in [-16.1,-11.796,-6.468,-2.31,1.83,6.17,10.3]:
        box((x,-7.922,2.256),(.237,.231,4.488),iron)
        rod((x+.244,-7.977,.036),(x+.244,-7.977,4.48),.056,steel)
        for z in [.631,1.891,3.031]:rod((x+.244,-7.977,z),(x+.244,-7.977,z+.05),.079,brass)
    for x in [-13.623,-10.543,-5.37,-2.032]:
        box((x,-7.908,2.385),(1.796,.081,1.323),iron)
        for i in range(8):
            box((x,-7.971,1.849+.153*i),(1.702,.088,.126),steel if i%2 else jade,.006,(-.245,0,0))
    for h in [3.35,3.46,3.56]:
        rod((-17,-8.02,h),(12,-8.02,h),.039,iron)
    for x in [-14.116,-1.41]:
        box((x,-8.178,2.659),(1.062,.418,.68),linen,.042)
        ring(x-.157,-8.416,2.651,.302,.032,.042,iron)
        for j in range(12):box((x-.157,-8.45,2.4+.044*j),(.593,.017,.018),steel)
        for j in range(5):box((x+.302,-8.405,2.451+.08*j),(.192,.026,.033),leather)
    pivot("SouthPaving",(0,0,0))
    for j in range(23):
        x=-14+j*.598
        box((x,-14.02,.052),(.589,1.16,.124),floor,.005)
        box((x,-13.416,.041),(.586,.103,.12),iron)
    # Mobile noodle stall with striped canopy, stock pots and condiment caddy.
    pivot("NoodleCart",(-3.822,-9.194,0))
    box((0,0,.613),(1.86,.803,.734),jade,.033)
    box((0,0,1.007),(1.974,.917,.095),steel,.027)
    for s in [-1,1]:
        for t in [-1,1]:
            rod((s*.89,t*.377,.24),(s*.89,t*.377,2.114),.029,steel)
            rod((s*.673,t*.357,.238),(s*.673,t*.458,.238),.228,tire,32)
            rod((s*.673,t*.459,.238),(s*.673,t*.474,.238),.161,steel)
        box((s*.439,-.426,.631),(.809,.045,.526),wood)
        box((s*.439,-.458,.631),(.744,.028,.443),ochre)
    for j in range(15):
        x=-1.078+j*.154
        m=stripe if j%2 else linen
        for t in [-1,1]:
            box((x,t*.326,2.194),(.157,.693,.047),m,.005,(-t*.344,0,0))
        box((x,-.651,1.999),(.154,.031,.168),m)
        soft((x,-.649,1.921),(.078,.019,.06),m)
    rod((-.77,-.36,1.944),(.768,-.36,1.944),.038,amber)
    for j in range(2):
        x=-.636+.434*j
        rod((x,0,1.05),(x,0,1.37),.192,steel,40)
        rod((x,0,1.36),(x,0,1.395),.205,steel,40)
        soft((x,0,1.398),(.187,.187,.046),steel)
        rod((x,0,1.425),(x,0,1.472),.044,tire)
        rod((x+.195,0,1.126),(x+.245,.123,1.616),.016,wood)
    for j in range(5):
        x=.141+j*.141
        rod((x,-.246,1.051),(x,-.246,1.243),.055,[red,amber,ink,jade,red][j])
        rod((x,-.246,1.24),(x,-.246,1.302),.028,paper)
    for j in range(7):
        rod((.556,.13,1.072+j*.038),(.556,.13,1.122+j*.038),.146,enamel,32)
        rod((.556,.13,1.112+j*.038),(.556,.13,1.122+j*.038),.151,blue,32)
    # Red plastic stools, enamel side table and a bucket of bottled soda.
    for x,y in [(-1.39,-.326),(-.943,-.996),(.892,-.969)]:
        for t in [-1,1]:
            for s in [-1,1]:rod((x+.167*s,y+.167*t,.014),(x+.117*s,y+.117*t,.411),.028,chili)
        box((x,y,.424),(.378,.378,.065),chili,.029)
        box((x,y,.46),(.114,.039,.006),ink,0)
    rod((-1.49,.204,.02),(-1.49,.204,.716),.064,iron)
    rod((-1.49,.204,.713),(-1.49,.204,.764),.362,steel,36)
    for i in range(3):rod((-1.61+i*.122,.169,.768),(-1.61+i*.122,.169,.943),.051,enamel)
    pivot("SouthStoop",(0,0,0))
    def crate(x,y,z,m):
        for side in [-1,1]:
            for v in [-1,1]:
                box((x+side*.306,y+v*.205,z+.173),(.044,.042,.346),m)
            for j in range(4):
                box((x,y+side*.213,z+.042+.092*j),(.64,.034,.06),m)
                box((x+side*.312,y,z+.042+.092*j),(.031,.451,.057),m)
        box((x,y,z+.017),(.611,.411,.031),m)
    for i in range(7):
        x=-6.238+i*.704;y=-13.78
        crate(x,y,.12,[jade,red,ochre][i%3])
        for j in range(18):
            soft((x-.244+j%6*.097,y-.128+(j//6)*.133,.447+.033*sin(j)),(.062,.081,.076),[melon,leaf,chili][i%3])
    for x,y in [(-12.89,-13.78),(-10.26,-14.03),(-2.333,-9.04),(-12.926,-8.521),(-6.947,-8.27)]:
        rod((x,y,.081),(x,y,.486),.223,wood)
        rod((x,y,.456),(x,y,.528),.251,red)
        for j in range(17):
            a=j*2.4; d=.182+.22*sin(j)**2
            v=Vector((d*cos(a),d*sin(a),.312+.61*cos(j)**2))
            rod((x,y,.46),Vector((x,y,.46))+v,.009,leaf,6)
            tr=Matrix.Translation(Vector((x,y,.46))+v*.885)@v.to_track_quat('Z','Y').to_matrix().to_4x4()@Matrix.Diagonal((.066,.024,.216,1))
            bmesh.ops.create_uvsphere(geom(leaf if j%3 else moss,0),u_segments=10,v_segments=6,radius=1,matrix=tr,calc_uvs=False)
    # Two step-through commuters with wire wheels, baskets and mirrors.
    for index,(xx,yy,ang) in enumerate([(-11.78,-9.76,-.36),(-11.526,-13.767,.19)]):
        pivot("Scooter"+str(index),(xx,yy,.02 if not index else .125))
        parts["Scooter"+str(index)][0].rotation_euler.z=ang
        paint=chili if index==0 else jade
        for s in [-1,1]:
            ring(.618*s,0,.293,.249,.051,.118,tire,36)
            ring(.618*s,0,.293,.194,.016,.123,steel,36)
            rod((.618*s,-.103,.293),(.618*s,.103,.293),.064,iron)
            for j in range(16):
                a=j*pi/8
                rod((.618*s,-.066,.293),(.618*s+.199*cos(a),-.061,.293+.199*sin(a)),.006,steel,6)
            rod((.618,s*.082,.293),(.437,s*.082,.964),.032,steel)
            rod((-.618,s*.086,.293),(-.461,s*.086,.652),.034,iron)
            rod((.447,s*.242,1.024),(.421,s*.307,1.208),.012,steel)
            soft((.412,s*.307,1.213),(.068,.037,.059),iron)
        box((-.319,0,.59),(.832,.371,.323),paint,.113)
        box((-.299,0,.797),(.878,.355,.135),tire,.065)
        box((.169,0,.297),(.554,.326,.099),ink,.044)
        box((.41,0,.637),(.173,.421,.738),paint,.081,(0,-.279,0))
        box((.429,0,1.003),(.26,.413,.161),paint,.071)
        rod((.532,0,1.008),(.594,0,1.008),.083,lamp)
        rod((.41,-.361,1.019),(.41,.361,1.019),.024,tire)
        rod((-.861,-.169,.321),(-.16,-.169,.321),.069,steel)
        box((-.793,0,.646),(.096,.243,.084),red)
        soft((-.47,0,.934),(.163,.158,.177),ochre)
        soft((-.414,-.069,.952),(.14,.116,.093),window)
    pivot("LanePower",(0,0,0))
    for x in [-12.98,-2.291]:
        rod((x,-8.4,.054),(x,-8.4,3.613),.082,iron)
        box((x,-8.4,3.159),(.146,.849,.103),wood)
        for j in range(5):
            rod((x,-8.738+.162*j,3.174),(x,-8.738+.162*j,3.391),.044,porcelain)
        box((x,-8.497,1.64),(.338,.208,.544),steel)
        for j in range(5):box((x,-8.618,1.493+j*.049),(.233,.033,.021),ink)
    for j in range(5):
        pipe([(-12.98+i*.53445,-8.738+j*.162,3.388-(.5+.085*j)*sin(pi*i/20)) for i in range(21)],.013,ink)
    for i in range(11):
        x=-12.69+i*.984
        if -10.57<x<-6.02:continue
        z=2.77-.627*sin(pi*i/10)
        rod((x,-8.571,z),(x,-8.571,z+.457),.011,ink)
        soft((x,-8.571,z),(.062,.062,.097),amber)
    # Short cab-over passenger van. Rounded cross sections run front to rear.
    pivot("SoiVan",(-8.274,-10.174,.003))
    parts["SoiVan"][0].rotation_euler.z=pi/2
    petrol=surface("Deep peacock lacquer","28505a",.52,.28,1)
    chrome=surface("Polished trim","c7ccbe",.81,.2)
    glass=surface("Solar glass","24434b",.36,.1)
    def shell(sections,m):
        bm=geom(m,0); rows=[]
        for y,w,base,top in sections:
            r=min(.104,(top-base)*.4)
            rr=[]
            for sx,sz,angle in [(1,1,0),(-1,1,pi/2),(-1,-1,pi),(1,-1,3*pi/2)]:
                for j in range(5):
                    a=angle+j*pi/8
                    rr.append(bm.verts.new((sx*(w-r)+r*cos(a),y,(top if sz>0 else base)-sz*r+r*sin(a))))
            rows.append(rr)
        for aa,bb in zip(rows,rows[1:]):
            for i in range(len(aa)):bm.faces.new((aa[i-1],bb[i-1],bb[i],aa[i]))
        bm.faces.new(rows[0]);bm.faces.new(rows[-1])
    shell([(-2.253,.761,.437,.923),(-2.19,.873,.342,1.067),(-2.012,.931,.331,1.125),(-1.807,.942,.307,1.139),(1.784,.94,.307,1.159),(2.132,.906,.358,1.132),(2.19,.815,.411,1.07)],petrol)
    shell([(-2.019,.869,1.029,1.162),(-1.553,.868,1.044,1.754),(-1.431,.887,1.041,1.872),(1.886,.903,1.046,1.886),(2.113,.84,1.026,1.787)],tire)
    shell([(-1.571,.827,1.764,1.84),(-1.394,.911,1.762,1.954),(1.898,.916,1.762,1.967),(2.111,.816,1.742,1.886)],petrol)
    box((0,-1.825,1.471),(1.648,.044,.776),glass,.021,(-.641,0,0))
    box((0,-2.119,1.107),(1.692,.296,.047),petrol,.019,(.188,0,0))
    for j in range(8):
        box((-.636+.182*j,.343,1.971),(.039,2.643,.022),petrol,.01)
    for y in [-1.024,1.53]:
        for s in [-1,1]:box((.79*s,y,2.013),(.094,.115,.184),tire)
        box((0,y,2.097),(1.789,.079,.063),chrome)
    for x in [-.815,.815]:
        rod((x,-1.223,2.139),(x,1.763,2.139),.024,chrome)
    for j in range(6):box((-.625+j*.25,.249,2.103),(.039,2.825,.035),steel)
    box((0,-2.26,.762),(.914,.061,.379),ink,.026)
    for j in range(6):box((0,-2.299,.623+.054*j),(.894,.019,.017),chrome,.003)
    box((0,-2.259,.419),(1.828,.167,.193),tire,.061)
    box((0,-2.345,.45),(1.71,.033,.057),chrome)
    box((0,-2.373,.451),(.487,.019,.166),paper)
    box((0,2.194,.381),(1.868,.14,.127),steel)
    for s in [-1,1]:
        rod((s*.837,-2.044,1.117),(s*.809,-1.576,1.787),.049,petrol)
        rod((s*.49,-2.075,1.119),(s*.25,-1.991,1.316),.013,tire)
        rod((s*.565,-1.976,1.345),(s*.034,-2.026,1.254),.016,ink)
        box((s*.617,-2.242,.828),(.315,.069,.221),lamp,.029)
        for j in range(7):box((s*(.49+j*.041),-2.281,.829),(.011,.012,.177),chrome,.002)
        box((s*.817,-2.191,.821),(.093,.072,.233),amber,.032)
        box((s*.893,2.078,.756),(.059,.141,.542),red)
        box((s*.904,2.078,.894),(.047,.15,.079),amber)
        for y,w in [(-1.087,.934),(.016,1.069),(1.258,1.152)]:
            box((s*.901,y,1.449),(.056,w+.062,.658),petrol,.025)
            box((s*.934,y,1.445),(.022,w,.563),glass,.01)
            box((s*.948,y,1.147),(.019,w,.027),chrome)
            box((s*.945,y-.187,1.445),(.02,.041,.562),tire)
            box((s*.949,y+.336,1.023),(.024,.188,.054),tire)
            box((s*.966,y+.336,1.036),(.029,.157,.018),chrome)
        for y in [-.577,.634]:
            box((s*.944,y,.717),(.013,.017,.75),ink)
        for h,t,m in [(.829,.052,card),(.896,.022,chrome),(.755,.035,tire)]:
            box((s*.946,0,h),(.014,4.016,t),m,.004)
        box((s*.947,0,.369),(.055,1.852,.118),tire)
        box((s*.994,0,.247),(.191,1.63,.049),steel)
        box((s*.89,1.905,1.435),(.08,.284,.673),petrol,.021)
        for j in range(7):box((s*.931,1.902,1.242+j*.064),(.024,.205,.023),ink)
        rod((s*.923,-1.467,1.19),(s*1.088,-1.54,1.326),.028,iron)
        box((s*1.088,-1.54,1.385),(.163,.127,.219),tire,.047)
        box((s*1.088,-1.471,1.393),(.139,.021,.167),chrome)
        for y in [-1.392,1.393]:
            def axle(a,b,r,m):
                rod((s*a,y,.346),(s*b,y,.346),r,m,48)
            axle(.937,.962,.403,ink)
            axle(.787,1.013,.348,tire)
            axle(1.013,1.022,.243,steel)
            axle(1.023,1.031,.184,chrome)
            axle(1.03,1.051,.089,iron)
            for j in range(12):
                a=j*pi/6
                for r,d,b in [(.155,.031,1.033),(.068,.013,1.054)]:
                    rod((s*(b-.01),y+r*cos(a),.346+r*sin(a)),(s*b,y+r*cos(a),.346+r*sin(a)),d,ink if r>.1 else chrome,10)
            pipe([(s*.963,y+.416*cos(i*pi/24),.348+.416*sin(i*pi/24)) for i in range(25)],.024,petrol)
            box((s*.89,y+.401,.249),(.218,.037,.283),tire)
    export_set("Workshop")
    area('Softbox',(-4,-4,8),890,(1,.82,.66),5)
    area('Window',(1,3,5),710,(.44,.86,1),4)
    area('Neon',(5,-1,4),345,(1,.19,.26),3)
    scene.world=bpy.data.worlds.new("Evening")
    scene.world.color=(.13,.16,.19)
    cam=bpy.data.cameras.new('Workshop camera')
    camera=bpy.data.objects.new('Workshop camera',cam)
    scene.collection.objects.link(camera)
    scene.camera=camera
    camera.location=(4.1,-8.1,5.25)
    camera.rotation_euler=(Vector((-.32,1.29,1.12))-camera.location).to_track_quat('-Z','Y').to_euler()
    cam.lens=48
    scene.render.engine='CYCLES'
    scene.cycles.samples=32
    scene.cycles.use_denoising=False
    scene.render.resolution_x=1440
    scene.render.resolution_y=810
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='JPEG'
    scene.render.image_settings.quality=92
    scene.render.filepath=str(out/'presses.jpg')
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Soi17-Workshop.blend'))
    bpy.ops.render.render(write_still=True)
    print('WORKSHOP_READY',len(scene.objects))
