extends RefCounted
## Work in metres relative to a single town. An itinerary is shared by every
## piece of countryside it crosses; it knows nothing about terrain tile edges.
## The tree descends by rank, so it reaches the starting market even on a
## fresh, infinite map. Footpaths add cycles independent of that guarantee.
const SOUTH:=Vector2.DOWN
const NORTH:=Vector2.UP
const SIDE:=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]
const NEIGHBOURS:=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i(1,-1),Vector2i(1,1),Vector2i(-1,1),Vector2i(-1,-1)]
var _lines:={}
var _parents:={}

static func _rank(book,q:Vector2i) -> float:
    # Gentle perturbation admits switchbacks and approaches from the side.
    return maxi(absi(q.x),absi(q.y))+.372*mini(absi(q.x),absi(q.y))+book.noise(q.x,q.y,481)*.639

func parent(book,q:Vector2i) -> Vector2i:
    if _parents.has(q):return _parents[q]
    if q in [Vector2i.ZERO,Vector2i.UP]:return Vector2i.ZERO
    var home:Vector2i=book.anchor(q)
    var rank:=_rank(book,q)
    var place:=Vector2i.ZERO
    var best:=INF
    for i in range(8):
        var out:Vector2i=q+NEIGHBOURS[i]
        if _rank(book,out)>=rank:continue
        var delta:Vector2i=book.anchor(out)-home
        var price:float=Vector2(delta).length()*(.68+.65*book.noise(q.x,q.y,881+i))
        if out==Vector2i.ZERO:price+=1.68
        if price<best:best=price;place=out
    if _parents.size()>608:_parents.clear()
    _parents[q]=place
    return place

# Dynamic programming along the chord. At each station consider a fan of
# actual upland, valley and stream elevations, then backtrack the cheapest
# continuous trace. A short crossing costs less than following a river bed.
static func _seek(book,c:Vector2i,a:Vector2,b:Vector2,r:RandomNumberGenerator,grade:int) -> PackedVector2Array:
    var length:=a.distance_to(b)
    var dir:=a.direction_to(b)
    var width:=clampf(length*.162,21.,51.)
    var num:=maxi(3,roundi(length/52.))
    var sway:float=r.randf_range(.0,TAU)
    var freq:float=r.randf_range(.53,1.43)
    var last:=[Vector4(a.x,a.y,book.nearby(c,a),.0)]
    var path:=[]
    for n in range(1,num+1):
        var t:=float(n)/num
        var points:=[]
        var parents:=[]
        var wish:=sin(t*PI)*(.79*sin(t*TAU*freq+sway)+.257*cos(t*TAU*2.81+sway))
        for i in range(-3,4):
            if n==num and i:continue
            var offset:float=.0 if n==num else (i+r.randf_range(-.32,.32))*.3333
            var p:=a.lerp(b,t)+dir.orthogonal()*width*offset
            var h:float=book.nearby(c,p)
            var fee:=INF
            var take:=0
            for j in range(last.size()):
                var prev:Vector4=last[j]
                var metres:=p.distance_to(Vector2(prev.x,prev.y))
                var cost:=prev.w+metres+absf(prev.z-h)*(.94 if grade==1 else 1.84)
                if cost<fee:fee=cost;take=j
            fee+=maxf(.0,1.3-h)*4.71+absf(wish-offset)*17.83
            points.append(Vector4(p.x,p.y,h,fee));parents.append(take)
        last=points;path.append([points,parents])
    var out:=PackedVector2Array([a]);out.resize(num+1)
    var index:=0
    for n in range(num,0,-1):
        var pick:Vector4=path[n-1][0][index]
        out[n]=Vector2(pick.x,pick.y);index=path[n-1][1][index]
    return out

