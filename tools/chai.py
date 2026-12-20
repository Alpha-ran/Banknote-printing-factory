"""Chai, original workshop mechanic, in metres. Blender +Z up and -Y forward."""
import sys,math
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from workshop import (bpy,bmesh,Vector,Matrix,Euler,pi,sin,cos,scene,out,area,geom,box,rod,parts,pivot,
    surface,export_set,steel,iron,brass,paper,ink,red)
from math import exp,sqrt
skin=surface("Warm skin","996049",0,.61,3)
stubble_tone=surface("Nostril","552f26",0,.87)
shadow=surface("Skin crease","8d4832",0,.68)
lips=surface("Lip","985c50",0,.43)
hair=surface("Black hair","151316",0,.74)
locks=surface("Hair light","282222",0,.72)
eyes=surface("Brown iris","432b21",0,.26)
ivory=surface("Sclera","9e8975",0,.33)
cotton=surface("Petrol cotton","472b31",0,.84,2)
trim=surface("Woven trim","231d20",0,.85,2)
orange=surface("Ochre tape","785d42",0,.76)
denim=surface("Indigo twill","25272c",0,.79,2)
seam=surface("Twill seam","455061",0,.79)
hide=surface("Boot leather","613721",0,.58,2)
rubber=surface("Rubber sole","211d1b",0,.76)
tea=surface("Cha yen","da7535",0,.34)
role=sys.argv[sys.argv.index("--")+1] if "--" in sys.argv and sys.argv.index("--")+1<len(sys.argv) else "Chai"
npc=role!="Chai"
women=("May","Server","Nok","Dara","Fon")
female=role in women
seed=138+sum(map(ord,role)) if npc else 138
police=role=="Officer"
if npc:
    fabric,edge,pants,skin_hex={
        "May":("913247","511c2c","283044","d49877"),
        "Nok":("205858","c9985c","353540","b57956"),
        "Dara":("9c4b31","512721","37282d","c28362"),
        "Fon":("d8b883","854737","314359","d49473"),
        "Som":("485670","242d43","33302d","a66b4d"),
        "Lek":("78563a","422722","263443","945838"),
        "Ton":("475338","253121","857251","b57957"),
        "Officer":("725844","48372d","564337","a56b4d"),
        "Server":("ede1ca","116660","192325","b07355"),
        "Brawler":("b66020","52241c","313233","915237"),
        "Guest":("297877","133634","634e39","ae7054")
    }[role]
    skin=surface(role+" complexion",skin_hex,0,.55,3)
    cotton=surface(role+" garment",fabric,0,.79,2)
    trim=surface(role+" piping",edge,0,.72)
    denim=surface(role+" trousers",pants,0,.84,2)
    orange=brass if police else trim
    lips=surface("Lip stain","a54448" if female else "924c41",0,.43)
    hide=surface("Polished leather","231c1b",0,.4)
    ivory=surface("Eye whites","c1ada0",0,.38)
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
        n=46 if npc and role!="May" else 80
        samples=[]
        for aa,bb in zip(profile,profile[1:]):
            count=max(2,math.ceil(abs(bb[0]-aa[0])/(.009 if npc and role!="May" else .004)))
            for j in range(count):
                samples.append([x+(y-x)*j/count for x,y in zip(aa,bb)])
        profile=samples+[profile[-1]]
    for z,w,d,y in profile:
        row=[]
        for j in range(n):
            a=2*pi*j/n
            k=1+fold*(.25*sin(7*a+z*8)+.21*cos(11*a-z*13))
            if fabric:
                # Diagonal tension ridges from loaded pockets, belt and flexion points.
                phase=.9 if cx==0 else .2
                if m==cotton and w>.11:
                    bands=[(.027,.013,.009),(.074,-.029,.012),(.108,.053,.011),(.166,-.062,.009),(.194,.057,.008),(.287,.043,.006),(.371,-.038,.005)]
                    mask=.59+.41*abs(sin(a))**.7
                elif m==denim:
                    bands=[(-.37,-.027,.009),(-.33,.033,.008),(-.304,-.022,.006),(-.078,.019,.008),(-.041,-.029,.006)]
                    mask=.65+.32*cos(a*2+1)
                else:
                    bands=[(-.179,-.029,.006),(-.127,.032,.007),(-.074,.046,.005),(-.01,-.023,.004)]
                    mask=.53+.42*sin(a+.76)
                for idx,(b,tilt,amp) in enumerate(bands):
                    width=.008+.006*(.5+.5*sin(a+idx*2.2))
                    q=(z-b-tilt*sin(a+idx*.6)-.009*sin(2*a+idx+phase))/width
                    tension=(.54+.46*cos(2*a+idx*1.77+phase))**.69
                    k+=mask*tension*amp*(1.82 if female else 1.48)/max(.05,w)*(exp(-q*q)-.61*exp(-(q-1.44)**2))
            if female and fabric and m==cotton and w>.11:
                # Side gathers, waist compression and diagonal pull from the satchel.
                q=(z-.092-.056*sin(a)-.034*cos(2*a))/.009
                k+=.04*(exp(-q*q)-.62*exp(-(q+1.4)**2))
                k-=.084*exp(-((z-.124)/.078)**2)
                k+=.064*max(0,cos(a))*exp(-((z-.264)/.054)**2)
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
    if not npc:
        box((s*.084,.11,-.001),(.114,.02,.115),seam,.008,(0,0,-s*.38))
