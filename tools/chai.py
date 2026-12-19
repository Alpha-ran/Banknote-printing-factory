"""Chai, original workshop mechanic, in metres. Blender +Z up and -Y forward."""
import sys,math
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from workshop import (bpy,bmesh,Vector,Matrix,Euler,pi,sin,cos,scene,out,area,geom,box,rod,parts,pivot,
    surface,export_set,steel,iron,brass,paper,ink,red)
from math import exp,sqrt
skin=surface("Warm skin","b8744e",0,.59)
shadow=surface("Skin crease","8d4832",0,.68)
lips=surface("Lip","904634",0,.43)
hair=surface("Black hair","171419",0,.48)
locks=surface("Hair light","292126",0,.54)
eyes=surface("Brown iris","241916",0,.26)
ivory=surface("Sclera","d9bd9f",0,.33)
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
    for z,w,d,y in profile:
        row=[]
        for j in range(n):
            a=2*pi*j/n
            k=1+fold*(.53*sin(9*a+z*12)+.47*cos(15*a-z*11))
            row.append((cx+w*k*sin(a),y-d*k*cos(a),z))
        rows.append(row)
    grid(rows,m)
def cord(m,pts,r):
    for a,b in zip(pts,pts[1:]):rod(a,b,r,m,8)
def patch(m,vs):
    bm=geom(m,0)
    bm.faces.new([bm.verts.new(v) for v in vs])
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
loft(cotton,[(0,.158,.114,0),(.029,.175,.126,-.004),(.053,.181,.129,-.004),(.081,.169,.124,0),(.16,.164,.127,.004),(.245,.184,.138,.003),(.319,.201,.134,.001),(.363,.196,.121,.005),(.391,.176,.094,.011),(.429,.102,.076,.01),(.445,.077,.061,.007)],fold=.026)
loft(skin,[(.398,.069,.064,.005),(.453,.056,.052,.005),(.505,.053,.056,.001),(.533,.052,.048,.001)])
for s in [-1,1]:
    # Folded collar, pocket welt, reflective piping and pen.
    a=(s*.074,-.063,.454)
    b=(s*.101,-.119,.359)
    c=(s*.017,-.139,.39)
    d=(s*.043,-.078,.456)
    patch(trim,[a,b,c,d])
    cord(orange,[a,b,c],.0024)
    box((s*.089,-.123,.253),(.105,.012,.115),trim,.005,(0,0,s*.286))
    box((s*.089,-.131,.296),(.109,.014,.033),cotton,.004,(0,0,s*.286))
    oval((s*.089,-.14,.289),(.005,.003,.005),brass)
    cord(orange,[(s*.022,-.134,.339),(s*.104,-.119,.34),(s*.185,-.061,.344)],.0045)
    cord(trim,[(s*.142,-.068,.09),(s*.157,-.063,.183),(s*.18,-.059,.273)],.002)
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
profile=[(.019,.015,.075,.041),(.026,.031,.087,.031),(.036,.043,.09,.011),(.052,.057,.091,-.02),(.072,.068,.094,-.056),(.099,.075,.095,-.082),(.118,.078,.091,-.092),(.138,.077,.093,-.095),(.161,.078,.092,-.094),(.18,.077,.088,-.089),(.202,.07,.076,-.079),(.222,.053,.061,-.064),(.237,.027,.032,-.037),(.24,.009,.011,-.012)]
def g(x,z,a,b,w,h):
    return exp(-((abs(x)-a)/w)**2-((z-b)/h)**2)
