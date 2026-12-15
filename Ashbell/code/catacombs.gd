extends RefCounted
## Boundaries, arches, the surveyed map and the side stairs all read the same
## reciprocal bit masks. Pick the heart only AFTER punching the shortcuts.
const Chart=preload("res://code/strata.gd")
const STEPS=Chart.CARDINAL
const SIDES:=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
const NAMES:=["Главный подъём","Соляная лестница","Выход у скалы","Тропа угольщиков","Заросший лаз"]

static func _join(graph:Dictionary,p:Vector2i,j:int):
    var q:Vector2i=p+STEPS[j]
    graph[p]|=1<<j
    graph[q]|=1<<((j+2)%4)

static func branches(graph:Dictionary) -> int:
    var count:=0
    for mask in graph.values():
        if mask in [7,11,13,14,15]:count+=1
    return count

static func carve(b,w:int,h:int,first:Vector2i) -> Dictionary:
    var stack:=[first]
    var graph:Dictionary={first:0}
    # Shear off stepped corners and hollow out an interior rock shaft.
    # DFS visits only the connected component containing the main door.
    var shear:=[]
    var fissure:=Vector2i(-1,-1)
    for i in range(4):shear.append(b.dice(3))
    if w*h<=30:
        for i in range(4):shear[i]=mini(shear[i],1)
    if w>5 and h>5 and b.dice(4):fissure=Vector2i(2+b.dice(w-4),2+b.dice(h-4))
    while stack:
        var c:Vector2i=stack.back()
        var choices:=[]
        for j in range(4):
            var n:Vector2i=c+STEPS[j]
            if n.x<0 or n.y<0 or n.x>=w or n.y>=h or graph.has(n):continue
            if n==fissure:continue
            if n.x+n.y<shear[0] or w-1-n.x+n.y<shear[1]:continue
            if n.x+h-1-n.y<shear[2] or w+h-2-n.x-n.y<shear[3]:continue
            choices.append(j)
        if not choices:stack.pop_back();continue
        var pick:int=b.one(choices)
        var visit:Vector2i=c+STEPS[pick]
        graph[visit]=0;_join(graph,c,pick);stack.append(visit)
    var spare:=[]
    for c:Vector2i in graph:
        for j in [0,1]:
            if graph[c]&(1<<j) or not graph.has(c+STEPS[j]):continue
            spare.append([c,j])
    var quota:=maxi(5,roundi(spare.size()*b.r.randf_range(.251,.542)))
    var opened:=0
    while spare and (opened<quota or branches(graph)<6):
        var item:Array=spare.pop_at(b.dice(spare.size()))
        _join(graph,item[0],item[1]);opened+=1
    return graph

# Maximise distance from the already allotted landings. Prefer an actual
# outer edge over a niche, never put the bypass on the final reliquary.
static func stairs(b,graph:Dictionary,dist:Dictionary,start:Vector2i,goal:Vector2i) -> Dictionary:
    var result:Dictionary={}
    for row in b.s.shafts:
        var top:=-INF
        var choice:=start
        var direction:=0
        for c:Vector2i in graph:
            if c==goal or c==start or result.has(c):continue
            var spread:float=Vector2(c-start).length_squared()
            for p in result:spread=minf(spread,Vector2(c-p).length_squared())
            for j in range(4):
                if graph.has(c+STEPS[j]):continue
                var score:float=spread+.17*dist[c]+.52*SIDES[j].dot(-row.dir)
                if score>top:top=score;choice=c;direction=j
        result[choice]=[direction,row.gate]
    return result

