extends RefCounted
## Dress a plan only after the carpenter has chosen BOTH sides of the doors.
## Door and person identifiers must not depend on a garden, a warm hearth or
## a drying shirt. Everything rotates with Byways.bearing, including rails.
var b
var r:RandomNumberGenerator
var lane:=.0
var lines:=0

func _init(builder):
    b=builder
    r=b.chart.random(b.s.cell,29417)
    lane=3.11 if b.s.kind==0 else 2.21

# Closest squared gap from a point to a proposed rectangular bed.
static func gap(p:Vector2,mid:Vector2,extent:Vector2) -> float:
    return ((p-mid).abs()-extent).max(Vector2.ZERO).length_squared()

func _available(p:Vector2,h:Vector2) -> bool:
    if absf(p.x)<lane+h.x or p.abs().x+h.x>b.s.pad-.46 or absf(p.y)+h.y>b.s.pad-.46:return false
    var q:Vector2=p+b.centre
    for wall:Vector4 in b.plan.walls:
        var pt:=Vector2(wall.x,wall.y)
        if wall.w<=.0:
            if gap(pt,q,h)<pow(wall.z+.513,2):return false
        else:
            var d:Vector2=abs(pt-q)-h-Vector2(wall.z,wall.w)
            if maxf(d.x,d.y)<.51:return false
    for load in b.freight:
        if gap(Vector2(load.spot.x,load.spot.z),q,h)<pow(load.width*.56+.631,2):return false
    for e in b.plan.items:
        var item:=Vector2(e.spot.x,e.spot.z)
        if e.k!='entry':
            if gap(item,q,h)<1.243:return false
            continue
        # Keep an aisle from the threshold to the public side of the yard,
        # not just the spot where a loaded save places the player's feet.
        var end:Vector2=e.landing+e.out*3.97
        var strip:Vector2=abs(end-item)*.5
        if gap((item+end)*.5,q,h+strip)<1.819:return false
    for npc in b.plan.people:
        var a:Vector2=npc.route[0];var z:Vector2=npc.route.back()
        if gap((a+z)*.5,q,h+(a-z).abs()*.5)<1.07:return false
    if b.plan.has('fold') and gap(b.plan.fold,q,h)<18.1:return false
    return true

func _fronts():
    var red:=r.randi()%2
    for k in range(7):
        for tr:Transform3D in b.plan.parts.get('crown'+str(k),[]):
            var house:Vector3=tr.origin
            var size:Vector3=tr.basis.get_scale()
            var yaw:=atan2(tr.basis.z.x,tr.basis.z.z)
            var y:float=(.848 if k in [1,3,5] else 1.121)*size.y
            for s in [1,-1]:
                var used:=false
                for i in [-1,1]:
                    if i==1 and s==1 and r.randf()>.29:continue
                    if (used or s<0) and r.randf()<.58:continue
                    var p:Vector3=house+tr.basis*Vector3(2.668*i,0.,3.287*s)
                    b.add('sillbloom'+str(red),p.x-b.centre.x,p.z-b.centre.y,y,r.randf_range(.812,1.02),yaw+(.0 if s>0 else PI))
                    used=true
                if r.randf()<.49:
                    var p:Vector3=house+tr.basis*Vector3(4.274*s,.0,.0)
                    b.add('sillbloom'+str(1-red),p.x-b.centre.x,p.z-b.centre.y,.891*size.y,.79,yaw+s*PI*.5)
            if r.randf()<.63:red=1-red
    # Smoke starts at one of the two actual pots, also with a stretched
    # chimney and a side gable. Some flues have deliberately gone cold.
    var used:=false
    for tr:Transform3D in b.plan.parts.get('flue',[]):
        if used and r.randf()<.547:continue
        var p:Vector3=tr*Vector3(.232 if r.randi()%2 else -.232,3.394,.0)
        b.add('woodsmoke',p.x-b.centre.x,p.z-b.centre.y,p.y-b.base,r.randf_range(.73,1.076))
        used=true

func _bed(p:Vector2,out:Vector2,key:String,size:float,drying:=false) -> bool:
    var fruit:=key=='pippins'
    var wide:=size*(.784 if fruit else 1.475)
    var deep:=size*(.427 if fruit else (.668 if drying else .527))
    var h:=Vector2(wide,deep) if absf(out.y)>.5 else Vector2(deep,wide)
    if not _available(p,h):return false
    var yaw:=atan2(out.x,out.y)
    b.add(key,p.x,p.y,.0,size,yaw)
    if drying:
        var q:=p-out*size*.442
        b.add('madder',q.x,q.y,.0,size,yaw);lines+=1
    var high:=.668 if fruit else (2.516 if drying else (1.038 if key=='applepale' else .621))
    b.rail(p.x,p.y,h.x,h.y,size*high)
    # A few stems creep from the cracks between the garden and the street.
    var side:=Vector2(out.y,-out.x)
    var weed:='bloom'+str(r.randi()%5)
    for j in range(1 if fruit else 5):
        var q:Vector2=p+side*wide*r.randf_range(-.97,.98)+out*(deep+r.randf_range(.06,.21))
        b.add(weed,q.x,q.y,-.046,r.randf_range(.176,.431),r.randf()*TAU)
    return true

