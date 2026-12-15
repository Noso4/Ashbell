"""Kitchen plots and chimney work. +Z faces the lane.

All the small repeated features share a solid or a narrow strip (no
alpha cards). Joint 0 is fixed timber. On the wind material, negative
joints are fabric, positive joints identify a puff in the chimney train.
"""
from math import sin, cos, pi
from random import Random
from carving import X, Y, Z, V, TAU, direction
from figures import Effigy

BARK = '4c2630'
PEAR = '9c6641'
STRAW = 'f5c665'
SEA = '1b564c'
LEAF = ['154939', '376941', '80a135', 'a8c645']


def flowering(m, r, p, size, hot):
    q = p + size * V(r.uniform(-.19,.19), r.uniform(.35,.74), r.uniform(-.153,.154))
    m.vane(p,q,.034*size,.024*size,LEAF[1])
    for j in range(4):
        s = p + (q-p)*(.21+.156*j)
        m.vane(s,s+(direction(j*2.48+q[0]*4)*.247+Y*.127)*size,.089*size,.039*size,LEAF[j])
    bloom = ('b92752','ff9145','ec4e34','ed5966') if hot else ('efecc8','fcfabe','b086ea','e6aaed')
    for i in [-1,0,1]:
        v = q + size * V(i*.076, -.114*abs(i), i*.05)
        m.stone(v,.119*size,.143*size,.128*size,r.choice(bloom),4)
        m.stone(v+size*V(.021,.052,.051),.082*size,.066*size,.085*size,STRAW,4)


def fruits(m, p, r, cool=False):
    m.lathe([(-.066,.269),(.28,.386),(.344,.412),(.371,.328)],['855333','ebad5a','683933'],5,p)
    for j in range(8):
        a = p + direction(j*2.396)*(.241 if j<6 else .083) + Y*(.372 if j<6 else .531)
        col = r.choice(['83be44','539533','ebdf4e'] if cool else ['a22a39','d44932','ff9038'])
        m.stone(a,.134,.164,.138,col,5)
        m.vane(a+.108*Y,a+Y*.153+direction(j*3.41)*.123,.046,.021,LEAF[1])