# A common stone stair below every threshold. The doorway lives on the
# upper landing. Physics, NPC feet, props and the camera use the same
# risers as the mesh. There is no elevator or use-key teleport.
const RISE:=.148
const TREAD:=.342
const COUNT:=11
const HEAD:=.641
const HEIGHT:=RISE*COUNT
static func flight(b,e:Dictionary):
    var front:Vector2=e.out;var side:=Vector2(front.y,-front.x)
    var mid:=Vector2(e.spot.x,e.spot.z)
    var horizontal:=absf(front.x)>.5
    var bearing:=atan2(front.x,front.y)
    b.plan.get_or_add('risers',[]).append([mid,front])
    var town:Dictionary=b.chart.passage(b.s,e.gate)
    e.bank=town.cell;e.name='Подняться · '+town.name
    for j in range(-1,COUNT):
        var run:=HEAD+.58 if j<0 else TREAD
        var pos:=mid+front*((HEAD-.58)*.5 if j<0 else HEAD+(j+.5)*run)
        var y:=RISE*(COUNT-maxi(j,0))
        b.box(3,pos.x,pos.y,-.096,run+.004 if horizontal else 3.08,y+.046,3.08 if horizontal else run+.004)
        b.box(14 if j%4==0 else 29,pos.x,pos.y,y-.064,run+.014 if horizontal else 3.18,.064,3.18 if horizontal else run+.014)
        for sign in [-1,1]:
            var end:Vector2=pos+side*sign*1.547
            b.box(14,end.x,end.y,y-.07,run if horizontal else .151,.235,.151 if horizontal else run)
    for sign in [-1,1]:
        var end:Vector2=mid+front*4.188+side*1.55*sign
        b.box(3,end.x,end.y,-.03,.31,.75,.31)
        b.add('lantern',end.x,end.y,.72,.594,bearing)
        b.light(end.x,end.y,1.1,3.16)
        b.wall(end.x,end.y,.178)

static func step_at(plan:Dictionary,p:Vector2) -> float:
    for row in plan.get('risers',[]):
        var delta:Vector2=p-row[0]
        var t:float=delta.dot(row[1])
        if t<-.64 or t>HEAD+TREAD*COUNT or absf(delta.cross(row[1]))>1.58:continue
        return RISE*(COUNT-maxi(0,floori((t-HEAD)/TREAD)))
    return .0

static func surface(b):
    for row in b.s.shafts:
        var p:Vector2=row.p-b.centre
        var d:Vector2=row.dir
        var t:=Vector2(d.y,-d.x)
        var turn:=atan2(d.x,d.y)
        var base:float=row.h-b.base
        b.add("descent",p.x,p.y,base,1.,turn)
        b.wall(p.x,p.y,1.33 if d.x else 2.281,2.281 if d.x else 1.33)
        var face:=p+1.41*d
        b.add("gateway",face.x,face.y,base,.94,turn)
        b.wall(face.x,face.y,.21 if d.x else 1.67,1.67 if d.x else .21)
        var pickup:=face+.198*d
        var e:Dictionary=b.item("entry",NAMES[row.gate]+" · Спуститься",pickup.x,pickup.y,"",1.,base,turn,"stairs/"+str(row.gate))
        var host:Dictionary=b.chart.passage(b.s,row.gate,true)
        e.landing=row.p+3.614*d;e.target=b.PLACES[host.kind];e.gate=row.gate;e.out=d
        e.bank=host.cell;e.name="Спуститься · "+host.name
        for j in [-1,1]:
            var lamp:Vector2=face+1.51*j*t+.38*d
            b.add("lantern",lamp.x,lamp.y,base+1.72,.84,turn)
            b.light(lamp.x,lamp.y,base+2.02,7.92)
            var end:Vector2=p+2.66*t*j
            b.wall(end.x,end.y,.511 if d.x else .721,.721 if d.x else .511)
            if j==1 and b.s.bio!=2:b.add("trellis",end.x,end.y,base+1.89,.82,turn)

