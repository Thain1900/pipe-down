"""Offline art for the fictional Kestrel. Coordinates are local to the existing hand rig."""
from truck import *

carbon=mat('252b30')
edge=mat('7e8682')
graphite=mat('444e51')
shadow=mat('11171a')
green=mat('7b8061')
khaki=mat('a6a282')
grip=mat('383e3b',1)
amber=mat('e89d3c')
lit=mat('ff6b29',2)
pale=mat('ded9c4')

def block(x,y,z,w,h,d,c,ch=.003,r=I):
    prism([x,y,z],[w,h,d],c,r,ch)

def screw(p,axis=Z,s=.008):
    p=np.array(p)
    for start,end,rad,col,k in [(-.18,.08,1.28,shadow,16),(.08,.27,1,steel,16),(.27,.31,.49,black,6)]:
        rod(p+axis*start*s,p+axis*end*s,s*rad,col,k)

def ring(y,z,w,h,cut,band,depth,c):
    def loop(o):
        a,b=w-o,h-o
        r=cut-.36*o
        return np.array([[-a+r,-b],[a-r,-b],[a,-b+r],[a,b-r],[a-r,b],[-a+r,b],[-a,b-r],[-a,-b+r]])
    outer,inner=loop(0),loop(band)
    for j in range(8):
        a,b,d,e=outer[j-1],outer[j],inner[j-1],inner[j]
        def pt(v,k):return [v[0],y+v[1],z+k*depth*.5]
        for k in [-1,1]:
            face([pt(a,k),pt(b,k),pt(e,k),pt(d,k)],c,k*Z)
        for u,v,k in [(a,b,1),(d,e,-1)]:
            face([pt(u,-1),pt(v,-1),pt(v,1),pt(u,1)],c,[*(k*(u+v)),0])