static func _lead(s:Dictionary,v:Vector2) -> PackedVector2Array:
    var forward:Vector2=SIDE[s.turn] if s.kind not in [5,7,9] and not s.central else SOUTH
    var side:=forward.orthogonal()
    var main:bool=s.kind in [1,2,3,4,6,10]
    if not main and v.dot(forward)<0.:forward=-forward
    var curve:=PackedVector2Array([s.p])
    var reach:float=s.pad+3.4
    if s.kind==5 and v.y>.05:
        # Through the harbour arch between the posts, then east of the
        # moorings or round their western arm. Never under the ferry.
        curve.append(s.p+Vector2(.0,8.54))
        if v.x<-.41:
            curve.append(s.p+Vector2(-4.68,11.36))
            curve.append(s.p+Vector2(-22.64,10.74))
            curve.append(s.p+Vector2(-27.83,23.47))
            curve.append(s.p+Vector2(-27.19,39.79))
        else:
            curve.append(s.p+Vector2(2.72,18.34))
            curve.append(s.p+Vector2(4.27,40.37))
        return curve
    if main:
        curve.append(s.p+forward*(reach*.52))
        curve.append(s.p+forward*reach)
        # Bend round a walled precinct instead of running a road through it.
        if v.dot(forward)<.2:
            var j:=signf(v.dot(side)) if absf(v.dot(side))>.02 else 1.
            curve.append(s.p+forward*reach+side*reach*.861*j)
            curve.append(s.p+forward*reach*.131+side*reach*1.24*j)
            if v.dot(forward)<-.48:curve.append(s.p-forward*reach*.975+side*reach*1.12*j)
    elif absf(v.dot(side))>.87 and s.kind!=7:
        curve.append(s.p+side*signf(v.dot(side))*reach)
    else:
        curve.append(s.p+forward*reach)
    return curve

func _road(book,start:Vector2i,end:Vector2i,grade:int) -> Dictionary:
    var a:Dictionary=book.site(book.anchor(start))
    var b:Dictionary=book.site(book.anchor(end))
    var jump:Vector2=book.vector(b.cell,a.cell)
    var dir:Vector2=a.p.direction_to(b.p+jump)
    var head:=_lead(a,dir)
    var tail:=_lead(b,-dir)
    var pts:=PackedVector2Array()
    var r:RandomNumberGenerator=book.random(start,4161+grade*287)
    if start==Vector2i.UP and end==Vector2i.ZERO:
        # The towpath follows a small tributary then strikes out from the
        # plank bridge. A small variation in the book seed moves both banks.
        var bank:float=book.bridge_x()
        var side:float=signf(bank)
        pts=PackedVector2Array([a.p,a.p+SOUTH*(a.pad+2.),Vector2(-.39*side,51.) if a.kind==1 else Vector2(bank-19.*side,51.),Vector2(bank,77.),Vector2(bank,85.),Vector2(bank,107.),Vector2(bank,116.),Vector2(bank+9.*side,134.),Vector2(-4.6*side,158.),Vector2(0.,173.),jump])
    else:
        var arc:=_seek(book,a.cell,head[head.size()-1],tail[tail.size()-1]+jump,r,grade)
        pts.append_array(head)
        for i in range(1,arc.size()-1):pts.append(arc[i])
        for i in range(tail.size()-1,-1,-1):pts.append(tail[i]+jump)
    var segments:=[]
    var prev:=pts[0]
    var half:float=r.randf_range(1.08,1.45) if grade==1 else r.randf_range(1.78,2.18)
    var box:=Rect2(prev,Vector2.ZERO)
    for i in range(pts.size()-1):
        var p0:=pts[maxi(i-1,0)]
        var p1:=pts[i]
        var p2:=pts[i+1]
        var p3:=pts[mini(i+2,pts.size()-1)]
        var dist:=p1.distance_to(p2)
        var t1:=(p2-p0).normalized()*dist*.894
        var t2:=(p3-p1).normalized()*dist*.894
        var count:=maxi(2,ceili(dist/7.73))
        for j in range(1,count+1):
            var v:=float(j)/count
            var next:=p1.lerp(p2,v*v*(3.-2.*v))+v*(1.-v)*((1.-v)*t1-v*t2)
            if prev.distance_squared_to(next)<.04:continue
            var w:=half*(1.+.103*sin(segments.size()*.82))
            segments.append([prev,next,w]);prev=next
            box=box.expand(next)
    # The two passes are grade envelopes, not a per-tile moving average:
    # the exact same cut is visible on both sides of a streaming seam.
    var elevation:=PackedFloat32Array([a.h])
    for line in segments:
        var p:Vector2=line[1]
        var h:=maxf(.594,book.nearby(a.cell,p))
        if p.distance_to(a.p)<a.pad+2.:h=a.h
        # Keep both approaches within the rise available from the *deck*.
        # Otherwise the last ten metres can undo a long, gentle descent.
        if start==Vector2i.UP and end==Vector2i.ZERO:
            h=minf(h,.668+maxf(.0,absf(p.y-96.)-13.)*.243)
        if p.distance_to(jump+b.p)<b.pad+2.:h=b.h
        elevation.append(h)
    for j in range(1,elevation.size()-1):
        elevation[j]=.263*elevation[j-1]+.493*elevation[j]+.244*elevation[j+1]
    var slope:=.194 if grade==2 else .257
    for j in range(segments.size()-1,-1,-1):
        var rise:float=slope*segments[j][0].distance_to(segments[j][1])
        elevation[j]=clampf(elevation[j],elevation[j+1]-rise,elevation[j+1]+rise)
    elevation[0]=a.h
    for j in range(segments.size()):
        var e:Array=segments[j]
        var rise:float=slope*e[0].distance_to(e[1])
        elevation[j+1]=clampf(elevation[j+1],elevation[j]-rise,elevation[j]+rise)
    if start==Vector2i.UP and end==Vector2i.ZERO:
        for j in range(1,segments.size()+1):
            var n:float=absf(segments[j-1][1].y-96.)
            elevation[j]=minf(elevation[j],.669+maxf(.0,n-12.37)*.283)
    for j in range(segments.size()):
        segments[j].append(Vector2(elevation[j],elevation[j+1]))
    return {"origin":a.cell,"segments":segments,"box":box.grow(15.6),"grade":grade}

