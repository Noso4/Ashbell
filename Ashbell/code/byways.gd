extends RefCounted
## The meridian is only an address. The long axis, service yard and door
## bearings of a place can be entirely independent of the next village.
const KEYS:=[Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN]
static func bearing(b):
    var turn:int=b.s.turn
    if not turn or b.plan.spins or b.s.kind in [5,7,9] or b.s.central or (b.s.kind<0 and not b.s.hold):return
    var axis:Vector2=KEYS[turn]
    var basis:=Transform2D(axis,axis.orthogonal()*-1.,Vector2.ZERO)
    var base:Vector2=b.centre
    basis.origin=base-basis*base
    var tr:=Transform3D(Basis(Vector3(axis.x,.0,axis.y),Vector3.UP,Vector3(-axis.y,.0,axis.x)),Vector3(basis.origin.x,.0,basis.origin.y))
    var tops:Dictionary={}
    var axes:Dictionary={}
    for j in range(b.plan.walls.size()):
        var v:Vector4=b.plan.walls[j]
        var p:=basis*Vector2(v.x,v.y)
        var swap:bool=turn%2 and v.w>.0
        var box:=Vector4(p.x,p.y,v.w if swap else v.z,v.z if swap else v.w)
        if b.plan.tops.has(v):tops[box]=b.plan.tops[v]
        if b.plan.axes.has(v):
            var half:Vector4=b.plan.axes[v]
            var n:=basis.basis_xform(Vector2(half.x,half.y))
            axes[box]=Vector4(n.x,n.y,half.z,half.w)
        b.plan.walls[j]=box
    b.plan.tops=tops;b.plan.axes=axes
    for page in b.plan.parts.values():
        for i in range(page.size()):page[i]=tr*page[i]
    for e in b.plan.items+b.freight+b.plan.wicks:
        e.spot=tr*e.spot;e.turn+=turn*PI*.5
        if e.has("out"):e.out=basis.basis_xform(e.out);e.landing=basis*e.landing
    for a in b.plan.people:
        for route in [a.route,a.late]:
            for i in range(route.size()):route[i]=basis*route[i]
    for a in b.plan.foes:a.p=basis*a.p
    for j in range(b.plan.lamps.size()):
        var v:Vector4=b.plan.lamps[j]
        var p:=basis*Vector2(v.x,v.z)
        b.plan.lamps[j]=Vector4(p.x,v.y,p.y,v.w)
    for row in b.plan.stands:row[1]=tr*row[1]
    b.plan.entrance=basis*b.plan.entrance
    if b.plan.has("fold"):b.plan.fold=basis*b.plan.fold

static func sapling(b,x:float,z:float,id:=10):
    var size:float=b.detail.randf_range(.638,1.033) if id==10 else b.detail.randf_range(.661,1.318)
    id=b.chart.STOCK[b.s.bio]
    var paint:int=b.chart.DYE[b.s.bio]
    var width:float=b.chart.GIRTH[b.s.bio]*size
    b.plan.stands.append([id,b.at(x,z,-.138),size,paint,b.detail.randf_range(0.,TAU)])
    b.wall(x,z,width)

static func well(b,x:float,z:float):
    b.add("well",x,z);b.rail(x,z,1.163,.0,.922)
    for s in [-1,1]:b.wall(x+1.066*s,z,.107)

static func cart(b,x:float,z:float,turned:=false):
    b.add("wagon",x,z,.0,1.,PI*.5 if turned else .0)
    b.rail(x,z,.863,.926,1.45)

static func trestle(b,x:float,z:float,prop:String):
    b.add("trestle",x,z);b.rail(x,z,1.92,.49,1.02)
    b.add(prop,x,z,1.014);b.add("votive",x+1.19,z,1.014,.69)
    b.light(x+.921,z,1.63,5.17)

