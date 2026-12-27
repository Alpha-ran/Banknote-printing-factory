"""Soi 17 listening bar. Blender Z-up metres; -Y faces the player."""
from pathlib import Path
import sys, random
sys.path.insert(0,str(Path(__file__).resolve().parent))
from workshop import (bpy,bmesh,Vector,Matrix,pi,sin,cos,scene,out,area,geom,box,rod,ring,pipe,pivot,
    surface,export_set,steel,iron,jade,red,brass,plaster,leather,wood,paper,gold,ink,blue)
rnd=random.Random(1717)
def ball(p,r,m):
    bmesh.ops.create_icosphere(geom(m,0),subdivisions=2,radius=r,matrix=Matrix.Translation(p))
def taper(x,y,z,h,r1,r2,m):
    bmesh.ops.create_cone(geom(m,0),cap_ends=True,cap_tris=False,segments=24,radius1=r1,radius2=r2,
        depth=h,matrix=Matrix.Translation((x,y,z+h*.5)),calc_uvs=False)
def disc(x,y,z,r,h,m):
    rod((x,y,z),(x,y,z+h),r,m)
def glow(name,col,rgb):
    m=surface(name,col,0,.32)
    bs=m.node_tree.nodes.get("Principled BSDF")
    (bs.inputs.get("Emission Color") or bs.inputs.get("Emission")).default_value=(*rgb,1)
    bs.inputs["Emission Strength"].default_value=2.25
    return m
honey=glow("Amber filament","ffb345",(1,.36,.07))
rose=glow("Rose tubing","ff5685",(1,.04,.18))
aqua=glow("Mint tubing","37eaca",(.03,.83,.68))
from sailom import teak,walnut,cane,enamel,filament,wine,roundel,runner,marquee,frond,ivory
ox=surface("Cordovan upholstery","862636",.04,.42,2)
felt=surface("Billiards baize","107964",0,.92,2)
wall=surface("Indigo lime","263345",0,.96,2)
cream=surface("Ivory ceramic","ebd3a0",.02,.28,2)
fern=surface("Areca","387545",0,.48)
amber=surface("Amber glass","b75912",.31,.15)
green=surface("Bottle green","116044",.26,.12)
stout=surface("Brown quart","593622",.26,.236)
flint=surface("Flint green","203d31",.24,.17)
cobalt=surface("Deep blue glass","162837",.27,.24)
foil=surface("Bottle foil","cda976",.54,.33)
def bottle(x,y,z,j):
    m=[flint,stout,cobalt,amber,stout,green][j%6]
    s=rnd.uniform(.8,1.21)
    r=(.052+.005*(j%4))*s
    disc(x,y,z,r,.248*s,m)
    taper(x,y,z+.248*s,.067*s,r,.028*s,m)
    disc(x,y,z+.315*s,.028*s,.095*s,m)
    disc(x,y,z+.399*s,.034*s,.033*s,[brass,ink,red][j%3])
    disc(x,y,z+.064*s,r+.002,.109*s,[cream,ink,paper,red][j%4])
    disc(x,y,z+.135*s,r+.003,.009*s,foil)
    disc(x,y,z+.086*s,r+.003,.005*s,foil)
    disc(x,y,z+.005*s,r+.002,.008*s,m)
    disc(x,y,z+.362*s,.029*s,.034*s,[foil,ink,red,wine][j%4])
    rod((x,y-r,z+.115*s),(x,y-r-.005,z+.115*s),.017*s,wine if j%3 else foil,10)
def tumbler(x,y,z):
    disc(x,y,z,.066,.021,steel)
    disc(x,y,z+.021,.061,.101,amber)
    disc(x,y,z+.122,.065,.01,cream)
    disc(x,y,z+.132,.057,.004,amber)
    for x1 in [-.02,.02]:box((x+x1,y,z+.142),(.034,.04,.035),paper,.006,(0,.25,x1*27))