# A real guild counter on the SAME terrace as the stair, even when the
# only available inn is on the other side of the rampart. Stamp it after
# the turn of the monument so it always faces the street. Entries and
# guild records have distinct permanent IDs.
static func lodges(b):
    var centre:Vector2=b.centre
    b.centre=Vector2.ZERO
    for e in b.plan.items.duplicate():
        if e.k!='entry' or not e.has('bank'):continue
        var at:=Vector2(e.spot.x,e.spot.z)
        var out:Vector2=e.out;var hand:=Vector2(out.y,-out.x)
        var sign:=1. if e.gate else -1.
        var turn:=atan2(out.x,out.y)
        var distance:=.934 if e.gate else (2.576 if b.s.kind==3 else (2.364 if b.s.kind==4 else 1.121))
        var p:=at+out*distance+hand*sign*2.631
        var banner:=p+hand*sign*.934-out*.22
        b.add('guilddesk',p.x,p.y,.0,1.,turn)
        b.turned(p.x,p.y,.858,.497,out)
        b.add('guildmark',banner.x,banner.y,.0,.931,turn)
        b.wall(banner.x,banner.y,.168)
        var scroll:=p+out*.152
        b.add('parchment',scroll.x,scroll.y,1.028,.613,turn)
        var face:=p+out*.579
        var ledger:Dictionary=b.item('guild','Гильдия авантюристов · Пути',face.x,face.y,'',1.,.0,turn,'ledger/'+str(e.gate))
        ledger.gate=e.gate;ledger.bank=e.bank
        for room in b.plan.items:
            if room.get('guild',-1)==e.gate:ledger.inn=room.landing;break
    b.centre=centre

static func door(b,c:Vector2i,j:int,id:int):
    var n:Vector2=SIDES[j]
    var t:=Vector2(n.y,-n.x)
    var p:=Vector2(c)*12.+5.691*n
    var angle:=atan2(-n.x,-n.y)
    b.add("gateway",p.x,p.y,HEIGHT,1.,angle)
    b.wall(p.x,p.y,.152 if n.x else 1.76,1.76 if n.x else .152)
    var grab:=p-n*.196
    var e:Dictionary=b.item("escape",NAMES[id]+" · Наверх",grab.x,grab.y,"",1.,HEIGHT,angle,"climb/"+str(id))
    e.gate=id;e.out=-n;e.cell=c
    b.plan.exits.append(e)
    flight(b,e)
    for i in [-1,1]:
        var q:Vector2=grab+t*i*1.513
        b.add("lantern",q.x,q.y,1.91+HEIGHT,.822,angle)
        b.light(q.x-n.x*.311,q.y-n.y*.311,2.27+HEIGHT,4.78)
    b.add("tracery",grab.x,grab.y,4.89+HEIGHT,.426,angle)

static func dress(b,at:Vector2i,mask:int,high:float):
    var v:=Vector2(at)*12.
    var k:int=b.detail.randi()%6
    if mask in [7,11,13,14,15]:
        # Colour and pair of lintels mark a fork even without a map.
        for sign in [-1,1]:
            b.box(14,v.x+3.174*sign,v.y,high-1.02,.49,1.16,12.)
            b.box(14,v.x,v.y+3.174*sign,high-.91,12.,.94,.49)
        b.add("rope",v.x,v.y,high-1.91,1.,0.,Vector3(1.,2.03,1.))
        b.add("lantern",v.x,v.y,high-2.61,1.262)
        b.light(v.x,v.y,high-2.47,-9.2 if k>3 else 9.82)
    if k==1 or k==4:
        for j in range(2+k%3):b.pack(v.x+1.59+j*.856,v.y+2.243,.789,.0,"parcel" if j%2 else "vat")
    elif k==3:
        b.add("trestle",v.x+2.94,v.y+2.53,.0,.769)
        b.rail(v.x+2.94,v.y+2.53,1.477,.396,.791)
        b.add("parchment",v.x+2.94,v.y+2.53,.786)
        b.add("votive",v.x+1.86,v.y+2.53,.781,.61)
        b.light(v.x+1.86,v.y+2.53,1.317,5.12)
    elif k==2:
        b.add("kilim"+str(b.detail.randi()%3),v.x,v.y,.0,1.133)
        b.add("script",v.x+2.49,v.y+2.41,0.,3.218)
        b.wall(v.x+2.49,v.y+2.41,.507)
    if k in [1,5]:
        for a in range(4):
            var side:Vector2=SIDES[a]
            var q:=v+3.94*side
            b.add("trellis",q.x,q.y,high-.33,b.detail.randf_range(.94,1.84),-a*PI*.5)
