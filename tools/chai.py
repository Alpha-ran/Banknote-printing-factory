"""Chai, original workshop mechanic, in metres. Blender +Z up and -Y forward."""
import sys,math
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from workshop import (bpy,bmesh,Vector,Matrix,Euler,pi,sin,cos,scene,out,area,geom,box,rod,parts,pivot,
    surface,export_set,steel,iron,brass,paper,ink,red)
from math import exp,sqrt
skin=surface("Warm skin","a5664b",0,.61,3)
stubble_tone=surface("Nostril","552f26",0,.87)
shadow=surface("Skin crease","8d4832",0,.68)
lips=surface("Lip","884a40",0,.43)
hair=surface("Black hair","151316",0,.74)
locks=surface("Hair light","282222",0,.72)
eyes=surface("Brown iris","432b21",0,.26)
ivory=surface("Sclera","9e8975",0,.33)
cotton=surface("Petrol cotton","216061",0,.84,2)
trim=surface("Woven trim","163e42",0,.85,2)
orange=surface("Ochre tape","ec9539",0,.76)
denim=surface("Indigo twill","303947",0,.79,2)
seam=surface("Twill seam","455061",0,.79)
hide=surface("Boot leather","613721",0,.58,2)
rubber=surface("Rubber sole","211d1b",0,.76)
tea=surface("Cha yen","da7535",0,.34)
def joint(name,p,parent=None):
    pivot(name,p)
    if parent: parts[name][0].parent=parts[parent][0]
def oval(c,r,m,rot=(0,0,0),n=20):
    mat=Matrix.Translation(c)@Euler(rot).to_matrix().to_4x4()@Matrix.Diagonal((*r,1))
    bmesh.ops.create_uvsphere(geom(m,0),u_segments=n,v_segments=12,radius=1,matrix=mat,calc_uvs=False)
def grid(rows,m,cap=True,loop=True):
    bm=geom(m,0)
    rr=[[bm.verts.new(v) for v in row] for row in rows]
    for a,b in zip(rr,rr[1:]):
        for j in range(0 if loop else 1,len(a)):
            bm.faces.new((a[j-1],a[j],b[j],b[j-1]))
    if cap:
        bm.faces.new(rr[0][::-1])
        bm.faces.new(rr[-1])
def loft(m,profile,cx=0,n=32,fold=0):
    rows=[]
    fabric=m in (cotton,denim,trim) and fold>0
    if fabric:
        n=72
        samples=[]
        for aa,bb in zip(profile,profile[1:]):
            count=max(2,math.ceil(abs(bb[0]-aa[0])/.005))
            for j in range(count):
                samples.append([x+(y-x)*j/count for x,y in zip(aa,bb)])
        profile=samples+[profile[-1]]
    for z,w,d,y in profile:
        row=[]
        for j in range(n):
            a=2*pi*j/n
            k=1+fold*(.53*sin(9*a+z*12)+.47*cos(15*a-z*11))
            if fabric:
                # Diagonal tension ridges from loaded pockets, belt and flexion points.
                phase=.9 if cx==0 else .2
                if m==cotton and w>.11:
                    bands=[(.027,.013,.009),(.074,-.029,.012),(.132,.05,.008),(.17,-.054,.007),(.287,.043,.006),(.371,-.038,.005)]
                    mask=.26+.74*abs(sin(a))**.7
                elif m==denim:
                    bands=[(-.37,-.027,.009),(-.33,.033,.008),(-.304,-.022,.006),(-.078,.019,.008),(-.041,-.029,.006)]
                    mask=.65+.32*cos(a*2+1)
                else:
                    bands=[(-.179,-.029,.006),(-.127,.032,.007),(-.074,.046,.005),(-.01,-.023,.004)]
                    mask=.53+.42*sin(a+.76)
                for idx,(b,tilt,amp) in enumerate(bands):
                    q=(z-b-tilt*sin(a+idx*.6)-.01*sin(3*a+idx+phase))/.011
                    k+=mask*amp/max(.05,w)*(exp(-q*q)-.49*exp(-(q-1.34)**2))
            row.append((cx+w*k*sin(a),y-d*k*cos(a),z))
        rows.append(row)
    grid(rows,m)
def cord(m,pts,r):
    for a,b in zip(pts,pts[1:]):rod(a,b,r,m,8)
def patch(m,vs):
    bm=geom(m,0)
    bm.faces.new([bm.verts.new(v) for v in vs])
