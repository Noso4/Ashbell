extends RefCounted
## Independent of the streaming window. Each major landform has a local
## drainage axis, width, relief and distribution of secondary ribs. All
## touched lots redraw the *whole* profile in its own reference frame.
const FALL:=1
const TOR:=2
var _cache:={}
var _head:=Vector2i.ZERO

# An opening view FROM the towpath, never a forced camera. Pick a tributary
# on whichever bank leaves a large enough reach free of other roads.
func source(book) -> Vector2i:
    if _head!=Vector2i.ZERO:return _head
    var side:=signi(roundi(book.bridge_x()))
    var best:=-1.
    for dx in [side,-side]:
        var c:=Vector2i(dx,-1)
        var d:Vector2=book.roads.nearest(book,c,Vector2.ZERO,60.)
        var score:float=minf(58.,d.length())+book.noise(dx,-1,664)*16.
        if score>best:best=score;_head=c
    return _head

# Distribution is a thinned point process, not one guaranteed summit per
# square. A district, feeder road or old deep stair takes precedence.
static func candidate(book,c:Vector2i) -> int:
    if book.kind(c)!=-1 or c==Vector2i.UP:return 0
    if absi(c.x)<=1 and c.y in [-1,0]:return FALL if c==book.relief.source(book) else 0
    if book.roll(c,9191)%15==2:return 0
    var code:int=book.roll(c,9503)
    if code%100>=14:return 0
    for y in range(-1,2):
        for x in range(-1,2):
            if x==0 and y==0:continue
            if book.salt(c.x+x,c.y+y,9503)%100<code%100:return 0
    return TOR if (code>>16)%5<2 else FALL

static func axis(site:Dictionary,u:float,v:float) -> Vector2:
    return site.p+site.side*u+site.dir*v

func _draw(book,c:Vector2i) -> Dictionary:
    var kind:=candidate(book,c)
    if not kind:return {}
    var first:bool=c==source(book)
    if not first and c.distance_squared_to(source(book))<=2:return {}
    var rng:RandomNumberGenerator=book.random(c,9700)
    var p:=Vector2(rng.randf_range(-9.,9.),rng.randf_range(-8.,8.))
    var face:=Vector2.from_angle(rng.randf_range(.0,TAU))
    var tall:=kind==TOR
    var rise:=rng.randf_range(44.,78.) if tall else rng.randf_range(13.,32.)
    if first:
        # Within the first valley the highest ridge stands on the *far*
        # side of the stream. The approach is always on the sheltered side.
        p.x-=c.x*rng.randf_range(1.,13.)
        p.y+=rng.randf_range(-3.,5.)
        face=Vector2(-c.x,rng.randf_range(-.338,.371)).normalized()
        rise+=11.6
    else:
        if tall:
            if book.roads.nearest(book,c,p,64.)!=Vector2.INF:return {}
            if book.nearby(c,p)<2.1:return {}
            for d in book.CARDINAL:
                if book.kind(c+d)>=0:return {}
        else:
            if book.roads.nearest(book,c,p,39.)!=Vector2.INF:return {}
            # Turn the cirque towards the lowest outlet.
            var wet:=INF
            for k in range(9):
                var trial:=Vector2.from_angle(TAU*(float(k)+rng.randf()*.78)/9.)
                var h:float=book.nearby(c,p+trial*41.)
                if h<wet:wet=h;face=trial
            if wet>3.68 or book.nearby(c,p)<3.93:return {}
    var width:=rng.randf_range(4.12,8.37)
    var phase:=rng.randf_range(-PI,PI)
    var hand:=1. if rng.randi()%2 else -1.
    var crown:=rise+maxf(2.82,book.nearby(c,p)*.67) if tall else rise
    var out:={"wing":rng.randf_range(.66,1.36),"scarp":rng.randf_range(.23,1.21),"cell":c,"kind":kind,"p":p,"dir":face,"side":face.orthogonal(),"phase":phase,"width":width,"hand":hand,"top":crown,"radius":104. if tall else 82.,"trail":[]}
    if tall:
        # Traverse the dip slope, not the cliffs. Actual heights along
        # the climbing traverse are integrated by arc length. No stairs.
        var spine:=PackedVector2Array()
        var count:=4 if rise>58. else 3
        var toe:=axis(out,hand*rng.randf_range(5.,22.),rng.randf_range(73.,81.))
        spine.push_back(toe)
        for j in range(count):
            var t:=float(j)/(count-1.)
            var z:=lerpf(58.,13.,t)
            var x:=hand*lerpf(35.,16.8,t)*rng.randf_range(.826,1.107)
            spine.append(axis(out,x,z+3.56))
            spine.append(axis(out,x*1.078,z))
            spine.append(axis(out,x*.939,z-3.61))
            hand=-hand
        spine.append(axis(out,hand*1.77,5.89));spine.append(p)
        var start:=maxf(1.51,book.nearby(c,toe))
        var length:=.0
        for j in range(1,spine.size()):length+=spine[j-1].distance_to(spine[j])
        var dist:=.0
        for j in range(1,spine.size()):
            var a:=spine[j-1];var b:=spine[j]
            var h:=lerpf(start,crown,dist/length)
            dist+=a.distance_to(b)
            out.trail.append([a,b,Vector2(h,lerpf(start,crown,dist/length))])
    return out

