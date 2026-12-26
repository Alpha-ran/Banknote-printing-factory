"""The street elevation. Blender metres, negative Y towards the road."""
from pathlib import Path
import sys,random
sys.path.insert(0,str(Path(__file__).resolve().parent))
from workshop import (bpy,bmesh,Vector,Matrix,geom,box,rod,pipe,ring,pivot,area,
                      surface,export_set,steel,iron,jade,red,brass,ink,plaster,
                      wood,leather,paper,scene,out,pi,sin,cos)
from sailom import (teak,walnut,cane,wine,enamel,ivory,filament,mint,tube,lit,
                    runner,roundel,marquee,relief,frond)

rng=random.Random(215)
lime=relief('Lime over brick','ae9574',.84,'cement')
slate=relief('Rain washed concrete','736e64',.77,'cement')
tarmac=relief('Monsoon asphalt','343b47',.66,'asphalt')
olive=surface('Faded celadon','628379',0,.85,2)
rust=surface('Old fired tile','984e32',.08,.76,2)
biscuit=surface('Curry ochre','b37d45',0,.87,2)
canvas=surface('Striped sailcloth','c6ad82',0,.84,2)
leaf=surface('Pandan','396137',0,.57,2)
leaf2=surface('Palm tips','668138',0,.54)
glass=surface('Smoked window','23393d',.4,.17)
shade=surface('Sill shadow','201e20',0,.91)
amber=lit('Window lacquer','8f5428',(.97,.38,.085),.42)
silk=lit('Pleated silk','d28642',(1,.37,.071),.94)
tyre=surface('Tyre','212327',0,.84)


def cone(x,y,z,h,a,b,m,n=20):
    bmesh.ops.create_cone(geom(m,0),cap_ends=True,cap_tris=False,segments=n,
        radius1=a,radius2=b,depth=h,matrix=Matrix.Translation((x,y,z+h/2)),calc_uvs=False)


def ellipsoid(p,d,m):
    bmesh.ops.create_icosphere(geom(m,0),subdivisions=2,radius=1,
        matrix=Matrix.Translation(p)@Matrix.Diagonal((*d,1)))


def planter(x,y,s):
    cone(x,y,0,.44*s,.185*s,.27*s,rust)
    cone(x,y,.399*s,.068*s,.29*s,.29*s,teak)
    cone(x,y,.458*s,.02*s,.26*s,.26*s,shade)
    for j in range(13):
        a=j*2.4
        length=rng.uniform(.33,.634)
        height=rng.uniform(.69,1.396)
        frond(x,y,.469*s,s,a,length,height*1.73,height*.93,leaf,leaf2)


def lantern(x,y,z):
    rod((x,y+.3,z+.26),(x,y,z+.26),.031,brass)
    cone(x,y,z+.18,.12,.182,.055,brass)
    cone(x,y,z-.2,.39,.121,.136,filament,12)
    cone(x,y,z-.23,.047,.159,.159,brass)
    for i in range(6):
        t=i*pi/3
        xx,yy=x+.134*cos(t),y+.134*sin(t)
        rod((xx,yy,z-.2),(xx,yy,z+.18),.009,walnut,6)