# Two lines of independent plots, or a great house over the low road,
# or a common green beyond the raised covered walk.
static func street(b):
    var shape:int=b.s.layout
    var side:int=1 if b.dice(2) else -1
    var grove:bool=shape==1
    var wide:bool=shape==4
    b.home(12.33*side,-6.61,.0,2)
    b.doors(12.33*side,-3.09)
    b.add("signet",12.33*side-2.32,-2.81,3.08,1.07)
    if grove:
        b.home(-12.137*side,-.71,PI*.5*side,1)
        for j in range(4):
            sapling(b,-side*(7.47+2.57*j),-10.21-j%2*2.17)
            sapling(b,side*(8.74+2.62*j),13.83+j%2*1.87,9 if j==2 else 10)
        b.add("festoons",.0,-11.41,0.,1.171)
        for s in [-1,1]:b.wall(s*5.96,-11.41,.079)
        well(b,-side*5.8,-.56)
    elif wide:
        for j in range(2):
            b.home(-13.41*side,-9.71+j*10.119,side*PI*.5,1+b.dice(2))
        for s in [-1,1]:
            b.keep(s*6.71,-14.61,13.41+b.dice(6),.85)
            b.add("standard"+str(b.dress%3),s*6.71,-11.72,2.79)
            b.post(3.81*s,-8.1)
        b.add("arcade",0.,-14.59,.0,1.,.0,Vector3(1.81,1.28,1.31))
        b.add("tracery",0.,-14.169,12.36,.643)
        b.add("rampart",0.,-14.611,10.71,1.,.0,Vector3(1.22,.346,1.))
    else:
        b.keep(-side*11.38,-11.91,20.+b.dice(16),1.36)
        b.keep(-side*14.33,-4.63,11.91+b.dice(9),.826,false)
        b.add("arcade",.0,.0,.0,1.085)
        for s in [-1,1]:
            b.wall(s*3.19,.0,.59,1.091)
            b.add("coppervine",s*4.54,-3.72,.0,1.36);b.rail(s*4.54,-3.72,.572,.0,1.33)
            b.add("trellis",s*2.16,.582,7.36,1.)
            b.add("standard"+str(b.dress%3),s*3.12,1.1,2.61)
        b.home(-side*13.34,2.07,PI*.5*side,2)
    # Keep the through aisle clear. First two speakers are always the stall
    # holders and the third is the keeper of local history, independent of art.
    b.tent(-side*10.21,11.31,PI*.5*side)
    b.tent(side*10.39,6.37,-PI*.5*side)
    b.post(3.5*side,13.07);b.post(-3.5*side,16.24)
    b.altar(-4.27*side,6.2)
    b.chest(5.06*side,15.27)
    b.person(1.88,11.76,1.48,5.44,"летописец",false,"lecturer")
    b.person(-1.78,-11.91,-1.41,7.21,"дозор",true)
    b.person(-2.71,3.12,-7.18,3.12,"садовник")
    if not grove:cart(b,9.67*side,13.12,true)
    b.pack(-14.21*side,16.13,.82,.0,"parcel")

