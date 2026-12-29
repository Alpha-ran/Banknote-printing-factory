"""George Town • travelling stage and seafront. Blender metres, negative Y towards the road."""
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


from workshop import parts
from math import sqrt
rng.seed(1910)
ochre=relief('Sunlit ochre','d6a750',.76,'cement')
sea=relief('Sea green lime','49877c',.84,'cement')
chalk=relief('Shell lime','ebd7af',.89,'cement')
blue=relief('Indigo lime','466277',.87,'cement')
clay=relief('Brick pavers','a45c3e',.85,'cement')
gold=surface('Gilded edge','d9a244',.58,.29,1)
lacquer=surface('Vermilion lacquer','aa2817',.13,.37,1)
fabric=surface('Prussian silk','153d53',0,.75,2)
sandal=surface('Sandalwood','bd7848',.05,.38,2)
coir=surface('Coconut rope','9e7951',0,.8,2)
peach=lit('Silk shade','d93324',(.83,.044,.009),.59)
amber2=lit('Kerosene','f7af55',(1,.4,.11),.67)
# The drawing uses east, south, height in metres. Convert to Blender once.
def B(x,z,h,w,d,t,m,b=.009,r=(0,0,0)):
    box((x,-z,h),(w,d,t),m,b,r)
def C(x,z,h,r,t,m,n=16):
    cone(x,-z,h,t,r,r,m,n)
def R(a,b,r,m=brass,n=10):
    rod((a[0],-a[1],a[2]),(b[0],-b[1],b[2]),r,m,n)
def E(x,z,h,w,d,t,m):
    ellipsoid((x,-z,h),(w,d,t),m)
def jar(x,z,h,m=jade,s=1):
    for y,a,b,d in [(0,.102,.175,.15),(.15,.175,.176,.11),(.26,.176,.082,.12),(.38,.082,.079,.08),(.46,.094,.094,.032)]:
        cone(x,-z,h+y*s,d*s,a*s,b*s,m)
    C(x,z,h+.492*s,.066*s,.006,ink)
def rail(x,z,h,w):
    for i in (-1,1):
        B(x+w*.48*i,z,h+.53,.095,.105,1.06,walnut)
    for j in (.18,.86,1.035):
        B(x,z,h+j,w,.104,.074,teak)
    for j in range(11):
        a=x+w*(j-5)*.082
        C(a,z,h+.18,.021,.68,teak,8)
        C(a,z,h+.37,.043,.31,brass,8)
def shade_lamp(x,z,h,s=1):
    R((x,z,h),(x,z,h+.62*s),.013,ink)
    E(x,z,h,.282*s,.277*s,.37*s,peach)
    for j in range(7):
        r=.282*s*sqrt(1-((j-3)*.26)**2)
        C(x,z,h+.096*(j-3)*s,r+.004,.015*s,gold,24)
    for j in [-1,1]:
        C(x,z,h+j*.344*s-.033*s,.129*s,.066*s,brass)
    C(x,z,h-.621*s,.023*s,.24*s,gold)
    C(x,z,h-.633*s,.059*s,.15*s,lacquer)