pivot('Shophouses',(0,0,0))
for index,colour in [(-1,biscuit),(0,lime),(1,olive)]:
    cx=7.12*index
    box((cx,2.67,3.07),(7.12,5.95,6.18),colour,.021)
    # Stepped parapet, reveal, drip edge and long rain stains.
    for z,w,d,h,m in [(6.17,7.12,.64,.16,slate),(6.04,7.12,.48,.11,ivory),
                       (5.86,7.1,.39,.21,colour),(5.72,7.09,.57,.062,plaster),
                       (3.67,7.12,.61,.13,slate),(3.57,7.12,.44,.082,ivory)]:
        box((cx,-.46,z),(w,d,h),m)
    box((cx,2.78,6.20),(7.08,5.7,.095),slate)
    for j in range(19):
        x=cx+rng.uniform(-3.38,3.38)
        h=rng.uniform(.04,.31)
        box((x,-.31,5.72-h*.5),(rng.uniform(.008,.044),.012,h),plaster,0)
    for side in [-1,1]:
        x=cx+3.33*side
        box((x,-.462,3),(.356,.388,5.85),colour)
        for z,h,m in [(.22,.43,slate),(.47,.08,plaster),(3.45,.16,ivory),(5.63,.12,plaster)]:
            box((x,-.468,z),(.435,.49,h),m)
    for col in range(3):
        x=cx+(col-1)*2.09
        trim=[walnut,enamel,teak][index+1]
        box((x,-.384,4.68),(1.68,.16,1.78),trim)
        box((x,-.481,4.68),(1.46,.047,1.57),glass if (col-index)%3 else amber)
        for z in [3.86,5.28,5.52]:
            box((x,-.529,z),(1.71,.124,.061),trim)
        for j in range(9):
            box((x-.687+j*.172,-.551,5.398),(.026,.055,.202),brass if not index else trim,.002,(0,.45*(-1)**j,0))
        for side in [-1,1]:
            dx=x+side*.374
            box((dx,-.531,4.532),(.054,.083,1.38),trim)
            for z in [4.36,4.9]:
                box((dx,-.523,z),(.716,.04,.034),trim,.002)
            if col==1 and not index:continue
            # Concertina timber shutters, some leaves folded back.
            width=.24 if (col+index+side)%3==0 else .639
            sx=x+side*(.73-width*.5)
            for k in range(13):
                box((sx,-.617,3.975+k*.099),(width,.088,.082),trim,.003,(.49,0,0))
            for edge in [-1,1]:
                box((sx+edge*width*.5,-.642,4.574),(.044,.095,1.353),trim,.005)
            for z in [4.063,5.077]:
                box((x+side*.729,-.71,z),(.099,.037,.073),brass,.003)
        box((x,-.61,3.815),(1.894,.619,.106),plaster)
        box((x,-.52,5.604),(1.94,.47,.083),ivory)

pivot('Balcony',(0,0,0))
box((0,-1.024,3.709),(5.83,1.15,.132),slate)
for z,m,r in [(3.806,iron,.023),(4.39,iron,.022),(4.505,teak,.049)]:
    rod((-2.84,-1.508,z),(2.84,-1.508,z),r,m,12)
    for s in (-1,1):
        rod((2.84*s,-1.508,z),(2.84*s,-.61,z),r,m,12)
for i in range(31):
    x=-2.84+i*5.68/30
    rod((x,-1.508,3.75),(x,-1.508,4.5),.027 if i%5==0 else .013,iron,8)
    if i%2:
        ring(x,-1.515,4.087,.163,.016,.022,brass,18)
for x in (-2.23,1.92):
    box((x,-1.135,3.91),(.95,.339,.267),rust,.024)
    for j in range(25):
        ellipsoid((x+rng.uniform(-.489,.489),rng.uniform(-1.385,-1.067),rng.uniform(4.035,4.18)),
                  (.092,.081,rng.uniform(.08,.183)),rng.choice([leaf,leaf2,leaf]))

pivot('ServiceDetails',(0,0,0))
for x in [-8.74,-4.85,5.86,8.38]:
    for dx in [-.43,.43]:
        box((x+dx,-.844,3.942),(.055,.799,.063),iron)
        rod((x+dx,-1.164,3.94),(x+dx,-.53,3.64),.022,iron)
    box((x,-.893,4.293),(1.172,.526,.67),plaster,.044)
    rod((x-.155,-1.15,4.31),(x-.155,-1.184,4.31),.283,shade)
    for j in range(1,8):
        ring(x-.155,-1.21,4.31,.039*j,.009,.012,steel,32)
    for j in range(4):
        a=j*pi*.25
        rod((x-.155-.29*cos(a),-1.223,4.31-.29*sin(a)),(x-.155+.29*cos(a),-1.223,4.31+.29*sin(a)),.009,steel,6)
    for j in range(8):
        box((x+.358,-1.16,4.142+j*.041),(.262,.032,.015),iron,0)
    pipe([(x+.53,-.97,4.12),(x+.72,-.97,4.03),(x+.72,-.61,3.89),(x+.72,-.61,3.53)],.028,ivory)