def palm(x,y,s):
    taper(x,y,0,.57*s,.23*s,.355*s,teak)
    disc(x,y,.51*s,.373*s,.07*s,brass)
    disc(x,y,.57*s,.345*s,.018*s,ink)
    for k in range(12):
        frond(x,y,.56*s,s,k*2.4,.56+.063*(k%4),2.04+.21*(k%4),1.34,fern,jade)
pivot("Parquet",(0,0,0))
box((0,-.41,-.155),(19.7,12.32,.25),walnut)
for j in range(48):
    y=-6.25+.25*j
    for i in range(12):
        x=-10.24+i*1.92+(j%3)*.64
        box((x,y,-.025),(1.912,.243,.05),rnd.choice([teak,wood,teak,walnut]),.003)
# Inlaid terrazzo runner between the double doors and the counter.
runner(-6.16,14,.018)
pivot("BackRoom",(0,0,0))
box((0,5.58,1.8),(19.6,.22,3.6),wall)
for x in [-9.38,-5.0,2.9,5.76,9.38]:
    box((x,5.22,1.7),(.26,.45,3.4),walnut)
    for z in [.31,2.81,3.17]:box((x,5.21,z),(.32,.5,.105),brass)
for z in [.14,1.1,3.25]:box((0,5.35,z),(19.42,.17,.105),teak)
pivot("BarSides",(0,0,0))
for x in [-9.62,9.62]:
    for y,d in ([(-.4,12)] if x<0 else [(-4.18,4.44),(2.81,5.58)]):
        box((x,y,1.61),(.19,d,3.22),wall)
        for z in [.93,3.17]:box((x,y,z),(.23,d,.07),brass)
pivot("EastEntrance",(0,0,0))
from wings import jamb, build
jamb(9.44,aqua)
pivot("BottleLibrary",(0,0,0))
for i in range(5):
    x=-4.02+1.45*i
    box((x,5.25,1.52),(1.43,.21,2.95),walnut)
    box((x,5.11,1.92),(1.31,.064,1.86),blue)
    for z in [.99,1.61,2.23]:
        box((x,4.92,z),(1.435,.47,.08),teak)
        box((x,4.667,z),(1.4,.026,.022),honey)
        for j in range(6):
            if rnd.random()<.1:continue
            bottle(x-.537+j*.211,4.86,z+.04,rnd.randrange(17))
    for dx in [-.34,.34]:
        box((x+dx,5,.497),(.625,.32,.852),jade,.027)
        box((x+dx,4.83,.497),(.511,.021,.723),cane)
        ball((x+dx,4.76,.69),.043,brass)
pivot("HouseSign",(0,0,0))
marquee(-1.12,4.842,3.128,.94)
pivot("Taproom",(0,0,0))
box((-1.12,2.49,.535),(7.43,1.1,1.07),walnut,.05)
for j in range(49):
    box((-4.696+j*.149,1.914,.53),(.129,.097,.912),enamel,.022)
for z in [.1,.98]:box((-1.12,1.84,z),(7.4,.077,.052),brass)
box((-1.12,2.46,1.108),(7.71,1.4,.16),teak,.06)
box((-1.12,1.755,1.1),(7.57,.023,.03),honey)
rod((-4.72,1.57,.247),(2.44,1.57,.247),.038,brass)
for j in range(6):
    x=-4.19+j*1.23
    rod((x,1.55,.247),(x,1.91,.247),.025,brass)
    for z,r,h,m in [(0,.292,.054,iron),(.054,.067,.64,brass),(.61,.29,.1,teak),(.71,.301,.13,ox),(.809,.302,.014,brass)]:
        disc(x,.94,z,r,h,m)
    for i in range(16):
        a=i*pi/8
        rod((x+.214*cos(a),.94+.214*sin(a),.28),(x+.214*cos(a+pi/8),.94+.214*sin(a+pi/8),.28),.016,brass,6)
    if j in [0,2,3,5]:
        disc(x,2.085,1.19,.122,.01,leather)
        tumbler(x,2.085,1.201)
    if j%2==0:
        rod((x+.48,2.68,2.34),(x+.48,2.68,3.4),.016,ink)
        taper(x+.48,2.68,2.36,.255,.32,.107,brass)
        disc(x+.48,2.68,2.348,.295,.022,honey)
        ball((x+.48,2.68,2.31),.087,honey)