fray=surface("Faded thread","83a497",0,.84)
dust=surface("Dry grease","223434",0,.9)
joint("Pelvis",(0,0,.914))
loft(denim,[(-.098,.125,.086,0),(-.06,.168,.117,.009),(.03,.174,.118,.012),(.104,.151,.101,0)],fold=.028)
loft(rubber,[(.057,.167,.118,0),(.103,.161,.113,0)])
box((0,-.119,.082),(.079,.012,.045),brass,.004)
box((0,-.127,.082),(.052,.006,.027),rubber)
for s in (-1,1):
    box((s*.096,-.099,.08),(.022,.011,.067),denim,.002,(0,0,s*.54))
    box((s*.084,.11,-.001),(.114,.02,.115),seam,.008,(0,0,-s*.38))
box((-.175,-.024,.035),(.052,.109,.143),hide,.012)
box((-.197,-.024,.081),(.023,.109,.041),rubber,.005)
joint("Chest",(0,0,.101),"Pelvis")
loft(cotton,[(0,.158,.114,0),(.029,.175,.126,-.004),(.053,.181,.129,-.004),(.081,.169,.124,0),(.16,.164,.127,.004),(.245,.184,.138,.003),(.319,.201,.134,.001),(.363,.196,.121,.005),(.391,.184,.094,.011),(.429,.102,.076,.01),(.445,.077,.061,.007)],fold=.026)
loft(skin,[(.398,.069,.064,.005),(.453,.056,.052,.005),(.505,.053,.056,.001),(.533,.052,.048,.001)])
for s in [-1,1]:
    # Folded collar, pocket welt, reflective piping and pen.
    a=(s*.073,-.057,.443)
    b=(s*.079,-.121,.354)
    c=(s*.012,-.119,.369)
    d=(s*.046,-.063,.447)
    patch(trim,[a,b,c,d])
    cord(trim,[a,b,c],.0025)
    box((s*.089,-.123,.253),(.105,.012,.115),trim,.005,(0,0,s*.286))
    box((s*.089,-.131,.296),(.109,.014,.033),cotton,.004,(0,0,s*.286))
    oval((s*.089,-.14,.289),(.005,.003,.005),brass)
    cord(orange,[(s*.022,-.134,.339),(s*.104,-.119,.34),(s*.185,-.061,.344)],.0045)
    cord(trim,[(s*.142,-.068,.09),(s*.157,-.063,.183),(s*.18,-.059,.273)],.002)
    for i in range(10):
        x=s*(.047+i*.009)
        rod((x,-.145+i*.00252,.299),(x+s*.004,-.144+i*.00252,.299),.00069,fray,5)
    for i in range(6):
        oval((s*(.06+.011*i),-.132+.003*i,.227+.007*sin(7*i)),(.005,.003,.003),dust,n=8)
for j in range(6):
    z=.046+.06*j
    oval((0,-(.132 if j<3 else .14),z),(.006,.004,.006),paper)
cord(trim,[(-.012,-.134,.024),(-.012,-.132,.158),(-.012,-.142,.31),(-.012,-.134,.382)],.004)
box((.09,-.129,.348),(.114,.008,.039),paper,.002,(0,0,.28))
rod((-.105,-.135,.267),(-.105,-.135,.338),.005,steel,10)
rod((-.105,-.135,.327),(-.105,-.135,.343),.006,red,10)
# Shoulder yoke and stitched back stripe.
cord(orange,[(-.183,.065,.338),(-.116,.114,.338),(0,.141,.338),(.116,.114,.338),(.183,.065,.338)],.006)
for s in [-1,1]:
    patch(trim,[(0,.142,.343),(s*.119,.118,.344),(s*.184,.067,.35),(s*.176,.07,.39),(0,.105,.416)])
joint("Face",(0,-.022,.44),"Chest")
parts["Face"][0].scale=(1.096,1.068,1.085)
# Interpolated facial cross sections. Y is depth measured toward the camera.
profile=[(.018,.015,.069,.041),(.026,.031,.087,.031),(.036,.043,.09,.011),(.052,.057,.091,-.02),(.072,.068,.094,-.056),(.099,.075,.095,-.082),(.118,.078,.091,-.092),(.138,.077,.093,-.095),(.161,.078,.092,-.094),(.18,.077,.088,-.089),(.202,.07,.076,-.079),(.222,.053,.061,-.064),(.237,.027,.032,-.037),(.24,.009,.011,-.012)]
def g(x,z,a,b,w,h):
    return exp(-((abs(x)-a)/w)**2-((z-b)/h)**2)