for x in [-9.91,-3.56,3.56,9.93]:
    pipe([(x,-.773,6.14),(x,-.782,5.74),(x,-.644,5.55),(x,-.644,.24),(x,-.906,.108)],.068,iron)
    for z in [.42,1.92,3.252,4.78,5.58]:
        cone(x,-.644,z,.062,.082,.082,brass,12)
    box((x-.17,-.738,1.94),(.299,.155,.461),iron)
    box((x-.17,-.825,1.979),(.186,.047,.155),glass)
    for j in range(2):
        rod((x-.24+.155*j,-.776,1.73),(x-.24+.155*j,-.776,.27),.014,iron,7)
for j in range(4):
    for x in [-10.68,-3.56,3.56]:
        pts=[]
        for i in range(21):
            t=i/20
            pts.append((x+7.12*t,-.884-j*.026,5.929-.06*j-(.18+.064*j)*sin(t*pi)))
        for p,q in zip(pts,pts[1:]):rod(p,q,.011 if j else .024,ink,7)

pivot('ListeningRoom',(0,0,0))
box((0,-.438,1.633),(6.344,.215,3.237),walnut)
for side in [-1,1]:
    x=2.115*side
    # Glazed display bays with lit interior, stacked records, woven kick plate.
    box((x,-.568,1.473),(1.86,.05,1.945),amber)
    for j in range(14):
        box((x-.846+j*.13,-.624,2.264),(.112,.087,.297),cane,.006)
    for j in range(6):
        box((x,-.688,2.075+j*.063),(1.88,.059,.032),teak,.005,(.24,0,0))
    for i in [-1,0,1]:
        box((x+i*.624,-.611,1.402),(.569,.041,1.21),[glass,wine,glass][i+1])
    roundel(x,-.655,1.493,.265)
    # Worn brass catches, sash joints and short curved stained-glass fanlights.
    for dx in [-.624,0,.624]:
        for k in range(13):
            a=k*pi/13
            b=(k+1)*pi/13
            rod((x+dx+.259*cos(a),-.777,1.624+.247*sin(a)),
                (x+dx+.259*cos(b),-.777,1.624+.247*sin(b)),.011,brass,6)
        for k in range(1,4):
            a=k*pi/4
            rod((x+dx,-.776,1.624),(x+dx+.259*cos(a),-.776,1.624+.247*sin(a)),.008,brass,6)
    for j in range(17):
        xx=x-.85+j*.103
        h=rng.uniform(.125,.33)
        cone(xx,-.729,.831,h,.039,.042,[enamel,amber,walnut][j%3],10)
        cone(xx,-.729,.831+h,.082,.019,.018,teak,9)
        cone(xx,-.729,.877,.06,.043,.043,ivory,10)
    for z in [.762,1.99,2.489]:
        box((x,-.738,z),(1.966,.343,.102),teak)
        box((x,-.921,z+.02),(1.95,.021,.02),brass,.002)
    for dx in [-.95,-.31,.31,.95]:
        box((x+dx,-.807,1.621),(.068,.15,1.663),teak)
    for dx in [-.615,0,.615]:
        box((x+dx,-.71,.413),(.555,.072,.481),cane)
        for z in [.149,.672]:
            box((x+dx,-.774,z),(.602,.067,.04),brass,.004)
    box((x,-.724,.082),(1.99,.442,.155),slate)
    # Tall double doors with amber transoms, glass and solid raised panels.
    x=.516*side
    box((x,-.609,1.221),(.995,.123,2.426),teak,.023)
    box((x,-.68,1.534),(.79,.035,1.473),wine)
    for j in range(10):
        box((x-.338+.075*j,-.709,1.555),(.04,.055,1.387),glass,.005)
    for z in [.106,.722,2.326]:
        box((x,-.704,z),(.895,.069,.057),brass,.006)
    box((x,-.699,.423),(.746,.089,.454),walnut)
    box((x,-.754,.423),(.633,.046,.357),enamel)
    for z in [.281,1.153,2.206]:
        box((side*.965,-.72,z),(.126,.024,.119),brass,.004)
        cone(side*.999,-.748,z-.075,.15,.017,.017,steel,8)
    box((side*.164,-.724,1.18),(.103,.031,.537),brass,.014)
    for z in [.974,1.545]:
        rod((.159*side,-.716,z),(.159*side,-.861,z),.036,brass)
    rod((.159*side,-.86,.965),(.159*side,-.86,1.559),.026,brass)
    for xx in [1.093*side,3.111*side]:
        box((xx,-.734,1.345),(.147,.223,2.679),walnut)
        for z in [.21,.281,2.319,2.437]:
            box((xx,-.735,z),(.18,.269,.04),brass,.005)
    lantern(1.132*side,-1.027,1.859)
    # Bronze awning stays and fluted burgundy fabric on the window bays.
    for xx in [1.272*side,2.962*side]:
        rod((xx,-.775,2.088),(xx,-1.692,2.442),.022,brass)
        rod((xx,-.775,2.734),(xx,-1.692,2.442),.019,brass)
    for j in range(12):
        xx=side*(1.234+j*.162)
        box((xx,-1.185,2.604),(.166,1.096,.064),wine,.016,(.314,0,0))
        box((xx,-1.712,2.38),(.165,.049,.146),wine,.008)
        box((xx,-1.742,2.343),(.161,.019,.017),brass,.002)
    for i in [-1,1]:
        box((side*2.59+i*.153,-1.157,3.094),(.064,1.198,.077),iron)