func get_form(book,c:Vector2i) -> Dictionary:
    if _cache.has(c):return _cache[c]
    var form:=_draw(book,c)
    if _cache.size()>=648:_cache.clear()
    _cache[c]=form
    return form

func near(book,c:Vector2i) -> Array:
    var cuts:=[]
    for y in range(-1,2):
        for x in range(-1,2):
            var cell:=c+Vector2i(x,y)
            var f:=get_form(book,cell)
            if not f:continue
            var shift:Vector2=book.vector(c,cell)
            var d:Vector2=(shift-f.p).abs()-Vector2(48,48)
            if d.max(Vector2.ZERO).length()>f.radius:continue
            cuts.append({"f":f,"shift":shift})
    return cuts

# Short bench on a mountainside. Use the point's address in the mountain
# frame for the nearest segment test, never an origin-dependent projection.
static func trails(_book,_c:Vector2i,shapes:Array,step:int) -> PackedVector4Array:
    var path:=PackedVector4Array()
    var side:=1+96/step
    for form in shapes:
        if not form.f.trail:continue
        path.resize(side*side)
        var shift:Vector2=form.shift
        for seg in form.f.trail:
            var a:Vector2=seg[0];var line:Vector2=seg[1]-a
            var lo:Vector2=(a.min(seg[1])-shift+Vector2(39.,39.))/step
            var hi:Vector2=(a.max(seg[1])-shift+Vector2(57.,57.))/step
            for y in range(maxi(0,ceili(lo.y)),mini(side,floori(hi.y)+1)):
                for x in range(maxi(0,ceili(lo.x)),mini(side,floori(hi.x)+1)):
                    var delta:=Vector2(x*step-48,y*step-48)+shift-a
                    var t:=clampf(delta.dot(line)/line.length_squared(),.0,1.)
                    var d:=(delta-t*line).length()
                    if d>8.94:continue
                    var i:=y*side+x
                    if path[i].y and absf(path[i].w)<=d:continue
                    var h:=lerpf(seg[2].x,seg[2].y,t)
                    var track:=.937*(1.-smoothstep(.43,2.49,d))
                    path[i]=Vector4(h,1.-smoothstep(2.,8.94,d),track,d if delta.cross(line)>.0 else -d)
    return path

# The primary drainage map still chooses settlements, leases and pass
# heights. A second, shorter wavelength relief is carved between them.
# All phases below are integer locations on the shared eight-metre mesh;
# even the oblique coordinates retain precision at the end of the map.
static func shoulder(book,x:int,z:int,y:float,f:float,grove:float,rain:float) -> float:
    if y<=-.17:return y
    var district:float=book.field(x,z,37,8722)
    var strike:int=(book.key>>13)&3
    var u:=x;var v:=z
    if strike&1:u=z;v=x
    if strike&2:v=-v
    var spine:float=book.field(u-v,2*u+v,14,6390)
    var bowl:float=book.field(x+z,x-z,13,3173)
    var fold:=1.-absf(2.*spine-.972+.44*(f-.5))
    var wet:=smoothstep(-.17,4.738,y)
    # Rounded grazing downs, rock steps with a long dip slope, narrow
    # ribs in the lee of the watershed. Each district mixes two profiles.
    var grass:=smoothstep(.157,.921,.618*bowl+.427*f)
    var slope:=.726*spine+.24*bowl+.184*(rain-.41)
    var bluff:=smoothstep(.416,.713,slope)
    var tooth:=smoothstep(.26,.967,fold)*smoothstep(.09,.77,bowl+.184*(grove-.5))
    var roll:=grass*(8.93+4.22*grove)-2.81+3.24*(rain-.5)
    var terrace:=bluff*(12.23+6.28*grove)+3.11*(bowl-.662)+2.652*(rain-.5)
    var spur:=tooth*(11.46+11.22*bowl)+3.64*(f-.535)+2.191*(rain-.5)
    var lift:=lerpf(roll,terrace,smoothstep(.233,.53,district))
    lift=lerpf(lift,spur,smoothstep(.538,.818,district))
    var wall:=smoothstep(.58,.926,grove+.211*(bowl-.42))
    lift+=wall*(4.72+8.16*tooth)
    if absi(x)<22 and absi(z+12)<32:
        # Keep the approach open in front of the inn and at the piers.
        # Break the two banks into uneven brows. The shoulder at the back
        # of the north settlement makes its roofs stand off the sky.
        var across:=absf(x*8.-book.bridge_x())
        var north:=-float(z*8+96)
        var cut:=1.-smoothstep(22.,82.,across)
        var near:=1.-smoothstep(96.,151.,absf(north))
        lift*=1.-cut*near*.86
        var bank:=smoothstep(9.,49.,absf(north))*(1.-smoothstep(97.,164.,absf(north)))
        var ledge:=smoothstep(24.,71.,across)*(1.-smoothstep(97.,145.,across))
        lift+=bank*ledge*(3.69+12.31*bluff+3.13*f)
        var arc:=smoothstep(79.,146.,north)*(1.-smoothstep(162.,241.,north))
        lift+=arc*(1.-smoothstep(78.,155.,across))*(4.87+11.49*bowl+13.9*tooth)
        # Unequal coves beneath a chalk lip, a pair of rock bastions
        # behind the roofs or one sunlit, long ridge over the towpath.
        var profile:int=(book.key>>16)&3
        if profile==0:
            var estuary:=smoothstep(13.,51.,across)*(1.-smoothstep(67.,148.,across))
            lift-=estuary*(1.-smoothstep(13.,49.,absf(north)))*(3.+4.*bowl)
            lift+=estuary*bank*smoothstep(.309,.741,spine)*16.
        elif profile==2:
            var sharp:=smoothstep(18.,53.,across)*(1.-smoothstep(82.,141.,across))
            var jaw:=smoothstep(13.,46.,north)*(1.-smoothstep(87.,139.,north))
            lift+=sharp*jaw*(10.38+22.35*bluff+8.26*tooth)
        elif profile==3:
            var heather:=smoothstep(21.,54.,across)*(1.-smoothstep(82.,141.,across))
            lift+=heather*(smoothstep(7.,41.,-north)-smoothstep(54.,108.,-north))*(7.+14.*bowl)
    var power:=.513+.413*smoothstep(.194,.872,grove)
    return y+wet*maxf(-.542*y,lift*power)