for x in [-3.66,.95]:
    box((x,2.64,1.2),(.85,.516,.022),iron)
    for j in range(8):box((x-.34+j*.097,2.64,1.216),(.029,.49,.022),steel)
    disc(x,2.71,1.21,.066,.517,brass)
    rod((x-.31,2.71,1.72),(x+.31,2.71,1.72),.062,brass)
    for dx in [-.226,0,.226]:
        rod((x+dx,2.71,1.72),(x+dx,2.48,1.58),.03,steel)
        rod((x+dx,2.57,1.68),(x+dx,2.55,1.88),.024,walnut)
for j in range(4):bottle(-2.22+j*.197,2.88,1.19,j)
box((2.09,2.55,1.31),(.61,.59,.22),iron,.04)
box((2.09,2.68,1.51),(.49,.146,.39),steel,.03,(-.27,0,0))
box((2.09,2.58,1.535),(.422,.025,.279),ink,0,(-.27,0,0))
pivot("Bandstand",(0,0,0))
box((-7.25,3.18,.18),(4.31,4.34,.36),walnut,.05)
box((-7.25,3.18,.365),(4.19,4.19,.028),wine)
box((-7.25,1.004,.28),(4.21,.029,.028),rose)
for i in range(27):
    x=-9.3+i*.158
    box((x,5.02+.083*cos(i*pi),1.86),(.2,.244,3.07),red if i%2 else ox,.075)
for x in [-8.94,-5.59]:
    box((x,3.93,1.034),(.692,.62,1.31),iron,.04)
    for z,r in [(.81,.253),(1.359,.161)]:
        ring(x,3.603,z,r,.017,.043,steel)
        rod((x,3.59,z),(x,3.55,z),r-.017,ink)
        rod((x,3.55,z),(x,3.51,z),r*.31,iron)
for x in [-8.26,-6.24]:
    disc(x,3.61,.38,.036,1.48,steel)
    taper(x,3.61,1.82,.059,.43,.087,brass)
    taper(x,3.61,1.876,.043,.099,.041,brass)
    disc(x,3.61,1.917,.035,.044,iron)
    rod((x-.054,3.61,1.953),(x+.054,3.61,1.953),.01,steel,8)
    for radius in [.169,.284,.388]:
        z=1.885-.169*(radius-.086)
        for j in range(42):
            a=j*pi/21
            b=(j+1)*pi/21
            rod((x+radius*cos(a),3.61+radius*sin(a),z),
                (x+radius*cos(b),3.61+radius*sin(b),z),.004,foil,5)
    for a in [0,2.09,4.19]:rod((x,3.61,.69),(x+.38*cos(a),3.61+.38*sin(a),.39),.019,steel)
rod((-7.28,3.6,.913),(-7.28,2.812,.913),.538,red)
ring(-7.28,2.79,.913,.55,.035,.095,steel)
rod((-7.28,2.799,.913),(-7.28,2.74,.913),.504,cream)
rod((-7.28,2.736,.913),(-7.28,2.71,.913),.14,ink)
for x,y,z in [(-7.62,3.17,1.54),(-6.97,3.17,1.54),(-8.18,2.77,.996)]:
    disc(x,y,.39,.025,z-.39,steel)
    disc(x,y,z-.12,.297,.288,red)
    disc(x,y,z+.168,.309,.04,steel)
    disc(x,y,z+.208,.278,.018,ivory)
    disc(x,y,z-.131,.304,.028,steel)
    for k in range(8):
        a=k*pi/4
        dx,dy=.301*cos(a),.301*sin(a)
        disc(x+dx,y+dy,z-.107,.014,.317,steel)
        disc(x+dx,y+dy,z+.202,.023,.025,iron)
