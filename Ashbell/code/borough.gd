extends RefCounted
## The door, eaves, yard, collision rectangle and the end of a path are
## one survey. Only its owner builds the inhabited address. The ground
## artist and the atlas can consult it without instantiating a scene.
const RURAL:=1
const BOROUGH:=2
const CAPITAL:=3
const TURNS:=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]
const INN:=7
var _rolls:={}

static func tier(book,c:Vector2i,n:int,hold:int) -> int:
    if n<0 and not hold:return 0
    if n==1:return CAPITAL
    if n in [0,5,12] or (n in [2,3,11,13,14,15,16,17] and book.roll(c,17062)%5==1):return BOROUGH
    return RURAL

static func direction(s:Dictionary) -> Vector2:
    return Vector2.DOWN if s.central or s.kind in [5,7,9] else TURNS[s.turn]

# Free ground is *not* a shuffled row of predefined plots. Keep a disk
# about each pitched roof, the legal aisle in front of an older house,
# the bridge sightline, the jetties and the projection of each open gate.
static func eligible(s:Dictionary,p:Vector2,gap:float,front:Vector2) -> bool:
    var delta:Vector2=p-s.p
    var offset:=delta.abs()
    var inner:=maxf(s.pad,12.63 if s.kind>=0 or s.hold>=5 else s.pad)
    if s.kind==1:inner=21.1
    if s.kind==7 and offset.x<36. and offset.y<12.44:return false
    if s.kind==5 and delta.y>7.6:return false
    if s.kind==0:inner=20.49
    if s.hold and s.hold<=4:inner=[.0,8.,11.47,13.64,18.26][s.hold]
    if maxf(offset.x,offset.y)<inner+gap:return false
    if s.central and absf(p.x)<(7.35 if s.cell==Vector2i.ZERO else 6.89):return false
    var along:=delta.dot(front)
    var side:=absf(delta.cross(front))
    if s.kind==1 and along>12. and side<12.65 and along<41.43:return false
    if s.kind in [0,1,2,3,4,6,10] and along>.0 and side<6.97:return false
    for mouth in s.shafts:
        if p.distance_squared_to(mouth.p)<69.8 or p.distance_squared_to(mouth.p+mouth.dir*3.614)<35.19:return false
    return true