func _wards():
    var edge:float=b.s.pad-1.12
    var hand:=1 if r.randi()%2 else -1
    for j in range(23):
        var x:float=hand*(lane+1.57+r.randf_range(.0,2.019))
        if j%3==1:hand=-hand
        var z:float=(-edge if j<15 else edge)+(.0 if j%3==0 else r.randf_range(-1.376,1.132))
        if not _available(Vector2(x,z),Vector2(.568,.41)):continue
        var size:=r.randf_range(.74,1.21)
        b.add('rowanward',x,z,.0,size,(.0 if z<0. else PI)+r.randf_range(-.31,.31))
        b.wall(x,z,.161*size)
        b.add('votive',x-.191,z+.26,.0,.73)
        return

func _lindens():
    if b.s.kind==0 and b.s.layout in [1,5,6]:return
    if b.s.kind!=0 and not b.s.hold:return
    var grave:bool=b.s.hold>=5
    var margin:float=b.s.pad-1.13
    for hand in [-1,1]:
        var ranked:=(r.randi()%2)*2-1
        var planted:=0
        for j in range(23):
            var distance:float=margin-r.randf_range(.0,1.68)
            var flank:float=r.randf_range(lane+2.17,margin)
            var p:=Vector2(flank*hand,distance*ranked) if j<12 else Vector2(distance*hand,flank*ranked)
            if j%3==1:ranked=-ranked
            if not _available(p,Vector2(1.22,1.22)):continue
            var id:=12 if grave else (9 if r.randi()%3 else 10)
            var scale:=r.randf_range(.533,.827) if id==10 else r.randf_range(.601,1.024)
            var tint:int=4 if grave else ([1,8,11][r.randi()%3] if id==9 else [10,8,3][r.randi()%3])
            b.plan.stands.append([id,b.at(p.x,p.y,-.12),scale,tint,r.randf()*TAU])
            b.wall(p.x,p.y,scale*{9:.284,10:.415,12:.487}[id])
            planted+=1
            if planted>=1 and not grave or planted==2:break

func dress():
    if b.s.hold>=5:
        _wards();_lindens()
        return
    _fronts()
    if b.s.kind==0 or r.randf()<.53:_wards()
    var market:bool=b.s.kind in [0,12] and b.s.layout!=5
    # Corners around a stall, then the gardens around a house. A long
    # building can get two adjacent beds or an L-shaped return instead.
    for tr:Transform3D in b.plan.parts.get('awning'+str(b.dress%2),[]):
        var out:=Vector2(tr.basis.z.x,tr.basis.z.z)
        var side:=Vector2(out.y,-out.x)
        var start:=Vector2(tr.origin.x,tr.origin.z)-Vector2(b.centre)
        for k in [-1,1]:
            for i in range(3):
                var pt:Vector2=start+side*k*(2.92+.474*i)+out*(1.283-.64*i)
                if _bed(pt,out,'pippins',.892):break
    for lease in b.leases:
        if lease.tower:continue
        var base:Vector2=lease.p
        var face:Vector2=lease.out
        var side:=Vector2(face.y,-face.x)
        var stock:='applepale' if market or r.randf()<.583 else 'kale'
        var limit:=r.randi_range(2,3)
        var placed:=0
        for j in range(21):
            var out:Vector2=[face,side,-side,-face][(j/4)%4]
            var along:=Vector2(out.y,-out.x)
            var width:=r.randf_range(.773,1.033)
            var d:float=lease.radius+1.34 if j%16<4 or j%16>=12 else 5.46
            var shift:float=(1 if j%2==0 else -1)*(2.698 if j%4<2 else .57)
            var p:=base+out*(d+(.0 if j<16 else 2.711))+along*shift
            var dye:bool=lines==0 and j>=4 and r.randf()<.62
            if not _bed(p,out,'kale' if dye else stock,width,dye):continue
            placed+=1
            if placed>=limit:break
            if _bed(p+along*width*3.876,out,stock,width):placed+=1
            if placed>=limit:break
    # Frame the entrances rather than robbing the public green of its
    # width. The middle and both approaches to every door stay walkable.
    if b.s.kind==0 or b.s.hold==4:
        for side in [-1,1]:
            for end in [-1,1]:
                for j in range(12):
                    var p:=Vector2(side*(4.21+.67*(j%4)),end*(16.79-1.73*(j/4)))
                    var out:=Vector2(-side,.0)
                    if _bed(p,out,'applepale' if market or end<0 else 'kale',r.randf_range(.832,1.047)):break
    _lindens()