def gardens():
    r = Random(2751)
    # The top edge nests immediately under a window, not in the wall.
    for j in range(2):
        m = Effigy('sillbloom'+str(j),8,87)
        m.box(Y*-.23,1.59,.237,.392,'984332' if j else SEA)
        m.box(Y*-.081,1.701,.097,.444,PEAR)
        for x in [-.52,.52]:
            m.span(X*x-Z*.21-Y*.496,X*x+Z*.107-Y*.093,.076,BARK)
        for i in range(7):
            p = X*(i-3)*.207 + Z*.073
            flowering(m,r,p,r.uniform(.49,.87),j)
            if i in (0,3,4,6):
                q = p+Z*.162-Y*r.uniform(.25,.79)
                m.vane(p+Z*.16,q,.073,.051,LEAF[1])
                for k in range(3):
                    h = q+Y*(k*.143)
                    m.vane(h,h+V((1 if k%2 else -1)*.184,-.116,.051),.061,.024,LEAF[2])
    # Gates are independent. A slight lean, alternate knots and missing
    # upper boards break the repetition of the paling round the garden.
    for j in range(2):
        m = Effigy('applepale' if j else 'kale',8,93)
        for s in [-1,1]:
            p = X*s*1.314-Z*.286
            m.span(p-Y*.68,p+Y*(1.26 if j else .81)+X*r.uniform(-.09,.09),.106,BARK)
        for y in [.284,.643] if j else [.304]:
            a=Y*y-Z*.22
            m.span(a-X*1.446,a+X*1.445-Y*.07,.077,PEAR)
        for k in range(8):
            x = X*(k-3.5)*.314
            if j and k!=5:
                p = x-Z*.281
                q = p+Y*r.uniform(.753,1.071)+X*r.uniform(-.081,.081)
                m.span(p-Y*.371,q,.078,PEAR)
                m.stone(q,.086,.164,.085,'e8ae72',4)
            p=x+Z*r.uniform(.13,.29)-Y*.071
            if j:
                m.stone(p+Y*.319,.414,.487,.363,LEAF[k%2],6)
                flowering(m,r,p+Y*.263,r.uniform(.81,1.24),k%4!=1)
            else:
                # Winter squash and fluted blue cabbages, in earth ridges.
                m.stone(p-Y*.063,.45,.284,.368,'644333',5)
                if k in [2,5,6]:
                    m.stone(p+Y*.294,.257,.239,.264,'e08125' if k!=6 else 'ffc13d',7)
                    m.span(p+Y*.418,p+Y*.61+X*.05,.041,LEAF[0])
                else:
                    shade=['174640','257862','649949','8eba68']
                    m.stone(p+Y*.301,.222,.247,.194,shade[2],6)
                    for i in range(8):
                        q = p+direction(i*2.41)*(.331-.021*i)
                        m.vane(p+Y*.141,q+Y*(.349+.043*i),.114,.059,shade[i//2])
    m = Effigy('pippins',8,55)
    fruits(m,-X*.361,r)
    fruits(m,X*.419-Z*.067,r,True)
    m.stone(Z*.298+Y*.08,.128,.137,.112,'c4343a')


def laundering():
    m = Effigy('madder',28,86)
    for s in [-1,1]:
        m.box(s*X*1.431-Y*.73,.128,3.43,.142,BARK)
        m.box(s*X*1.431+Y*2.273,.161,.137,.167,STRAW)
    # Thin, sagging line with three individually pieced lengths of cloth.
    # The dye is paler at the fold and the toes of the cloth lift in wind.
    def peg(x):
        return X*x + Y*(2.191+.071*x*x)
    for k in range(6):
        m.span(peg(.477*(k-3)),peg(.477*(k-2)),.027,'dfbb82')
    for i,(shade,hem,h) in enumerate([('a52946','fbb458',1.327),('ffdc9f','b63341',.722),('297a87','fed589',1.173)]):
        left = (i-1)*.893-.383
        for k in range(5):
            x = left + k*.154
            a,b = peg(x),peg(x+.154)
            def fold(p,n):
                return p-Y*(h-.087*cos(n*2.1))+Z*(.107*sin(n*2.4+i)+.164)
            c,d = fold(b,k+1),fold(a,k)
            u,v = b*.13+c*.87,a*.13+d*.87
            for poly,ink,links in [([a,b,u,v],shade,[0,0,-.87,-.87]),([v,u,c,d],hem,[-.87,-.87,-1,-1])]:
                m.q(poly,ink,.81+(k%3)*.139)
                m.faces[-1][2][:]=[(tone[0],link) for tone,link in zip(m.faces[-1][2],links)]
        for dx in (.047,.72):m.box(peg(left+dx)-Y*.066,.058,.144,.082,PEAR)
    # A bowl of herbs holds the line down.
    m.lathe([(-.21,.317),(.342,.391),(.395,.42),(.428,.34)],[PEAR,BARK,STRAW],5,X*.922)
    for j in range(8):
        m.vane(X*.922+Y*.339,X*.922+direction(j*2.16)*.432+Y*(.79+.29*sin(j*1.765)),.089,.041,LEAF[j%4])


def offerings():
    # A sheaf of rowan, a carved mourning mask and the three feathers of
    # the debtor. A place to leave one's fears at the edge of the village.
    m=Effigy('rowanward',28,108)
    m.span(-Y*.814,Y*2.842,.113,BARK,1.,6)
    m.span(Y*2.036-X*.659,Y*2.093+X*.687,.087,PEAR)
    m.stone(V(0,2.131,.079),.382,.621,.207,'73352d',6)
    m.stone(V(0,2.124,.213),.283,.426,.117,'fbde93',6)
    m.stone(V(0,1.954,.317),.067,.203,.046,BARK,4)
    for i in [-1,0,1]:
        p=Y*2.403+X*i*.137
        q=Y*(3.316-.392*abs(i))+X*i*.597
        m.vane(p,q,.191,.083,'17223a')
        m.vane(p+Z*.081,q+Z*.013,.031,.011,'59918c')
    for s in [-1,1]:
        m.stone(V(s*.119,2.204,.293),.113,.126,.041,'241c31',5)
        m.stone(V(s*.121,2.201,.322),.034,.055,.029,'fabd51',4)
        for j in range(2):
            p = X*s*(.418+.156*j)+Y*2.098
            q = p+V(.137,-.617-.37*j,.12)
            m.q([p-X*.069,p+X*.069,q+X*.058,q-X*.061],'b0243a' if j else 'cf8f38')
            m.faces[-1][2][:]=[(tone[0],link) for tone,link in zip(m.faces[-1][2],[0,0,-.78,-.78])]
        for j in range(6):
            m.stone(V(s*(.219+.107*cos(j*1.52)),1.831-.091*j,.126),.086,.111,.097,'e35828',5)
    m = Effigy('woodsmoke',28,142)
    for k in range(13):
        m.joint = (k+1)/13.
        p=V(0.,0.,0.)
        m.stone(p,.516,.931,.483,'c99775' if k%2 else 'efcf9a',6)
        m.stone(p+V(.17,.037,.28),.293,.58,.317,'f3dbb4',5)


def poultry():
    for chick in (False,True):
        for frame in range(6):
            m = Effigy(('poult' if chick else 'redhen')+str(frame),8,46)
            phase = (frame-2)*pi*.5
            run = frame>=2
            peek = frame==0
            lift = .023*abs(sin(phase)) if run else 0.
            base=Y*(.341+lift)-Z*.054
            coat='fed67b' if chick else 'c2592c'
            m.stone(base,.233,.256,.337,coat,7)
            head=V(0,.158,.408) if peek else V(0,(.568 if run else .643)+lift,.267 if run else .194)
            m.span(base+Z*.071,head,.113,'efad45' if not chick else 'ffda6a',n=6)
            m.stone(head,.139,.161,.15,'fff3ae' if chick else 'ef9334',6)
            beak=head+(V(0,-.119,.218) if peek else V(0,-.037,.271))
            m.vane(head,beak,.082,.062,'d57622' if chick else STRAW)
            if not chick:
                for j in range(3):
                    m.stone(head+V(0,.146+.041*sin(j*2.33),.094-j*.091),.065,.104,.108,'e12e36')
                m.stone(head-Y*.143+Z*.095,.068,.099,.052,'a21e32')
                for i in [-1,0,1]:
                    m.vane(base-Z*.122,base+V(.144*i,.391-abs(i)*.126,-.463),.107,.079,'163744' if i else '306757')
            for s in (-1,1):
                m.stone(head+V(s*.109,.019,.057),.034,.038,.034,'141428')
                m.stone(base+X*s*.167,.086,.157,.25,'f5b84e' if chick else '8d322e')
                hip=base+V(s*.074,-.082,.023)
                step=V(.076*s,max(.0,s*sin(phase))*.119 if run else .0,.137*s*cos(phase) if run else .0)
                m.span(hip,step,.026,'eea242')
                for n in [-1,1]:m.vane(step,step+V(n*.062,.006,.128),.026,.023,STRAW)


def make():
    gardens()
    laundering()
    offerings()
    poultry()
