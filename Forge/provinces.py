"""Architectural vocabulary for the Marches, not a catalogue of houses.

A wall bay, a jetty, a dormer and an attic are separate castings. The
carpenter selects and proportions them independently. Four grounded metres
either side of the front centreline; leave both potential entries blank.
"""
from math import sin, cos, pi
from random import Random
from carving import Block, V, X, Y, Z, direction, TAU


def pane(m, p, side, width, height, tile, shade=1.09):
    x = side * (width * 0.5)
    m.q([p-x+Y*height, p+x+Y*height, p+x, p-x], tile, shade)


def storey(style, upper):
    k = [4, 14, 6, 3, 4, 13, 25][style]
    trim = [26, 2, 24, 14, 6, 4, 26][style]
    tall = style in [1, 3, 5]
    m = Block(('jetty' if upper else 'crown') + str(style), 1, 227)
    if not upper:
        m.box(-Y * 1.47, 8.06, 1.896, 6.06, 2 if style in [0, 2, 6] else 30, .836, 1.81)
        m.box(Y*.33, 8.26, .138, 6.22, trim, .83)
    m.box(Y*(.0 if upper else .419), 8, 3.51 if upper else 3.091, 6, k, .97, 2.18)
    m.box(Y*3.251, 8.215, .288, 6.279, trim, .91, 1.71)
    for s in [-1, 1]:
        z = Z * s
        a = z*3.041
        if upper:
            if s == 1:m.box(Y*.137, 8.119, .12, 6.15, 26)
            pane(m, a+Y*.747, s*X, 1.24, 1.83, 19 if tall else 16)
            m.box(a+Y*.633, 1.553, .123, .316, trim)
            if style in [3, 4, 6]:
                pane(m, a-Y*1.61+z*.154, s*X, 3.16, 1.714, 38 if s == -1 else 46)
        for i in [-1, 1]:
            p = a+X*i*2.668
            m.box(a+X*3.86*i, .346 if tall else .226, 3.49, .263, trim, .92, 1.71)
            m.box(a+X*1.53*i, .158, 3.429, .218, trim)
            u = 1.064 if tall else 1.187
            t = 1.944 if tall else 1.426
            w = p + Y*(.89 if tall else 1.186)
            pane(m, w+z*.033, s*X, u, t, [17,16,17,19,17,19,17][style], .87)
            m.box(w-Y*.117, 1.516, .162, .493, 24 if not tall else 14)
            if style in [0, 2, 4]:
                for j in [-1,1]:m.box(w+X*j*.817, .352, t, .139, 24 if style!=4 else 42)
                if upper:
                    m.span(p+X*.87-Y*.749, p+X*.87+z*.443, .119, 26)
                    m.span(p-X*.87-Y*.749, p-X*.87+z*.443, .119, 26)
            if tall:
                for j in [-1, 1]:m.span(w+Y*(t*.631)+X*.621*j, w+Y*(t+.169), .103, trim)
            else:
                for j in [1,-1]:
                    m.span(w-Y*.276, w+X*j*.747-Y*.961, .083, 26)
        b = X*4.009*s
        for i in range(-1,2):
            p = b+Z*i*1.912
            if style in [0, 4, 5, 6]:
                m.span(p-Z*.872+Y*.44, p+Z*.818+Y*3.261, .127, trim)
                m.span(p+Z*.872+Y*.44, p-Z*.818+Y*3.261, .087, trim)
            if style in [1, 3, 5] or i==0:
                pane(m, p+Y*.946+X*.183*s, Z, .928, 1.76, 16 if i==0 else 19, .859)
                m.box(p+Y*.831,.499,.116,1.17,trim)
            m.box(p+Z*.896,.228,3.497,.196,trim)
        if style in [2, 6]:
            for j in range(5):m.box(b+Y*(.51+.585*j),.171,.13,6.08,5 if j%2 else 24)
        if style==3:
            m.box(b+Z*1.69, .544, 3.38, .46, 2)
            m.box(b-Z*1.69, .544, 3.38, .46, 2)


