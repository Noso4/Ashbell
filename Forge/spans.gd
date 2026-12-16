extends SceneTree
## Geometry and address invariants, independent of a player's save or any
## prescribed order of generation. Run with Godot 4.4.1 from the Ashbell root.
const Chart=preload('res://code/strata.gd')
const Architect=preload('res://code/architect.gd')
const KEYS:=['Равенна','Иней','墨松','-6402','0','вереск','1010101001010','🌗']
const DISTRICTS:=[Vector2i.ZERO,Vector2i.UP,Vector2i(-1,-1),Vector2i(35642192,-29842813)]
const ACCOUNTS:=[1,2,3,4,5,6,10]
var checks:=0
var errors:=0
var graph_hashes:={}
var climates:={}
var towers:={}
var links:=0
var seams:=0
var knot_error:=.0
var depths:={}
var coverage:={}
var rooms:=0
var chart

func expect(ok:bool,key:String):
    checks+=1
    if not ok:
        errors+=1
        if errors<16:print('FAIL ',key)

func _init():run.call_deferred()
func run():
    seed(179)
    var t:=Time.get_ticks_msec()
    for word in KEYS:
        chart=Chart.new(word)
        expect(chart.kind(Vector2i.ZERO)==0 and chart.kind(Vector2i.UP)==Chart.WILD and chart.kind(Chart.NORTH)==chart.skyline(),'skyline '+word)
        for district in DISTRICTS:district_plan(district)
        for here in [Vector2i.ZERO,Vector2i(-1,-1),Vector2i(0,1),Vector2i(-143140207,177442308)]:
            borders(here)
    expect(climates.size()==10 and coverage.size()==18,'landscapes and attractions')
    expect(towers.size()>=27,'distinct keeps')
    expect(depths.size()>=9 and graph_hashes.size()>171,'not one repeated dungeon')
    print('Different plans: ',graph_hashes.size(),'; rooms: ',rooms,'; depths: ',depths.size(),'; keeps: ',towers.size())
    print('Walkable spans checked: ',links)
    print(seams,' shared vertices; peak height difference ',knot_error,' m; ',Time.get_ticks_msec()-t,' ms')
    print('SPANS: ',checks-errors,' / ',checks,'  errors: ',errors)
    quit(1 if errors else 0)

func district_plan(district:Vector2i):
    var variety:=[]
    var ids:={}
    var unique:=true
    for j in range(4):
        for i in range(4):
            var q:=district*4+Vector2i(i,j)
            var c:Vector2i=chart.anchor(q)
            var site:Dictionary=chart.site(c)
            var title:String=site.title+' '+site.id
            expect(Chart.parse(site.id)==c and Chart.region(c)==q and site.source==q and Chart.offset(Chart.vector(c,district*12))==c-district*12,'address '+title)
            coverage[site.kind]=true;climates[site.bio]=true;variety.append(site.kind)
            var lot:=Architect.new(chart,site).build()
            var duplicate:=Architect.new(chart,chart.site(c)).build()
            expect(lot.parts==duplicate.parts and lot.walls==duplicate.walls and lot.people==duplicate.people and lot.foes==duplicate.foes and lot.items==duplicate.items,'repeat '+title)
            if site.kind==1:towers[hash(lot.parts.donjon)]=true
            var layers:=[lot]
            if Architect.PLACES.has(site.kind):
                var inside:=Architect.new(chart,site,true).build()
                layers.append(inside)
                expect(inside.items[0].k=='escape' and lot.items.any(func(e):return e.k=='entry') and inside.rooms.size()>0,'round trip '+title)
                var start:Vector2=lot.items.filter(func(e):return e.k=="entry")[0].landing
                expect(clear(lot,start,start) and clear(inside,inside.landing,inside.landing),'free door landing '+title)
                if site.kind in ACCOUNTS and site.kind!=5:maze(site,inside)
                elif site.kind==5:
                    expect(lot.items.any(func(e):return e.k=='verse'),'pier account '+title)
                    var field:Dictionary=chart.terrain(site)
                    var afloat:=true
                    for x in [-10.22,-8.57,-6.94]:
                        for z in [20.04,24.08,28.06]:
                            if Chart.sample(field,site.p+Vector2(x,z))> -1.01:afloat=false
                    expect(afloat,'water below ferry '+title)
            for row in layers:
                for item in row.people+row.foes+row.items+row.wicks:
                    if ids.has(item.id) or item.book!=row.id:unique=false
                    ids[item.id]=true
    variety.sort()
    expect(ACCOUNTS.all(func(k):return k in variety),'landscape coverage '+str(district))
    expect(unique,'unique surface and interior ids '+str(district))