static func hamlet(b):
    var n:int=b.s.kind
    var t:=1 if b.dice(2) else -1
    var k:int=b.s.layout
    match n:
        11: # Apiaries, wax scales and a flower yard.
            b.home(-6.97,-6.94,.0,1)
            trestle(b,4.84,1.46,"spice")
            for i in range(3):
                sapling(b,8.97+sin(i)*1.61,-8.43+i*6.31)
                for j in range(3):
                    var x:float=-8.14+4.17*j;var z:float=2.72+i*3.49
                    b.add("coppervine",x,z,.0,.861)
                    b.rail(x,z,.361,.0,.831)
                    b.add("skep",x+1.36,z,.0,1.,.165*sin(i*7.+j))
                    b.rail(x+1.36,z,.452,.0,1.31)
            b.person(3.45,3.42,6.17,3.42,"пасечник")
            b.item("herb","Собрать звездоцвет",6.63,8.92,"balsam",1.1)
            b.post(2.71,10.3)
        12: # A trading post, open all night.
            for j in range(3+b.dice(2)):
                var side:=1 if j%2 else -1
                b.tent(side*(7.37+sin(j)*1.82),-6.37+12.46*(j/2),-PI*.5*side)
            b.add("festoons",0.,.64)
            for side in [-1,1]:b.wall(5.11*side,.64,.084)
            b.post(-2.91,8.28);b.post(3.71,-9.09)
            cart(b,-11.06,9.81);cart(b,12.,3.12,true)
            b.keep(-11.77,-11.93,12.+k*2.,.671,false)
            b.person(-1.91,11.07,1.44,9.89,"староста",true)
            b.altar(4.46,12.38)
        13: # The steam courts are open to the sky.
            for i in range(3):
                b.add("arcade",-6.33,-6.04+6.02*i,.0,1.,PI*.5)
                for s in [-1,1]:b.wall(-6.33,-6.04+6.02*i+2.94*s,.836,.534)
                b.add("trellis",-6.33,-5.93+6.02*i,7.36,.886)
            for s in [-1,1]:
                b.box(30,1.68,4.31*s,-.11,6.62,.511,4.89)
                b.box(29,1.68,4.31*s,.404,6.03,.039,4.28)
                b.rail(1.68,4.31*s,3.31,2.441,.437)
                b.add("heron",-2.53,5.72*s,.0,2.926);b.wall(-2.53,5.72*s,.492)
                b.light(1.61,4.13*s,1.36,-7.51)
                b.add("bench",7.76,4.31*s,.0,1.,-PI*.5);b.rail(7.76,4.31*s,.29,.973,.567)
            b.altar(.0,-10.19);b.person(4.11,.0,-4.21,.0,"банщик")
            b.post(6.33,8.31)
        14: # Roadside watch posts and kennels.
            for side in [-1,1]:
                var z:float=(4.77+k*1.33)*side
                b.keep(side*8.31,z,15.+b.dice(22),1.147,b.dice(3)!=0)
                b.add("standard"+str(b.dress%3),8.37*side,z+3.68,3.71,1.53)
                b.torch(side*2.78,z*.82)
                b.person(1.75*side,z,1.74*side,-z,"дозор",true)
                b.add("rampart",side*10.,-z*.34,-1.71,.863,PI*.5)
                b.wall(side*10.,-z*.34,.733,4.12)
            b.add("falcon",12.21,12.53,.0,1.623)
            b.wall(12.21,12.53,1.21);b.chest(-4.53,-2.79)
        15: # Glazed outdoor beds, varied trellises and an apothecary.
            b.home(-7.81,-8.71,.0,2)
            for j in range(5):
                b.add("window",10.81,-9.6+j*4.34,.0,1.41,-PI*.5)
                b.wall(10.81,-9.6+j*4.34,.271,2.12)
                b.add("trellis",9.81,-9.66+j*4.34,5.24,.931,PI*.5)
                sapling(b,6.29+sin(j)*.991,-9.34+4.31*j,10 if j%3 else 9)
            well(b,-2.36,2.41)
            b.post(-6.36,10.61);b.post(5.91,10.81)
            trestle(b,-7.87,6.59,"spice")
            b.person(-6.18,4.891,-9.12,4.891,"травница",false,"leaf")
            for j in range(4):b.item("herb","Собрать звездоцвет",3.91,4.37*j-7.81,"balsam",.814)
        16: # A loose cluster of small farms.
            b.home(t*6.38,-5.92,.0,1)
            b.home(-t*6.79,3.71,.5*PI*t,1+b.dice(2))
            well(b,-t*4.07,-4.97)
            for j in range(3):sapling(b,t*(4.71+j*2.56),7.94-sin(j)*2.14)
            b.post(.13,8.47);b.person(1.738,3.71,1.63,-6.73,"садовник")
            b.pack(8.43*t,3.28,.93,.0,"parcel")
            b.chest(9.06*t,1.22)
        17:
            for j in range(3):
                var h:float=1.73+b.detail.randf()*4.86
                b.box(3,-6.62+6.61*j,-5.48,-1.97,1.441,h+1.97,1.32,true)
                b.add("trellis",-6.62+6.61*j,-5.21,h-.183,.74)
                b.add("votive",-6.62+6.61*j,-5.52,h,.726)
            b.add("haul",-4.71,1.94,.0,.684);b.wall(-4.71,1.94,.73)
            cart(b,1.15,6.3,true);b.chest(5.71,-3.71)
            b.hostile(.72,-2.8);b.hostile(5.41,3.49,"moth")
            b.torch(-4.97,-2.76,true);b.pack(3.28,6.31)