if not npc or police:
    box((-.175,-.024,.035),(.052,.109,.143),hide,.012)
    box((-.197,-.024,.081),(.023,.109,.041),rubber,.005)
joint("Chest",(0,0,.101),"Pelvis")
loft(cotton,[(0,.158,.114,0),(.029,.175,.126,-.004),(.053,.181,.129,-.004),(.081,.169,.124,0),(.16,.164,.127,.004),(.245,.184,.138,.003),(.319,.201,.134,.001),(.363,.196,.121,.005),(.391,.184,.094,.011),(.429,.102,.076,.01),(.445,.077,.061,.007)],fold=.026)
loft(skin,[(.398,.069,.064,.005),(.453,.056,.052,.005),(.505,.053,.056,.001),(.533,.052,.048,.001)])
if not npc:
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
        cord(trim,[(s*.022,-.134,.339),(s*.104,-.119,.34),(s*.185,-.061,.344)],.0017)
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
    box((.09,-.129,.348),(.092,.008,.032),trim,.002,(0,0,.28))
    # Ribbed undershirt and a fine chain with small framed pendant.
    chain=surface("Old gold","d89a43",.75,.26)
    patch(trim,[(0,-.146,.318),(.047,-.109,.404),(.046,-.067,.444),(-.046,-.067,.444),(-.047,-.109,.404)])
    for t in [-1,1]:
        pts=[(t*.049,-.058,.449),(t*.052,-.102,.416),(t*.036,-.13,.376),(0,-.151,.327)]
        cord(chain,pts,.00152)
        for a,b in zip(pts,pts[1:]):
            for j in range(8):
                oval(Vector(a).lerp(Vector(b),j/8),(.002,.0019,.002),chain,n=8)
    box((0,-.153,.308),(.028,.007,.037),chain,.003)
    box((0,-.157,.308),(.021,.003,.03),ink,.001)
    oval((0,-.16,.308),(.006,.002,.011),chain)
    rod((-.105,-.135,.267),(-.105,-.135,.338),.005,steel,10)
    rod((-.105,-.135,.327),(-.105,-.135,.343),.006,red,10)
    # Shoulder yoke and stitched back stripe.
    cord(orange,[(-.183,.065,.338),(-.116,.114,.338),(0,.141,.338),(.116,.114,.338),(.183,.065,.338)],.006)
    for s in [-1,1]:
        patch(trim,[(0,.142,.343),(s*.119,.118,.344),(s*.184,.067,.35),(s*.176,.07,.39),(0,.105,.416)])
