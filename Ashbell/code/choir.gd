extends RefCounted
## Short-range decisions for the unquiet. The choir may hear another
## singer or remember a sighting. It never paths to an invisible camera.
var g
var w
const BEAT={
    "bolt":[.82,1.56,"Искра  ·  отразить оберегом"],
    "sweep":[.71,1.47,"Взмах  ·  шаг назад"],
    "rush":[.91,1.89,"Наскок  ·  в сторону"],
    "fan":[.87,1.93,"Веер  ·  поднимите оберег"],
    "pair":[.76,2.23,"Две искры  ·  не стойте на месте"],
    "dive":[.84,2.06,"Пике  ·  уйдите в сторону"],
    "crown":[1.05,1.44,"Корона  ·  отразите искры"],
    "peal":[1.08,1.48,"Волна  ·  готовьтесь прыгать"],
    "cross":[.89,1.57,"Перезвон  ·  две волны искр"]}
const SIDES=[Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]

func prepare(game):g=game;w=g.land
func reset(a:Dictionary):
    a.returning=false
    a.pattern=""
    a.previous=""
    a.turns=0
    a.heading=Vector2.ZERO
    a.mark=a.p
    a.echo=.0
    a.flight=.0
    a.dash_time=.0
    a.velocity=Vector2.ZERO
    a.detour=[]
    a.replan=.0
    a.trapped=.0
    a.last_goal=a.p
    a.sweep=false

# Outdoor spirits protect a particular clearing. When one has followed a
# trail right out of it, a second, smaller radius prevents a twitchy turn
# back to the same exact boundary. Neither decision reads a hidden player.
func return_home(a:Dictionary,dt:float) -> bool:
    var gap:float=a.p.distance_squared_to(a.home)
    if not a.returning and gap>21.*21. and a.flinch<=0.:
        interrupt(a)
        a.angry=false;a.returning=true;a.clear=false
        a.last=.0;a.seek=.0;a.notice=.0
        a.memory=a.home;a.velocity=Vector2.ZERO
        a.detour.clear();a.replan=.0
    if not a.returning:return false
    if gap<6.*6.:
        a.returning=false;a.vision=.0
        return false
    a.glint=maxf(0.,a.glint-dt)
    a.flinch=maxf(0.,a.flinch-dt)
    a.swing=-1.
    a.hp=minf(a.max,a.hp+2.7*dt)
    step(a,a.home,2.15,dt)
    return true

func sight(a:Dictionary) -> bool:
    var height:float=(g.feet+g.eye_height())-w.ground(g.pos)
    var eye:float=1.48 if a.k!="lord" else 2.37
    return g.life.visible(a.p,g.pos,eye,height)

func signal_peers(a:Dictionary):
    # Neighbours investigate the last **observed** spot. This is not a
    # faction-wide combat switch. A wall or mist can block the warning.
    if a.k=="lord":return
    for peer in g.combat.units:
        if peer.area!=a.area or peer.angry or peer.returning or not peer.alive or peer.id==a.id:continue
        if peer.p.distance_squared_to(a.p)>77. or not g.life.visible(a.p,peer.p):continue
        peer.memory=a.memory
        peer.seek=maxf(3.67,peer.seek)
        peer.face=peer.p.direction_to(a.memory)
        peer.notice=maxf(.32,peer.notice)

func ready(a:Dictionary) -> bool:
    # Stagger the wind-ups of neighbours. The player gets a chance to
    # read each gesture, rather than a pile of identical simultaneous hits.
    for peer in g.combat.units:
        if not peer.alive or peer.area!=a.area or peer.id==a.id:continue
        if peer.p.distance_squared_to(a.p)>108.:continue
        if peer.flight>0. or (peer.charge>0. and peer.prep-peer.charge<.44):return false
    return true

func choose(a:Dictionary,d:float) -> String:
    if a.k=="moth":
        if d<3.76 and a.previous!="dive" and a.soaked<=0.:return "dive"
        # The paired notes have a rest between them; a single parry only
        # sends back the first one. Spread across a moving target otherwise.
        if a.previous=="fan" or (g.combat.ward and a.previous!="pair"):return "pair"
        return "fan"
    if a.k=="lord":
        if d<3.6 and a.previous!="sweep":return "sweep"
        if d<12.8 and a.previous!="peal" and (a.turns%3==1 or g.combat.ward or d<4.):return "peal"
        if a.phase>0 and a.previous!="cross":return "cross"
        return "crown"
    if d<2.48:return "sweep"
    if d<6.74 and a.previous!="rush" and a.soaked<=0. and absf(w.ground(a.p)-g.feet)<1.45:return "rush"
    return "bolt"