disc(-6.36,1.68,.38,.205,.037,iron)
pipe([(-6.36,1.68,.4),(-6.36,1.68,1.82),(-6.73,1.61,2.01)],.022,steel)
ball((-6.74,1.61,2.01),.077,ink)
# Bass drum tensioners and the monitor run at the edge of the rug.
for i in range(10):
    t=i*pi/5
    xx,zz=-7.28+.549*cos(t),.913+.549*sin(t)
    rod((xx,2.736,zz),(xx,3.556,zz),.015,steel,8)
    rod((xx,2.69,zz),(xx,2.767,zz),.028,brass,8)
for x in [-8.945,-5.59]:
    for s in [-1,1]:
        for z in [.477,1.59]:
            box((x+s*.298,3.582,z),(.067,.038,.06),steel,.007)
    for j in range(21):
        xx=x-.276+.0276*j
        rod((xx,3.478,.516),(xx,3.478,1.582),.004,iron,5)
    box((x,3.484,.474),(.149,.018,.046),brass,.004)
pipe([(-6.36,1.68,.392),(-6.117,1.493,.395),(-5.561,1.487,.391),(-5.251,1.781,.393),
      (-5.216,2.71,.392),(-5.39,3.602,.391)],.013,ink)
for j in range(3):
    pts=[]
    for k in range(27):
        angle=k*pi/13
        pts.append((-5.69+(.211+.014*j)*cos(angle),1.635+.169*sin(angle),.399+.019*j))
    for a,b in zip(pts,pts[1:]):rod(a,b,.011,ink,6)
pivot("Stairwell",(0,0,0))
# A quiet backbar bay in the same joinery as the bottle library.
for j in range(13):
    box((4.44,1.02+j*.31,.022),(2.32,.304,.038),teak if j%3 else walnut,.004)
for side in [-1,1]:
    x=4.44+side*1.07
    box((x,2.81,1.14),(.18,3.69,2.28),walnut,.021)
    box((x,2.81,2.31),(.24,3.75,.08),teak,.013)
    for j in range(18):
        box((x-side*.09,1.13+j*.194,1.18),(.04,.037,2.04),teak,.005)
# Closed teak fronts, woven cane panels and amber bottles. No stair signage.
box((4.44,2.95,1.12),(2.02,3.82,2.24),walnut,.014)
for i in range(4):
    x=3.69+i*.5
    box((x,1.015,.75),(.472,.07,1.35),teak,.011)
    box((x,.968,.76),(.402,.024,1.132),cane,.006)
    for j in [-1,1]:
        box((x+.202*j,.949,.76),(.029,.033,1.19),walnut,.002)
    for z in [.195,1.3]:
        box((x,.936,z),(.422,.046,.033),brass,.006)
    box((x,.994,1.85),(.46,.059,.68),ink)
    for j in range(3):
        bx=x-.13+j*.13
        m=[green,amber,red][(i+j)%3]
        disc(bx,.877,1.521,.053,.218,m)
        taper(bx,.877,1.739,.052,.053,.021,m)
        disc(bx,.877,1.791,.021,.11,m)
        disc(bx,.877,1.60,.054,.082,cream)
        disc(bx,.877,1.893,.021,.018,brass)
for z in [.08,1.485,2.21]:
    box((4.44,.93,z),(2.19,.27,.066),teak,.012)
for j in range(15):
    x=3.455+j*.141
    box((x,2.91,2.257),(.137,3.77,.04),teak if j%3==1 else walnut,.006)
for x in [3.43,3.94,4.44,4.94,5.45]:
    box((x,.942,1.82),(.042,.156,.70),teak)
for j in range(3):
    x=3.76+j*.655
    box((x,3.47,2.444),(.60,.823,.333),wood,.018)
    for y in [3.11,3.82]:
        box((x,y,2.616),(.565,.045,.037),teak)
    for dx in [-.15,.15]:
        box((x+dx,3.47,2.619),(.035,.79,.022),iron)