else:
    gold=surface("Hammered gold","e5b25b",.79,.25)
    for side in [-1,1]:
        cord(trim,[(side*.065,-.057,.444),(side*.066,-.115,.374),(0,-.147,.315)],.006)
        patch(trim,[(side*.056,-.059,.44),(side*.091,-.115,.35),(side*.026,-.136,.372)])
    for i in range(5):
        oval((0,-.143,.078+.052*i),(.006,.004,.006),gold,n=10)
    if police:
        for d in (-1,1):
            box((d*.09,-.127,.232),(.117,.018,.106),trim,.006,(0,0,d*.28))
            box((d*.09,-.139,.277),(.12,.018,.036),cotton,.004,(0,0,d*.28))
            oval((d*.09,-.151,.273),(.006,.004,.006),gold)
            box((d*.155,0,.409),(.115,.067,.017),trim,.004,(0,d*.29,0))
            for j in range(3):
                box((d*(.143+j*.021),0,.421-.006*j),(.008,.061,.005),gold,.001)
        box((.096,-.135,.316),(.098,.008,.023),ink,.001,(0,0,.28))
        for i in range(6):
            box((-.132+.014*i,-.134-.004*i,.314),(.013,.007,.021),[red,brass,paper][i%3],.001)
        box((-.157,-.085,.337),(.054,.046,.091),rubber,.009,(0,0,-.51))
        rod((-.17,-.075,.37),(-.185,-.075,.488),.004,rubber)
    elif role=="Server":
        loft(trim,[(-.162,.205,.153,0),(.029,.187,.143,0),(.101,.177,.143,0)])
        loft(trim,[(.056,.18,.15,0),(.15,.18,.149,0),(.258,.197,.16,0),(.318,.208,.156,0)])
        for d in (-1,1):
            cord(trim,[(d*.089,-.151,.31),(d*.111,-.085,.411),(d*.12,.025,.42)],.011)
        box((.065,-.16,.284),(.073,.009,.029),brass)
    elif role=="May":
        cord(gold,[(-.06,-.086,.419),(0,-.153,.326),(.06,-.086,.419)],.0018)
        oval((0,-.154,.32),(.008,.004,.013),gold)
        cord(hide,[(-.145,.061,.396),(-.145,-.055,.406),(-.065,-.147,.303),(.17,-.124,.011)],.014)
        box((.168,-.123,-.038),(.195,.076,.152),hide,.021,(0,0,.52))
        box((.188,-.16,-.025),(.183,.023,.078),trim,.009,(0,0,.52))
        box((.193,-.178,-.047),(.04,.012,.027),gold,.003,(0,0,.52))
    else:
        if role in ("Som","Ton","Brawler"):
            box((.092,-.123,.254),(.101,.016,.086),cotton,.005,(0,0,.32))
            cord(trim,[(.042,-.148,.289),(.09,-.136,.286),(.142,-.116,.289)],.002)
        if role in ("Dara","Fon","Brawler"):
            cord(gold,[(-.067,-.082,.42),(0,-.155,.302),(.067,-.082,.42)],.00155)
            oval((0,-.155,.293),(.006,.004,.01),gold)
        if role=="Nok":
            for i in range(5):
                oval((.091+.012*cos(i*1.257),-.134,.285+.012*sin(i*1.257)),(.007,.004,.006),gold)
joint("Face",(0,-.022,.44),"Chest")
parts["Face"][0].scale=(1.035,1.014,1.036)
# A continuous head surface with inset sockets. All eyelid margins follow this surface.
profile=[(.015,.008,.067,.061),(.021,.026,.083,.032),(.032,.049,.092,.003),(.045,.063,.091,-.016),(.062,.069,.094,-.041),(.082,.07,.094,-.071),(.1,.074,.095,-.089),(.118,.076,.092,-.096),(.14,.076,.094,-.098),(.16,.077,.093,-.097),(.18,.076,.089,-.092),(.2,.069,.079,-.082),(.217,.055,.064,-.068),(.232,.034,.041,-.045),(.239,.014,.02,-.02),(.24,.001,.001,-.001)]
if female:
    jaw,cheek,projection={"May":(.79,.953,1.018),"Nok":(.96,1.01,.987),"Dara":(.83,.89,1.04),"Fon":(.9,.99,.959),"Server":(.92,.97,1)}[role]
    profile=[(z,w*(cheek+(jaw-cheek)*exp(-((z-.042)/.035)**2)),f*projection,r) for z,w,f,r in profile]
elif role in ("Som","Lek","Ton"):
    jaw,cheek={"Som":(1.13,1.05),"Lek":(.94,.94),"Ton":(1.06,.976)}[role]
    profile=[(z,w*(cheek+(jaw-cheek)*exp(-((z-.051)/.033)**2)),f,r) for z,w,f,r in profile]
elif police:
    profile=[(z,w*(1.07 if z<.1 else 1),f,r) for z,w,f,r in profile]
def section(z):
    z=max(.015,min(.24,z))
    i=next(i for i in range(len(profile)-1) if profile[i+1][0]>=z)
    a,b,c,d=[profile[max(0,min(i+j,len(profile)-1))] for j in (-1,0,1,2)]
    h=c[0]-b[0]; t=(z-b[0])/h
    return [b[k]+(c[k]-b[k])*t*t*(3-2*t)+h*t*(1-t)*((1-t)*(c[k]-a[k])/(c[0]-a[0])-t*(d[k]-b[k])/(d[0]-b[0])) for k in [1,2,3]]
def g(x,z,a,b,w,h):
    return exp(-((abs(x)-a)/w)**2-((z-b)/h)**2)
def face(x,z):
    return (.012*g(x,z,0,.111,.011,.032)+.018*g(x,z,0,.089,.013,.012)
      +.010*g(x,z,.014,.085,.006,.007)-.0025*g(x,z,.021,.082,.003,.007)
      +.003*g(x,z,0,.08,.004,.006)-.002*g(x,z,0,.071,.004,.007)
      +.0017*g(x,z,.005,.071,.003,.007)-.0025*g(x,z,.021+.35*(.082-z),.07,.003,.014)
      -.004*g(x,z,.045,.071,.019,.025)+.005*g(x,z,.043,.103,.021,.016)
      -.008*g(x,z,.031,.122,.021,.014)+.007*g(x,z,.028,.135,.024,.011)
      -.0018*g(x,z,.031,.11,.019,.002)+.0016*g(x,z,.03,.114,.02,.004)
      -.0013*g(x,z,.008,.14,.002,.01)-.00039*g(x,z,.025,.151+.0015*cos(x*72),.031,.0023)
      +.0035*g(x,z,0,.06,.025,.009)-.0024*g(x,z,0,.045,.015,.005)+.003*g(x,z,0,.033,.019,.009))
