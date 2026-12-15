"""Coppice silhouettes. Each family is one measured trunk and a set of forks.
A closed, scalloped shelf of leaves follows each branch. A lacy fringe, not a
stack of ellipsoids, breaks the outer contour. None of it faces the camera.
The very same forks supply all three distance budgets. Bark below the first
fork is projected onto the live ground in world.gdshader, not in this bake.
"""
from math import cos, sin
from random import Random
from carving import Block, direction, TAU, V, X, Y, Z, rng

RADIUS = {"oak":.562, "ash":.562, "pine":.335, "willow":.492,
          "plum":.415, "aspen":.284, "cypress":.487, "elder":.606, "watchfir":.439}


def stand(species, x, y, z, height):
    """Contiguous ecological bands in the campaign. No per-tree palette dice."""
    a = x*31.536 + z*73.368 + y*17.39
    bank = z + 6.4*sin(.051*x) + 3*sin(.087*z)
    line = x - 6*sin(.063*z)
    if bank < -45 and line < 66:
        family, paint = ("ash",7) if line < 47 and line > -11 else ("pine",4)
    elif y > 12 or bank < -24 or line > 97:
        family, paint = "pine",4
    elif abs(bank-17) < 13 or y < 1.24:
        family, paint = "willow",1
    elif line < -37 and bank > 50:
        family, paint = "aspen",2
    elif line > 32 and bank > 57:
        family, paint = "plum",9
    elif bank > 59:
        family, paint = "oak",3
    elif bank > 34 and line < 45:
        family, paint = "cypress",4
    else:
        family, paint = "oak",1
    size = min(1.42, height*.096*(.68+.53*((a*13.627)%1)))
    if family in ('plum','willow'):size=min(1.09,size)
    # The ferrymen pollard the willows over the landing. Keep the trunk
    # and collision address, cut the low crown clear of the head of the pier.
    if abs(x+74.83)<4.61 and 32.1<z<45.51:size*=.569
    key=family+(str(int(a*11)%2) if family in ('pine','oak','ash') else '')
    return key,size,(a%1)*TAU,paint,RADIUS[family]*size


def patch(m, pts, kind):
    # Every vertex carries the branch normal, not the normal of an arbitrary triangle.
    m.q([p[0] for p in pts],[(kind,p[2]) for p in pts],uv=[(p[1][0],p[1][2]) for p in pts])


def skirt(m, pos, along, extent, width, depth, rake, tone, fir, rank, serial, hero=False):
    draw = Random(serial).uniform
    across = V(along[2],0,-along[0]); k=2 if fir else 1
    count = (12 if hero else 9,7,5)[rank]
    # Offset the two tips. Fan leaves occur in clumps; break off a few
    # teeth, then add the smaller, half-attached tufts underneath the lip.
    rotation = draw(-.6,.6)
    top = (pos + Y*depth*.96 - along*(extent*.28),Y,.85+tone)
    bottom = (pos - Y*depth*.55, -Y,-.77+tone)
    outer,upper=[],[]
    for j in range(count):
        a = rotation + TAU*(j+draw(-.194,.194))/count
        n = along*cos(a)+across*sin(a)
        radial = (along*extent*cos(a)+across*width*sin(a))*(draw(.80,1.24) if j%3 else draw(.76,.94))
        fall = (rake*cos(a) + depth*draw(-.34,.24))
        if fir:fall-=depth*(.39 if j%2 else .18)
        rim=pos+radial+Y*fall
        outer.append((rim,n,draw(-.29,.14)+tone))
        upper.append((pos + radial*draw(.52,.79) + Y*(fall*.36+depth*draw(.38,.76)),n*.71,draw(.33,.71)+tone))
    for j in range(count):
        a,b=outer[j-1],outer[j];u,v=upper[j-1],upper[j]
        if rank==2:patch(m,[a,top,b,bottom],k);continue
        patch(m,[u,v,b,a],k);patch(m,[top,top,v,u],k);patch(m,[a,b,bottom,bottom],k)
        if rank or j%2:continue
        # Angular lobules: a course of small, irregular shoulders and
        # needle fans, with real notches of sky between adjacent shelves.
        n=a[1]; tangent=V(n[2],0,-n[0]); L=min(width,extent)
        edge=a[0]+n*(draw(.063,.28)*L)+Y*depth*draw(-.45,.14)
        fork=draw(.108,.261)*L
        foot=(edge-Y*depth*draw(.24,.47),n,tone-.27)
        peak=(edge+Y*depth*.52-n*fork,n*.64,tone+.59)
        p=(edge-tangent*fork,n*.93,tone);q=(edge+tangent*fork,n*.82,tone+.12)
        patch(m,[p,peak,q,foot],k)
        patch(m,[peak,u,v,q],k)
        patch(m,[foot,p,a,(pos,-n,tone-.41)],k)