func begin(a:Dictionary,d:float):
    var style:=choose(a,d)
    a.pattern=style
    a.previous=style
    a.turns+=1
    a.sweep=style=="sweep"
    var fierce:bool=a.k=="lord" and a.phase==1
    a.prep=float(BEAT[style][0])*(.82 if fierce else 1.)
    a.charge=a.prep
    # Sample velocity once. The committed line stays put if you change
    # direction during the charge. Never lead the aim through a corner.
    var lead:float=minf(.52,d*.063) if style not in ["sweep","peal"] else .0
    var offset:Vector2=(a.velocity*lead).limit_length(1.72)
    if not w.can_see(g.pos,g.pos+offset):offset=Vector2.ZERO
    a.mark=a.memory+offset
    a.heading=a.p.direction_to(a.mark)
    if a.heading.length_squared()<.1:a.heading=g.forward()*-1.
    var spot:Vector3=w.camera.position+Vector3(offset.x,-.24,offset.y)
    var origin:Vector3=g.combat.focus_point(a)
    a.target_dir=origin.direction_to(spot)
    g.sound.at("charge",origin,.58 if a.k=="lord" else .37,1.2 if style in ["pair","dive"] else (.69 if style=="peal" else .94),33.)
    g.combat.burst(origin,true,4)

func interrupt(a:Dictionary):
    a.echo=.0
    a.charge=.0
    a.flight=.0
    a.awaiting=maxf(.61,a.awaiting)

func near_flame(p:Vector2,area:int) -> bool:
    if g.flags.has("heat"):return false # a lit brazier is a valid lure
    for pool in g.life.pools:
        if pool.zone==area and pool.k in ["flame","spark"] and p.distance_squared_to(Vector2(pool.spot.x,pool.spot.z))<2.19:return true
    return false

func _detour(a:Dictionary,goal:Vector2,r:float):
    a.replan=1.12
    a.detour.clear()
    a.last_goal=goal
    # Bounded search around the actual obstacles, including movable cargo
    # and shut gates. Water is still a boundary for spirits. Sample the
    # middle of each segment so the graph cannot hop across a thin post.
    var start:Vector2=a.p
    var best:=Vector2i.ZERO
    var gap:=start.distance_squared_to(goal)
    var queue:Array[Vector2i]=[best]
    var via:={best:best}
    var i:=0
    while i<queue.size() and i<285 and gap>.32:
        var cell:=queue[i];i+=1
        var here:=start+Vector2(cell)*.61
        for side:Vector2i in SIDES:
            var h:=cell+side
            if via.has(h):continue
            var at:=start+Vector2(h)*.61
            if not w.valid(at,r+.04) or not w.valid(at.lerp(here,.5),r+.03):continue
            if absf(w.ground(at)-w.ground(here))>.49 or near_flame(at,a.area):continue
            via[h]=cell
            queue.append(h)
            var score:=at.distance_squared_to(goal)
            if score<gap:best=h;gap=score
    while best!=Vector2i.ZERO:
        a.detour.push_front(start+Vector2(best)*.61)
        best=via[best]

func step(a:Dictionary,goal:Vector2,speed:float,dt:float,duel:=false):
    var large:bool=a.k=="lord"
    var flying:bool=a.k=="moth"
    var r:=.44 if large else .30
    var d:float=a.p.distance_to(goal)
    var dir:Vector2=a.p.direction_to(goal)
    var towards:=dir
    var local:bool=a.clear and duel
    a.replan=maxf(0.,a.replan-dt)
    if a.detour and (goal.distance_squared_to(a.last_goal)>6.25 or local):a.detour.clear()
    if local:
        # The first revenant holds the centre. The next takes a wider lane.
        # Moths climb out of melee range and orbit instead of queuing behind it.
        var crowded:=false
        for peer in g.combat.units:
            if peer.id==a.id or peer.area!=a.area or not peer.alive or not peer.angry:continue
            if peer.k=="revenant" and peer.p.distance_to(goal)<d-.15:crowded=true;break
        var stop:=5.86 if flying else (2.6 if large else (3.95 if crowded else 1.6))
        if flying and a.hp<a.max*.5:stop=7.5
        if d<stop+.52:
            dir=towards.orthogonal()*a.left*(.79 if flying else .46)
            if d<stop-.33:dir-=towards
        elif d<9.:dir+=towards.orthogonal()*a.left*(.68 if crowded or flying else .23)
    if a.detour and a.p.distance_to(a.detour[0])<.124:a.detour.pop_front()
    if a.detour:dir=a.p.direction_to(a.detour[0])
    for peer in g.combat.units:
        if peer.area!=a.area or not peer.alive or peer.id==a.id:continue
        var apart:Vector2=a.p-peer.p
        if apart.length_squared()>2.56:continue
        dir+=apart.normalized()*clampf(1.72-apart.length(),0.,1.48)
    var stride:float=speed*dt*(.79 if a.soaked>0. else 1.)
    var v:=dir.limit_length(1.)*stride
    if not a.detour and near_flame(a.p+dir.normalized()*.76,a.area):v=v.rotated(1.21*a.left)
    var old:Vector2=a.p
    var moved:Vector2=w.move(a.p,v,r)
    if moved.distance_to(a.p)<stride*.29:
        var side:Vector2=v.orthogonal()*a.left
        moved=w.move(a.p,side,r)
        if moved.distance_to(a.p)<stride*.12:
            moved=w.move(a.p,-side,r)
            a.left=-a.left
    a.p=moved
    if not local and a.p.distance_to(goal)>d-stride*.21:
        a.trapped+=dt
        if a.replan<=0. and a.trapped>.32:_detour(a,goal,r)
    else:a.trapped=.0
    if not duel and old!=a.p:a.face=old.direction_to(a.p)