box((0,-.883,.042),(2.209,.583,.084),teak)
box((0,-1.101,.091),(2.133,.118,.022),brass)
box((0,-.736,2.562),(2.114,.165,.225),amber)
for j in range(15):
    box((-.969+j*.138,-.838,2.546),(.031,.047,.235),walnut,.003,(0,.55*(-1)**j,0))

pivot('HouseSign',(0,0,0))
marquee(0,-1.706,3.204,1.07)
for side in [-1,1]:
    pipe([(side*2.43,-1.61,3.584),(side*2.43,-1.61,3.708),(side*2.43,-1.01,3.708)],.024,iron)
    box((side*3.278,-.84,2.005),(.278,.102,.285),enamel)
# Blade sign hangs above the pavement at the right hand end.
pipe([(3.33,-.771,3.33),(3.33,-2.234,3.33),(3.33,-2.234,3.19)],.035,iron)
rod((3.33,-.78,3.715),(3.33,-1.67,3.33),.02,brass)
roundel(3.33,-2.213,2.812,.397,.29)

pivot('Neighbours',(0,0,0))
for side in [-1,1]:
    cx=side*7.12
    box((cx,-.447,1.57),(6.227,.282,3.114),shade)
    box((cx,-.726,3.129),(5.541,.275,.65),walnut if side<0 else enamel)
    for z in [2.873,3.409]:
        box((cx,-.885,z),(5.449,.047,.028),brass,.004)
    for j in range(22):
        x=cx-2.877+.274*j
        m=canvas if j%2 else (rust if side<0 else olive)
        box((x,-1.285,2.56),(.276,1.382,.052),m,.01,(.285,0,0))
        box((x,-1.943,2.26),(.278,.05,.237),m,.009)
        rod((x,-1.922,2.158),(x,-1.965,2.158),.137,m,14)
    for s in [-1,1]:
        rod((cx+s*2.885,-.704,1.711),(cx+s*2.885,-1.912,2.297),.021,iron)
# Pharmacy, partly shuttered.
for j in range(5):
    x=4.751+1.149*j
    box((x,-.633,1.098),(1.122,.159,2.189),teak)
    box((x,-.723,1.24),(1.034,.036,1.797),glass)
    for z in [.48,.896,1.322]:
        box((x,-.793,z),(1.08,.191,.059),wood)
        for k in range(6):
            xx=x-.438+k*.173
            h=rng.uniform(.13,.256)
            cone(xx,-.772,z+.033,h,.065,.065,amber,12)
            cone(xx,-.772,z+.033+h,.035,.069,.069,brass,12)
            cone(xx,-.772,z+.057,.085,.066,.066,paper,12)
for j in range(23):
    box((8.84,-.936,.104+.095*j),(2.495,.084,.086),olive,.012)
box((8.84,-.988,.067),(2.513,.125,.112),iron)
# Fruit stall with raised slatted trays.
for j in range(3):
    x=-7.085+j*1.051
    box((x,-1.16,.42),(1.025,.915,.81),teak)
    for y in [-1.627,-.693]:
        for k in range(4):box((x,y,.565+k*.111),(1.012,.037,.082),wood,.003)
    for a in range(5):
        for b in range(4):
            ellipsoid((x-.391+a*.191+rng.uniform(-.022,.022),-1.5+b*.209,.905+rng.uniform(-.02,.05)),
                      (.085,.107,.082),[leaf2,biscuit,rust][j])
    cone(x,-1.58,1.498,.21,.247,.082,iron)
    ellipsoid((x,-1.58,1.491),(.108,.108,.106),filament)
    cone(x,-1.58,1.696,.787,.014,.014,ink)