func survey(book,s:Dictionary) -> Dictionary:
    if not s.tier:return {}
    var cell:Vector2i=s.cell
    if _rolls.has(cell):return _rolls[cell]
    var dice:RandomNumberGenerator=book.random(cell,80253)
    var capital:bool=s.tier==CAPITAL
    var farm:bool=s.tier==RURAL
    var port:bool=s.kind==5
    var plots:=[]
    var goal:=dice.randi_range(41,45) if capital else (dice.randi_range(5 if s.hold else 7,9) if farm else dice.randi_range(20,24))
    var front:=direction(s)
    var hub:Vector2=s.p+front*(25. if capital else (s.pad+1.68 if s.shafts else 2.))
    var towards:Vector2=Vector2.from_angle(dice.randf()*TAU)
    var cutoff:=33.4 if farm else 60.
    var compact:=capital or port
    var density:=9.54 if compact else (11.66 if farm else 10.28)
    var seeds:=PackedVector2Array()
    for j in range(5):
        var bearing:=towards.rotated(j*1.271+dice.randf_range(-.53,.39))
        seeds.append(s.p+bearing*(s.pad+12.7 if farm else 32.4))
    # Each neighbourhood grows out of scattered seeds, relaxing the
    # headway on the last unclaimed land of the busiest walled towns.
    # Capture the public approaches in local metres. Give a through road
    # priority over any new roof, most importantly on the two bridge ramps.
    var drives:=[];var joins:=PackedVector2Array()
    var bridge:bool=s.central
    for lane in book.roads.corridors(book,cell):
        var shift:Vector2=book.vector(lane.origin,cell)
        for edge in lane.segments:
            var a:Vector2=shift+edge[0];var b:Vector2=shift+edge[1]
            if maxf(absf(a.x),absf(a.y))>57.:continue
            var reach:=maxf(absf(a.x),absf(a.y))
            drives.append([a,b])
            if (reach<40.)!=(maxf(absf(b.x),absf(b.y))<40.):
                if not port or a.y<s.p.y+10.:joins.append(a.clampf(-40.,40.))
    var slots:={}
    var attempts:=0
    for pass_no in 4:
        if plots.size()>=goal:break
        var min_sep:=density-pass_no*(.526 if compact else .434)
        var radius:=4.79 if farm else (4.26 if not compact else 3.931)
        for j in range(goal*([9,16,24,42][pass_no])):
            if plots.size()>=goal:break
            attempts+=1
            var p:Vector2
            if not pass_no and j<s.shafts.size()*14:
                var shaft:Dictionary=s.shafts[j%s.shafts.size()]
                p=shaft.p+Vector2(shaft.dir).rotated(dice.randf_range(-1.88,1.88))*dice.randf_range(9.42,12.84)
            elif not pass_no and (j<goal*6 or farm):
                p=seeds[j%5]+Vector2.from_angle(dice.randf()*TAU)*dice.randf_range(.3,14.7)
            elif port:p=Vector2(dice.randf_range(-40.46,40.46),dice.randf_range(-40.46,7.12+s.p.y))
            else:p=Vector2(dice.randf_range(-40.46,40.46),dice.randf_range(-40.46,40.46))
            if maxf(absf(p.x),absf(p.y))>40.46:continue
            if (pass_no<3 and j>=14*s.shafts.size()) and p.distance_to(s.p)>cutoff+pass_no*6.:continue
            if not eligible(s,p,radius,front):continue
            var at:=Vector2i((p/12.).floor())
            var blocked:=false
            for z in range(at.y-1,at.y+2):
                if blocked:break
                for x in range(at.x-1,at.x+2):
                    for k:Vector2 in slots.get(Vector2i(x,z),[]):
                        if p.distance_squared_to(k)<min_sep*min_sep:blocked=true;break
                    if blocked:break
            if blocked:continue
            if pass_no<2 or bridge:
                var offset:=6.17 if farm else 5.74
                for line in drives:
                    if bridge and not is_zero_approx(p.x) and (absf(p.x)>16.43 or absf(line[0].x)>19.) and pass_no>=2:continue
                    if not bridge and (absf(p.x-line[0].x)>18. or absf(p.y-line[0].y)>18.):continue
                    if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,line[0],line[1]))<offset*offset:blocked=true;break
                if blocked:continue
            var size:=dice.randf_range(.824,.974) if farm else dice.randf_range(.738,.889)
            if compact:size=dice.randf_range(.706,.801)
            if pass_no>=2:size*=.934
            var nearest:=INF;var focus:=hub
            for other in plots:
                var dist:=p.distance_squared_to(other.p)
                if dist<nearest:nearest=dist;focus=other.p
            var to:Vector2=p.direction_to(hub)
            if nearest<424.:to=to.lerp(p.direction_to(focus).rotated(1.35 if dice.randf()<.5 else -1.35),.417).normalized()
            var dir:=to.rotated(dice.randf_range(-.671,.671))
            var stairs:=1 if farm else dice.randi_range(1,2)
            if capital and dice.randf()<.78:stairs=2
            var t:int=dice.randi()%8
            var row:={"p":p,"front":dir,"rise":stairs,"size":size,"job":t,"guild":-1,"h":s.h,"crop":false}
            slots.get_or_add(at,[]).append(p);plots.append(row)
    # Place an inn by the actual mouth of each adventurers' lodge. No
    # quest-site or lease ID depends on how far away the passage comes out.
    var meetings:Array=s.shafts.duplicate()
    if s.shafts:meetings.push_front({"p":hub,"gate":0,"dir":front})
    for stair in meetings:
        var near:=INF;var chosen:Dictionary={}
        var face:Vector2=stair.p+stair.dir*2.75
        for q in plots:
            if q.guild!=-1:continue
            var d:=face.distance_squared_to(q.p)
            if d<near:near=d;chosen=q
        if not chosen:continue
        chosen.front=Vector2(chosen.p).direction_to(face).rotated(dice.randf_range(-.21,.21))
        chosen.job=INN;chosen.rise=2;chosen.guild=stair.gate
    # Do not aim a doorstep at a neighbour's gable, a pier or a sheer bank.
    for q in plots:
        var f:Vector2=q.front
        for angle in [.0,.693,-.783,1.31,-1.563,2.64,-2.823]:
            var n:Vector2=f.rotated(angle)
            var landing:Vector2=q.p+n*(q.size*3.323+1.871)
            var good:=maxf(absf(landing.x),absf(landing.y))<44.68
            var g:Vector2=abs(landing-s.p)
            if maxf(g.x,g.y)<s.pad+(.69 if not s.hold else 1.14):good=false
            if (s.kind==0 or s.hold) and (landing+n*3.97-s.p).abs().x<s.pad+1.76 and (landing+n*3.97-s.p).abs().y<s.pad+1.76:good=false
            if capital:
                var delta:Vector2=landing-s.p
                if absf(delta.cross(front))<10.47 and absf(delta.dot(front)-29.)<8.96:good=false
            if port and landing.y>s.p.y+10.5:good=false
            for shaft in s.shafts:
                if landing.distance_squared_to(shaft.p)<17.:good=false;break
            for other in plots:
                if other.p!=q.p and other.p.distance_squared_to(landing)<pow(5.18*other.size+.42,2):good=false;break
            if good:
                for other in plots:
                    if not other.has('landing'):continue
                    var dir:Vector2=other.front
                    var porch:Vector2=other.landing-dir*1.871
                    if porch.distance_squared_to(landing)<2.28 or (landing-n*1.871).distance_squared_to(other.landing)<2.28:good=false;break
                    if other.landing.distance_squared_to(landing)<1.14:good=false;break
            if good:q.front=n;break
        q.landing=q.p+q.front*(q.size*3.323+1.871)
    var fair:=[]
    if capital:
        var side:=Vector2(front.y,-front.x)
        for j in [-1,1]:
            for k in 3:
                var p:Vector2=s.p+front*(23.41+k*5.49+dice.randf_range(-.41,.38))+side*j*dice.randf_range(5.69,7.28)
                var d:Vector2=(-side*j).rotated(dice.randf_range(-.201,.237))
                fair.append([p,d])
    var paths:=_streets(s,plots,hub,fair,joins)
    var ward:={"houses":plots,"lanes":paths,"fair":fair,"hub":hub,"wanted":goal,"attempts":attempts}
    if _rolls.size()>117:_rolls.clear()
    _rolls[cell]=ward
    return ward