func leaving(book,q:Vector2i) -> Array:
    if _lines.has(q):return _lines[q]
    var list:=[]
    if q!=Vector2i.ZERO:
        var to:=parent(book,q)
        list.append(_road(book,q,to,2 if to==Vector2i.ZERO or book.roll(q,2928)%4 else 1))
        if book.roll(q,1941)%6==1:
            var extra:Vector2i=q+NEIGHBOURS[book.roll(q,1943)%8]
            if extra!=to and extra!=Vector2i.ZERO and parent(book,extra)!=q:
                list.append(_road(book,q,extra,1))
    if _lines.size()>210:_lines.clear()
    _lines[q]=list
    return list

# Draw a squared distance transform in a narrow strip, not a whole grid per
# road. Both sides subtract the same integer reference before the dot product.
static func _strip(marks:PackedVector4Array,step:int,shift:Vector2,a:Vector2,b:Vector2,r:float,grade:int,profile:PackedVector2Array,high:=Vector2.ZERO):
    var lo:=a.min(b)-shift
    var hi:=a.max(b)-shift
    if lo.x>64. or lo.y>64. or hi.x< -64. or hi.y< -64.:return
    var size:=96/step
    var axis:=b-a
    var inv:=1./maxf(.0001,axis.length_squared())
    var start:=maxi(0,ceili((lo.x+32.)/step))
    var stop:=mini(size,floori((hi.x+64.)/step))
    for j in range(maxi(0,ceili((lo.y+32.)/step)),mini(size,floori((hi.y+64.)/step))+1):
        var k:=j*(size+1)
        for i in range(start,stop+1):
            var delta:=Vector2(i*step-48,j*step-48)+shift-a
            var along:=clampf(delta.dot(axis)*inv,.0,1.)
            var d2:=(delta-axis*along).length_squared()
            if d2>243.35:continue
            var d:=sqrt(d2)
            var lane:=(1.-smoothstep(.14,r+1.39,d))*(1. if grade==2 else .819)
            # The same track on soil, gravel or a low, walkable stone ford.
            var fill:=maxf(.0,.93-maxf(.0,d-r)*.143)
            if high.x>0.:
                var weight:=1.-smoothstep(r*.92,15.59,d)
                var y:=lerpf(high.x,high.y,along)
                # Keep the height *continuous* around inside bends. A
                # nearest-segment switch would cut a little vertical step.
                # At a fork the two independent grade envelopes can be
                # metres apart. Give the saddle a broad common bench,
                # instead of snapping to the closest rut at the junction.
                var w:=weight/(64.+d2)
                profile[k+i]+=Vector2(y*w,w)
            if d>9.99:continue
            var old:=marks[k+i]
            # Preserve the signed side of the nearest curve. An unsigned
            # distance alone collapses paired ruts on two-metre triangles.
            var take:=lane>old.x or (old.x==.0 and fill>old.y)
            var side:=d*(1. if axis.cross(delta)>.0 else -1.) if take else old.z
            marks[k+i]=Vector4(maxf(old.x,lane),maxf(old.y,fill),side,grade*.5 if take else old.w)