def face(x,z):
    return (.011*g(x,z,0,.103,.014,.037)+.013*g(x,z,0,.09,.014,.011)
        -.004*g(x,z,.044,.063,.018,.027)+.002*g(x,z,.031,.105,.019,.012)
        -.003*g(x,z,.023,.073,.004,.011)+.002*g(x,z,.006,.073,.003,.012)
        -.003*g(x,z,0,.045,.016,.006)
        +.008*g(x,z,.014,.086,.007,.007)-.009*g(x,z,.032,.124,.021,.011)
        +.006*g(x,z,.032,.14,.023,.008)+.0035*g(x,z,.044,.106,.023,.019)
        +.004*g(x,z,0,.062,.029,.011)+.004*g(x,z,0,.037,.018,.008))
rows=[]
for i,(a,b) in enumerate(zip(profile,profile[1:])):
    for j in range(7):
        z,w,f,r=[v+(u-v)*j/7 for v,u in zip(a,b)]
        row=[]
        for k in range(96):
            t=k*2*pi/96
            x=w*sin(t)
            y=(f+r)*.5+(f-r)*.5*cos(t)
            if cos(t)>0:
                y+=.01*sin(t)**2*cos(t)+face(x,z)*min(1,cos(t)*2)
            row.append((x,-y,z))
        rows.append(row)
grid(rows,skin)
for s in [-1,1]:
    oval((s*.076,-.002,.1),(.014,.018,.031),skin,(.13,s*.13,0))
    oval((s*.083,-.015,.104),(.006,.005,.018),shadow)
    oval((s*.012,-.105,.082),(.0035,.0015,.00145),stubble_tone)
    # Tapered lids around the iris, not spherical cartoon eyes.
    upper=[];lower=[];brow=[]
    for j in range(21):
        t=j/20
        x=.016+.029*t
        z=.12+.002*t
        y=-.087+.011*t-.003*sin(t*pi)
        upper.append((s*x,y,z+.0047*sin(t*pi)))
        lower.append((s*x,y,z-.0039*sin(t*pi)))
        brow.append((s*(.012+.042*t),-.098+.022*t*t,.136+.004*sin(t*pi)-.005*t))
    grid([upper,lower],ivory,False,False)
    oval((s*.03,-.0859,.121),(.0054,.0026,.0045),eyes,(0,0,s*.34))
    oval((s*.0285,-.0893,.1225),(.001,.0007,.001),paper)
    cord(locks,upper,.00073)
    cord(shadow,lower,.00065)
    # Eyelid creases and tapered brow.
    cord(shadow,[(x,y+.0011,z+.0034) for x,y,z in upper[2:-2]],.00065)
    grid([[(x,y,z+.0028*sin(pi*(j+2)/23)) for j,(x,y,z) in enumerate(brow)],
          [(x,y-.001,z-.0032*(1-j/21)) for j,(x,y,z) in enumerate(brow)]],locks,False,False)
    for j,(x,y,z) in enumerate(brow[:-1]):
        rod((x,y-.001,z-.002),(x+s*.003,y-.0005,z+.0024*(1-j/21)),.00027,locks,5)
    oval((s*.03,-.088,.1208),(.00246,.00084,.00284),hair)
    cord(shadow,[(s*.075,-.019,.115),(s*.081,-.019,.124),(s*.087,-.017,.111),(s*.083,-.016,.091)],.0011)
    cord(shadow,[(s*.011,-.101,.078),(s*.017,-.099,.081)],.0008)
mouth=[]
for j in range(5):
    row=[]
    for k in range(37):
        t=k/18-1
        fade=(1-t*t)**.8
        z=.059+.0015*t*t+.001*t
        y=-.101+.011*t*t
        row.append((t*.024,y+[.005,.001,0,-.0008,.005][j]*fade,z+fade*[.005+.002*sin(abs(t)*6),.003,0,-.003,-.006][j]))
    mouth.append(row)
grid(mouth,lips,False,False)
cord(shadow,[(-.024,-.092,.06),(-.01,-.101,.0585),(0,-.102,.059),(.01,-.101,.0585),(.024,-.092,.06)],.0009)
# Low tapered sides, irregular temples, overlapping swept locks and a soft crown.
import random
rng=random.Random(384)
sable=surface("Soft black","211d1d",0,.73)
umber=surface("Sunlit tips","392d28",0,.72)
def scalp(a,t,h=0):
    ca=cos(a)
    edge=-.67+.395*max(0,ca)+.69*max(0,ca)**2+.058*sin(3*a+.7)+.023*sin(11*a)
    u=edge+t*(pi/2-edge)
    return Vector(((.087+h)*sin(a)*cos(u)+.004*t,(-.109-h)*ca*cos(u)+.001,.14+(.115+h)*sin(u)))