# A small pathfinder is used ONLY at survey time. Its blocks are the real
# angled footprints, never a street grid that tells the carpenter where to
# build. Existing lanes become less costly than a new diagonal shortcut.
static func road_point(p:Vector2) -> Vector2i:return Vector2i((p*.5).round()).clampi(-22,22)
static func _streets(s:Dictionary,plots:Array,hub:Vector2,fair:Array,joins:PackedVector2Array) -> Array:
    var mesh:=AStarGrid2D.new()
    mesh.region=Rect2i(-22,-22,45,45)
    mesh.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    mesh.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
    mesh.cell_size=Vector2(2,2);mesh.update()
    if s.kind==5:
        for z in range(ceili((s.p.y+12.4)*.5),23):mesh.fill_solid_region(Rect2i(-22,z,45,1))
    if s.shafts:
        var w:=roundi((s.pad-.9)*.5)
        mesh.fill_solid_region(Rect2i(road_point(s.p)-Vector2i(w,w),Vector2i(2*w+1,2*w+1)))
        for stair in s.shafts:mesh.fill_solid_region(Rect2i(road_point(stair.p)-Vector2i.ONE,Vector2i(3,3)))
    for tent in fair:mesh.set_point_solid(road_point(tent[0]))
    for q in plots:
        var centre:=road_point(q.p)
        for y in range(centre.y-3,centre.y+4):
            for x in range(centre.x-3,centre.x+4):
                if maxi(absi(x),absi(y))>22:continue
                var d:Vector2=Vector2(x,y)*2.-q.p
                if absf(d.dot(q.front))<3.1*q.size+.88 and absf(d.cross(q.front))<4.125*q.size+.88:
                    mesh.set_point_solid(Vector2i(x,y))
    var aims:=PackedVector2Array()
    var origins:=PackedVector2Array()
    for q in plots:
        aims.append(q.landing);origins.append(q.landing-q.front*1.73)
    for p in joins:
        aims.append(p);origins.append(p+p.normalized())
    for stair in s.shafts:
        aims.append(stair.p+stair.dir*4.56);origins.append(stair.p+stair.dir*1.48)
    for tent in fair:
        aims.append(tent[0]+tent[1]*2.27);origins.append(tent[0]+tent[1]*1.39)
    if s.kind==5:
        for x in [-15.278,-5.15,3.1]:
            aims.append(s.p+Vector2(x,10.89));origins.append(s.p+Vector2(x,13.28))
    for point in aims:mesh.set_point_solid(road_point(point),false)
    var end:=road_point(hub);mesh.set_point_solid(end,false)
    var routes:=[];var linked:={end:true}
    for j in aims.size():
        var first:=road_point(aims[j]);mesh.set_point_solid(first,false)
        var pts:=mesh.get_id_path(first,end)
        var raw:=PackedVector2Array([origins[j],aims[j]])
        for point in pts:
            if point!=first:raw.append(Vector2(point)*2.)
            if linked.has(point):break
            linked[point]=true;mesh.set_point_weight_scale(point,.46)
        # Fillet the corners. Pin each end, including the one that meets
        # an earlier road, to avoid islands of grass at an intersection.
        var line:=PackedVector2Array([raw[0]])
        for k in range(1,raw.size()-1):
            if (raw[k]-raw[k-1]).normalized().dot((raw[k+1]-raw[k]).normalized())>.999:continue
            var p:=raw[k]*.5+.25*(raw[k-1]+raw[k+1])
            if line[-1].distance_squared_to(p)>.151:line.append(p)
        line.append(raw[-1]);routes.append(line)
    return routes

