"""Steamless river packet, rowed skiff, matched oars and ironbound windshaft.
Bow points along -Z, waterline at y=0. One model for the yard and the voyage.
"""
from math import sin,cos,pi
from carving import Block,V,X,Y,Z,TAU


def vessel(ship):
    m=Block('packet' if ship else 'coble',1,234 if ship else 104)
    half,beam,free=(9.04,2.766,2.071) if ship else (2.039,.741,.411)
    sections=[]
    for j in range(15):
        t=(j-7)/7.;lift=abs(t)**3
        u=beam*(.994-.92*abs(t)**2.45+.19*t**3 if t>0 else 1.-.99*abs(t)**2.18)
        p=V(0.,free*(1.+.432*lift),t*half)
        rows=[]
        for sign in [-1,1]:
            s=X*sign*u
            row=[p-Y*(free*1.73),p+s*.674-Y*free*1.21,p+s*.953-Y*free*.601,p+s,p+s+Y*free*.114,p+s*.967+Y*free*.162]
            rows.append(row)
            if j:
                old=sections[-1][int(sign>0)]
                for a,k in enumerate([26,24,6,26,15]):m.q([old[a],old[a+1],row[a+1],row[a]],k,.71+a*.13,(1.79,1))
                m.span(old[-1],row[-1],.106 if ship else .032,14 if ship else 26,1.27)
                if ship and j%2==0:m.span(row[2],row[-1]+.09*Y,.138,6)
        if j:
            prev=sections[-1];ix=3 if ship else 2
            m.q([prev[0][ix],prev[1][ix],rows[1][ix],rows[0][ix]],25,.951,(3,2))
        if j in [0,14]:
            for k in range(5):m.q([rows[0][k],rows[0][k+1],rows[1][k+1],rows[1][k]],24)
        sections.append(rows)
    if not ship:
        for z in [-1.11,.0,1.056]:m.box(Z*z+Y*.378,1.239,.072,.293,25,1.05)
        for s in [-1,1]:m.box(V(s*.708,.409,-.239),.113,.214,.126,15)
        m.lathe([(.423,.13),(.537,.142),(.76,.091),(.838,.133)],15,7,V(0,0,-1.632))
        m=Block('scull',1,66);m.span(-X*.847,X*1.427,.043,26,1.31,6)
        m.box(X*1.553-Y*.073,.913,.179,.086,25,1.08)
        return
    m.box(V(0,1.86,4.66),3.98,2.154,3.6,24,1.084)
    m.box(V(0,3.93,4.66),4.51,.291,4.239,13)
    for s in [-1,1]:
        for j in range(4):m.box(V(2.027*s,2.96,3.387+.846*j),.138,.587,.483,17)
        m.span(V(0,2.688,-7.24),V(0,4.68,-12.67),.153,26)
        m.span(V(0,9.77,-3),V(0,4.68,-12.67),.043,23)
        for j in range(11):
            p=sections[j+2][int(s>0)][-1]
            m.span(p,p+Y*.746,.081,6)
            if j and j not in (5,6):m.span(p+Y*.718,sections[j+1][int(s>0)][-1]+Y*.718,.071,24)
    for z,h,r,skew in [(-2.83,14.,4.197,-.21),(3.163,12.83,3.206,.27)]:
        mast=Z*z;side=V(cos(skew),0,sin(skew));normal=V(-sin(skew),0,cos(skew))
        m.span(mast+Y*1.81,mast+Y*h,.176,6,1.16,8)
        for s in [-1,1]:
            for j in range(4):m.span(mast+Y*(h-2.079),V(s*2.52,2.162,z+j*.551-1.5),.039,26)
        m.span(mast+Y*(h-.19),mast+Y*(h+1.1),.067,15)
        m.q([mast+Y*(h+1.06),mast+Y*(h+.786)+X*2.93,mast+X*1.13+Y*(h+.277),mast+Y*(h+.323)],34)
        for j in [0,1]:
            k=r*(1.-.31*j);top=h-(4.7 if not j else 1.057);span=3.568 if not j else 2.841
            edge=mast+Y*top-normal*.178
            m.span(edge-side*k*1.077,edge+side*k*1.077,.097,6,1.11,7)
            def sail(x,f):
                return edge+side*x*k*(1.-.11*f)-Y*(span*f-.427*f*(1.-x*x))-normal*(.711*sin(pi*f)+.19*(1.-x*x))
            for i in range(9):
                x=-1.+2.*i/9
                for j2 in range(4):
                    f=j2*.25;nx=x+2/9
                    tile=34 if i in [0,8,4] or j2==1 and i in [3,5] else 4
                    m.q([sail(x,f),sail(nx,f),sail(nx,f+.25),sail(x,f+.25)],tile,.871+.167*(i%2),(1.,1.))


