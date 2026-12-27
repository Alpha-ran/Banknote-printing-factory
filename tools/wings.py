"""Sailom supper hall and the travelling cinema workshop. Z up, metres."""
from math import pi, sin, cos
from workshop import box, rod, ring, pipe, pivot, iron, ink, steel, brass, red, paper, jade, leather
from sailom import teak, walnut, cane, enamel, wine, ivory, roundel


def jamb(x,light):
    for y in (-2,.06):
        box((x,y,1.24),(.23,.21,2.48),teak)
        box((x*.99,y,1.24),(.06,.047,2.48),light)
        for z in (.11,2.34):
            box((x,y,z),(.29,.29,.21),brass)
    box((x,-.97,2.55),(.25,2.31,.25),walnut)
    box((x,-.97,.027),(.54,2.09,.054),brass)
    for i in range(7):
        box((x,-1.85+i*.29,.06),(.47,.25,.022),ivory if i%2 else jade)


def build(disc,taper,palm,bottle,tumbler,honey,rose,aqua,wall,cream,ox):
    def shell(cinema):
        box((0,-.4,-.17),(19.8,12.44,.29),walnut)
        for i in range(40):
            y=-6.4+i*.31
            for j in range(6):
                x=-8.25+j*3.3
                box((x,y,-.011),(3.29,.306,.025),teak if (j*3+i)%7 else walnut,.003)
        box((0,5.57,1.8),(19.8,.24,3.6),wine if cinema else wall)
        for i in range(17):
            x=(i-8)*1.18
            box((x,5.39,1.82),(.092,.13,3.64),teak)
            if i!=16:
                box((x+.59,5.38,.61),(1.07,.12,1.12),cane)
        for z in (.11,1.21,3.38,3.54):
            box((0,5.28,z),(19.52,.18,.094),brass if z==3.38 else walnut)
        for s in (-1,1):
            for y,d in [(-4.18,4.36),(2.75,5.29)]:
                box((9.62*s,y,.62),(.23,d,1.24),walnut)
                box((9.62*s,y,1.24),(.22,d,.068),brass)
            if s<0 or not cinema:
                jamb(9.42*s,aqua)
            else:
                box((9.62,-.97,.62),(.23,2.13,1.24),walnut)
            palm(s*8.46,4.23,1.08)
            palm(s*8.58,-4.97,.91)
        for x in (-8.6,-5.8,5.8,8.6):
            box((x,5.16,2.42),(.15,.22,.91),brass)
            for z in (2.12,2.72):
                disc(x,4.96,z,.168,.05,brass)
            disc(x,4.96,2.17,.14,.56,honey)
        for y in (-1.79,-.18):
            box((0,y,.012),(18.46,.039,.018),brass)
            for j in range(39):
                box(((j-19)*.47,y+(.144 if y< -1 else -.144),.01),(.128,.128,.014),ivory,0,(0,0,pi/4))

    def rug(x,y,w,d):
        box((x,y,.016),(w,d,.028),wine)
        for i in range(3):
            for a in (-1,1):
                dx=w/2-.07-.077*i
                dy=d/2-.07-.077*i
                mat=[brass,ivory,teak][i]
                box((x+dx*a,y,.033),(.033,dy*2,.009),mat,0)
                box((x,y+dy*a,.033),(dx*2,.033,.009),mat,0)
        for j in range(int(w/.36)-2):
            for a in (-1,1):
                box((x-w*.5+.52+j*.36,y+a*(d*.5-.32),.036),(.102,.102,.009),cane,0,(0,0,pi/4))

    def table(x,y,w,d,h=.82):
        box((x,y,h-.067),(w,d,.13),teak,.04)
        box((x,y,h-.14),(w-.07,d-.07,.04),brass)
        for a in (-1,1):
            for b in (-1,1):
                u,v=x+a*(w/2-.14),y+b*(d/2-.14)
                taper(u,v,.036,h-.18,.052,.081,walnut)
                disc(u,v,.036,.065,.104,brass)

    def seat(x,y,s):
        box((x,y,.49),(.61,.58,.14),ox,.06)
        for a in (-1,1):
            for b in (-1,1):
                box((x+a*.246,y+b*.23,.26),(.054,.06,.5),walnut)
            rod((x+a*.25,y+s*.25,.48),(x+a*.25,y+s*.33,1.06),.033,brass)
        box((x,y+s*.292,.86),(.47,.055,.36),cane,.024,(-.14*s,0,0))
        box((x,y+s*.324,1.063),(.62,.073,.068),teak)

    def glowlight(x,y,z):
        disc(x,y,z,.115,.04,brass)
        disc(x,y,z+.04,.025,.32,brass)
        taper(x,y,z+.24,.23,.196,.118,honey)
        disc(x,y,z+.47,.123,.024,brass)

    pivot("EastHall",(0,0,0))
    shell(False)
    # A shallow drinks pantry behind the family table.
    for x in (-6.83,6.83):
        box((x,4.89,1.59),(2.28,.52,3.18),walnut)
        for i in range(4):
            z=1.02+.52*i
            box((x,4.6,z+.24),(2.03,.13,.48),ink)
            box((x,4.39,z),(2.25,.54,.057),teak)
            box((x,4.13,z), (2.22,.036,.025),honey)
            for j in range(8):
                if (j+2*i)%7:
                    bottle(x-.87+.248*j,4.37,z+.033,i+j)
        for j in (-1,1):
            box((x+j*.54,4.58,.53),(.95,.11,.79),cane)
            disc(x+j*.24,4.49,.47,.038,.09,brass)
    roundel(0,5.17,2.37,.91)
    for s in (-1,1):
        for j in range(3):
            box((s*2.87,5.13,2.13+.22*j),(3.45-.46*j,.056,.043),aqua if j==1 else rose)
        for j in range(6):
            x=s*(1.38+j*.61)
            box((x,5.09,1.41),(.47,.032,.56),ivory,.003,(0,.044*(j-2),0))
            box((x,5.064,1.48),(.39,.024,.305),[jade,wine,ink][j%3])
    rug(0,2.37,8.65,4.04)
    table(0,2.33,6.92,1.41)
    box((0,2.33,.828),(6.97,.38,.016),jade)
    for s in (-1,1):
        for j in range(6):
            x=(j-2.5)*1.12
            y=2.33+s*.49
            seat(x,2.33+s*1.05,s)
            disc(x,y,.821,.177,.026,cream)
            taper(x,y,.847,.093,.079,.124,ivory)
            disc(x,y,.94,.105,.008,teak)
            for a in (0,.036):
                rod((x+.19+a,y-.142,.836),(x+.223+a,y+.141,.836),.008,brass,8)
            tumbler(x-.26,y,.822)
        glowlight(s*2.73,2.33,.84)
        bottle(s*1.6,2.31,.84,3)
        disc(s*.62,2.32,.84,.332,.047,steel)
        taper(s*.62,2.32,.88,.161,.267,.17,brass)
        disc(s*.62,2.32,1.04,.052,.053,ink)
    # Recording phone with two tape windows, dial pad and curled cable.
    table(5.97,1.77,2.1,1.03)
    box((5.94,1.74,.922),(.83,.61,.207),enamel,.047)
    for i in range(4):
        for j in range(3):
            box((5.89+.072*j,1.57+.073*i,1.034),(.054,.043,.024),ink)
    for j in range(2):
        disc(6.194,1.67+j*.141,1.027,.06,.015,walnut)
    for y in (1.53,1.93):
        disc(5.665,y,1.022,.102,.11,leather)
    box((5.665,1.73,1.107),(.131,.53,.09),ink,.036)
    pipe([(5.664-.2*t,1.49-.09*sin(t*pi)+.025*cos(t*60),1.054-.2*t+.027*sin(t*60)) for t in [i/60 for i in range(61)]],.012,ink)
    glowlight(6.69,1.79,.821)
    table(-6.22,1.75,2.48,1.03)
    for j in range(3):
        box((-6.81+j*.56,1.75,.85),(.47,.64,.042),[ink,paper,red][j],.004,(0,0,.08*j))
    glowlight(-7.24,1.72,.821)
    for x in (-5.94,0,5.94):
        rug(x,-3.82,4.86,3.33)
        box((x,-2.58,.33),(3.71,.89,.61),walnut,.09)
        for j in range(5):
            u=x+(j-2)*.717
            box((u,-2.67,.553),(.71,.848,.205),ox,.078)
            box((u,-2.257,.902),(.709,.241,.98),ox,.08,(-.124,0,0))
            for k in range(5):
                box((u+(k-2)*.115,-2.39,1.01),(.019,.032,.529),wine,.005,(-.124,0,0))
        table(x,-3.82,2.74,1.04,.66)
        glowlight(x+.94,-3.8,.664)
        for j in range(3):
            tumbler(x-.59+.53*j,-3.68-.23*(j%2),.665)
        bottle(x-.95,-3.81,.666,2)
        for a in (-1,1):
            seat(x+.69*a,-4.92,-1)
    for j in range(3):
        box((5.41+j*.4,-3.84,.687),(.351,.46,.032),paper,.003,(0,0,j*.13))

    pivot("SoundRoom",(0,0,0))
    shell(True)
    box((0,3.04,.148),(10.03,4.28,.296),walnut)
    box((0,3.05,.32),(10,4.25,.068),teak)
    for j in range(2):
        box((0,.49+j*.26,.049+j*.087),(4.27,.31,.103),teak)
        box((0,.331+j*.26,.062+j*.087),(4.18,.012,.021),honey)
    box((0,4.84,2.12),(6.43,.19,2.92),ink)
    box((0,4.71,2.13),(6.154,.072,2.62),ivory)
    for s in (-1,1):
        for j in range(11):
            disc(s*(3.28+.147*j),4.63+.074*sin(j*2),.36,.137,3.19,ox if j%2 else wine)
        for j in range(4):
            rod((s*3.25,4.38,1.67+.038*j),(s*4.92,4.43,1.67+.038*j),.024,brass)
        x=s*4.33
        box((x,2.12,1.312),(1.12,.92,1.89),leather,.071)
        for z,r in ((.974,.409),(1.877,.235)):
            ring(x,1.636,z,r,.046,.083,steel)
            ring(x,1.588,z,r*.78,.041,.064,ink)
            rod((x,1.62,z),(x,1.538,z),r*.33,iron)
        for j in range(4):
            box((x+(j-1.5)*.214,1.63,2.192),(.123,.053,.041),aqua)
        x=s*1.57
        disc(x,1.81,.36,.275,.056,ink)
        disc(x,1.81,.414,.022,1.46,steel)
        rod((x,1.81,1.84),(x-s*.32,1.69,1.88),.04,ink)
        rod((x-s*.32,1.69,1.88),(x-s*.43,1.65,1.891),.064,steel)
        pipe([(x,1.81,1.84),(x+.1,1.81,1.1),(x+.27,1.83,.378),(x*1.7,1.41,.377),(x*2.4,1.63,.377)],.016,ink)
        # Archive of film tins, patched touring cases and indexed cue cards.
        x=s*6.74
        box((x,4.44,1.48),(2.39,.74,2.96),walnut)
        for k in range(4):
            z=.29+k*.622
            box((x,4.04,z+.29),(2.22,.18,.56),ink)
            box((x,3.77,z),(2.39,.68,.062),teak)
            for i in range(3):
                for j in range(2+(i+k)%3):
                    disc(x+(i-1)*.71,3.779,z+.038+.129*j,.303,.113,[steel,jade,iron][(i+j)%3])
                    box((x+(i-1)*.71,3.478,z+.093+.129*j),(.153,.017,.071),paper)
        for j in range(2):
            u=x-.53+j*1.102
            box((u,1.81,.531),(.989,.937,.85),ink,.052)
            for a in (-1,1):
                box((u+a*.438,1.81,.53),(.057,.976,.899),steel)
            for z in (.12,.734,.947):
                box((u,1.81,z),(.993,.952,.033),brass)
            box((u,1.319,.556),(.29,.073,.117),steel)
    rug(0,-3.76,6.4,3.55)
    table(0,-3.32,4.85,1.46,.88)
    for j in range(16):
        x=-1.932+.257*j
        box((x,-3.32,.957),(.255,1.25,.15),iron)
        box((x,-3.616,1.041),(.031,.492,.025),ink)
        box((x,-3.47-.27*(.5+.5*sin(j*7)),1.062),(.18,.093,.052),ivory if j%4 else red)
        for k in range(3):
            disc(x,-3.22+.16*k,1.032,.051,.071,[jade,steel,ink][k])
        for k in range(j%4+1):
            box((x+(k-1.5)*.047,-2.755,1.043),(.026,.075,.023),aqua if k<3 else rose)
    seat(-1,-4.64,-1)
    seat(1,-4.64,-1)
    table(-5.99,-3.22,2.96,1.51,.84)
    box((-5.99,-3.24,1.21),(1.65,.889,.735),iron,.055)
    for x in (-6.51,-5.47):
        ring(x,-3.589,1.96,.503,.045,.128,steel)
        for j in range(6):
            rod((x,-3.584,1.96),(x+.464*cos(j*pi/3),-3.584,1.96+.464*sin(j*pi/3)),.029,brass)
        rod((x,-3.64,1.96),(x,-3.738,1.96),.119,ink)
    for j in range(12):
        box((-6.56+j*.101,-3.697,1.27),(.041,.035,.22),ink)
    for i in range(3):
        for j in range(4):
            seat(4.08+j*1.113,-2.21-i*1.149,-1)
    for j in range(6):
        box((6.43,-5.51+j*.115,.035),(2.12,.08,.064),brass if j%2 else ink)
