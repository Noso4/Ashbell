"""The living verge. A plant or animal is always a solid in the scene, never
an upright image. Low detail forms keep the outline, colour and bearings.
All dimensions are in metres. +Z is the direction an animal is facing.
"""
from math import sin, cos
from carving import V, X, Y, Z, TAU, direction
from figures import Effigy


def plant(key, small, reach):
    m = Effigy(key + ('_small' if small else ''), 6, reach)
    m.joint = reach
    return m


def banks(small):
    m = plant('bulrush', small, 62)
    for j in range(3):
        d = direction(j*2.39)
        head = d*.32 + Y*(1.13+j*.174)
        base = d*.218 - Y*.31
        m.vane(base, head+.24*Y, .033, .024, '889939')
        m.stone(head, .06, .173, .058, '90432d' if j else 'be7037', 4)
        if not small:
            m.vane(head+.14*Y, head+.27*Y, .012, .014, 'f8d082')
    for j in range(6 if small else 14):
        d = direction(j*2.39)
        base = d*.217 - Y*.31
        m.vane(base, d*(.41+.22*sin(j*1.66))+Y*(.875+.288*sin(j)), .107, .062,
               ['5e912c', '95ad46', '769932', '346237'][j % 4])
    m = plant('pondleaf', small, 42)
    # Thick waxy leaves sit on the actual water plane, never a camera plane.
    for j in range(3):
        q = direction(j*2.4)*.277 + Y*(.011+j*.009)
        m.stone(q, .251, .023, .219, ['537d3d', '80a843', '377467'][j], 6)
    q = V(.095, .109, .157)
    m.stone(q, .156, .087, .152, 'ffe3e4', 5)
    if not small:
        for j in range(6):
            m.vane(q-Y*.068, q+direction(j*1.047)*.175+Y*.111, .058, .05, 'ffc3df')
    m.stone(q+Y*.094, .053, .056, .057, 'ffae26', 4)


def wild(small):
    m = plant('frond', small, 33)
    for j in range(7):
        d = direction(j*2.4)
        up = Y*(.5+.2*sin(j*4.2))
        side = direction(j*2.4+1.571)
        stem = d*.35 + up*.85
        end = d*.69 + up
        ink = ['68a032', '8aaa27', '368154', '749635'][j % 4]
        if small:
            m.vane(-Y*.11, end, .15, .076, ink)
        else:
            m.vane(-Y*.14, stem, .044, .031, '295e41')
            m.vane(stem*.556, end, .037, .031, 'b3c731')
            for k in range(4):
                for sign in [-1, 1]:
                    root = stem*(.39+k*.208) + d*(k*.039)
                    tip = root+side*(.21-.041*k)*sign+d*.135+Y*(.143-k*.046)
                    m.vane(root, tip, .052, .037, ink if k<=2 else 'a6bd37')
    for key, ink, tip in [('clary','6e76cb','cfceff'), ('roseherb','c9477e','ffb4af')]:
        m = plant(key, small, 49)
        for i in range(3):
            d = direction(i*2.035)
            p = d*(.084+i*.11)+Y*(1.01-.116*i)
            m.vane(-Y*.117, p, .031, .024, '507145')
            if small:
                m.stone(p-.13*Y, .11, .252, .116, ink, 4)
            else:
                for j in range(6):
                    axis = direction(i*2.19+j*2.34)
                    head = p+Y*(.071*j-.344)+axis*(.096-.009*j)
                    m.stone(head,.092-.006*j,.076,.087-.006*j,ink if j<4 else tip,4)
                    if j%2==0:
                        m.vane(p*.11-Y*.144, p*.53+axis*.24, .087, .059, '497e3e')
                m.stone(p+Y*.07, .054, .09, .054, tip, 4)
    m = plant('lace', small, 52)
    for i in range(4):
        d = direction(i*2.4)
        p = d*.336+Y*(.96-i*.137)
        m.vane(-Y*.16, p, .026, .031, '749c38')
        if small:
            m.stone(p, .177,.066,.16, 'fff3ac', 4)
        else:
            for j in range(4):
                ray = direction(j*1.57+i)
                end = p+ray*.124
                m.vane(p*.71,end,.017,.012,'b6b935')
                m.stone(end,.092,.049,.086,'fff6d7',4)
            m.stone(p+Y*.03,.087,.047,.097,'ffdd68',4)
            m.vane(p*.212,p*.481+d*.17,.071,.064,'6a9225')