def millwork():
    m=Block('windshaft',1,223)
    for r,z,w,k in [(.273,-1.01,1.36,24),(.672,-.28,.446,6),(.745,.12,.142,23),(.621,.26,.158,25),(.282,.407,.212,15)]:
        m.span(Z*z,Z*(z+w),r,k,1.24,12)
        # Shoulders as well as the rim: a hollow collar reads as a hole
        # in the middle of the sails, particularly when viewed head-on.
        for depth in (z,z+w):
            a=Z*depth
            for j in range(0,12,2):
                m.q([a]+[a+r*V(cos(TAU*(i+.5)/12),sin(TAU*(i+.5)/12),0) for i in (j,j+1,j+2)],k,1.52)
    for j in range(8):
        d=V(cos(j*TAU/8),sin(j*TAU/8),0)
        p=d*.459+Z*.383;m.span(p,p+Z*.107,.058,15,1.47,5)
    m=Block('millwing',1,222)
    m.box(-Y*.139,.24,5.918,.238,24,1.33)
    m.box(Y*1.187+X*.563-Z*.058,.937,4.364,.109,4,1.071)
    m.box(X*1.03+Y*1.19-Z*.121,.109,4.451,.121,26)
    for j in range(7):m.box(Y*(1.2+j*.712)+X*.537+Z*.019,1.34,.068,.112,6)
    m.span(X*.112+Y*.66,X*1.04+Y*1.259,.061,26)
    m=Block('quayflag',1,125)
    m.box(-X*.09-Z*.09,.18,4.32,.18,24)
    m.box(V(-.17,4.23,-.08),1.92,.118,.147,15,1.42)
    for j in range(5):
        a=V(-.14+j*.361,4.21,.067*sin(j*1.9))
        b=V(-.14+(j+1)*.361,4.21,.067*sin((j+1)*1.9))
        m.q([a,b,b-Y*1.834,a-Y*1.834],56,1.184,(.36,1.31))
    for z in [-.12,.12]:
        p=V(.773,2.744,z)
        m.q([p-X*.698+Y*.41,p+X*.705+Y*.41,p+X*.414+Y*.138,p-X*.461+Y*.138],15,1.91)
        m.q([p-X*.08+Y*.49,p+X*.49+Y*.49,p+X*.175+Y*1.294,p-X*.08+Y*1.492],10,2.02)
        m.q([p-X*.17+Y*.48,p-X*.591+Y*.48,p-X*.248+Y*1.194,p-X*.17+Y*1.35],15,1.81)
    m=Block('guildmark',1,96)
    m.box(-X*.526,.21,3.054,.241,6)
    m.box(Y*2.944+X*.079,1.612,.121,.212,15)
    for s in [-1,1]:m.span(Y*2.974+X*(.333*s+.12),Y*2.51+X*(.333*s+.12),.034,23)
    m.box(Y*1.466+X*.147,1.059,1.123,.153,13)
    for s in [-1,1]:
        m.span(V(.129,2.447,.111),V(.127+s*.352,2.053,.111),.041,15,1.64)
        m.span(V(.127+s*.352,2.053,.111),V(.129,1.572,.111),.048,15,1.64)
    m.box(V(.13,1.884,.12),.147,.39,.078,32)


def make():
    vessel(False);vessel(True);millwork();guild_office()


def guild_office():
    """A roofed register facing +Z. Pinned destinations, sand box, ink, key."""
    m=Block('guilddesk',1,91)
    m.box(V(.0,-.176,.0),1.713,.356,.955,3)
    m.box(V(.0,.181,.0),1.459,.729,.709,24)
    m.box(V(.0,.897,.0),1.633,.124,.852,25,1.09)
    m.box(V(.0,1.018,-.316),1.41,1.349,.098,6)
    for side in [-1,1]:
        m.box(V(side*.768,.037,-.311),.146,2.36,.143,6)
        for h in [.177,.798,1.043,2.087]:
            m.box(V(side*.768,h,-.311),.183,.083,.185,15,1.14)
        m.span(V(side*.768,1.694,-.3),V(side*.768,2.2,.479),.072,26)
        m.box(V(side*.467,.27,.372),.077,.531,.049,15)
    m.box(V(.0,2.109,.164),1.942,.204,1.329,26)
    for i in range(7):
        v=V((i-3)*.282,2.006,.0);tile=56 if i%2==0 else 34
        m.box(v-.32*Z,.298,.533,.728,tile,1.07)
        m.box(v+.429*Z+Y*.101,.297,.247,.922,tile)
        m.box(v+.851*Z-.129*Y,.286,.34,.074,tile,1.144)
        m.span(v+.906*Z-.138*Y-.151*X,v+.906*Z-.138*Y+.156*X,.035,15,1.37)
    for i in range(5):
        p=V((i-2)*.284,1.251+(i%3)*.096,-.219)
        m.box(p,.367,.445,.036,4 if i%3 else 10,1.24)
        m.box(p+Y*.35+Z*.025,.064,.066,.043,15)
        for k in range(3):m.box(p+Z*.033+Y*(.099+.062*k),.188,.017,.035,6)
    for j in range(5):
        m.box(V(.457,1.016+j*.072,.109),.397,.068,.316,34 if j%2 else 25)
    m.lathe([(1.015,.087),(1.129,.113),(1.16,.065),(1.219,.061)],15,5,V(-.521,0,-.012))
    m.span(V(-.521,1.179,-.012),V(-.36,1.599,-.035),.027,4)