def stencil(text,origin,size,material,side=False):
    glyphs={'K':'10011010110010101001','2':'11110001011010001111','0':'11111001100110011111','-':'00000000111100000000','1':'00100110001000100111','7':'11110001001001000100','4':'10011001111100010001'}
    for j,ch in enumerate(text):
        for n,b in enumerate(glyphs[ch]):
            if b=='0':continue
            u=(5*j+n%4)*size
            v=-(n//4)*size
            loc=np.array(origin)+(Z if side else X)*u+Y*v
            block(*loc,.00036 if side else size*1.03,size*1.03,size*1.03 if side else .00036,material,0)

def optic():
    # Window and stepped bezel with a clear central aperture.
    block(0,.112,-.122,.115,.031,.156,carbon,.008)
    block(0,.129,-.122,.103,.018,.135,graphite)
    ring(.191,-.142,.073,.065,.022,.011,.085,carbon)
    ring(.191,-.147,.075,.067,.023,.008,.026,green)
    ring(.191,-.101,.074,.066,.023,.012,.008,graphite)
    ring(.191,-.0968,.072,.064,.022,.002,.0013,edge)
    ring(.191,-.096,.065,.057,.019,.003,.0018,black)
    ring(.191,-.183,.071,.063,.021,.013,.004,shadow)
    for side in (-1,1):
        block(side*.064,.148,-.119,.027,.05,.069,graphite,.007)
        screw([side*.064,.148,-.084],Z,.0068)
        block(side*.055,.113,-.12,.016,.024,.149,green)
        for z in [-.17,-.074]:screw([side*.063,.113,z],side*X,.008)
        block(side*.044,.136,-.096,.012,.003,.002,lit)
        block(side*.065,.227,-.095,.009,.002,.002,khaki)
    # Knurled cap, witness mark and recessed controls.
    rod([-.069,.191,-.143],[-.102,.191,-.143],.028,carbon,36)
    rod([-.102,.191,-.143],[-.104,.191,-.143],.023,steel,32)
    for th in cycle(30):
        d=np.array([0,cos(th),sin(th)])*.028
        rod([-.1,.191,-.143]+d,[-.083,.191,-.143]+d,.0016,graphite,6)
    screw([-.104,.191,-.143],-X,.009)
    block(-.075,.179,-.118,.009,.008,.007,amber)
    block(0,.117,-.037,.103,.038,.027,carbon,.006)
    block(0,.117,-.022,.087,.027,.004,graphite)
    for side in (-1,1):
        block(side*.028,.117,-.018,.023,.019,.006,shadow)
        block(side*.028,.117,-.014,.011,.002,.002,pale,0)
        if side==1:block(.028,.117,-.014,.002,.011,.002,pale,0)
    rod([0,.117,-.02],[0,.117,-.015],.005,lit,20)
    stencil('K-20',[-.025,.254,-.096],.0026,khaki)

# Stock, comb and rear plate.
block(0,.008,.163,.082,.09,.32,carbon,.016)
block(0,.012,.23,.096,.105,.182,green,.026)
block(0,-.026,.305,.098,.187,.043,grip,.015)
block(0,.049,.218,.102,.042,.174,grip,.011)
for i in range(9):block(0,.061,.149+.016*i,.096,.022,.006,carbon,.009)
block(0,.013,.063,.105,.11,.047,graphite,.02)
block(0,.013,.076,.108,.113,.011,carbon,.02)
block(0,.013,.047,.11,.114,.006,edge,.02)
# Layered receiver.
block(0,.004,-.131,.106,.144,.353,green,.021)
block(0,.036,-.135,.111,.088,.363,graphite,.023)
block(0,-.059,-.184,.103,.064,.158,carbon,.012)
block(0,-.066,-.188,.11,.061,.147,green,.011)
block(0,-.094,-.188,.114,.012,.149,graphite)
block(0,.064,-.116,.096,.047,.378,carbon,.014)
block(0,.075,.036,.132,.024,.038,steel,.006)
for side in (-1,1):
    block(side*.063,.073,.043,.027,.024,.039,carbon,.006)
    for i in range(5):block(side*.065,.073,.064-i*.0004,.022,.002,.002,graphite,0,rx(i*.1))
    block(side*.055,.013,-.16,.008,.056,.251,carbon)
    block(side*.060,.012,-.159,.005,.033,.222,shadow)
    block(side*.063,.011,-.139,.004,.018,.163,steel)
    block(side*.065,.011,-.133,.002,.008,.13,carbon)
    for y,z in [(-.046,-.183),(-.032,-.012),(.038,.012),(.041,-.273),(-.025,-.253)]:
        screw([side*.056,y,z],side*X,.0068)
    rod([side*.052,.003,-.022],[side*.07,.003,-.022],.014,carbon,18)
    block(side*.071,-.003,-.041,.009,.014,.046,black,.004,rx(-.32))
    block(side*.076,-.004,-.048,.003,.004,.023,pale,.001,rx(-.32))
    block(side*.055,-.028,-.109,.004,.025,.083,carbon)
    for j in range(8):block(side*.058,-.028,-.14+.008*j,.003,.021,.003,steel,.001)
    block(side*.054,.015,.024,.005,.01,.01,amber)
stencil('K-20',[-.054,-.014,-.233],.003,pale,True)
block(0,-.144,.017,.071,.19,.083,grip,.013,rx(-.23))
for i in range(7):block(0,-.1-i*.018,.01+i*.004,.076,.006,.085,carbon,.002,rx(-.23))
block(0,-.131,-.071,.029,.012,.104,graphite)
block(0,-.095,-.116,.033,.075,.015,graphite)
rod([0,-.065,-.063],[0,-.107,-.052],.008,steel)
# Barrel shroud, vents, reinforcing bands and rail teeth.
rod([0,.024,-.302],[0,.024,-.936],.021,graphite,28)
block(0,.019,-.486,.101,.111,.382,green,.023)
for z in [-.316,-.545,-.653]:
    block(0,.019,z,.108,.118,.023,carbon,.025)
    for s in [-1,1]:screw([s*.054,.018,z],s*X,.006)
for side in (-1,1):
    for j in range(8):
        z=-.348-j*.039
        for y in [-.002,.039]:
            block(side*.051,y,z,.004,.018,.028,graphite)
            block(side*.053,y,z,.003,.014,.025,shadow)
    for i in range(2):block(side*.052,.016,-.582-i*.018,.006,.086,.009,amber,.002,rx(-.26))
block(0,.082,-.309,.069,.019,.72,graphite)
for j in range(30):
    z=.035-j*.0235
    block(0,.096,z,.085,.013,.014,carbon,.004)
    block(0,.103,z,.075,.002,.012,graphite,.001)
    for s in [-1,1]:block(s*.035,.104,z,.005,.001,.012,steel,0)
for z,d,rad,col in [(-.7,.037,.034,carbon),(-.724,.009,.029,steel),(-.838,.016,.03,black),(-.9,.11,.033,carbon),(-.96,.008,.034,steel)]:
    rod([0,.024,z-d/2],[0,.024,z+d/2],rad,col,32)
for i in range(4):
    rod([0,.024,-.854-i*.025],[0,.024,-.863-i*.025],.034,black,32)
optic()
save('kestrel')

# Independent animated magazine and charging slide.
for j in range(3):
    block(0,-.128-j*.064,-.189-j*.011,.079,.076,.121,graphite,.009,rx(.16))
    for s in [-1,1]:
        for i in range(3):block(s*.04,-.129-j*.064,-.226-j*.011+.035*i,.004,.072,.019,carbon,.002,rx(.16))
block(0,-.265,-.214,.084,.025,.123,amber,.005,rx(.16))
block(0,-.286,-.217,.091,.029,.134,grip,.004,rx(.16))
save('k_mag')
block(-.074,.017,-.191,.034,.022,.029,steel)
block(-.094,.017,-.191,.026,.031,.043,carbon,.005)
for j in range(5):block(-.108,.017,-.207+j*.008,.006,.03,.003,graphite)
save('k_slide')

# The truck has a separate low-profile belt-fed station under the optic.
block(0,.004,-.27,.23,.195,.64,green,.026)
block(0,.092,-.25,.203,.081,.56,carbon,.02)
block(0,.132,-.26,.17,.02,.49,graphite,.009)
block(0,.02,.062,.198,.152,.026,carbon,.022)
block(0,.023,.078,.153,.103,.017,green,.012)
for x in (-.083,.083):
    for y in [-.037,.078]:screw([x,y,.077],Z,.009)
for i in range(8):block(0,.056-.01*i,.088,.106,.005,.004,carbon,.001)
block(0,.135,-.015,.245,.037,.09,green,.012)
block(0,.155,-.02,.185,.015,.083,graphite)
for side in [-1,1]:
    block(.092*side,.143,.027,.046,.02,.008,carbon)
    for j in range(3):block(side*(.079+.013*j),.143,.032,.007,.006,.003,lit)
    for z in [-.11,-.34,-.48]:
        block(.105*side,.055,z,.039,.084,.072,graphite)
        screw([.125*side,.055,z],side*X,.014)
    block(.136*side,-.016,-.31,.044,.028,.46,carbon)
    block(.195*side,-.052,-.028,.059,.18,.046,grip,.011,rx(.17))
rod([0,.05,-.57],[0,.05,-1.32],.048,carbon,36)
for j in range(15):
    z=-.59-.032*j
    rod([0,.05,z],[0,.05,z-.021],.071 if j<9 else .057,graphite,24)
rod([0,.05,-1.22],[0,.05,-1.35],.068,graphite,24)
block(-.264,-.047,-.27,.264,.255,.33,green,.017)
block(-.264,.074,-.27,.278,.031,.35,graphite)
for i in range(3):block(-.26,.016-i*.051,-.097,.193,.018,.012,khaki)
for j in range(10):
    x=-.11-.028*j
    y=.131-.003*max(0,j-5)**2
    rod([x,y,-.275],[x,y,-.115],.013,brass,18)
    rod([x,y,-.182],[x,y,-.15],.014,carbon,16)
    rod([x,y,-.12],[x,y,-.112],.013,bright,16)
    rod([x,y,-.112],[x,y,-.11],.006,graphite,12)
stencil('17',[-.029,.105,.078],.007,khaki)
save('station')