func corridors(book,c:Vector2i,margin:=.0) -> Array:
    var routes:=[]
    var centre:Vector2i=book.region(c)
    for z in range(-2,3):
        for x in range(-2,3):
            var q:=centre+Vector2i(x,z)
            var first:Vector2i=book.anchor(q)
            var border:=Rect2(book.vector(c,first)-Vector2(48,48),Vector2(96,96)).grow(margin)
            if not border.grow(114.).intersects(Rect2(Vector2.ZERO,book.vector(book.anchor(parent(book,q)),first)).abs().grow(.1)) and book.roll(q,1941)%6!=1:continue
            for route:Dictionary in leaving(book,q):
                if route.box.intersects(border,true):routes.append(route)
    return routes

func nearest(book,c:Vector2i,p:Vector2,limit:float) -> Vector2:
    var to:=Vector2.INF
    var best:=limit*limit
    for route in corridors(book,c,maxf(.0,limit-18.)):
        var d:Vector2=book.vector(c,route.origin)
        for e in route.segments:
            var at:=Geometry2D.get_closest_point_to_segment(p+d,e[0],e[1])-d
            var gap:=p.distance_squared_to(at)
            if gap<best:best=gap;to=at
    return to

# Siting a roadside encounter is subordinate to its approach. Move by the
# minimum amount needed to keep the through road and clamp the terrace to
# the actual cut, not the altitude of the ridge before the road existed.
func shoulder(book,c:Vector2i,p:Vector2,pad:float) -> Vector3:
    var routes:=corridors(book,c,38.)
    var radius:=45.-pad
    var max_gap:=pad+51.
    var best:=max_gap
    var grade:=.0
    for i in range(3):
        best=max_gap
        var delta:=Vector2.ZERO
        for trail in routes:
            var shift:Vector2=book.vector(c,trail.origin)
            for edge in trail.segments:
                var point:=Geometry2D.get_closest_point_to_segment(p+shift,edge[0],edge[1])
                var dir:=p+shift-point
                if dir.length_squared()>=best*best:continue
                best=dir.length()
                delta=dir.normalized() if best>.003 else edge[0].direction_to(edge[1]).orthogonal()
                var t:float=point.distance_to(edge[0])/edge[0].distance_to(edge[1])
                grade=lerpf(edge[3].x,edge[3].y,t)
        var clear:=pad*(absf(delta.x)+absf(delta.y))+2.91
        if best>=clear or i==2:break
        var next:=(p+delta*(clear-best)).clamp(Vector2.ONE*-radius,Vector2.ONE*radius)
        if p==next:break
        p=next
    var floor_y:float=book.nearby(c,p)
    if best<max_gap:
        var rise:=.71+maxf(.0,best-pad)*.276
        floor_y=lerpf(clampf(floor_y,grade-rise,grade+rise),floor_y,smoothstep(pad+21.,max_gap,best))
    return Vector3(p.x,maxf(1.21,floor_y),p.y)

func trace(book,s:Dictionary,step:int,profile:PackedVector2Array) -> PackedVector4Array:
    var size:=1+96/step
    var marks:=PackedVector4Array();marks.resize(size*size)
    profile.resize(size*size)
    for route in corridors(book,s.cell):
        var shift:Vector2=book.vector(s.cell,route.origin)
        for edge in route.segments:_strip(marks,step,shift,edge[0],edge[1],edge[2],route.grade,profile,edge[3])
    for y in range(-1,2):
        for x in range(-1,2):
            var c:Vector2i=s.cell+Vector2i(x,y)
            if not book.shire.holding(book,c):continue
            var arc:Array=book.shire.headland(book,book.site(c),book.vector(s.cell,c))
            for i in [1,2]:_strip(marks,step,arc[0],arc[i],arc[i+1],.748,1,profile)
    if s.shafts:
        var shaft:Dictionary=s.shafts[book.roll(s.source,1092)%s.shafts.size()]
        var bend:Vector2=s.p.lerp(shaft.p,.56)+Vector2(3.7,-2.5)
        _strip(marks,step,Vector2.ZERO,s.p,bend,.64,1,profile)
        _strip(marks,step,Vector2.ZERO,bend,shaft.p,.64,1,profile)
    return marks