for i in range(7):
    box((-10.078+i*.347,-.862,1.139),(.316,.153,2.271),olive)
    for j in range(8):box((-10.078+i*.347,-.964,.256+j*.161),(.284,.064,.099),enamel,.006,(.44,0,0))

pivot('Pavement',(0,0,0))
# Narrow expansion joints and patched service trenches break the long concrete run.
for x in [-9.611,-5.77,-2.89,2.89,6.74,9.62]:
    box((x,-2.748,.001),(.034,3.98,.008),iron,0)
    for dx in [-.027,.027]:
        box((x+dx,-2.748,.002),(.014,3.98,.009),slate,0)
box((0,.892,-.19),(42,11.34,.29),shade)
for i in range(-22,22):
    for j in range(8):
        x=i*.964+.482
        y=-4.495+j*.582
        box((x,y,-.028),(.954,.575,.051),slate if rng.random()<.977 else lime,.006,(0,0,pi*((i*19+j*7)%3==0)))
runner(-3.478,6,.022)
for side in [-1,1]:
    for j in range(8):
        y=-3.59+.368*j
        box((side*1.371,y,.009),(.118,.355,.018),wine,.002)
# Cast iron lids, grated slot drains and worn curb.
for x,y in [(-3.55,-3.78),(5.53,-2.99)]:
    cone(x,y,0,.023,.453,.453,iron,48)
    cone(x,y,.023,.012,.394,.394,slate,48)
    for j in range(-3,4):
        w=2*(.36**2-(j*.087)**2)**.5
        box((x,y+.087*j,.04),(w,.024,.012),iron,0)
for j in range(-17,17):
    x=j+.5
    box((x,-4.857,-.038),(.993,.234,.189),red if j%2 else ivory,.014)
    if j%4==1:
        box((x,-5.162,-.137),(.938,.332,.038),iron,.005)
        for i in range(14):
            box((x-.42+i*.064,-5.162,-.114),(.026,.289,.014),slate,0)
box((0,-9.8,-.257),(44,9.83,.213),tarmac)
for j in range(-6,7):
    box((j*3,-7.301,-.147),(1.47,.091,.006),plaster,0)
    for k in range(9):
        box((j*3+rng.uniform(-.69,.69),-7.301,-.141),(.03+rng.random()*.032,.08,.003),tarmac,0)
for i in range(37):
    x=rng.uniform(-10.5,10.5)
    y=rng.uniform(-5.76,-4.545)
    box((x,y,.003 if y>-4.735 else (-.139 if y<-5 else .061)),(.051,.123,.008),rng.choice([leaf,rust,biscuit]),0,(0,.057,x*y))
for x,y,s in [(-3.44,-1.517,1.18),(-2.91,-1.934,.74),(2.887,-1.402,1.05),
              (3.465,-1.733,.817),(3.742,-1.237,.672),(7.055,-1.439,1.06),(-7.944,-1.235,.887)]:
    planter(x,y,s)

pivot('ListeningPost',(0,0,0))
# Handbill A-board, low cafe table and two stackable stools.
for side in [-1,1]:
    for d in [-1,1]:
        box((-2.034+side*.39,-2.318+d*.177,.555),(.067,.058,1.168),teak,.006,(-d*.32,0,0))
box((-2.034,-2.534,.647),(.764,.069,.855),enamel,.01,(-.32,0,0))
for z in [.237,1.067]:
    box((-2.034,-2.589+(z-.647)*.331,z),(.818,.092,.047),brass,.007)
rod((-2.521,-2.317,1.132),(-1.562,-2.317,1.132),.031,brass)
for xx,yy in [(1.833,-1.896),(2.76,-2.915)]:
    for i in range(4):
        a=i*pi/2
        rod((xx+.241*cos(a),yy+.241*sin(a),.006),(xx+.169*cos(a),yy+.169*sin(a),.438),.02,iron)
    cone(xx,yy,.421,.059,.218,.217,wine)