# Section of a rafter (half width at eave, lift, half length of ridge).
# Z is longitudinal, except in the transverse hammer-beam roofs.
ROOFS = [
    [(4.51, -.18, 3.497), (0, 4.49, 3.497)],               # steep gable
    [(4.68, -.12, 3.79), (3.31, .75, 3.02), (0, 4.22, 1.13)], # half hip
    [(4.58, -.19, 3.57), (3.14, 2.71, 3.57), (0, 4.03, 3.57)], # gambrel
    [(4.63, -.32, 3.71), (2.68, 1.17, 3.42), (0, 6.28, 2.68)], # spire
    [(3.72, -.16, 4.51), (0, 4.97, 4.51)],                 # cross gable
    [(3.62, -.16, 4.48), (2.71, 2.67, 3.57), (0, 4.1, 1.13)], # mansard
    [(4.83, -.39, 3.814), (3.99, 1.24, 3.32), (0, 3.47, 2.23)], # thatch
    [(2.39, -.084, 3.47), (0, 4.923, 3.47)],             # two spines
]


def roof(n):
    m = Block('hip'+str(n), 1, 262)
    section = ROOFS[n]
    tile = [8, 7, 8, 8, 7, 29, 9, 8][n]
    x, z = (Z, X) if n in [4,5] else (X,Z)
    for centre in ([-2.11,2.11] if n==7 else [0.]):
        at = x*centre
        for s in [-1,1]:
            for lo, hi in zip(section,section[1:]):
                w, h, d = lo
                u, y, a = hi
                west, east = at+x*w*s+Y*h, at+x*u*s+Y*y
                shade = .757 if s==-1 else 1.069
                m.q([east-z*a,east+z*a,west+z*d,west-z*d],tile,shade,(2.79, (y-h)*.867))
                m.span(west-z*d, west+z*d,.13,26,.711)
                # Stepped edges, moss-darkened overlaps and carved endboards.
                for e in [-1,1]:
                    m.span(west+z*d*e,east+z*a*e,.122 if n!=6 else .227,26 if n!=6 else 42)
                if n in [2,3,5,7]:
                    for j in range(-2,3):
                        m.span(west+z*d*j*.31,east+z*a*j*.31,.067,26,.88)
                if d>a:
                    m.q([at+z*a*s+Y*y-x*u,at+z*a*s+Y*y+x*u,at+z*d*s+Y*h+x*w,at+z*d*s+Y*h-x*w],tile,.898+.131*s,(2.51,2.63))
                else:
                    g=at+z*(d-.286)*s
                    m.q([g-x*u+Y*y,g+x*u+Y*y,g+x*w+Y*h,g-x*w+Y*h],4 if n!=7 else 3,.83,(2.38,2.078))
                    for k in range(-2,3):
                        p=g+x*w*k*.33
                        m.box(p+Y*h,.137,y-h if u>=abs(w*k*.33) else (y-h)*(1.-abs(k)*.33),.168,26)
            _, y, a=section[-1]
            if n in [0,2,4,7]:
                q=at+z*(a-.143)*s+Y*.36
                pane(m,q,x,1.11,1.87,16 if n!=7 else 19)
                m.box(q-Y*.13,1.34,.163,.333,25)
            if n in [0,3,4]:
                q=at+z*s*a+Y*y
                m.span(q-Y*.18,q+Y*(.718 if n!=3 else 2.197),.094,15)
                m.lathe([(.04,.18),(.36,.098),(.863,.006)],15,4,q+Y*.36)
        _, y, a=section[-1]
        m.span(at+Y*y-z*(a+.249),at+Y*y+z*(a+.249),.164 if n!=6 else .384,26 if n!=6 else 42)
    m.box(-Y*.21,8.138,.331,6.213,6,.643)