def paving(z,count,step,m,n=26):
    for j in range(count):
        for i in range(-n//2,n//2):
            a=(i+.5)*step
            B(a,z+step*j,-.061,step-.009,step-.009,.117,m if (i+j)%7 else slate,.003)
def boards(x,z,w,d,h):
    B(x,z,h-.127,w,d,.2,walnut)
    for j in range(round(d/.25)):
        v=z-d*.5+.125+j*.25
        for i in range(4):
            u=x+(i-1.5)*w*.25
            B(u,v,h-.022,w*.25-.012,.241,.044,teak if (j+2*i)%9 else walnut,.006)
            for sign in [-1,1]:
                C(u+sign*(w*.125-.083),v,h,.012,.003,iron,6)
def trunk(x,z,h,m=wine,s=1):
    B(x,z,h+.36*s,1.31*s,.78*s,.72*s,m,.045)
    for y in (.045,.57,.7):
        B(x,z,h+y*s,1.33*s,.8*s,.029*s,brass)
    for side in (-1,1):
        B(x+side*.538*s,z,h+.366*s,.052*s,.82*s,.746*s,walnut)
        B(x+side*.369*s,z+.416*s,h+.53*s,.104*s,.048*s,.184*s,brass)
        B(x+side*.369*s,z+.444*s,h+.53*s,.058*s,.025*s,.073*s,ink)
    B(x,z+.409*s,h+.29*s,.34*s,.075*s,.08*s,steel)
def table(x,z,w=2.2,d=.94,h=.83):
    for s in [-1,1]:
        for k in [-1,1]:
            B(x+s*(w*.5-.1),z+k*(d*.5-.1),h*.5,.086,.086,h,walnut)
        B(x,z+s*(d*.5-.096),h-.16,w-.075,.067,.188,teak)
    B(x,z,h-.044,w,d,.088,teak,.026)
def stool(x,z):
    C(x,z,.437,.263,.073,teak)
    for a in range(4):
        R((x+.23*cos(a*pi/2),z+.23*sin(a*pi/2),0),(x+.167*cos(a*pi/2),z+.167*sin(a*pi/2),.46),.029,iron)
def coffee(x,z):
    C(x,z,.02,.391,.043,iron)
    C(x,z,.06,.059,.73,iron)
    C(x,z,.77,.645,.082,walnut,40)
    C(x,z,.853,.619,.03,ivory,40)
    for i in [-1,1]:
        stool(x+i*.937,z)
        C(x+i*.36,z,.886,.133,.024,ivory)
        C(x+i*.36,z,.911,.085,.105,chalk)
        C(x+i*.36,z,1.017,.076,.005,walnut)
        ring(x+i*.36+.087,-z,.966,.037,.009,.019,chalk,12)
    jar(x,z-.26,.884,enamel,.47)
def pedestal(x,z):
    for y,w,t in [(.21,.46,.42),(.46,.49,.091),(1.68,.286,2.44),(2.79,.412,.135),(2.92,.546,.138)]:
        B(x,z,y,w,w,t,chalk,.018)
    for y in [.31,.59,2.64,2.92]:
        B(x,z,y,.412,.414,.04,ochre)
def arch(x,z,h,w,m):
    for i in range(22):
        t=(i+.5)*pi/22
        B(x+w*cos(t),z,h+w*sin(t),.178,.235,w*.148,m,.008,(0,-t,0))
def facade(x,z,m,j):
    # Continuous five-foot way. Deep shop interior, sun screens, fanlights and downpipes.
    B(x,z-2.62,3.13,5.388,2.2,6.32,m)
    B(x,z-.55,4.77,5.39,2.05,3.58,m)
    B(x,z-1.48,1.46,4.81,.08,2.91,shade)
    for i in range(3):
        u=x+(i-1)*1.57
        B(u,z-1.39,2.53,1.46,.11,.51,walnut)
        for k in range(7):
            B(u+.199*(k-3),z-1.31,2.51,.125,.044,.21,amber,.003,(0,.58,0))
        if i!=1:
            for k in range(10):
                B(u+.138*(k-4.5),z-1.31,1.09,.132,.092,2.17,teak if j%2 else enamel)
            B(u,z-1.246,.96,1.41,.08,.062,brass)
        B(u,z+.488,4.93,1.38,.13,2.05,chalk)
        B(u,z+.587,4.82,1.174,.097,1.87,walnut)
        for k in [-1,1]:
            a=u+k*.293
            for f in range(14):
                B(a,z+.679,4.061+.115*f,.504,.085,.104,[enamel,walnut,jade,fabric][j%4],.003,(-.41,0,0))
            for side in [-1,1]:
                B(a+side*.266,z+.68,4.815,.048,.109,1.786,teak)
        arch(u,z+.556,5.79,.559,chalk)
        for h in [3.81,5.789]:
            B(u,z+.649,h,1.428,.345,.114,chalk)
        ring(u,-z-.677,6.027,.177,.047,.064,enamel)
    for h,d,t,mat in [(3.035,2.32,.15,chalk),(3.23,2.2,.167,m),(3.51,2.32,.092,chalk),(6.546,2.3,.181,chalk)]:
        B(x,z-.45,h,5.39,d,t,mat)
    for k in range(24):
        B(x+(k-11.5)*.22,z+.692,3.624,.132,.21,.138,ivory)
    for k in [-1,1]:
        pedestal(x+k*2.51,z+.31)
        B(x+k*2.498,z+.497,4.82,.222,.185,2.29,chalk)
    B(x,z+.76,3.165,3.774,.118,.694,enamel if j%2==0 else wine)
    for y in (2.879,3.45):
        B(x,z+.827,y,3.652,.021,.022,gold)
    for k in (-1,1):
        shade_lamp(x+k*1.76,z+.71,2.29,.84)
    R((x-2.261,z+.733,.16),(x-2.261,z+.733,6.72),.046,iron)
    for h in [.44,1.983,4.151]:
        C(x-2.261,z+.733,h,.063,.063,steel)
    for i in range(22):
        B(x+(i-10.5)*.245,z+.21,6.773,.238,2.33,.091,rust,.014,(.233,0,0))
    for i in range(14):
        for k in range(5):
            a=x+(i-6.5)*.385
            b=z-1.113+.385*k
            B(a,b,-.032,.381,.381,.064,ivory if (i+k)%2 else jade,.002)
            B(a,b,.003,.139,.139,.005,walnut,0,(0,0,pi/4))
def rickshaw(x,z,canopy):
    for u,v in [(-.69,-.46),(-.69,.46),(1.074,0)]:
        ring(x+u,-z-v,.442,.434,.062,.094,tyre)
        ring(x+u,-z-v,.442,.381,.018,.06,steel)
        for j in range(18):
            a=pi*j/9
            R((x+u,z+v,.442),(x+u+.375*cos(a),z+v,.442+.375*sin(a)),.006,steel,6)
    for j in (-1,1):
        v=z+j*.398
        R((x-.69,v,.445),(x+.46,v,.476),.033,ochre)
        R((x+.46,v,.476),(x+1.071,z,.442),.03,jade)
        R((x+.29,v,.457),(x+.41,v,1.587),.022,brass)
        R((x-.866,v,.44),(x-.984,v,1.617),.022,brass)
    B(x-.41,z,.607,1.14,.81,.133,jade)
    B(x-.088,z,.935,.127,.79,.534,wine,.044,(0,.12,0))
    B(x-.379,z,.72,.651,.76,.13,wine,.052)
    for j in range(9):
        B(x-.32,z+(j-4)*.123,1.664,1.513,.124,.065,ivory if j%2 else canopy,.016)
    R((x+.84,z,.44),(x+.84,z,1.227),.038,steel)
    R((x+.84,z-.29,1.226),(x+.84,z+.29,1.226),.031,iron)
# The roti stall opens towards the street, leaving the five-foot way continuous.
rainsteel=surface('Dull tinned steel','98a1a2',.69,.39,1)
pandan=surface('Fresh pandan','54763b',.04,.71)
melon=surface('Orange peel','e8852b',0,.68)
pink=surface('Rose cordial','9f4255',0,.5)
sack=surface('Rice sack','d5b686',0,.77,1)
def parked(x,z,yaw,canopy):
    # Rotate only this trishaw's geometry, preserving material batching.
    batches=parts['KakiLima'][1]
    starts={k:len(bm.verts) for k,bm in batches.items()}
    rickshaw(0,0,canopy)
    for j in range(6):
        u=-.893+j*.226
        E(u,.557,1.561,.081,.051,.071,pink if j%2 else ochre)
    for side in (-1,1):
        R((.69,side*.264,1.195),(.811,side*.296,1.223),.032,tyre)
        B(-.922,.408*side,.876,.095,.058,.163,lacquer)
    E(.539,0,.87,.211,.143,.052,walnut)
    R((.515,0,.45),(.539,0,.88),.031,iron)
    ring(.491,.012,.402,.158,.024,.061,iron,24)
    tr=Matrix.Translation((x,-z,0))@Matrix.Rotation(yaw,4,'Z')
    for key,bm in batches.items():
        start=starts.get(key,0)
        if len(bm.verts)>start:
            bm.verts.ensure_lookup_table()
            bmesh.ops.transform(bm,matrix=tr,verts=[bm.verts[i] for i in range(start,len(bm.verts))])

def fruitcase(x,z,h,shade1,shade2):
    B(x,z,h+.045,.834,.592,.09,teak)
    for side in (-1,1):
        for a in [.117,.243]:
            B(x,z+side*.284,h+a,.864,.032,.086,sack)
            B(x+side*.409,z,h+a,.036,.572,.086,biscuit)
    for i in range(5):
        for j in range(3):
            u=x+.151*(i-2)
            t=z+.153*(j-1)
            E(u,t,h+.243,.083,.081,.085,shade1 if (i+j)%4 else shade2)
            B(u+.017,t,h+.325,.058,.024,.012,pandan,.003,(0,.28,.49*j))

def breakfast(x,z):
    for dx in [-.882,.882]:
        ring(x+dx,-z-.353,.322,.314,.062,.094,tyre)
        ring(x+dx,-z-.353,.322,.264,.029,.086,rainsteel)
        for j in range(8):
            R((x+dx,z+.353,.322),(x+dx+.251*cos(j*pi/4),z+.353,.322+.251*sin(j*pi/4)),.012,steel)
    B(x,z,.644,2.205,.692,.761,enamel,.037)
    B(x,z,1.017,2.325,.827,.078,rainsteel)
    for i in [-1,1]:
        B(x+i*.539,z+.372,.656,1.023,.043,.49,sea)
        B(x+i*.539,z+.405,.765,.222,.044,.036,steel)
        R((x+i*1.025,z-.32,.9),(x+i*1.025,z-.32,2.268),.025,iron)
    for j in range(16):
        u=x+(j-7.5)*.16
        m=ivory if j%4<2 else enamel
        B(u,z-.165,2.291,.161,.849,.055,m,.004,(.19,0,0))
        B(u,z+.241,2.152,.163,.041,.169,m)
        E(u,z+.238,2.07,.081,.022,.053,m)
    C(x-.583,z,1.066,.368,.053,iron,32)
    for a,b in [(-.711,.034),(-.462,.126),(-.492,-.104)]:
        C(x+a,z+b,1.122,.119,.021,sack)
        for j in range(6):C(x+a+.071*cos(j),z+b+.071*sin(j),1.143,.014,.004,biscuit,6)
    C(x+.201,z,1.05,.211,.268,rainsteel,24)
    C(x+.201,z,1.318,.216,.02,brass)
    C(x+.201,z,1.338,.056,.051,walnut)
    for j in range(3):
        jar(x+.584+j*.179,z-.14,1.05,[wine,olive,ochre][j],.478)
        C(x+.564+.184*j,z+.136,1.054,.082,.147,ivory)
        C(x+.564+.184*j,z+.136,1.202,.077,.01,[rust,sandal,leaf][j])
    stool(x+1.469,z+.223)
    C(x-1.435,z,.032,.174,.442,lacquer)
    C(x-1.435,z,.489,.079,.081,rainsteel)
    fruitcase(x+.728,z+.748,0,melon,ochre)
    fruitcase(x-.196,z+.727,0,pandan,leaf2)
    B(x-1.321,z+.247,.672,.673,.053,.936,walnut,.013,(-.24,0,0))
    B(x-1.321,z+.287,.676,.606,.042,.818,shade,.009,(-.24,0,0))
def baskets(x,z):
    for j in range(3):
        u=x+.45*j
        cone(u,-z,.055,.357,.132,.214,cane)
        for i in range(7):C(u,z,.082+i*.049,.147+.011*i,.017,teak)
        for i in range(5):
            E(u+.075*cos(i*1.25),z+.075*sin(i*1.25),.445,.078,.076,.145,[melon,pandan,ochre][j])

pivot('KakiLima',(0,0,0))
B(0,0,-.23,23,19,.28,tarmac)
B(0,4,-.077,22,7.16,.138,tarmac)
for i,m in enumerate([ochre,sea,clay,blue]):
    facade((i-1.5)*5.39,-2.09,m,i)
paving(-1.34,4,.65,lime,34)
for i in range(-13,14):
    B(i*.82,.991,-.014,.806,.23,.07,slate)
    if i%5==0:
        for j in range(8):
            B(i*.82+(j-3.5)*.073,.977,.025,.037,.17,.01,iron)
for i in range(-5,6):
    B(i*2,5.37,.002,1.124,.083,.012,ivory)
for x in [-7.26,-4.43,6.862]:
    coffee(x,-.06)
for x in [-9,-5.57,-.66,4.56,8.56]:
    planter(x,1.061,.88)
parked(-6.68,3.877,-.264,rust)
parked(7.11,4.68,2.91,enamel)
breakfast(-2.759,4.19)
baskets(5.081,.239)
fruitcase(3.032,3.866,.01,melon,ochre)
fruitcase(3.936,3.846,.01,pandan,leaf2)
fruitcase(4.786,3.872,.01,ochre,melon)
fruitcase(4.252,4.515,.01,melon,pink)
fruitcase(4.778,3.889,.319,melon,pandan)
for x in (-8.26,-3.48,8.491):
    for i in range(5):
        B(x,.622,.064+i*.061,.422,.284,.069,paper,.004,(0,0,.112*i))
        B(x-.087,.651,.101+i*.061,.152,.167,.008,ink)
for x in (-8.39,-5.12,-2.22,2.29,5.34,8.67):
    for j in range(5):
        B(x+.374*sin(j*3+x),1.59+.43*cos(2*j+x),.016,.084,.149,.012,leaf if j%2 else biscuit,.004,(0,0,j+x))
for x in (-5.64,5.41):
    for k in range(3):
        B(x-.829+.557*k,-1.009,1.788,.49,.094,.832,wine if k%2 else enamel,.011)
        B(x-.829+.557*k,-.964,1.482,.48,.03,.047,gold)
for u in range(17):
    x=-8.744+.171*u
    B(x,-.854,2.762,.172,1.19,.071,lacquer if u%4<2 else ivory,.006,(.26,0,0))
    E(x,-.291,2.539,.087,.035,.115,lacquer if u%4<2 else ivory)
trunk(2.41,.036,0,enamel)
trunk(3.72,.036,0,teak,.86)
for i in range(3):
    for j in range(28):
        x=-10.5+j*.75
        R((x,-1.235,4.062+.13*i+.003*x*x),(x+.75,-1.236,4.062+.13*i+.003*(x+.75)**2),.014,ink,6)

def doll(x,z,h,j,s=1):
    m=[lacquer,jade,fabric,wine,ochre][j%5]
    cone(x,-z,h,.525*s,.253*s,.134*s,m)
    C(x,z,h+.028*s,.25*s,.042*s,gold)
    for sign in [-1,1]:
        R((x+sign*.093*s,z,h+.47*s),(x+sign*.315*s,z+.09*s,h+.285*s),.081*s,m)
        E(x+sign*.33*s,z+.114*s,h+.28*s,.053*s,.055*s,.069*s,sandal)
        R((x+sign*.119*s,z+.072*s,h+.507*s),(x-sign*.066*s,z+.172*s,h+.274*s),.014*s,gold)
    E(x,z,h+.639*s,.145*s,.137*s,.174*s,ivory)
    for side in [-1,1]:
        E(x+side*.053*s,z+.124*s,h+.639*s,.018*s,.014*s,.011*s,ink)
    E(x,z+.133*s,h+.575*s,.035*s,.012*s,.008*s,wine)
    C(x,z,h+.738*s,.177*s,.07*s,ink)
    cone(x,-z,h+.797*s,.106*s,.176*s,.101*s,m)
    E(x,z,h+.926*s,.04*s,.04*s,.053*s,gold)
    if j%2:
        for side in [-1,1]:
            R((x,z,h+.796*s),(x+side*.334*s,z,h+.88*s),.028*s,ink)
            E(x+side*.334*s,z,h+.878*s,.062*s,.044*s,.067*s,red)
def signalpost(x,z):
    C(x,z,0,.07,3.21,walnut)
    C(x,z,.008,.216,.33,slate)
    C(x,z,2.936,.155,.194,brass)
    E(x,z,3.347,.235,.235,.291,filament)
def drum(x,z,h,r):
    C(x,z,h,r,1.42*r,lacquer)
    for f in [.04,1.26]:
        C(x,z,h+f*r,r*1.036,r*.114,gold)
    C(x,z,h+1.412*r,r*.984,.034,ivory)
    for i in range(14):
        a=i*pi/7
        R((x+r*cos(a),z+r*sin(a),h+.07*r),(x+r*cos(a+.42),z+r*sin(a+.42),h+1.33*r),.012,brass)
    R((x-.43*r,z-.848*r,h+1.5*r),(x+.211*r,z+1.095*r,h+1.522*r),.023,teak)
def gong(x,z,h):
    for s in [-1,1]:
        B(x+s*.78,z,h+1,.092,.127,2,walnut)
        B(x+s*.78,z,h+.073,.264,.91,.143,teak)
    B(x,z,h+1.934,1.91,.14,.128,teak)
    R((x,z,h+1),(x,z+.071,h+1),.603,brass,48)
    ring(x,-z-.093,h+1,.53,.028,.026,iron)
    E(x,z+.117,h+1,.167,.086,.167,gold)
    for k in [-1,1]:
        R((x+k*.244,z,h+1.5),(x+k*.446,z,h+1.98),.015,ink)
def eaves(x,z,h,w):
    for j in range(int(w/.174)):
        u=-w/2+.087+j*.174
        lift=.67*(2*u/w)**6
        R((x+u,z-1.01,h+.65+lift),(x+u,z+.74,h+lift),.104,rust if j%4 else clay,10)
        E(x+u,z+.74,h+lift,.081,.066,.081,gold)
    for s in [-1,1]:
        for i in range(11):
            dx=w*.5+i*.078
            R((x+s*dx,z-.61,h+.93+i*i*.008),(x+s*(dx+.078),z-.61,h+.93+(i+1)**2*.008),.054,jade)
    B(x,z-.688,h+.95,w,.17,.14,jade)
pivot('TempleStage',(0,0,0))
paving(-7.65,21,.76,slate,30)
for i in range(-8,9):
    B(i*1.2,-6.073,2.74,1.19,.22,5.52,clay)
    for j in range(4):
        B(i*1.2-.46+j*.303,-5.94,2.298,.062,.063,4.58,lacquer)
boards(0,-3.64,10.34,4,.42)
for j in range(3):
    B(0,-1.01-j*.232,.065+.125*j,3.79,.25,.133,slate)
    B(0,-.889-j*.232,.092+.125*j,3.8,.048,.049,brass)
for i in [-1,1]:
    x=i*7.61
    B(x,-3.857,1.73,4.74,3.696,3.54,ochre)
    B(x,-1.94,1.58,3.737,.12,2.859,enamel)
    eaves(x,-2.301,3.33,4.85)
    for u in [-1.82,-1.55,1.55,1.82]:
        C(x+u,-1.78,0,.107,3.49,lacquer)
    for k in range(3):
        roundel(x+(k-1)*.988,1.817,1.889,.437)
    for u in [-1,1]:
        shade_lamp(x+u*1.08,-1.407,2.72)
    planter(x-1.16,1.17,1.24)
    planter(x+1.18,1.19,1.43)
    signalpost(x,4.46)
    for j in range(3):
        for k in range(4):
            u=i*(2.19+j*1.02)
            v=1.758+1.05*k
            B(u,v,.464,.587,.576,.071,teak)
            for a in [-1,1]:
                B(u+a*.24,v+.238,.519,.064,.064,1.022,walnut)
                B(u+a*.24,v-.236,.22,.062,.062,.436,walnut)
            B(u,v+.24,.82,.445,.042,.282,cane)
    for j in range(12):
        C(i*(3.64+j*.121),-3.59+.055*sin(j*2),.433,.114,3.601,wine if j%2 else lacquer)
    for j in range(4):
        shade_lamp(i*(1.51+j*.99),-2.627,3.83,.71)
    C(i*4.93,-2.61,.433,.145,4.22,lacquer)
    for y in [.473,1.31,3.553,4.08]:
        C(i*4.93,-2.61,y,.174,.104,gold)
eaves(0,-3.65,4.08,10.64)
B(0,-4.651,2.568,7.578,.201,3.96,shade)
B(0,-3.983,2.134,6.877,.067,2.63,fabric)
for j in range(28):
    x=-3.12+.233*j
    h=1.93+.771*abs(cos(x*.955))+.205*cos(x*4)
    B(x,-3.914,h*.5,.235,.03,h,enamel if j%3 else jade,.0)
B(0,-3.057,1.18,7.52,.423,1.543,lacquer)
for i in range(9):
    x=(i-4)*.814
    B(x,-2.835,1.17,.703,.067,1.11,walnut)
    roundel(x,2.766,1.179,.296)
for h in [.583,1.793,1.938,3.655]:
    B(0,-2.827,h,7.57,.162,.047,gold)
B(0,-2.901,3.94,7.55,.262,.597,lacquer)
for s in [-1,1]:
    B(s*3.558,-2.845,2.783,.264,.23,1.82,gold)
    doll(s*.805,-3.036,1.979,1 if s<0 else 0,1.213)
gong(-4.05,-1.939,.425)
drum(4.08,-2.161,.42,.547)
for i in range(17):
    x=(i-8)*1.22
    h=3.215+.009*x*x
    R((x,.88,h),(x+1.22,.88,3.215+.009*(x+1.22)**2),.016,ink)
    if i%2==0 and abs(x)>2:shade_lamp(x,.88,h-.49,.787)
    else:E(x,.88,h-.058,.048,.048,.073,filament)

# Touring wings: cloth masking, makeup stations and the cue rail.
velvet=surface('Ox blood velour','60182b',0,.91,2)
lapis=surface('Indigo bound hems','192942',0,.73,1)
mirror=surface('Old silver backing','8ba1a2',.47,.205,1)
def masking(x,z,w,h):
    n=round(w/.066)
    for i in range(n):
        t=(i+.5)/n
        u=x+(t-.5)*w
        fold=cos(i*.862)
        y=z+.103*fold
        base=h+.153*abs(cos(3*pi*t))
        B(u,y,base*.5,.089,.111,base,velvet if fold<.47 else wine,.036)
        B(u,y+.051,.189+.024*fold,.092,.072,.065,brass)
        B(u,y+.074,base-.316,.091,.065,.126,lapis)
    R((x-w*.57,z, h+.16),(x+w*.57,z,h+.16),.043,brass)
    for j in range(14):
        u=x+(j/13-.5)*w
        ring(u,-z,h+.102,.09,.016,.047,brass,12)
def vanity(x):
    z=-4.248
    B(x,z,1.867,1.699,.173,2.046,walnut)
    B(x,z+.091,1.914,1.449,.064,1.748,brass)
    B(x,z+.136,1.918,1.391,.065,1.684,mirror)
    for j in range(2):
        B(x-.11+.201*j,z+.177,1.968,.04+.075*j,.008,1.324-.356*j,chalk,.001,(0,.47,0))
    for j in range(6):
        for s in [-1,1]:
            E(x+s*.746,z+.174,1.101+j*.322,.067,.081,.067,filament)
        E(x+(j-2.5)*.252,z+.181,2.801,.065,.078,.065,filament)
    for i in range(5):
        u=x+(i-2)*.21
        C(u,-3.591,.831,.099,.038,brass)
        C(u,-3.591,.87,.079,.023,[peach,ivory,ink,pink,lacquer][i])
    for d in [-1,1]:
        C(x+d*.624,-3.526,.838,.081,.223,enamel)
        for j in range(5):
            R((x+d*.622,-3.546,.968),(x+d*.622+(j-2)*.069,-3.546+.043*sin(j),1.341+.099*sin(j)),.013,teak,6)
            E(x+d*.622+(j-2)*.069,-3.546+.043*sin(j),1.341+.099*sin(j),.024,.026,.062,ink)
def wings_detail():
    for p in [-8.87,-3.12,3.04,8.832]:
        masking(p,-3.36,1.379 if abs(p)<5 else 1.986,3.97)
    for p in [5.09,6.924]:vanity(p)
    for j in range(4):
        B(-6+j*.247,2.884,.041,1.784,.23,.04,lapis)
    for i in range(28):
        x=(i-13.5)*.289
        z=-1.248
        B(x,z,.031,.288,1.513,.024,velvet if i%2 else wine)
        for s in (-1,1):
            B(x,z+.665*s,.048,.286,.032,.018,gold)
            B(x,z+.568*s,.048,.086,.086,.018,sack,.002,(0,0,.785))
    for i in range(6):
        u=-7.971+i*.257
        R((u,3.52,.84),(u,3.52,1.576+.205*cos(i)),.025,teak)
        E(u,3.52,1.576+.205*cos(i),.083,.078,.107,lacquer if i%2 else brass)
    for s in [-1,1]:
        for i in range(5):
            x=s*(3.047+.31*sin(i))
            B(x,3.502,.085+i*.132,1.365,.706,.126,[wine,sea,lapis,ivory,rust][i],.042,(0,0,i*.114))
        R((s*8.36,2.75,.13),(s*8.36,2.75,2.61),.036,brass)
        shade_lamp(s*8.36,2.75,2.18,.88)
    # Small bell stand and suspended gongs.
    B(-6,3.231,2.271,3.23,.11,.11,walnut)
    for s in (-1,1):
        B(-6+s*1.531,3.231,1.56,.088,.097,1.44,walnut)
        for j in range(3):
            u=-6+s*(.817+.241*j)
            R((u,3.23,2.281),(u,3.23,1.775+.125*j),.016,ink)
            cone(u,-3.23,1.631+.125*j,.167,.103,.044,brass)
    for x,z in [(-5.817,-1.352),(6.285,-1.248),(2.632,1.39),(-2.4,1.25)]:
        for i in (-1,1):B(x,z,.028,.306,.038,.023,sack,.002,(0,0,.786*i))

# A worn workshop in an older shophouse. Hydraulic tiles, open bolts, an island cutting table.
tile=relief('Aged bone tile','b7ac93',.56,'cement')
malachite=relief('Celadon cement tile','417068',.51,'cement')
linen=surface('Natural linen','baa178',0,.95,2)
def fabricfloor():
    B(0,-.1,-.084,21,14.7,.089,slate)
    for i in range(42):
        for j in range(29):
            x=(i-20.5)*.5
            z=(j-14)*.5
            mat=malachite if i in (3,38) or j in (9,19) else tile
            B(x,z,-.022,.493,.493,.038,mat,.004)
            if j in (8,20) or i in (2,39):
                B(x,z,.0,.242,.242,.006,enamel,.001,(0,0,pi/4))
                B(x,z,.004,.132,.132,.005,ochre,.001,(0,0,pi/4))
            elif i%4==1 and j%4==2:
                for side in [-1,1]:
                    for k in [-1,1]:
                        B(x+.068*side,z+.068*k,.002,.076,.076,.009,olive,.001,(0,0,pi/4))
def bolts(x,z):
    B(x,z,1.958,3.92,.711,3.834,walnut)
    for j in range(5):
        B(x,z+.413,.844+j*.648,3.934,.806,.097,teak)
        if j==4:continue
        for k in range(9):
            u=x+(k-4)*.408
            m=[olive,lapis,linen,ochre,fabric,wine,clay,sea,chalk][(j*7+k)%9]
            v=.999+j*.648+.057*cos(k*5+j)
            R((u,z+.047,v),(u,z+.929,v),.174,m,20)
            R((u,z+.926,v),(u,z+.945,v),.092,linen)
            R((u,z+.945,v),(u,z+.952,v),.052,walnut)
            if not (j+k)%3:
                B(u,z+.915,v-.129,.153,.095,.122,paper)
def cutting(x,z):
    table(x,z,5.49,1.745,.863)
    B(x,z,.878,5.43,1.67,.044,linen)
    B(x-.73,z,.911,3.714,1.366,.031,lapis,.009)
    for i in range(14):
        B(x-2.376+.231*i,z+.682,.719,.246,.081,.374+.08*cos(i),lapis,.016)
        B(x-2.376+.231*i,z+.729,.616+.038*sin(i),.211,.008,.016,sack)
    for i in [-1,1]:
        B(x-1.001+.518*i,z,.944,.961,1.19,.019,paper,.006,(0,0,i*.066))
        B(x-1.001+1.06*i,z-.196,.949,.472,.659,.021,paper,.006,(0,0,i*.45))
        for j in range(8):
            B(x-1.001+i*.857,z-.499+.124*j,.96,.014,.065,.006,ink,.001)
    B(x+.672,z+.61,.916,3.121,.113,.034,ochre,.005)
    for i in range(51):
        B(x-.835+.06*i,z+.597,.938,.009,.079 if not i%5 else .046,.009,walnut,.001)
    for i in range(4):
        u=x+1.477+.272*i
        R((u,z-.69,1.033),(u,z+.421,1.033),.129,[sack,sea,lapis,wine][i])
        R((u,z+.416,1.033),(u,z+.44,1.033),.047,teak)
    for i in [-1,1]:
        R((x+.77,z-.226+i*.202,.951),(x+1.17,z-i*.063,.951),.022,rainsteel)
        E(x+1.195,z-i*.082,.948,.075,.062,.016,ink)
    C(x+1,z-.067,.943,.026,.039,gold)
def tailor_detail():
    bolts(5.984,-4.942)
    for i in range(18):
        x=-7.836+(i%6)*.712
        h=1.352+(i//6)*.841
        B(x,-4.785,h,.684,.513,.784,teak)
        B(x,-4.47,h,.589,.155,.692,walnut)
        B(x,-4.367,h,.256,.058,.146,brass)
        B(x,-4.332,h,.22,.019,.104,paper)
        E(x,-4.32,h-.191,.042,.05,.046,brass)
    B(-6.113,-3.636,.926,1.07,.701,.119,wine)
    B(-6.113,-3.608,.991,.876,.54,.019,sack)
    B(-6.113,-3.608,1.011,.681,.418,.023,glass)
    for x in [-6,0]:
        for k in range(10):
            u=x-1.23+.252*k
            B(u,-2.869,.432,.186,.319,.684,[wine,olive,lapis,sea,rust][k%5],.023)
            B(u,-2.701,.532,.158,.044,.106,ivory)
    cutting(4.853,3.881)
    for u in [-3.442,1.951]:
        stool(u,3.816)
        for i in range(5):
            B(u,3.819,.538+i*.074,.641,.462,.078,[ochre,olive,wine,linen,sea][i],.016,(0,0,.1*i))
    for i in range(6):
        x=-8.418+.137*i
        R((x,3.062,.0),(x-.17,3.261,1.57+.125*sin(i)),.081,coir if i%2 else lapis)
    for u in [-6.71,-.726]:
        R((u,3.979,.861),(u,3.979,1.72),.026,iron)
        R((u,3.979,1.72),(u+.34,3.56,1.721),.024,iron)
        cone(u+.34,-3.56,1.6,.155,.15,.05,enamel)
        E(u+.34,3.56,1.594,.102,.1,.031,filament)

def inside(tailor):
    if tailor:fabricfloor()
    else:boards(0,-.14,21,14.75,0)
    B(0,-5.478,2.45,21,.264,4.901,sea if tailor else clay)
    for x in range(-10,11,2):
        B(x,-5.278,2.425,.15,.16,4.85,walnut)
        for i in range(8):
            B(x+.106+i*.24,-5.24,1.02,.23,.103,2.04,teak)
    for h in [.27,2.006,3.96]:
        B(0,-5.14,h,21,.16,.095,brass)
    for x in [-9,-3,3,9]:
        B(x,-5.144,2.77,1.71,.202,1.39,walnut)
        for j in range(5):
            for k in range(3):
                B(x+(j-2)*.313,-5.021,2.78+(k-1)*.41,.265,.037,.354,amber if (j+k)%4 else ivory)
    for x in [-6,0,6]:
        table(x,-3.832,4.32,1.421)
        if x<5 or not tailor:
            table(x,3.645,3.286,1.261)
            stool(x+1,4.92)
            stool(x-1,4.92)
        for k in range(4):
            B(x,-3.812,.858+k*.012,.704,.456,.012,paper,.002,(0,0,.152*k))
        R((x,-3.35,3),(x,-3.35,5),.013,iron)
        cone(x,3.35,2.965,.286,.301,.068,enamel)
        E(x,-3.35,2.934,.109,.109,.104,filament)
        if not tailor:
            for k in [-1,1]:
                trunk(x+1.527*k,-2.549,0,teak if k>0 else wine,.783)
        if x<5 or not tailor:
            B(x,3.673,.841,3.235,.727,.018,cane)
            B(x,3.687,.872,.82,.52,.041,paper,.006,(0,0,.13))
    for s in [-1,1]:
        planter(s*8.69,4.54,1.214)
        planter(s*8.81,1.756,.816)
        rail(s*5.727,5.761,.0,5.183)
def thread(x,z,h,j):
    for a in [0,.268]:C(x,z,h+a,.1,.019,ivory)
    C(x,z,h+.019,.086,.249,[lacquer,ochre,fabric,sea,ivory,wine][j%6])
    for a in range(7):
        C(x,z,h+.03+a*.036,.088,.004,brass)
def clothing(x,z,num):
    for s in [-1,1]:
        B(x+s*1.651,z,1.37,.101,.114,2.71,teak)
        B(x+s*1.651,z,.088,.267,.861,.136,walnut)
    R((x-1.83,z,2.548),(x+1.83,z,2.548),.033,brass)
    for j in range(num):
        u=x-1.32+j*2.64/(num-1)
        m=[wine,fabric,ochre,sea,lacquer][j%5]
        ring(u,-z,2.471,.112,.017,.023,brass,12)
        for a in range(9):
            B(u+(a-4)*.065,z+.047*sin(2*a)+j*.04,1.496,.089,.107,1.724+.08*cos(a),m,.033)
        for s in [-1,1]:
            B(u+s*.323,z+.047+j*.04,1.958,.203,.181,.714,m,.037,(0,-s*.38,0))
            B(u+s*.109,z+.118+j*.04,2.124,.029,.029,.506,gold,.004,(0,s*.378,0))
        B(u,z+.119+j*.04,1.602,.56,.063,.105,brass)
def rack(x,z):
    B(x,z,2.03,3.71,.48,3.891,walnut)
    for k in range(3):
        B(x,z+.369,1.031+k*.939,3.678,.696,.063,teak)
        for j in range(5):
            doll(x+(j-2)*.702,z+.446,1.068+.939*k,j+k,.921)
pivot('Wings',(0,0,0))
inside(False)
wings_detail()
clothing(-5.974,-4.092,6)
rack(0,-4.88)
for j in range(5):
    jar(4.597+.65*j,-4,.834,[enamel,wine,brass][j%3],1.21)
gong(-6.26,3.37,.855)
for i in range(3):drum(5.015+i,3.79,.856,.381)
for i in range(5):doll((i-2)*.607,3.792,.906,i,.772)
for x in [-9,9]:
    for j in range(5):shade_lamp(x,-4+j*1.011,2.697,.802)
pivot('Mending',(0,0,0))
inside(True)
tailor_detail()
for j in range(3):
    for k in range(15):
        thread((k-7)*.244,-4.301,1.249+.408*j,k+j)
    B(0,-4.299,1.227+.408*j,3.79,.388,.046,teak)
for x in [0,-6]:
    B(x,3.691,.924,1.348,.629,.078,ink)
    B(x+.39,3.674,1.18,.235,.287,.563,iron,.055)
    B(x-.05,3.677,1.432,1.064,.253,.203,iron,.061)
    B(x-.484,3.685,1.28,.176,.245,.389,ink,.048)
    R((x-.483,3.69,.945),(x-.483,3.69,1.24),.019,steel)
    ring(x+.507,-3.863,1.331,.273,.034,.066,steel)
    for j in range(7):
        R((x+.507,3.87,1.331),(x+.507+.244*cos(j*2*pi/7),3.87,1.331+.244*sin(j*2*pi/7)),.012,steel)
    for k in range(3):thread(x-1.117,3.287+k*.248,.857,k)
    jar(x+1.117,3.607,.887,jade)
    if x==-6:doll(x+1.106,3.605,.902,3,.863)
for x in [-9.1,9.1]:
    for j in range(5):
        R((x,-3.69+.337*j,.1),(x+.26,-3.69+.337*j,1.84+.064*j),.145,[wine,cane,jade,ochre,fabric][j])

def boat(x,z,col):
    # Curved strakes, ribbing, raised bow and an outboard.
    for i in range(18):
        u=(i-8.5)/9
        wide=.759*(1-u*u*.876)
        for j in range(4):
            B(x+u*2.227,z,-.796+.114*j+u*u*.18,.256,(wide+.044*j)*2,.136,ivory if j==2 else col,.017)
        B(x+u*2.227,z,-.391+u*u*.18,.244,wide*1.86,.072,walnut)
        for s in [-1,1]:
            B(x+u*2.227,z+s*(wide+.06),-.241+u*u*.18,.266,.098,.172,teak,.028,(0,0,.512*s*u))
    for i in (-1,0,1):
        B(x+i,z,-.209,.304,1.39,.084,teak)
    B(x-1.95,z,-.055,.48,.496,.529,iron,.085)
    R((x-1.84,z,.18),(x-1.19,z,.21),.027,steel)
    for i in range(6):C(x+.596,z,-.31+.073*i,.285,.071,coir)
pivot('Jetty',(0,0,0))
boards(0,.354,21,3.75,0)
boards(0,4.48,3.5,4.5,0)
for x in [-8.61,-4.29,0,4.29,8.61]:
    for dx in [-1.761,1.761]:
        for z in [-2.39,-5.64]:
            C(x+dx,z,-1.63,.151,1.728,walnut)
    boards(x,-4.147,4.19,5.25,0)
    B(x,-4.56,1.51,4.146,4,3.011,walnut)
    for k in range(22):
        B(x+(k-10.5)*.184,-2.509,1.51,.179,.088,2.99,[jade,teak,blue,red,teak][round(x/4.29)+2])
    for j in range(28):
        B(x+(j-13.5)*.159,-4.152,3.259,.168,4.964,.115,iron if j%4 else steel,.024,(.184,0,0))
    B(x,-2.379,1.102,1.065,.127,2.21,ink)
    B(x-.386,-2.256,1.07,.384,.113,2.14,teak)
    for k in [-1,1]:
        B(x+1.251*k,-2.393,1.541,1.116,.115,1.06,amber)
        for j in range(6):
            B(x+1.251*k+(j-2.5)*.188,-2.302,1.54,.036,.043,1.06,teak)
        for h in [1.022,1.52,2.051]:
            B(x+1.251*k,-2.265,h,1.133,.077,.062,walnut)
    shade_lamp(x-.68,-1.839,2.24,.61)
    if x:trunk(x+.841,-1.78,0,enamel,.725)
for x in [-9,-7.37,-5.73,-4.08,-2.481,2.481,4.08,5.73,7.37,9]:
    C(x,2.17,-1.69,.131,2.726,teak)
    for j in range(5):C(x,2.17,.48+.057*j,.162,.04,coir)
    ring(x,-2.324,.16,.39,.106,.181,tyre)
    if abs(x)==7.37:signalpost(x,2.17)
for x in [-1.616,1.616]:
    for z in [3.09,5.86]:
        C(x,z,-1.49,.148,2.626,teak)
        for i in range(4):C(x,z,.764+.05*i,.168,.037,coir)
for x in [-6.014,6.244]:
    boat(x,4.103,lacquer if x<0 else jade)
    R((x-1.229,3.628,-.04),(x-1.32,2.17,.678),.019,coir)
for j in range(6):
    R((-8.71,-1.43,2.89),(-4.26,-1.43,2.756),.011,ink)
    x=-8.254+j*.635
    B(x,-1.431,2.317,.531,.044,.875,[wine,ivory,blue][j%3],.01,(0,.032*cos(j),0))
    for k in [-1,1]:B(x+k*.192,-1.408,2.794,.046,.064,.129,teak)
export_set('Penang')
for i,(parent,_) in enumerate(parts.values()):
    parent.location.x=i*27.0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Soi17-Penang.blend'))
print('PENANG_READY',list(parts.keys()),len(scene.objects))