cone(2.015,-2.817,0,.053,.286,.286,iron)
cone(2.015,-2.817,.051,.672,.058,.058,iron)
cone(2.015,-2.817,.721,.057,.469,.469,teak,40)
cone(2.015,-2.817,.765,.019,.471,.471,brass,40)
for x,y in [(1.778,-2.85),(2.18,-3.012)]:
    cone(x,y,.786,.012,.087,.087,ivory)
    cone(x,y,.8,.133,.057,.067,amber)
    cone(x,y,.932,.008,.067,.067,filament)
cone(2.065,-2.645,.786,.19,.05,.041,brass)
cone(2.065,-2.645,.968,.137,.097,.06,silk)

pivot('StepThrough',(0,0,0))
# Parked underbone bike with spokes, suspension, front basket, mirrors and stand.
x,y=5.643,-3.315
for dx in [-.635,.635]:
    cx=x+dx
    for d in [-1,1]:
        ring(cx,y+.027*d,.331,.323,.057,.059,tyre)
        ring(cx,y+.019*d,.331,.268,.024,.041,steel)
        for j in range(14):
            a=pi*j/7
            rod((cx+.057*cos(a+.48),y+.035*d,.331+.057*sin(a+.48)),
                (cx+.243*cos(a),y+.022*d,.331+.243*sin(a)),.004,steel,5)
        rod((cx,y+.091*d,.33),(cx+.166,y+.141*d,.757),.022,steel)
    rod((cx,y-.107,.331),(cx,y+.107,.331),.078,iron)
    for j in range(17):
        a=.314+j*.143
        box((cx+.349*cos(a),y,.331+.349*sin(a)),(.066,.156,.029),wine,.007,(0,-a,0))
pipe([(x+.681,y,.366),(x+.38,y,.627),(x+.038,y,.352),(x-.275,y,.325),(x-.529,y,.921)],.079,iron)
ellipsoid((x+.378,y,.617),(.435,.197,.162),wine)
ellipsoid((x+.349,y,.776),(.477,.188,.089),tyre)
box((x-.24,y,.347),(.386,.286,.073),tyre,.019)
box((x+.121,y,.348),(.321,.378,.245),steel,.034)
rod((x+.072,y-.217,.34),(x+.072,y-.233,.34),.109,iron)
rod((x+.26,y-.195,.245),(x+.931,y-.195,.337),.061,steel)
rod((x+.137,y-.106,.33),(x+.001,y-.293,.002),.017,iron)
ellipsoid((x-.459,y,.837),(.118,.193,.348),wine)
ellipsoid((x-.492,y,1.096),(.133,.219,.127),wine)
ellipsoid((x-.595,y,1.088),(.046,.104,.074),ivory)
rod((x-.485,y-.384,1.068),(x-.485,y+.384,1.068),.024,steel)
for d in (-1,1):
    rod((x-.484,y+.251*d,1.073),(x-.402,y+.361*d,1.326),.009,steel)
    ellipsoid((x-.402,y+.371*d,1.326),(.033,.073,.052),steel)
    rod((x-.485,y+.251*d,1.068),(x-.485,y+.393*d,1.068),.034,tyre)
for z in (.719,.82,.914):
    pipe([(x-.551,y-.171,z),(x-.882,y-.171,z),(x-.882,y+.171,z),(x-.551,y+.171,z)],.009,iron)
for j in range(8):
    rod((x-.882,y-.17+.048*j,.719),(x-.882,y-.17+.048*j,.914),.006,iron,6)

export_set("Frontage")
area("Awning wash",(0,-5,6),750,(1,.71,.49),6)
area("Moon",(-5,-3,9),650,(.49,.64,1),7)
scene.world=bpy.data.worlds.new("Bangkok blue hour")
scene.world.color=(.16,.16,.22)
cam=bpy.data.cameras.new("Street")
camera=bpy.data.objects.new("Street",cam)
scene.collection.objects.link(camera)
scene.camera=camera
camera.location=(0,-18,14)
camera.rotation_euler=(Vector((0,-1.52,2.28))-camera.location).to_track_quat('-Z','Y').to_euler()
cam.type='ORTHO'
cam.ortho_scale=12
scene.render.engine='CYCLES'
scene.cycles.samples=32
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Soi17-Frontage.blend'))
print("FRONTAGE_READY",len(scene.objects))