def face(x,z):
    return (.014*g(x,z,0,.103,.011,.035)+.015*g(x,z,0,.089,.013,.012)
        +.012*g(x,z,.014,.086,.006,.006)-.008*g(x,z,.032,.124,.021,.011)
        +.006*g(x,z,.032,.14,.023,.008)+.005*g(x,z,.044,.106,.02,.014)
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
    oval((s*.012,-.109,.083),(.004,.002,.0024),shadow)
    # Tapered lids around the iris, not spherical cartoon eyes.
    upper=[];lower=[];brow=[]
    for j in range(21):
        t=j/20
        x=.015+.031*t
        z=.12+.002*t
        y=-.087+.011*t-.003*sin(t*pi)
        upper.append((s*x,y,z+.0047*sin(t*pi)))
        lower.append((s*x,y,z-.0039*sin(t*pi)))
        brow.append((s*(.012+.042*t),-.099+.022*t*t,.14+.004*sin(t*pi)-.003*t))
    grid([upper,lower],ivory,False,False)
    oval((s*.03,-.0859,.121),(.0054,.0026,.0045),eyes,(0,0,s*.34))
    oval((s*.029,-.0882,.122),(.001,.0007,.001),paper)
    cord(hair,upper,.0011)
    cord(shadow,lower,.00065)
    cord(locks,brow,.0027)
    cord(shadow,[(s*.011,-.101,.078),(s*.017,-.099,.081)],.0008)
oval((0,-.097,.061),(.023,.0045,.0047),lips)
oval((0,-.096,.055),(.019,.004,.004),lips)
cord(shadow,[(-.024,-.092,.06),(-.01,-.101,.0585),(0,-.102,.059),(.01,-.101,.0585),(.024,-.092,.06)],.0009)
# A cropped nape and a side-swept crown.
# The shell follows the forehead and wraps around the occiput.
def scalp(a,t,extra=0):
    ca=cos(a)
    edge=-.59+.935*max(0,ca)**1.55+.033*sin(5*a)
    u=edge+t*(pi/2-edge)
    return ((.091+extra)*sin(a)*cos(u)+.006*t,(-.113-extra)*ca*cos(u)+.002,.138+(.122+extra)*sin(u))
grid([[scalp(i*pi/48,j/34) for i in range(96)] for j in range(34)],hair)
oval((0,.003,.184),(.081,.095,.071),hair)
for i in range(64):
    a=i*pi/32
    cord(locks if i%5==0 else hair,[scalp(a+.46*j/16,.045+.933*j/16,.0008) for j in range(17)],.00128)
for s in [-1,1]:
    oval((s*.074,-.043,.13),(.011,.014,.032),hair,(.31,0,0))
for s,side in [(-1,"R"),(1,"L")]:
    joint("Thigh"+side,(s*.093,0,0),"Pelvis")
    loft(denim,[(-.454,.068,.069,-.013),(-.405,.073,.075,-.012),(-.369,.079,.078,-.012),(-.342,.075,.078,-.004),(-.232,.087,.09,0),(-.118,.093,.102,.006),(-.046,.096,.106,.004),(.038,.076,.081,.003)],fold=.045)
    box((s*.087,-.002,-.214),(.027,.129,.156),denim,.012)
    box((s*.099,-.002,-.151),(.018,.142,.044),seam,.007)
    cord(seam,[(s*.073,-.02,-.39),(s*.084,-.024,-.27),(s*.094,-.022,-.05)],.002)
    joint("Shin"+side,(0,-.012,-.425),"Thigh"+side)
    loft(denim,[(-.395,.072,.073,.01),(-.366,.081,.081,.014),(-.344,.072,.074,.014),(-.319,.074,.071,.016),(-.29,.062,.065,.014),(-.211,.068,.074,.019),(-.142,.073,.078,.021),(-.092,.068,.072,.012),(-.062,.076,.077,.005),(-.039,.069,.068,0),(.017,.073,.071,0),(.045,.058,.053,0)],fold=.056)
    joint("Boot"+side,(0,.009,-.39),"Shin"+side)
    loft(rubber,[(-.099,.069,.142,-.063),(-.065,.073,.149,-.063),(-.056,.071,.143,-.063)])
    loft(hide,[(-.06,.069,.145,-.062),(-.023,.068,.144,-.062),(.005,.062,.121,-.049),(.042,.061,.087,-.012),(.085,.063,.073,0)])
    for j in range(4):
        cord(rubber,[(-.038,-.146+.017*j,.006+.009*j),(.038,-.146+.017*j,.006+.009*j)],.004)
    joint("Arm"+side,(s*.196,.004,.337),"Chest")
    loft(cotton,[(-.225,.073,.076,0),(-.142,.078,.084,0),(-.06,.084,.085,0),(.015,.069,.077,0),(.05,.042,.058,0),(.06,.019,.03,0)],fold=.042)
    loft(trim,[(-.231,.078,.079,0),(-.19,.079,.082,0)],fold=.026)
    loft(orange,[(-.20,.08,.084,0),(-.192,.08,.084,0)])
    loft(skin,[(-.327,.042,.039,0),(-.294,.048,.05,.003),(-.253,.052,.056,0),(-.164,.055,.061,-.004)])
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