# Satellite encounters have their own elevations. Their streams never change
# a character, reward, layout or inventory in the main settlement.
static func outskirts(b):
    var c:Vector2=b.centre;var old:float=b.base
    for row in b.s.coves:
        b.centre=row.p;b.base=row.h
        var k:int=row.scene
        if b.s.cell==Vector2i.ZERO and k in [2,4]:k=6
        match k:
            0:
                b.tent(.0,-1.37,.0)
                b.post(-3.37,1.8)
                b.add("bench",.91,3.47,.0,1.,PI);b.rail(.91,3.47,.973,.29,.57)
            1:
                sapling(b,-2.72,-1.48,11)
                b.altar(1.68,-1.47)
                b.person(-2.77,1.41,2.17,1.41,"паломница",false,"veil")
            2:
                cart(b,.0,-1.43,true)
                b.pack(2.03,-.75,.817,.0,"parcel");b.pack(-2.15,-1.11,.824)
                b.hostile(-2.61,2.32);b.chest(1.741,1.42)
            3:
                well(b,.0,.0)
                sapling(b,2.572,-1.13)
                for n in range(2):b.item("herb","Собрать звездоцвет",-2.476,-1.747+1.32*n,"balsam",1.)
            4:
                b.add("arcade",.0,.0,.0,.859)
                for d in [-1,1]:b.wall(2.52*d,.0,.492,.682)
                b.torch(-2.72,1.15,true);b.hostile(.0,1.51,"moth")
                b.pack(1.692,-1.89,.834,.0,"parcel")
            5:
                b.add("hart",1.74,-1.61,.0,4.01);b.wall(1.74,-1.61,.786)
                sapling(b,-2.97,-2.43,12)
                b.item("herb","Звездоцвет",1.69,1.71,"balsam",1.021)
                b.torch(-1.231,.81)
            6:
                b.post(2.77,.758)
                trestle(b,.0,-1.96,"parchment")
                b.person(1.15,.71,-1.12,1.73,"землемер",false,"scribe")
                b.pack(-2.317,-.43,.829)
            7:
                for j in range(3):sapling(b,-2.85+j*2.83,-2.68+sin(j*2.66),10)
                b.add("bench",1.39,.17);b.rail(1.39,.17,.974,.316,.596)
                b.person(-2.31,.26,-.471,2.73,"певчая",false,"lute")
        # A broad earth anchor (not an underground collision cylinder).
        b.light(.0,2.53,2.87,-5.81 if k==4 else 5.191)
    b.centre=c;b.base=old