box((4.44,.815,1.468),(1.87,.033,.017),brass,.002)
pivot("Snooker",(0,0,0))
for i in range(16):
    x=6.11+i*.19
    box((x,5.19,1.73),(.127,.09,2.95),teak)
for j in range(5):
    x=6.69+j*.43
    rod((x,4.96,.49),(x,4.96,2.57),.024,cream)
    rod((x,4.96,.49),(x,4.96,1.12),.042,red if j%2 else green)
for z in [.42,1.94]:box((7.54,4.91,z),(2.53,.16,.096),brass)
for x in [6.78,8.38]:
    for y in [.52,3.15]:
        taper(x,y,0,.764,.117,.169,teak)
        disc(x,y,.03,.123,.067,brass)
box((7.58,1.84,.742),(2.16,3.5,.34),walnut,.083)
box((7.58,1.84,.922),(1.964,3.31,.05),felt)
for s in [-1,1]:
    box((7.58+s,1.84,.951),(.16,3.54,.158),teak,.042)
    box((7.58,1.84+s*1.69,.951),(1.94,.154,.158),teak,.032)
    for y in [.243,1.84,3.437]:
        disc(7.58+.91*s,y,1.01,.101,.03,ink)
    for i in range(6):disc(7.58+s,.571+i*.51,1.03,.019,.008,cream)
for j,m in enumerate([cream,gold,blue,red,jade,ink,ox,amber]):
    ball((7.58+.66*sin(8*j),.58+j*.337,1.018),.071,m)
rod((6.611,.351,1.082),(6.82,2.56,1.082),.023,wood)
for y in [1.0,2.68]:
    disc(7.58,y,2.32,.017,.87,ink)
    taper(7.58,y,2.31,.232,.28,.114,jade)
    disc(7.58,y,2.296,.269,.028,aqua)
pivot("Booths",(0,0,0))
for side in [-1,1]:
    for x in [3.29*side,7.41*side]:
        y=-3.59
        box((x,y,.038),(3.58,3.64,.046),walnut)
        for d in [-1,1]:
            box((x+d*1.72,y,.066),(.043,3.48,.012),brass)
            box((x,y+d*1.74,.066),(3.47,.049,.012),brass)
            box((x+d*1.17,y,.349),(.796,2.82,.57),teak,.057)
            box((x+d*1.48,y,.731),(.212,2.83,1.24),ox,.071)
            for j in range(9):
                box((x+d*1.383,y-1.236+j*.309,1.012),(.222,.294,.724),ox,.085)
            for j in [-.93,0,.93]:box((x+d*1.055,y+j,.641),(.695,.902,.188),ox,.064)
            disc(x,y+d*.637,.07,.094,.73,brass)
        box((x,y,.849),(1.19,2.44,.127),teak,.063)
        box((x,y,.921),(1.09,2.33,.018),wood,.008)
        disc(x,y,.94,.122,.034,brass)
        disc(x,y,.97,.026,.222,brass)
        taper(x,y,1.171,.239,.18,.104,honey)
        for d in [-1,1]:
            disc(x+.137*d,y+.704*d,.94,.202,.023,cream)
            disc(x+.137*d,y+.704*d,.963,.168,.009,leather)
            tumbler(x-.226*d,y+.915*d,.94)
        bottle(x+.231,y+.214,.94,int(abs(x)))
pivot("IndoorGarden",(0,0,0))
for x,y in [(-8.78,-.29),(-5.35,.06),(5.45,-.62),(8.93,-.76),(-5.36,-4.99),(5.36,-4.99)]:
    palm(x,y,1.04)
pivot("MusicArchive",(0,0,0))
# Pleated edge lighting and brass inlays along the stage.
for x in [-8.913,-5.598]:
    for z in [.66,1.67,2.74]:
        box((x,4.726,z),(.17,.174,.064),brass)
    rod((x,4.729,.65),(x,4.729,2.977),.036,filament,12)