func clear(lot:Dictionary,a:Vector2,b:Vector2) -> bool:
    # Nearest point on an axis-aligned span. Rectangle vs square or
    # circle vs circle depending on the same fourth coordinate as land.
    var lo:=a.min(b)
    var hi:=a.max(b)
    for obstacle:Vector4 in lot.walls:
        var p:=Vector2(obstacle.x,obstacle.y)
        if a==b and lot.axes.has(obstacle):
            var h:Vector4=lot.axes[obstacle]
            var out:=Vector2(h.x,h.y)
            var d:=Vector2(absf(out.cross(a-p))-h.z,absf(out.dot(a-p))-h.w)
            if d.max(Vector2.ZERO).length()<.31:return false
            continue
        var delta:Vector2=abs(p-p.clamp(lo,hi))
        if obstacle.w>0.:
            if delta.x<obstacle.z+.31 and delta.y<obstacle.w+.31:return false
        elif delta.length_squared()<(obstacle.z+.31)*(obstacle.z+.31):return false
    return true

func maze(site:Dictionary,hall:Dictionary):
    var again:=Architect.new(chart,site,true).build()
    var graph:Dictionary=hall.links
    expect(again.links==graph and again.goal==hall.goal and again.items==hall.items and again.parts==hall.parts,'repeat dungeon '+site.id)
    var stairs:bool=hall.exits.size()==site.shafts.size()+1 and hall.exits.size()>=3
    var ids:={}
    for stair in hall.exits:
        var dest:Vector2=Vector2(stair.spot.x,stair.spot.z)+stair.out*1.86
        if ids.has(stair.cell) or not graph.has(stair.cell) or not clear(hall,dest,Vector2(stair.cell)*12.):stairs=false
        ids[stair.cell]=true
    expect(stairs,'distinct reachable exits '+site.title)
    expect(Architect.Crypt.branches(graph)>=6,'real intersections '+site.title)
    graph_hashes[hash(graph)]=true
    rooms+=graph.size();depths[hall.depth]=true
    var reciprocal:=true
    var physical:=clear(hall,hall.landing,Vector2.ZERO)
    var frontier:=[Vector2i.ZERO]
    var path:={Vector2i.ZERO:0}
    var far:=0
    while frontier:
        var a:Vector2i=frontier.pop_front()
        far=maxi(far,path[a])
        for i in range(4):
            if not graph[a]&(1<<i):continue
            var b:Vector2i=a+Chart.CARDINAL[i]
            if i in [1,2]:
                links+=1
                if not clear(hall,Vector2(a)*12.,Vector2(b)*12.):physical=false
            if not graph.has(b) or not graph[b]&(1<<posmod(i+2,4)):
                reciprocal=false;continue
            if not path.has(b):path[b]=1+path[a];frontier.append(b)
    expect(physical,'clear centre-to-centre passages '+site.title)
    expect(reciprocal and path.size()==graph.size() and graph.size()>=21 and graph.size()<=49,'connected dungeon '+site.id)
    expect(far==hall.depth and far==path[hall.goal] and hall.items.any(func(e):return e.k=='verse' and e.spot.distance_to(Vector3(hall.goal.x*12.,.0,hall.goal.y*12.))<3.),'farthest account '+site.id)

func borders(at:Vector2i):
    var center:Dictionary=chart.terrain(chart.site(at))
    var same:Dictionary=chart.terrain(chart.site(at))
    expect(center.v==same.v and center.ink==same.ink and center.hue==same.hue,'repeat relief '+str(at))
    var accurate:=true
    for i in range(360):
        var k:=randi_range(0,47)+49*randi_range(0,47)
        var tri:PackedVector3Array=PackedVector3Array([center.v[k],center.v[k+(1 if i%2 else 49)],center.v[k+50]])
        var p:=tri[0]*.22+tri[1]*.41+tri[2]*.37
        if absf(Chart.sample(center,Vector2(p.x,p.z))-p.y)>.00022:accurate=false
    expect(accurate,'barycentric collision '+str(at))
    for i in range(4):
        var delta:Vector2i=Chart.CARDINAL[i]
        var neighbour:Dictionary=chart.terrain(chart.site(at+delta))
        var ok:=true;var pigments:=true;var passable:=true
        for j in range(49):
            var a:int=[j,48+49*j,2352+j,49*j][i]
            var b:int=[2352+j,49*j,j,48+49*j][i]
            # There need not be a route on every edge. Where one crosses,
            # both map and gait must find a continuous dry bed under it.
            if center.ink[a].x>.43 and center.v[a].y<.11:passable=false
            var err:=absf(center.v[a].y-neighbour.v[b].y)
            knot_error=maxf(err,knot_error);seams+=1
            if err>.00012:ok=false
            if center.paving[a]!=neighbour.paving[b]:pigments=false
            if center.eco[a].distance_to(neighbour.eco[b])>.00012 or center.hue[a].distance_to(neighbour.hue[b])>.00012 or center.ink[a].distance_to(neighbour.ink[b])>.00012:pigments=false
        expect(ok,'crack '+str(at)+' '+str(delta))
        expect(pigments,'paint mismatch '+str(at)+' '+str(delta))
        expect(passable,'dry pass '+str(at)+' '+str(delta))