grid([[scalp(i*pi/64,j/36) for i in range(128)] for j in range(36)],hair)
oval((0,.003,.188),(.077,.087,.061),hair)
def lock(mat,a,b,c,d,width,depth,segments=10):
    # Cubic centre line with flattened, tapering cross section.
    a,b,c,d=map(Vector,(a,b,c,d))
    rr=[]
    for j in range(segments+1):
        t=j/segments
        u=1-t
        p=u**3*a+3*u*u*t*b+3*u*t*t*c+t**3*d
        tangent=(u*u*(b-a)+2*u*t*(c-b)+t*t*(d-c)).normalized()
        side=tangent.cross((p-Vector((0,0,.138))).normalized()).normalized()
        norm=side.cross(tangent).normalized()
        amp=.035+.965*(1-t**2)**.83*(.72+.48*sin(pi*t))
        rr.append([p+amp*(side*width*cos(i*pi/3)+norm*depth*sin(i*pi/3)) for i in range(6)])
    grid(rr,mat)
for i in range(595):
    a=rng.uniform(-pi,pi)
    t=rng.uniform(.26,.97)
    v=max(-.039,t-rng.uniform(.26,.64))
    sweep=.6 if sin(a)>-.48 else -.29
    h=.003+.006*max(0,cos(a))
    lock(rng.choice([hair,hair,sable,locks]),scalp(a,t,-.006),scalp(a+.12*sweep,t-.08,h),scalp(a+.62*sweep,v+.093,h*.6),scalp(a+sweep,v,.001),rng.uniform(.001,.004),.0019)
for j in range(164):
    f=j/163
    a=-.69+1.18*f
    h=rng.uniform(.001,.013)
    w=rng.uniform(.0006,.0034)
    end=Vector((.016+f*.061+rng.uniform(-.014,.006),-.111+f*.064,.177-f*.028+rng.uniform(-.008,.012)))
    lock(rng.choice([sable,hair,locks,sable,umber]),scalp(a,.69),scalp(a-.55,.46,h+.012),scalp(a+.25,.18,h+.015),end,w,.0016,14)
for s in [-1,1]:
    oval((s*.076,-.037,.134),(.008,.013,.033),hair,(.31,0,0))
    for j in range(24):
        x=rng.uniform(.071,.079)
        lock(sable,(s*x,-.025,.17),(s*x,-.046,.158),(s*x,-.051,.129),(s*.074,-.043+rng.uniform(-.006,.009),.102+rng.uniform(-.006,.018)),.0018,.0012,6)
# Fine flyaways soften the cap silhouette, especially at the temples.
for i in range(380):
    a=rng.uniform(-pi,pi)
    t=rng.uniform(.14,.92)
    end=max(-.052,t-rng.uniform(.16,.43))
    drift=rng.uniform(.15,.36)*(1 if sin(a)>-.48 else -1)
    lock(rng.choice([locks,hair,sable,umber]),scalp(a,t,.0005),scalp(a+drift*.35,t-.052,.011),scalp(a+drift*.79,end+.06,.009),scalp(a+drift,end,.002),.00054,.00034,7)
# Sparse beard shadow, uneven cheek colour and short temple wisps.
stubble=surface("Beard shadow","643e35",0,.91)
for j in range(680):
    zi=rng.randrange(6,26)
    ix=rng.randrange(-12,13)
    x,y,z=rows[zi][ix]
    if abs(x)<.027 and .049<z<.068:continue
    if z>.079:continue
    rod((x,y+.00025,z),(x+.00025,y-.00058,z-.0008),rng.uniform(.000105,.00029),stubble,5)