def tree(key, serial):
    family = key.rstrip('01')
    width=RADIUS[family]; fir=key in ('pine0','pine1','watchfir'); elder=key in ('elder','watchfir')
    cedar=key=='cypress'; poplar=key=='aspen'; willow=key=='willow'; dry=family=='ash'
    height = {'willow':6.9,'plum':5.68,'cypress':8.92,'aspen':10.6,'watchfir':13.79,'elder':10.22,'pine':11.66}.get(family,9.44)
    dice=Random(serial*101+4721);u=dice.uniform
    reach=direction(u(0,TAU));lean=.21 if fir or poplar else (2.68 if cedar else (.95 if not elder else 2.12))
    stem=[]
    for i,t in enumerate([-.12,.027,.144,.258,.364,.492,.611,.747,.856,.966,1.04]):
        stem.append(Y*t*height+reach*lean*(max(0,t-.15)**1.34)+direction(i*2.51)*(min(t*2,.27)*width if t>.1 else 0))
    groups=[]; forks=[]
    # Airy, asymmetric forks. Inner green core and outer shelf heights
    # belong to the same bough; the fork cannot arrive after its leaves.
    if fir:
        levels=10 if elder else (8 if key=='pine1' else 7)
        for j in range(levels):
            t=j/levels; h=height*(.31+.705*t)
            root=Y*h+reach*lean*t
            size=(1.-t)**.69*(2.99 if elder else (2.24 if key=='pine1' else 1.87))+.154
            groups.append((root+.53*Y,reach,size*.84,size*.83,1.634,-.24,t*.14-.073,True))
            count=6 if elder else 5
            for m in range(count):
                a=j*1.276+TAU*(m+u(-.29,.29))/count
                arm=direction(a);length=size*u(.777,1.34)
                if j==1 and m==2:continue
                gap=length*u(.12,.36)
                p=root+arm*length-Y*gap
                forks.append(([root,root+.63*arm*length-Y*gap,p+Y*.09],[.154-.078*t,.085,.012],j<3))
                groups.append((p-arm*(length*.213)+Y*.267,arm,.64*length,.36*length+.21,.48+length*.174,-gap*.66,u(-.21,.07)+.21*t,False))
        groups.append((stem[-1]-Y*.437,reach,.502,.476,.978,-.19,.285,True))
    else:
        count=13 if not elder else 16
        for j in range(count):
            t=j/count; arm=direction(j*2.399+u(-.337,.337)); side=V(arm[2],0,-arm[0]);root=stem[min(9,3+int(6.8*t))]
            length=(4.86 if elder else (1.04 if poplar else 3.66))*u(.77,1.21)*(1.-t*.43)
            dy=1.59 if poplar else u(1.07,2.42)*(1.-.343*t)
            bend=side*u(-.46,.53)*length
            elbow=root+.36*arm*length+Y*dy*.469+bend*.24
            mid=root+arm*length*.719+Y*.631*dy+bend*.44
            point=root+arm*length+bend+Y*dy
            if cedar:point+=reach*1.21
            if dry:point+=Y*u(.09,1.38)
            radius=width*(.59-t*.37)
            forks.append(([root,elbow,mid,point],[radius,radius*.71,radius*.483,.041],True))
            r=length*u(.44,.637)+.36
            loft=(.58 if cedar else 1.003)*u(.84,1.31)
            if not dry:
                groups.append((point-arm*.19+Y*.31,arm,r,r*u(.79,1.03),loft,u(-.42,.26),t*.29-.162,True))
            for sgn in (-1,1):
                spur=direction(j*2.399+sgn*u(.64,1.62))
                out=mid+spur*(.57*length)+Y*u(.53,1.58)
                forks.append(([elbow,mid+side*sgn*.34,out],[radius*.57,.084,.014],False))
                if dry:
                    forks.append(([out-.05*Y,out+Y*.73+side*.54],[.048,.005],False))
                else:groups.append((out+Y*.14,spur,r*.711,r*.69,.64*loft,-.23,t*.21+u(-.22,.093),False))
            if willow:
                # Actual drooping, tapering fronds, interrupted by gaps,
                # rather than solid vertical capsules.
                for k in range(4):
                    q=point+side*u(-1,1)+arm*u(.384,1.1)
                    l=u(1.13,2.98)
                    for a in range(3):
                        groups.append((q-Y*(a*.383*l)+arm*.19*a,side,.593-.075*a,.413,.576,-.116,.11-.12*a,False))
        if not dry:
            for j in range(4):
                arm=direction(j*1.57);scale=.81 if poplar else 1.88
                groups.append((stem[-1]+arm*scale*.563,arm,scale,scale*.827,1.201,-.367,.166,True))
    for rank,tag in enumerate(['','_mid','_far']):
        m=Block(key+tag,16,226)
        # First two vertices continue below the soil under steep banks.
        ix=[0,1,2,3,4,5,6,7,8,9,10] if rank<2 else [0,2,4,7,10]
        radii=[1.5,1.191,.97,.86,.787,.617,.48,.39,.253,.14,.034]
        m.branch([stem[i] for i in ix],[width*radii[i] for i in ix],(7,4,3)[rank],1.03)
        if rank<2:
            d=Random(serial*11044).uniform
            for j in range(8 if elder else 6):
                angle=j*TAU/(8 if elder else 6)+d(-.26,.26)
                a=direction(angle);b=direction(angle+d(-.4,.45));r=width
                m.branch([Y*(.93+width*.46),a*r+Y*.396,b*1.919*r+Y*.119,a*d(2.71,4.11)*r-Y*.249],
                         [r*.583,r*.541,r*.31,.011],4 if not rank else 3,.94)
        for p,rs,vis in forks:
            if rank and not vis and not dry:continue
            if rank==2 and fir:continue
            if rank==2 and not dry:m.branch([p[0],p[-1]],[rs[0],.043],3)
            else:m.branch(p,rs,3 if rank or not vis else 4)
        for j,(p,n,r,w,h,rake,tone,main) in enumerate(groups):
            if rank==2 and not main:continue
            if rank==1 and not main and j%2:continue
            ext=1. if not rank else (1.157 if rank==1 else (1.48 if fir else 1.236))
            cut=rank if main else 1 if not rank else 2
            skirt(m,p,n,r*ext,w*ext,h*ext,rake,tone,fir,cut,serial*2000+j,elder)


def grow():
    # All other carvings and their random streams are independent of this file.
    original=rng.getstate()
    for i,key in enumerate(['oak0','oak1','ash0','ash1','pine0','pine1','aspen','willow','plum','cypress','elder','watchfir']):
        rng.seed(997+i*127);tree(key,i+1)
    rng.setstate(original)