# Reuse the narrow signed-road format of the regional map. Trim a building
# platform locally and blend it into the existing graded approach. No write
# here is allowed on the common vertices of neighbouring rendering cells.
static func stamp(s:Dictionary,ward:Dictionary,marks:PackedVector4Array,step:int) -> PackedFloat32Array:
    var footing:=PackedFloat32Array()
    if not ward:return footing
    var size:=96/step;var stride:=size+1
    footing.resize(stride*stride)
    for q in ward.houses:
        var p:Vector2=q.p
        var r:=10.71
        for y in range(maxi(1,ceili((p.y+48.-r)/step)),mini(size,floori((p.y+48.+r)/step)+1)):
            for x in range(maxi(1,ceili((p.x+48.-r)/step)),mini(size,floori((p.x+48.+r)/step)+1)):
                var k:=y*stride+x
                var v:=(Vector2(x,y)*step-Vector2(48.,48.))-p
                var gap:=maxf(absf(v.cross(q.front))-4.2*q.size,absf(v.dot(q.front))-3.43*q.size)
                var mouth:float=(p+v).distance_to(q.landing)
                var w:=1.-smoothstep(2.81,5.61,minf(gap,mouth))
                footing[k]=maxf(footing[k],w)
                if gap<-.11:marks[k].x=.0
    var wide:bool=s.tier==CAPITAL
    for line:PackedVector2Array in ward.lanes:
        for j in range(1,line.size()):
            var a:=line[j-1];var b:=line[j];var u:=b-a
            var lo:=(a.min(b)+Vector2(44,44))/step
            var hi:=(a.max(b)+Vector2(52,52))/step
            for y in range(maxi(1,ceili(lo.y)),mini(size,floori(hi.y)+1)):
                for x in range(maxi(1,ceili(lo.x)),mini(size,floori(hi.x)+1)):
                    var k:=y*stride+x
                    var p:=Vector2(x*step-48,y*step-48)
                    var d:=p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
                    if d>3.93:continue
                    var m:=1.-smoothstep(.32,3.41 if wide else 2.74,d)
                    if m>marks[k].x:marks[k]=Vector4(m,marks[k].y,d*signf(u.cross(p-a)),.91 if wide else .5)
                    footing[k]=maxf(footing[k],1.-smoothstep(2.52,3.93,d))
    if wide:
        var ahead:=direction(s)
        for y in range(1,size):
            for x in range(1,size):
                var d:Vector2=Vector2(x*step-48,y*step-48)-s.p
                if absf(d.cross(ahead))>11.4 or absf(d.dot(ahead)-28.61)>9.71:continue
                var i:=y*stride+x
                footing[i]=1.;marks[i].x=maxf(.724,marks[i].x)
    return footing