for s,side in [(-1,"R"),(1,"L")]:
    joint("Thigh"+side,(s*.093,0,0),"Pelvis")
    loft(denim,[(-.454,.068,.069,-.013),(-.405,.073,.075,-.012),(-.369,.079,.078,-.012),(-.342,.075,.078,-.004),(-.232,.087,.09,0),(-.118,.093,.102,.006),(-.046,.096,.106,.004),(.038,.076,.081,.003)],fold=.045)
    box((s*.087,-.002,-.214),(.027,.129,.156),denim,.012)
    box((s*.099,-.002,-.151),(.018,.142,.044),seam,.007)
    cord(seam,[(s*.073,-.02,-.39),(s*.084,-.024,-.27),(s*.094,-.022,-.05)],.002)
    for j in range(12):
        oval((rng.uniform(-.018,.018),-.092,-.391+rng.uniform(-.013,.011)),(.009,.002,.0017),seam,n=8)
    joint("Shin"+side,(0,-.012,-.425),"Thigh"+side)
    loft(denim,[(-.395,.072,.073,.01),(-.366,.081,.081,.014),(-.344,.072,.074,.014),(-.319,.074,.071,.016),(-.29,.062,.065,.014),(-.211,.068,.074,.019),(-.142,.073,.078,.021),(-.092,.068,.072,.012),(-.062,.076,.077,.005),(-.039,.069,.068,0),(.017,.073,.071,0),(.045,.058,.053,0)],fold=.056)
    joint("Boot"+side,(0,.009,-.39),"Shin"+side)
    loft(rubber,[(-.099,.069,.142,-.063),(-.065,.073,.149,-.063),(-.056,.071,.143,-.063)])
    loft(hide,[(-.06,.069,.145,-.062),(-.023,.068,.144,-.062),(.005,.062,.121,-.049),(.042,.061,.087,-.012),(.085,.063,.073,0)])
    for j in range(4):
        cord(rubber,[(-.038,-.146+.017*j,.006+.009*j),(.038,-.146+.017*j,.006+.009*j)],.004)
    joint("Arm"+side,(s*.196,.004,.337),"Chest")
    loft(cotton,[(-.225,.073,.076,0),(-.142,.078,.084,0),(-.06,.077,.082,0),(.015,.065,.077,0),(.05,.042,.058,0),(.06,.019,.03,0)],fold=.042)
    loft(trim,[(-.231,.078,.079,0),(-.19,.079,.082,0)],fold=.026)
    loft(orange,[(-.20,.08,.084,0),(-.192,.08,.084,0)])
    loft(skin,[(-.327,.042,.039,0),(-.294,.048,.05,.003),(-.253,.052,.056,0),(-.164,.055,.061,-.004)])
    for j in range(32):
        a=rng.uniform(-1.43,1.57)
        x=.079*sin(a)
        y=-.082*cos(a)
        z=-.224+rng.uniform(-.003,.002)
        rod((x,y,z),(x+.004*cos(a),y+.004*sin(a),z+.001),.001,fray,6)
    joint("Forearm"+side,(0,0,-.304),"Arm"+side)
    loft(skin,[(-.278,.031,.029,0),(-.223,.03,.031,0),(-.142,.04,.041,0),(-.082,.049,.05,0),(-.038,.05,.051,0),(.012,.043,.044,0),(.03,.029,.031,0)])
    if s==1:
        rod((0,0,-.244),(0,0,-.217),.035,rubber)
        rod((.029,0,-.23),(.041,0,-.23),.024,steel)
        rod((.041,0,-.23),(.043,0,-.23),.021,ink)
        cord(paper,[(.044,.014,-.222),(.044,0,-.23),(.044,-.007,-.22)],.001)
    else:
        rod((0,0,-.23),(0,0,-.224),.034,red)
    joint("Hand"+side,(0,0,-.263),"Forearm"+side)
    oval((0,0,-.048),(.027,.045,.062),skin)
    oval((-s*.019,-.031,-.047),(.019,.018,.044),skin,(.24,s*.35,0))
    for j in range(4):
        y=(j-1.5)*.019
        length=[.063,.071,.065,.052][j]
        oval((-s*.009,y,-.083-length*.32),(.011,.01,length*.61),skin,(0,s*.31,0))
        oval((-s*.031,y,-.084-length*.76),(.021,.009,.01),skin,(0,-s*.15,0))
joint("IcedTea",(-.077,0,-.096),"HandL")
# Forearm bends up 90 degrees, cup local -Y is then up.
for a,b,r,m in [(.079,-.084,.045,tea),(-.085,-.097,.051,paper),(-.098,-.182,.004,red)]:
    rod((0,a,0),(0,b,0),r,m)
export_set("Chai")
area("Window",(-2,-3,4),225,(1,.88,.72),3)
area("Fill",(3,-2,2),130,(.74,.89,1),3)
area("Rim",(1,2,3),170,(1,.57,.32),2)
scene.world=bpy.data.worlds.new("Studio")
scene.world.color=(.17,.17,.17)
cam=bpy.data.cameras.new("Portrait")
camera=bpy.data.objects.new("Portrait",cam)
scene.collection.objects.link(camera)
scene.camera=camera
camera.location=(1.42,-4.64,1.48)
camera.rotation_euler=(Vector((0,0,.91))-camera.location).to_track_quat('-Z','Y').to_euler()
cam.lens=52
scene.render.resolution_x=900
scene.render.resolution_y=1200
scene.render.resolution_percentage=100
scene.render.engine="CYCLES"
scene.cycles.samples=24
scene.cycles.use_denoising=False
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Soi17-Chai.blend'))
print("CHAI_READY",len(scene.objects))
