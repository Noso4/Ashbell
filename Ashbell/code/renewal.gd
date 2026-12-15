extends RefCounted
## A save is a ledger, not a second landscape generator. Reattach its
## discoveries to the same named settlements in this seed's current survey.
## Entity IDs use the permanent district number; map IDs use physical cells.
## Only the old coordinates and ID permutation are needed, never old terrain.
const Chart=preload("res://code/strata.gd")
const VERSION:=11
var book
var six:bool
var physical:bool
var jobs:Dictionary={}

func _init(chart,survey:int):
    book=chart;six=survey<=6;physical=survey>=8

# On the earliest maps the northern stronghold and a handful of redundant
# sites could have different uses. Prefer the matching parish in the same
# district: an underground save must still open in the right kind of hall.
func parish(q:Vector2i) -> Vector2i:
    if not six:return q
    if jobs.has(q):return jobs[q]
    var kind:int=book.inscription(q,true)
    if book.inscription(q)==kind or kind in [7,8,9]:return q
    var base:=Vector2i(q.x>>2,q.y>>2)*4
    var found:=q
    var best:=INF
    for j in range(4):
        for i in range(4):
            var near:=base+Vector2i(i,j)
            if book.inscription(near)!=kind:continue
            var gap:=near.distance_squared_to(q)
            if gap<best:found=near;best=gap
    jobs[q]=found
    return found

func location(q:Vector2i) -> Dictionary:return book.site(q if physical else book.anchor(parish(q)))

func _address(id:String) -> String:
    if not id:return ""
    var code:String=location(Chart.parse(id)).id
    if ":" in id:code+=":"+id.get_slice(":",1)
    return code

func _entity(key:String) -> String:
    for start in ["seen_","entered_"]:
        if key.begins_with(start):return start+_address(key.trim_prefix(start))
    if not six or not "~" in key:return key
    var tail:=key.find("~")
    var i:=tail-1
    while i>=0 and key[i] in "-0123456789.:":i-=1
    if i<0 or key[i] not in ["s","d"]:return key
    var code:=key.substr(i+1,tail-i-1)
    var q:=Chart.parse(code)
    return key.substr(0,i+1)+Chart.address(parish(q))+key.substr(i+1+code.get_slice(":",0).length())

func _keys(old:Dictionary,addresses:=false) -> Dictionary:
    var out:={}
    for id:String in old:
        var code:=_address(id) if addresses else _entity(id)
        if out.has(code) and old[id] is Dictionary:out[code].merge(old[id])
        else:out[code]=old[id]
    return out

func _turn(s:Dictionary) -> float:
    if not six or s.central or s.kind in [5,7,9] or (s.kind==0 and s.layout==6):return .0
    return s.turn*PI*.5

func _local(q:Vector2i,p:Vector2) -> Vector2:
    if physical or q==Vector2i.ZERO:return p
    var place:=location(q)
    if not six:
        if q==Vector2i.UP:p.x+=place.p.x-roundf(place.p.x/.53)
        return p
    var r:int=book.roll(q,38)
    var old:=Vector2((r>>11)%15-7,(r>>18)%13-6)
    return place.p+(p-old).rotated(-_turn(place))

func _point(q:Vector2i,row:Array,n:int,m:int):
    var p:=_local(q,Vector2(row[n],row[m])).clamp(Vector2(-46,-46),Vector2(46,46))
    row[n]=p.x;row[m]=p.y

func _cargo(a:Dictionary,from:Vector2i,room:String):
    var life:Dictionary=a.get("living",{})
    var loose:Dictionary=a.get("dropped",{})
    # A jar can be several cells away from the player. Remove the old
    # floating origin before attaching it to a new bank or a leased room.
    var stock:Dictionary=life.get("cargo",{})
    for id in stock.keys():
        if id==life.get("hand",""):continue
        var item:Array=stock[id]
        if item.size()!=6:continue
        var p:=Vector2(item[1],item[3])
        var off:=Vector2i.ZERO if item[0] else Chart.offset(p)
        var point:=p-Vector2(off)*96.
        loose[id]=[item[0],room if item[0] else Chart.address(from+off),point.x,item[2],point.y,item[4],item[5]]
        stock.erase(id)
    for row in loose.values():
        if not physical:
            if not row[0]:_point(Chart.parse(row[1]),row,2,4)
            row[1]=_address(row[1])
        # Re-bed the object when this place first becomes resident, even if
        # that happens many saves after the migration.
        if row.size()==5:row.append_array([.0,.0])
        if row.size()==7:row.append(true)
    a.dropped=loose
    life.pools=[]
    if life.has("damp"):life.damp=_keys(life.damp)

func migrate(original:Dictionary) -> Dictionary:
    # Do not mutate the good generation. The usual verified alternating
    # writer records the new generation only after a successful load.
    var a:=original.duplicate(true)
    var from:=Chart.parse(a.address)
    var room:String=a.get("under","")
    # Eighth-survey coordinates are already physical, even in unnamed
    # country. Expanding them again would triple every distance, invent
    # visits and lose an open lease across the floating-origin boundary.
    # Former side shafts belonged to the local hall. Do not join the old
    # latch to a now distant town; leave the traveller on the recorded side.
    if 'stairs/' in a.get('ajar',''):a.ajar=''
    if physical:
        for row in a.get("tents",{}).values():
            if row.size()==4:row.append(true)
        _cargo(a,from,room)
        if a.has("watch"):a.watch.people={}
        a.survey=VERSION;a.renewed=true
        return a
    var at:=Chart.parse(room) if room else from
    var here:=location(at)
    a.address=here.id;a.under=_address(room)
    if room:
        if a.has("exit"):_point(at,a.exit,0,1)
    else:
        _point(from,a.here,0,1)
        a.here[2]+=_turn(here)
    if a.hero.get("tracking","") and a.hero.has("waypoint"):
        var dot:Array=a.hero.waypoint
        var p:=Vector2(dot[0],dot[1])
        var d:=Chart.offset(p)
        var goal:Vector2=Chart.vector(location(from+d).cell,here.cell)+_local(from+d,p-Vector2(d)*96.)
        a.hero.waypoint=[goal.x,goal.y]
    for key in ["walked","opened","halls"]:a[key]=_keys(a.get(key,{}),true)
    for id in a.get("chapters",{}):a.chapters[id]=_address(a.chapters[id])
    a.flags=_keys(a.flags)
    if a.hero.get("bag",{}).has("awarded"):a.hero.bag.awarded=_keys(a.hero.bag.awarded)
    for key in ["tents","places"]:
        var patch:Dictionary=a.get(key,{})
        for row in patch.values():
            var source:=Chart.parse(row[0])
            _point(source,row,1,2);row[0]=_address(row[0])
            if key=="tents":row.append(true)
        a[key]=_keys(patch)
    a.home=_entity(a.get("home","home"))
    for key:String in a.get("scars",{}):
        if not key.begins_with("folks"):continue
        var q:=Chart.parse(key.trim_prefix("folks").get_slice("~",0))
        _point(q,a.scars[key],1,3)
    a.scars=_keys(a.get("scars",{}))
    _cargo(a,from,room)
    # Patrol routes and their short-term pursuit coordinates are geometry,
    # too. Resume on the new route, not a stale offset inside a wall.
    if a.has("watch"):a.watch.people={}
    a.survey=VERSION;a.renewed=true
    return a