# A cluster of orchard courtyards without a market street, or a milling
# quarter with colonnades and turning sails. Leave the way north open.
static func greens(b):
    var fruit:bool=b.s.layout==5
    var side:=1 if b.dice(2) else -1
    var road:=side*11.62
    b.home(road,5.14,-side*PI*.5,1)
    b.home(-road,-10.51,.0,1)
    b.home(road,-8.33,.0,2)
    b.doors(road,-4.91)
    b.add("signet",road-2.31,-4.32,3.13)
    for t in [-1,1]:
        var z:float=.0 if t*side<0 else 13.47
        for j in range(3):
            var x:float=t*(8.22+3.77*j)
            sapling(b,x,z+1.21*sin(j*4.),10 if fruit else (9 if j%2 else 12))
    if fruit:
        for j in range(2):
            var x:float=-side*(6.81+8.38*j)
            sapling(b,x,14.24,11 if j else 10)
            b.add("bench",x,12.23,.0,1.,PI);b.rail(x,12.23,.967,.283,.573)
        b.tent(-12.36*side,7.03,PI*.5*side)
        well(b,4.06*side,3.61)
        b.add("festoons",0.,-7.41,.0,.916)
        for i in [-1,1]:b.wall(4.68*i,-7.41,.09)
        b.person(-1.73,2.62,-4.88,4.17,"садовник",false,"leaf")
    else:
        b.keep(-12.51*side,8.63,11.19,.876)
        b.leases.back().mill=true
        b.plan.spins.append(b.at(-12.51*side,11.73,7.09))
        b.pack(6.67*side,11.82,.898,.0,"parcel")
        b.pack(7.92*side,11.62,.809,.12,"vat")
        b.person(-6.74*side,8.27,-4.59*side,1.89,"мельник",false,"miller")
        trestle(b,-5.24*side,11.71,"breadboard")
        for t in [-1,1]:
            for j in range(2):
                var z:float=-7.97+j*5.24
                b.add("arcade",t*4.71,z,.0,.89,PI*.5)
                for k in [-1,1]:b.wall(t*4.71,z+2.643*k,.88,.524)
                b.add("trellis",t*4.52,z,6.09,1.314,PI*.5)
            b.add("standard"+str(b.dress%3),4.71*t,.91,2.24,.874)
    # Beds sit in the soil; no collision is attached to a blossom.
    var r=b.chart.random(b.s.source,7602453)
    for j in range(115 if fruit else 72):
        var t:=1 if r.randi()%2 else -1
        var z:float=.0 if t*side<0 else 13.47
        var x:float=t*r.randf_range(6.74,16.31)
        var key:="bloom"+str(r.randi()%5) if fruit or r.randi()%3 else "wheat"
        b.add(key,x,z+r.randf_range(-1.98,1.96),-.02,r.randf_range(.24,.73),r.randf_range(.0,TAU))
    b.post(4.35*side,11.14);b.post(-5.26*side,-4.87)
    b.post(-2.78*side,15.82)
    b.altar(-3.53*side,6.14);b.chest(5.93*side,15.51)
    b.person(-1.341*side,-5.62,-1.72*side,2.61,"дозор",true)
    b.person(1.88*side,11.82,1.25*side,2.64,"летописец",false,"lecturer")
    b.item("herb","Собрать звездоцвет",-3.92*side,-12.86,"balsam",.967)


# A low, open-sided timber span on real piles. Deck and guardrails are
# included in walking and projectile collision, not painted into the water.
static func towpath(b):
    var x:float=b.chart.bridge_x()
    b.base=.0
    b.plan.decks=[[x,0.,1.996,12.4,.713,.0]]
    for j in range(-20,21):
        var z:=j*.602
        b.box(25,x,z,.503,4.12+sin(j*4.23)*.16,.21,.599)
    for sign_pair in [-1,1]:
        var side:float=x+1.974*sign_pair
        b.rail(side,.0,.084,12.21,1.62)
        for t in [.341,1.03,1.54]:b.box(26,side,.0,t,.123,.156,24.46)
        for j in range(-4,5):
            b.box(26,side,j*3.02,-2.81,.231,4.56,.233)
            b.box(25,side,j*3.02,1.756,.302,.102,.306)
            if absi(j)==4:
                b.add("lantern",side,j*3.02,1.813,.716)
                b.light(side,j*3.02,2.33,6.02)