static func runnel(f:Dictionary,z:float) -> float:
    return sin(z*.174+f.phase)*f.hand*minf(3.13,absf(z)*.162)

static func excavate(cut:Dictionary,p:Vector2,old:float,r:float,soil:Vector3) -> float:
    var f:Dictionary=cut.f
    var at:Vector2=(p+cut.shift)-f.p
    var length:=at.length()
    if length>=f.radius:return old
    var x:=at.dot(f.side);var z:=at.dot(f.dir)
    var phase:float=f.phase
    var rain:float=soil.z-.47
    var vein:=sin(.167*x+.057*z+phase)*.61+sin(.29*x-.163*z)*.32+.38*r
    var h:float=f.top
    if f.kind==TOR:
        var radius:=length+(11.2*rain+3.92*vein)*smoothstep(1.6,31.,length)
        var flank:=smoothstep(-2.,28.,z)
        # Sheer scarp in the shadow, alternating spurs down the dip side.
        var crag:=1.-smoothstep(17.,59.,radius+absf(x)*.386)
        var rock:=smoothstep(.23,.63,.5+rain+.36*vein)
        var core:float=lerpf(crag*(.63+.26*rock)+.11*(1.-smoothstep(24.,84.,radius)),1.-smoothstep(1.,88.,radius),flank)
        var peak:=h*core+(1.-core)*maxf(.63,old)+.069*h*vein*core
        peak=lerpf(h,peak,smoothstep(3.92,11.,length))
        return lerpf(peak,old,smoothstep(64.,103.9,length))
    var width:float=f.width
    var u:=absf(x-runnel(f,z))
    # A deeply concave lip, ribs projecting towards the pool, a brook
    # above the lip and a flared fan of gravel below the waterfall.
    var end:float=f.wing
    var side:float=f.scarp if x*f.hand>.0 else 1.
    var shoulder:=smoothstep(width*.41,width*.98+7.,u)
    var arc:=minf(1.,absf(x)*.034)
    var edge:=shoulder*(side*(15.*arc+14.1*rain+5.2*vein)-5.)+1.32
    var crest:=1.-smoothstep(edge-1.81,edge+4.7+shoulder*7.69,z)
    var crag:=maxf(.0, .154+rain*.41+.31*vein+smoothstep(.27,.86,soil.y)*.37)
    var wall:=h*(1.+.67*side*shoulder*crag)+maxf(.0,-z)*.104
    wall+=shoulder*(6.41*sin(.162*absf(x)+.04*z)+r*3.28)
    wall+=smoothstep(width*.33,width*.71,u)*(1.867+.032*h)
    wall+=smoothstep(9.,32.,-z)*(2.93+rain*15.+vein*9.2)
    var reach:=width*1.08+9.+(3.36*rain+1.76*vein+(end-1.)*25.)*smoothstep(5.,24.,z)
    var bank:=smoothstep(reach-3.67,reach+13.14,u)
    var floor_y:=lerpf(-3.07,4.397+arc*6.+17.*crag,bank)
    var rim:=Vector2(x/(end*(.66+.34*side)),z*(.71 if z>0. else 1.13)).length()
    var cover:=1.-smoothstep(13.6,52.+end*9.,rim+9.8*rain)
    cover=maxf(1.-smoothstep(14.,30.,length),cover)
    return lerpf(old,lerpf(floor_y,wall,crest),cover*(1.-smoothstep(59.,81.95,length)))