def deer():
    honey, chestnut, sable, flax, white = 'c47635', '924329', '462638', 'edb36d', 'ffe4ba'
    for i in range(8):
        # Browsing, alert and a six-phase bound. The legs flex at the hocks.
        m = Effigy('fallow'+str(i), 8, 86)
        beat = TAU*(i-2)/6
        rise = .046*(1.+cos(2*beat)) if i>=2 else 0
        ribs = V(0, .892+rise, 0)
        m.stone(ribs,.287,.344,.756,honey,8)
        m.stone(ribs+Y*.116,.274,.248,.669,chestnut,7)
        m.stone(ribs-Y*.117,.211,.22,.604,flax,6)
        m.stone(ribs-Z*.481,.262,.314,.311,honey,6)
        m.vane(ribs-Z*.659,ribs-Z*.84+Y*.218,.078,.074,white)
        for side in [-1,1]:
            for j in range(6):
                p=ribs+V(side*(.183+.034*sin(j)),.162+.039*cos(j*4.),j*.113-.442)
                m.stone(p,.035,.028,.032,white,3)
            for along in [-1,1]:
                hip = ribs+V(side*.138,-.044,along*.467)
                wave = sin(beat+side*.44+along*1.57) if i>=2 else .12*side
                knee = hip+V(.012*side,-.41,.218*wave-.114*along)
                foot = V(side*.142, .031+(max(.0,cos(beat+side*.44+along*1.57))*.273 if i>=2 else 0.),.48*along+.416*wave)
                m.span(hip,knee,.063,chestnut,n=5)
                m.stone(hip,.121,.209,.131,honey,6)
                m.span(knee,foot,.041,'784135',n=4)
                m.stone(foot,.047,.053,.072,sable,4)
        head = ribs+V(.0, -.478 if i==0 else (.746 if i==1 else .487), 1.017 if i==0 else (.643 if i==1 else .856))
        m.span(ribs+.396*Z,head,.134,honey,n=7)
        m.vane(ribs+.481*Z-Y*.178,head+Z*.121-Y*.084,.104,.057,flax)
        m.stone(head,.148,.188,.212,honey,7)
        muzzle = head+V(0,-.196,.169 if i==0 else .246)
        m.span(head,muzzle,.092,flax,n=6)
        m.stone(muzzle,.085,.051,.073,sable,5)
        for side in [-1,1]:
            ear=head+V(side*.227,.309,-.068)
            m.vane(head,ear,.097,.062,chestnut)
            m.vane(head+.053*Z,ear+.028*Z,.048,.039,flax)
            eye=head+V(side*.114,.012,.086)
            m.stone(eye,.033,.041,.041,'24192c',5)
            m.stone(eye+V(side*.021,.023,.017),.012,.011,.014,white,4)


def waterside():
    for i in range(3):
        m = Effigy('mallard'+str(i), 8, 58)
        m.stone(Y*.111,.187,.159,.406,'baa673' if i else '847778',7)
        m.stone(V(0,.127,.162),.186,.158,.225,'854930',6)
        m.stone(V(0,.223,.235),.107,.138,.114,'fff2ce',5)
        m.vane(V(0,.086,-.23),V(0,.204,-.472),.117,.06,'2d233a')
        head=V(0,.383 if i!=2 else .193,.27 if i!=2 else .36)
        m.stone(head,.131,.133,.133,'826144' if i else '126754',7)
        m.vane(head,head+V(0,-.075,.264),.083,.047,'ffb037')
        for s in [-1,1]:
            m.stone(head+V(.11*s,.016,.052),.023,.019,.021,'19152b',4)
            m.stone(V(.114*s,.155,-.069),.079,.106,.282,'c59e6c' if i else 'cbc9b8',5)
            m.stone(V(.181*s,.169,-.088),.027,.052,.117,'3b518f',4)
    for i in range(3):
        m=Effigy('swift'+str(i),8,115)
        m.stone(Y*.0,.077,.083,.219,'222441',5)
        m.stone(Y*-.043+Z*.062,.064,.057,.106,'ffe7ce',4)
        for s in [-1,1]:
            elbow=V(.241*s,.039,.063)
            m.vane(V(.043*s,0,0),elbow,.065,.068,'263451')
            m.vane(elbow,V(.51*s,(i-1)*.228,-.166),.076,.046,'1d1f39')
            m.vane(-Z*.121,V(.093*s,0,-.419),.031,.056,'242239')


def make():
    for small in [False, True]:
        banks(small)
        wild(small)
    deer()
    waterside()