def point(t,z):
    w,f,r=section(z); x=w*sin(t); c=cos(t)
    y=(f+r)*.5+(f-r)*.5*c
    if c>0:y+=.012*sin(t)**2*c+face(x,z)*(1.06 if female else 1)*min(1,c*2.5)
    return Vector((x,-y,z))
def depth(x,z):
    return point(math.asin(max(-1,min(1,x/section(z)[0]))),z).y
if not npc:
    joint("Portrait",(0,0,0),"Face")
if npc:
    from portrait import complexion
    body_skin=skin
    skin=surface(role+" facial skin",skin_hex,0,.51)
    complexion(skin,skin_hex,female,seed)
    joint("Portrait",(0,0,0),"Face")
rows=[[point(2*pi*k/168,.015+i*.225/148) for k in range(168)] for i in range(149)]
grid(rows,skin)
import random
rng=random.Random(seed)
tear=surface("Waterline","874b3f",0,.53)
lid=surface("Lid","965a43",0,.73)
beard=surface("Five o clock","553b32",0,.86)
iris_edge=surface("Gaze rim","291a17",0,.23)
iris_body=surface("Gaze honey","59341f",0,.31)
iris_core=surface("Gaze pupil","140f12",0,.16)
glint=surface("Gaze catchlight","fff1d8",0,.09)
for s in [-1,1]:
    oval((s*.075,-.003,.102),(.012,.017,.029),skin,(.15,s*.16,0))
    oval((s*.081,-.014,.105),(.005,.005,.017),shadow)
    cord(skin,[(s*.071,-.019,.108),(s*.077,-.019,.12),(s*.084,-.014,.122),(s*.086,-.013,.103),(s*.08,-.016,.092)],.0021)
    oval((s*.010,depth(.010,.081)-.0004,.081),(.00295,.00112,.00108),stubble_tone,(.21,.1*s,.21*s))
    def eye(t,v,offset=0):
        x=.0165+.028*t+(.0012 if role in ("Nok","Ton") else -.00085 if role in ("Dara","Som") else 0)
        a=sin(pi*t)**.83
        z=.119+.0012*t+s*.00031+a*(-.0037+(.00805 if female else .0081)*v)
        y=depth(x,z)-.00065-.0038*a-offset
        return Vector((x*s,y,z))
    grid([[eye(t/40,v/7) for t in range(41)] for v in range(8)],ivory,False,False)
    # Clipped circular iris arcs share the curvature of the cornea.
    for mat,rad,offset in [(iris_edge,.00545,.00032),(iris_body,.00489,.0005),(iris_core,.00251,.00069)]:
        bands=[]
        for j in range(25):
            t=.495+(j/12-1)*rad/.028
            v=math.sqrt(max(0,rad**2-((t-.495)*.028)**2))/.00714
            bands.append([eye(t,max(.008,min(.992,.53+v*(k/4-1))),offset) for k in range(9)])
        grid(bands,mat,False,False)
    oval(eye(.481-.064*s,.726,.00124),(.00078,.00062,.00073),glint,n=10)
    oval(eye(.48+.11*s,.35,.00116),(.00036,.0003,.00033),glint,n=8)
    for dr in [-1,1]:
        strips=[]
        for k in range(8):
            row=[]
            for j in range(41):
                t=j/40; u=k/7; p=eye(t,(dr+1)*.5,.00016)
                p.z+=dr*(.002+.0045*sin(pi*t))*u
                p.y+=(depth(abs(p.x),p.z)-p.y+.0002)*u-.0012*sin(pi*u)*sin(pi*t)
                row.append(p)
            strips.append(row)
        grid(strips,skin,False,False)
        cord(locks if dr>0 else tear,strips[0],.00048 if dr>0 else .00031)
        cord(shadow if dr>0 else lid,strips[5][4:-4],.00039)
    for j in range(201):
        t=rng.random()
        x=.012+.04*t
        z=.131+.0047*sin(t*pi)-.002*t+(.0014*(1-t) if female else 0)+rng.uniform(-.0019,.00042)*(1-.56*t)
        q=x+.001+.004*t; h=z+.0037*(1-t)-.0011*t
        rod((x*s,depth(x,z)-.00046,z),(q*s,depth(q,h)-.00064,h),rng.uniform(.00016,.00039),rng.choice([locks,hair,beard]),5)
    if female:
        for j in range(39):
            v=(j+rng.uniform(.05,.9))/39
            q=eye(v,1,.0009)
            rod(q,q+Vector((s*.0014*v,-.0014,.0007+.0012*v+rng.uniform(-.00038,.00038))),.00014,hair,5)