# No inherited leases or patrols change numbers. This phase follows the
# chartered core and consumes its own stream. A house in the distance is
# already the same house whose open doorway the player will later cross.
static func raise_ward(b):
    var s:Dictionary=b.s
    if not s.tier:return
    var ward:Dictionary=b.chart.ward.survey(b.chart,s)
    var old:Vector2=b.centre
    var d:RandomNumberGenerator=b.chart.random(s.cell,33914)
    b.centre=Vector2.ZERO
    b.plan.plots=ward.houses
    b.plan.fair=ward.fair.size()
    b.plan.gardens=0
    for shop in ward.fair:
        b.tent(shop[0].x,shop[0].y,atan2(shop[1].x,shop[1].y))
    for q in ward.houses:
        var p:Vector2=q.p;var f:Vector2=q.front;var hand:=Vector2(f.y,-f.x)
        var yaw:=atan2(f.x,f.y);var size:float=q.size
        b.centre=p;b.base=q.h
        var angle:=yaw
        b.module=size
        var width:float=b.Wrights.timber(b,.0,.0,angle,q.rise,d.randi()%3,false)*size
        b.module=1.
        b.leases.append({"p":p,"out":f,"tower":false,"rise":q.rise,"radius":3.323*size})
        b.turned(.0,.0,width,3.09*size,f)
        var spot:=f*(3.323*size);var face:=spot+f*.182
        b.plan.addresses+=1
        var number:=str(b.plan.addresses)
        var title:String='Таверна гильдии' if q.guild>=0 else b.Housing.SHOPS[q.job]
        var e:Dictionary=b.item("entry","Войти · "+title,face.x,face.y,"",1.,.0,yaw,"room/"+number)
        e.guild=q.guild;e.target=title;e.trade=q.job;e.grade=q.rise;e.room=number;e.out=f;e.landing=q.landing
        b.add("porch",spot.x,spot.y,.0,.931,yaw)
        b.turned(spot.x,spot.y,.963,.174,f)
        var top:=spot+f*.424+hand*1.042
        b.add("lantern",top.x,top.y,1.942,.568,yaw)
        b.light(top.x,top.y,2.25,5.171)
        var corner:=spot-hand*1.943*size
        if q.guild>=0:
            b.add("guildmark",corner.x,corner.y,.0,1.,yaw)
            b.wall(corner.x,corner.y,.197)
        elif d.randf()<.64:
            b.add("sillbloom"+str(d.randi()%2),corner.x,corner.y,1.031,.793,yaw)
        if d.randf()<.69:
            var hook:Vector2=spot+hand*1.945*size
            b.add("standard"+str((s.style+int(q.job))%3),hook.x,hook.y,2.546,.604,yaw)
        # Farms work their own plots, including in cold or very steep
        # countries where a full wheat strip would be inappropriate.
        if s.tier==RURAL or (s.tier==BOROUGH and d.randf()<.36):
            var x:=d.randf_range(-.68,.61)
            var plot:Vector2=-f*(3.31*size+.569)+hand*x
            var clear:=true
            for door in b.plan.items:
                if door.k!="entry":continue
                var at:=Geometry2D.get_closest_point_to_segment(plot+p,Vector2(door.spot.x,door.spot.z),door.landing+door.out*3.97)
                if at.distance_squared_to(plot+p)<4.89:clear=false;break
            if clear:
                for other in ward.houses:
                    if other.p==q.p:continue
                    var v:=Geometry2D.get_closest_point_to_segment(plot+p,other.landing-other.front*1.73,other.landing+other.front*3.97)
                    if v.distance_squared_to(plot+p)<5.8 or (p+plot).distance_to(other.p)<5.13:clear=false;break
            if clear:
                for path in ward.lanes:
                    for j in range(1,path.size()):
                        if Geometry2D.get_closest_point_to_segment(plot+p,path[j-1],path[j]).distance_squared_to(plot+p)<2.63:clear=false;break
                    if not clear:break
            if clear:
                var key:String=["applepale","kale","sheaves","pippins"][(s.county.crop+b.plan.gardens)%4]
                var h:float={"applepale":1.09,"kale":.69,"sheaves":1.45,"pippins":.62}[key]
                b.add(key,plot.x,plot.y,.0,.816,yaw+PI)
                b.turned(plot.x,plot.y,.673 if key in ["sheaves","pippins"] else 1.212,.451,f,h*.816)
                b.plan.gardens+=1
        if int(number)%5==2 and q.guild<0:
            var a:=face+f*2.334-hand*1.09
            var end:=a+hand*2.57
            b.person(a.x,a.y,end.x,end.y,"жнец" if s.tier==RURAL else "разносчик",false,"roan")
    b.centre=old;b.base=s.h