roundel(-7.255,4.67,2.545,.691,.19)
for s in [-1,1]:
    for j in range(6):
        x=-7.255+s*(.829+j*.102)
        h=.703-.081*j
        rod((x,4.722,2.538-h*.5),(x,4.722,2.538+h*.5),.013,brass,8)
for x in [-7.41,-3.29,3.29,7.41]:
    for s in [-1,1]:
        # Brass nailheads and retaining bands in the banquettes.
        box((x+1.485*s,-3.59,1.362),(.18,2.81,.019),brass,.005)
        for j in range(13):
            ball((x+1.486*s,-4.87+.212*j,1.376),.013,brass)
        for j in range(4):
            box((x+s*1.483,-4.613+.689*j,1.374),(.148,.048,.015),walnut,.003)
    # Each check has a folded chit and a pair of chopsticks.
    sign=1 if x>0 else -1
    box((x-.341*sign,-3.528,.945),(.233,.331,.017),wine,.006,(0,0,.186*sign))
    box((x-.353*sign,-3.504,.957),(.143,.219,.011),paper,0,(0,0,.186*sign))
    for j in range(2):
        rod((x+.339+j*.032,-4.46,.944),(x+.421+j*.032,-4.116,.944),.008,brass,7)

# Vinyl crates in the rear gap, plus a playable-looking turntable on the backbar.
for x in [-8.82,-5.793]:
    box((x,4.64,.829),(.899,.475,.838),teak,.014)
    for j in range(17):
        xx=x-.381+.046*j
        box((xx,4.628,1.327+rnd.uniform(-.024,.024)),(.036,.356,.364),[ink,wine,paper,enamel,wood][j%5],.003,(0,.077,0))
xx,yy=-.137,2.61
box((xx,yy,1.247),(.819,.592,.111),walnut,.022)
box((xx,yy,1.31),(.77,.544,.03),steel,.009)
for r,h,m in [(.242,1.329,ink),(.219,1.342,iron),(.207,1.348,ink),(.087,1.354,wine),(.012,1.362,brass)]:
    disc(xx-.073,yy,h,r,.009,m)
disc(xx+.284,yy+.174,1.321,.053,.084,iron)
pipe([(xx+.284,yy+.174,1.406),(xx+.178,yy-.063,1.407),(xx+.091,yy-.108,1.398)],.012,steel)
box((xx+.092,yy-.11,1.38),(.059,.05,.036),brass,.006)
for j in range(3):disc(xx+.291,yy-.189+j*.066,1.329,.021,.02,ink)
for i in range(4):
    x=-4.591+i*1.764
    box((x,2.273,1.2),(.228,.114,.019),enamel,.007,(0,0,-.18))
    box((x,2.273,1.216),(.169,.092,.008),paper,0,(0,0,-.18))
build(disc,taper,palm,bottle,tumbler,honey,rose,aqua,wall,cream,ox)
export_set("Bar")
area("House lights",(0,-3,7),1150,(1,.6,.39),7)
area("Stage wash",(-6,2,4),570,(1,.11,.27),4)
area("Billiards",(7,1,4),530,(.07,.95,.86),4)
scene.world=bpy.data.worlds.new("Bar dusk")
scene.world.color=(.14,.105,.18)
cam=bpy.data.cameras.new("House")
camera=bpy.data.objects.new("House",cam)
scene.collection.objects.link(camera)
scene.camera=camera
camera.location=(0,-17,17)
camera.rotation_euler=(Vector((0,0,.8))-camera.location).to_track_quat('-Z','Y').to_euler()
cam.type='ORTHO'
cam.ortho_scale=20
scene.render.engine='CYCLES'
scene.cycles.samples=32
scene.cycles.use_denoising=False
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Soi17-Bar.blend'))
print("BAR_READY",len(scene.objects))