mouth=[]
for j in range(7):
    row=[]
    for k in range(49):
        t=k/24-1; x=(.0248 if female else .023)*t; a=(1-t*t)**.78
        z=.058+.00071*t-.00065*t*t+a*[.0046+.0012*sin(abs(t)*7),.003,.001,0,-.0013,-.0034,-.0056][j]
        row.append((x,depth(x,z)-a*[0,.0026,.0031,.0024,.0031,.003,0][j],z))
    mouth.append(row)
grid(mouth,lips,False,False)
cord(stubble_tone,[(x,y-.00097,z) for x,y,z in mouth[3]],.00048)
if npc:
    skin=body_skin
joint("Crown",(0,0,0),"Face")
if not npc or role in ("Brawler","Som"):
    for j in range(530 if npc else 3100):
        z=rng.uniform(.023,.078); t=rng.uniform(-1.27,1.27)
        p=point(t,z)
        if (abs(p.x)<.025 and .05<z<.064) or (z>.055 and .023<abs(p.x)<.041) or (z>.071 and abs(p.x)<.017):continue
        rod(p+Vector((0,.0001,0)),p+Vector((.0002,-.00048,-rng.uniform(.00035,.0014))),rng.uniform(.000129,.00032),beard,5)
    
    # Worn moustache, split brow, smile creases and small ear stud.
    old_scar=surface("Old scar","bb8263",0,.81)
    wrinkle=surface("Weathered folds","7d4b39",0,.84)
    for side in [-1,1]:
        for j in range(90 if npc else 380):
            t=rng.random()
            x=side*(.001+.023*t)
            z=.072-.008*t*t+rng.uniform(-.003,.0031)
            x2=x+side*.0024; z2=z-.0037-.003*t
            rod((x,depth(x,z)-.00037,z),(x2,depth(x2,z2)-.00084,z2),rng.uniform(.0001,.00027),rng.choice([beard,locks,hair]),5)
        for row in range(3):
            pts=[]
            for j in range(11):
                t=j/10; x=side*(.044+t*.012)
                z=.12-.001*row+t*(.0015-.0034*row)
                pts.append((x,depth(x,z)-.00014,z))
            cord(wrinkle,pts,.0002)
        for j in range(120):
            x=rng.uniform(-.016,.016)
            z=rng.uniform(.028,.042)
            rod((x,depth(x,z)-.00026,z),(x,depth(x,z-.002)-.00053,z-.002),.00023,beard,5)
    for j in range(19):
        z=.126+j*.00122; x=-.038+.00039*j
        oval((x,depth(x,z)-.00075,z),(.00082,.00074,.00131),old_scar,n=8)
oval((.081,-.014,.086),(.0027,.0021,.0027),brass)
# Close cut with a tapered nape, exposed ears and irregular temples.
sable=surface("Soft black","221e1b",0,.7)
umber=surface("Warm fibres","362d27",0,.73)
def scalp(a,t,h=0):
    aa=abs(math.atan2(sin(a),cos(a)))
    edge=.083+.049*exp(-((aa-1.52)/.64)**2)+.108*exp(-(aa/.978)**6)-.009*exp(-((aa-.88)/.175)**2)-.009*exp(-(aa/.247)**2)+.0011*sin(13*a)+.001*sin(29*a)
    if female:
        edge-=.003*exp(-(aa/.72)**4)+.011*exp(-((aa-1.15)/.24)**2)
    if role=="May":
        # A shallow asymmetric curve with receding temples and short down along the edge.
        edge=.087+.036*exp(-((aa-1.45)/.57)**2)+.096*exp(-(aa/1.087)**5)-.003*exp(-((a+.16)/.31)**2)+.0017*sin(6*a)+.0008*sin(22*a)+.00045*cos(41*a)
    if role=="Som":edge+=.023*exp(-(aa/1.14)**4)
    z=edge+(.24-edge)*t
    v=point(a,z)
    n=Vector((sin(a)*(1-t*t),-cos(a)*(1-t*t),max(0,t)**1.55)).normalized()
    return v+n*(.00072+.0026*t+h)
grid([[scalp(i*pi/100,.089+.911*j/55 if role=="May" else j/55) for i in range(200)] for j in range(56)],locks)
if role=="May":
    roots=[surface("Fine root "+str(i),c,0,.68) for i,c in enumerate(["b17b5f","926048","69402f","492d23","30201a","221918"])]
    for i,m in enumerate(roots):
        grid([[scalp(j*pi/176,i*.015+.016*k,-.00032) for j in range(352)] for k in range(2)],m,False)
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