def dormers():
    m=Block('oriel',1,191)
    m.lathe([(-.741,.19),(-.12,.82),(.0,1.03),(.223,1.01),(2.18,.841),(2.34,1.029),(2.46,1.18),(3.696,.39),(5.556,.047)], [26,13,24,4,26,15,8,8],6)
    for j in range(5):
        u=direction(j*TAU/5.)
        p=Y*.433+u*.934
        pane(m,p,V(u[2],0,-u[0]),.516,1.439,16)
        m.box(u*.83+Y*.164,.121,2.118,.12,26)
    m=Block('skylight',1,179)
    m.box(-Y*.16-Z*.777,1.539,1.45,1.731,4)
    pane(m,Z*.123,X,.916,1.247,19)
    for s in [-1,1]:
        a=Y*1.211+X*s*.95+Z*.241
        b=Y*2.23+Z*.241
        m.q([a,b,b-Z*2.124,a-Z*2.124],8,.931+.218*s)
        m.q([a,b,b-Y*1.02,b-Y*1.02],4,.876)
        m.span(a,b,.111,26)
    m=Block('flue',1,172)
    m.box(-Y*1.569,.821,3.93,.752,13,.813,1.14)
    m.box(Y*1.983,1.037,.21,.982,2)
    m.box(Y*2.31,1.079,.328,.971,13)
    for s in [-1,1]:m.lathe([(.0,.203),(.716,.219),(.794,.274),(.908,.238)], [26,13,2],5,X*s*.232+Y*2.491)
    m=Block('loggia',1,158)
    m.box(Z*.259,5.121,.173,1.07,24)
    m.box(Z*.751+Y*1.294,5.285,.111,.14,26)
    for j in range(-6,7):
        p=X*j*.414+Z*.736
        m.box(p,.107,1.298,.111,26)
        if j%3==0:m.span(p-Z*.836-Y*.787,p,.118,26)
    for j in range(3):pane(m,X*(j-1)*1.623+Y*.256+Z*.815,X,1.53,.65,37)


def stratum():
    for seed, name in enumerate(('schist','outcrop','erratic','calcite')):
        rng=Random(2771+seed)
        m=Block(name,27,226)
        nb=7+seed
        angles=[(i+rng.uniform(-.226,.226))*TAU/nb for i in range(nb)]
        cut=[rng.uniform(.846,1.037) for _ in range(nb)]
        end=[rng.uniform(-.124,.047) for _ in range(nb)]
        lean=direction(rng.random()*TAU)*.134
        cap=.841 if seed!=1 else .571
        depths=[(-2.64,.92),(.021,1.026),(.711,.948),(.813,1.019),(1.,cap)]
        profile=[]
        for y,size in depths:
            row=[]
            for i,a in enumerate(angles):
                u = direction(a)*size*cut[i]
                p = u + lean*max(.0,y) + Y*(y+end[i]*min(1.,2.*abs(y))+.09*u[2])
                row.append(p)
            profile.append(row)
        for i in range(nb):
            for j in range(4):
                a,b=profile[j],profile[j+1]
                m.q([a[i-1],a[i],b[i],b[i-1]],seed,.48 if j==2 else .71)
            m.q([profile[-1][i-1],profile[-1][i],Y+lean,Y+lean],seed,1.07)