if role in ("Som","Dara","Fon","May"):
    umber=surface("Sunlit strand",{"Som":"868078","Dara":"743e2b","Fon":"603323","May":"462928"}[role],0,.42)
    sable=surface("Deep strand","483b35" if role=="Som" else "291a19",0,.52)
for i in range(120 if role=="May" else 860 if npc else 2160):
    a=rng.uniform(-pi,pi)
    t=rng.uniform(.23 if role=="May" else -.018,.995)
    front=max(0,cos(a))
    sweep=.075+.44*front+.15*t
    v=max(-.024,t-rng.uniform(.045,.265))
    h=.001+t*.003+front**3*.007
    lock(rng.choice([hair,hair,sable,locks,umber]),scalp(a,t,-.0004),scalp(a+sweep*.35,t+.018,h),scalp(a+sweep*.81,v+.025,h*.71),scalp(a+sweep,v,.00031),rng.uniform(.00048,.00196),.00087,6)
for i in range(0 if role=="May" else 60 if female or role=="Lek" else 410 if npc else 910):
    a=rng.uniform(-1.03,.73)
    t=rng.uniform(-.029,.65)
    z=rng.uniform(.11,.38)
    lock(rng.choice([sable,locks,hair,umber]),scalp(a,t,-.00057),scalp(a-.057,t+.104,.016),scalp(a-.131,t+z*.71,.021),scalp(a-.22,min(.998,t+z+.17),.005),rng.uniform(.00037,.00129),.00062,7)
if female:
    for d in [-1,1]:
        oval((d*.079,-.017,.081),(.004,.005,.006),gold)
        cord(gold,[(d*(.08+.008*cos(u*pi/14)),-.018,.07+.011*sin(u*pi/14)) for u in range(29)],.00084)
    # Top parting flows over the temples. Each guide carries a core, ribbons and loose fibres.
    if role=="May":
        for d in [-1,1]:
            for i in range(44):
                u=i/43
                side=d*(.083+.024*sin(pi*u)+.004*sin(18*u))
                start=Vector((-.021+.008*u,-.092+.168*u,.193+.048*sin(pi*u)))
                root=Vector((side*.69,-.119+.227*u,.248+.012*sin(pi*u)))
                outer=Vector((side*1.19,-.079+.232*u,.163))
                mid=Vector((side,-.041+.157*u,.077+.012*cos(13*u)))
                tan=mid-outer
                end=Vector((side*.8+.009*sin(25*u),.061+.081*u,-.132+.033*cos(u*14)))
                if u<.147:
                    end=Vector((side*(.94+.17*sin(51*u)),-.135+.094*u,-.122+.061*sin(u*37)))
                for k in range(14):
                    offset=Vector((rng.uniform(-.0034,.0034),rng.uniform(-.003,.003),rng.uniform(-.001,.004)))
                    hue=rng.choice([hair,hair,locks,sable,sable,umber])
                    radius=.0049 if k==0 else rng.uniform(.00022,.00083)
                    if k==0:hue=hair
                    rr=[]
                    for step in range(29):
                        t=step/28
                        a,b,c,e=(start,root,outer,mid) if t<.5 else (mid,mid+tan*.92,Vector((side*1.23,end.y,-.061)),end)
                        v=t*2 if t<.5 else 2*t-1
                        w=1-v
                        pt=a*w**3+3*b*w*w*v+3*c*w*v*v+e*v**3+offset
                        pt.x+=d*(.002+.005*t)*sin(t*14+u*5)
                        pt.z+=offset.y*6*t**3
                        rad=radius*(1-.91*t**6)
                        rr.append([pt+Vector((cos(q*pi/2)*rad,sin(q*pi/2)*rad,.38*cos(q*pi/2)*rad)) for q in range(4)])
                    grid(rr,hue)
            # Sweep the fringe from the part, laying roots against the scalp.
            for k in range(310):
                u=k/309
                start=Vector((-.019,-.084+.117*u,.194+.048*sin(1.61*u)))
                q=Vector((d*.038,-.115+.103*u,.201+.061*u))
                r=Vector((d*.081,-.104+.076*u,.207-.033*u))
                tip=Vector((d*rng.uniform(.067,.09),-.042+.04*u,.118+.049*u))
                offset=Vector((rng.uniform(-.001,.001),rng.uniform(-.002,.002),rng.uniform(-.003,.002)))
                lock(rng.choice([hair,hair,sable,locks,umber]),start+offset,q+offset,r+offset,tip+offset,.0019 if k%5==0 else .00055,.00071,14)
            for i in range(420):
                a=d*(.002+1.38*i/420)
                u=rng.uniform(-.037,.103)
                lock(rng.choice([hair,locks,sable,umber]),scalp(a,u,.0004),scalp(a+.052*d,.035,.0018),scalp(a+.19*d,.14,.0037),scalp(a+.28*d,.22,.003),rng.uniform(.000105,.00039),.00018,8)
            for r in range(10):
                a=d*rng.uniform(.38,1.23)
                lock(rng.choice([sable,hair,umber]),scalp(a,.14),scalp(a-.09*d,-.01,.009),(d*.066,-.088,.147),(d*.078,-.046,rng.uniform(.066,.145)),rng.uniform(.00008,.00022),.00013,10)
        for r in range(205):
            x=rng.uniform(-.088,.088)
            lock(rng.choice([hair,sable,locks]),(x*.4,.039,.23),(x,.111,.184),(x,.108,.018),(x,.088,rng.uniform(-.145,-.112)),.006,.005)
    else:
        for d in (-1,1):
            for j in range(165):
                u=j/164
                x=d*(.086+.014*sin(pi*u)+rng.uniform(-.005,.005))
                end=(x*.89,.022+.085*u,-.016+.015*sin(7*u)) if role=="Dara" else (d*.019,.109,.138)
                lock(rng.choice([hair,locks,sable,umber]),scalp(d*(.06+.93*u),.82+.161*rng.random(),.006),(x,-.139+.251*u,.266),(x*1.29,-.067+.243*u,.074),end,.005,.004,14)
        if role in ("Nok","Server"):
            oval((0,.109,.167 if role=="Nok" else .118),(.059,.051,.061),hair)
        if role=="Fon":
            for r in range(185):
                x=rng.uniform(-.036,.036)
                lock(rng.choice([sable,locks,umber]),(0,.091,.153),(x,.186,.156),(x,.125,.016),(x,.12,rng.uniform(-.161,-.09)),.006,.004)
if role in ("Som","Nok"):
    for d in [-1,1]:
        cord(trim,[(d*(.032+.024*cos(q*pi/18)),-.115+.008*cos(q*pi/18),.119+.016*sin(q*pi/18)) for q in range(37)],.00157)
        cord(trim,[(d*.056,-.107,.122),(d*.08,-.046,.122),(d*.081,.013,.118)],.0016)
    rod((-.008,-.123,.12),(.008,-.123,.12),.0014,trim)
if role=="Ton":
    for i in range(225):
        x=rng.uniform(-.076,.076)
        lock(rng.choice([hair,sable,locks]),(x,.038,.21),(x,.031,.29),(x+.026,-.078,.26),(x*.68,-.097,.169+.009*sin(x*100)),.005,.005)
if police:
    loft(trim,[(.159,.089,.109,0),(.19,.098,.116,0),(.233,.114,.124,-.006),(.259,.099,.107,-.006)])
    oval((0,-.102,.161),(.09,.07,.009),rubber,(.12,0,0))
    loft(gold,[(.173,.096,.115,0),(.181,.098,.116,0)])
    oval((0,-.126,.211),(.021,.005,.026),gold)
    oval((0,-.132,.211),(.012,.004,.016),red)
for s,side in [(-1,"R"),(1,"L")]:
    joint("Thigh"+side,(s*.093,0,0),"Pelvis")
    loft(denim,[(-.454,.068,.069,-.013),(-.405,.073,.075,-.012),(-.369,.079,.078,-.012),(-.342,.075,.078,-.004),(-.232,.087,.09,0),(-.118,.093,.102,.006),(-.046,.096,.106,.004),(.038,.076,.081,.003)],fold=.045)
    if not npc:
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
    loft(cotton,[(-.201 if role in ("May","Chai") else -.225,.073,.076,0),(-.142,.078,.084,0),(-.06,.077,.082,0),(.015,.065,.077,0),(.05,.042,.058,0),(.06,.019,.03,0)],fold=.042)
    if role not in ("May","Chai"):
        loft(trim,[(-.231,.078,.079,0),(-.19,.079,.082,0)],fold=.026)
        loft(orange,[(-.20,.08,.084,0),(-.192,.08,.084,0)])
    loft(skin,[(-.327,.042,.039,0),(-.294,.048,.05,.003),(-.253,.052,.056,0),(-.164,.055,.061,-.004)])
    for j in range(0 if role in ("May","Chai") else 32):
        a=rng.uniform(-1.43,1.57)
        x=.079*sin(a)
        y=-.082*cos(a)
        z=-.224+rng.uniform(-.003,.002)
        rod((x,y,z),(x+.004*cos(a),y+.004*sin(a),z+.001),.001,fray,6)
    joint("Forearm"+side,(0,0,-.304),"Arm"+side)
    loft(skin,[(-.278,.031,.029,0),(-.223,.03,.031,0),(-.142,.04,.041,0),(-.082,.049,.05,0),(-.038,.05,.051,0),(.012,.043,.044,0),(.03,.029,.031,0)])
    if not npc or role=="Brawler":
        if s==-1:
            # Faded linework wrapping around the forearm.
            dye=surface("Faded ink","253736",0,.87)
            for i in range(6):
                pts=[]
                for j in range(31):
                    t=j/30; a=-1.05+.39*sin(2*pi*t+i*.88)
                    z=-.065-.112*t
                    w=.049-.009*t
                    pts.append(((w+.001)*sin(a),-.002-(w+.001)*cos(a),z))
                cord(dye,pts,.00133)
            for h in [-.184,-.191]:
                rod((0,0,h),(0,0,h+.003),.0384,dye,32)
    if s==1 and not female:
        rod((0,0,-.244),(0,0,-.217),.035,rubber)
        rod((.029,0,-.23),(.041,0,-.23),.024,steel)
        rod((.041,0,-.23),(.043,0,-.23),.021,ink)
        cord(paper,[(.044,.014,-.222),(.044,0,-.23),(.044,-.007,-.22)],.001)
    else:
        rod((0,0,-.23),(0,0,-.224),.034,red)
    joint("Hand"+side,(0,0,-.263),"Forearm"+side)
    # Tapered palm and three articulated phalanges per digit, curved toward the palm.
    if side=="R":
        nail=surface("Nail bed","d09078" if female else "bc8067",0,.39)
        line=surface("Joint folds","945641" if female else "734537",0,.74)
    def digit(points,radii,thumb=False):
        rr=[]
        for h,(x,y,z) in enumerate(points):
            rx,ry=radii[h]
            rr.append([(x+rx*cos(k*pi/8),y+ry*sin(k*pi/8),z) for k in range(16)])
        grid(rr,skin)
        x,y,z=points[-3]
        oval((x+s*radii[-3][0]*.94,y,z),(.00125,.0057 if thumb else .00475,.0063),nail,(0,s*.21,0),12)
        for h in [2,5]:
            x,y,z=points[h]
            cord(line,[(x+s*radii[h][0]*cos(a),y+radii[h][1]*sin(a),z+.0004*cos(3*a)) for a in [-.62,-.3,0,.3,.62]],.00023)
    loft(skin,[(-.092,.011,.031,.001),(-.08,.016,.038,0),(-.048,.019,.039,-.002),(-.018,.023,.033,0),(.002,.028,.031,0),(.021,.031,.03,0)])
    oval((-s*.009,-.017,-.048),(.015,.019,.032),skin,(.18,-s*.27,0))
    for k in range(4):
        y=(k-1.5)*.0176
        ln=[.071,.079,.073,.058][k]*(.94 if female else 1)
        r=[.0091,.00935,.00865,.00755][k]*(.92 if female else 1)
        pts=[]
        radii=[]
        for t,f in zip([0,.17,.35,.43,.54,.68,.76,.88,.96,1],[1.1,.99,1.02,.95,.92,.94,.85,.82,.59,.23]):
            bend=(.008+.0015*k if role in ("May","Server") else .023+.004*k)
            pts.append((s*(.002-bend*t*t),y*(1+.18*t),-.078+.003*abs(k-1)-ln*t))
            radii.append((r*f,r*f*.95))
        digit(pts,radii)
        cord(skin,[(s*.017,y*.45,-.019),(s*.018,y*.78,-.051),(s*.013,y,-.08)],.0013)
    digit([(-s*(.011+(.006 if role=="May" else .021)*t),-.021-.039*t+.006*t*t,-.029-.069*t) for t in [0,.13,.26,.42,.57,.71,.79,.86,.95,1]],[(r,r*.94) for r in [.015,.014,.013,.012,.011,.011,.01,.009,.006,.002]],True)
if not npc:
    joint("IcedTea",(-.077,0,-.096),"HandL")
    # Forearm bends up 90 degrees, cup local -Y is then up.
    for a,b,r,m in [(.079,-.084,.045,tea),(-.085,-.097,.051,paper),(-.098,-.182,.004,red)]:
        rod((0,a,0),(0,b,0),r,m)
if npc:
    if female:
        parts["Chest"][0].scale=(.79,.88,1)
        parts["Face"][0].scale=(1.18,1.10,.99)
        for side in ["L","R"]:
            parts["Arm"+side][0].scale=(.91,.91,1)
            parts["Thigh"+side][0].scale=(.96,.91,1)
    if role in ("Som","Lek","Ton"):
        parts["Chest"][0].scale={"Som":(1.15,1.22,1),"Lek":(.91,.9,1.07),"Ton":(1.06,1,.98)}[role]
    if role=="Brawler":
        parts["Chest"][0].scale=(1.15,1.09,1.03)
    export_set(role,animate_face=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out/("Soi17-"+role+".blend")))
    print("CAST_READY",role)
else:
    export_set("Chai",animate_face=True)
if not npc:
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
    