def parish():
    # A split paired lancet, exposed tooth course and falling ivy.
    m=Block('apse',1,207)
    for side in (-1,1):
        x=X*side
        m.box(x*2.67-Y*.86,.992,10.36,.988,30,.853,1.86)
        for i,k in enumerate((2,14,2,13)):
            m.box(x*2.68+Y*(i*2.83),1.297,.397,1.19,k)
        for j in range(4):
            m.box(x*(2.75-.291*j)+Y*(9.+j*.634),1.016,.671,1.023,13 if j%2 else 2)
        for edge in (-1,1):
            p=x*1.24+X*edge*.925+Y*5.911
            m.box(x*1.24+X*edge*.925-Y*1.022,.391,7.179,.68,14)
            for v in (x*1.24+X*edge*.609+Y*7.771,x*1.24+Y*8.388):
                m.span(p,v,.265,2)
                p=v
        m.span(x*.063+Y*7.699,x*1.193+Y*9.78,.227,3)
        m.span(x*1.193+Y*9.78,x*.069+Y*10.531,.209,3)
        pane(m,x*2.479+Z*.674+Y*4.972,X,2.517,4.381,38)
    m.box(-Y*.42,5.126,1.573,.931,2,.92,1.71)
    m=Block('sliver',1,128)
    m.box(Y*-.32,.672,2.582,.479,2)
    m.box(Y*2.216,.442,1.877,.256,14)
    m.box(Y*3.171,1.937,.331,.381,14)
    for s in [-1,1]:m.span(Y*2.419,Y*3.276+X*s*.556,.094,26)
    pane(m,Z*.264+Y*1.16,X,.634,2.526,37)
    m=Block('penitent',1,201)
    m.lathe([(-1.71,.773),(.11,.694),(.236,.91),(.446,.861),(.611,.625),(1.584,.46),(1.737,.736),(1.976,.521),(2.124,.572)], [2,30,3,3,2,2,13,14],7)
    m.lathe([(2.103,.46),(2.71,.56),(3.93,.301),(4.031,.528),(4.327,.462),(4.481,.28)],[3,30,30,2,14],7,depth=.88)
    for i in range(7):
        a=direction(TAU*i/7.)
        m.span(Y*3.838+a*.271,Y*2.22+a*.547,.097,3)
    m.lathe([(4.216,.346),(4.832,.471),(5.403,.071)],30,6,depth=1.17)
    m.lathe([(.0,.237),(.392,.294),(.703,.041)], 23, 6, Y*4.26+Z*.327, depth=.763)
    for s in [-1,1]:
        elbow=X*.527*s+Y*3.494+Z*.114
        m.span(X*.344*s+Y*4.132,elbow,.247,3)
        m.span(elbow,X*.094*s+Y*3.91+Z*.531,.19,30)
    m.box(Z*.681+Y*3.409,.186,.437,.161,32)
    m.span(Z*.681+Y*3.806,Z*.681+Y*4.619,.041,42)
    m=Block('vigilpost',1,142)
    m.box(-Y*.88,.21,4.771,.198,5)
    m.span(Y*2.399-X*1.69,Y*2.831+X*1.281,.086,24)
    for s in [-1,1]:
        m.span(Y*1.99,Y*2.576+X*1.029*s,.116,40)
        m.span(Y*3.39,Y*4.16+X*.728*s,.059,40)
        m.span(Y*3.66+X*.25*s,Y*4.221+X*.275*s,.033,40)
        m.q([X*s*1.26+Y*(2.533+.171*s),Y*2.711,X*s*.43+Y*.572+Z*.166,X*s*.713+Y*1.434+Z*.193],20,.733)
    m.lathe([(2.62,.106),(3.037,.287),(3.49,.218),(3.667,.039)],[26,47,5],6)


def husbandry():
    m=Block('sheaves',1,108)
    for i in range(4):
        a=direction(i*TAU/3.)*(.36 if i<3 else 0.)
        m.lathe([(-.237,.492),(.14,.427),(.713,.211),(.791,.202),(1.371,.297),(1.551,.129)], [42,9,24,9,42], 4, a, .727+.114*i)
    m=Block('rick',1,142)
    m.lathe([(-.713,1.141),(.38,1.42),(1.517,1.372),(1.764,1.427),(2.711,1.022),(3.431,.572),(3.861,.12)],[42,9,42,9,9,42],8)
    m.span(Y*3.17,Y*4.29,.107,26)
    m=Block('snag',1,93)
    m.lathe([(-.853,.394),(.21,.499),(.73,.274),(1.181,.322),(1.58,.214)], [40,40,40,25],7)
    for i in range(7):
        d=direction(TAU*i/7.)
        m.span(Y*.289,d*.721-Y*.162,.151,40)
        if i%2:m.span(Y*1.387+d*.196,d*.579+Y*(1.482+.1*i),.071,40)
        else:m.lathe([(.0,.071),(.056,.189),(.108,.181),(.137,.111)], [24,9,7],4,Y*(.341+.137*i)+d*.396,depth=.79)
    m=Block('windbreak',1,117)
    for i in [-1,1]:
        m.box(X*1.581*i-Y*.721,.199,2.237,.173,26)
        m.span(X*1.533*i+Y*.271,X*.987*i-Y*.449,.123,24)
    for j in range(3):
        p=Y*(.271+j*.437)
        m.span(p-X*1.727,p+X*1.727-Y*.077,.108,24,.84)
    for i in range(7):
        p=X*(i-3)*.411
        m.span(p+Y*.067,p+Y*1.128-X*.159,.063,25)


def make():
    for n in range(7):
        storey(n,False)
        storey(n,True)
    for n in range(len(ROOFS)):roof(n)
    dormers()
    stratum()
    parish()
    husbandry()
