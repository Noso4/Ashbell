extends RefCounted
## There is no global theft trigger. A resident has to see the act; the news
## propagates by ear. Arrests and searches have a finite lifetime.
const BADGES=["guard","warden"]
const DIRECTIONS=[Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]
var g
var w
var people:Dictionary={}
var local:=[]
var zone:=-1
var heat:=0
var alarm:=0.
var glimpse:=0.
var hunting:=false
var wary:=false
var last_crime:=""
var expires:=0.
var challenged:=false
var respite:=.0
var warned_inside:=false
var late:=false

func prepare(game):
    g=game
    w=g.land
    for src in w.data.people:
        enlist(src)
    load_state({})

func enlist(src:Dictionary) -> Dictionary:
    var a:Dictionary=src.duplicate(true)
    var costume:String=src.get("model",src.id)
    a.k="person"
    a.ache=.0
    a.style=int(src.style)
    a.dye=int(w.livery.get(costume,0))
    a.zone=int(src.zone)
    a.guard=a.job in BADGES
    a.day=_points(src.route)
    a.night=_points(src.late)
    a.high=[1.79,1.87,1.69,1.93,1.82,1.74][a.style]
    a.high*=float(src.get("height",1.))
    a.node=w.performer(costume,Vector3.ZERO,a.high,a.zone)
    a.shadow=w.shadow_marker(Vector3.ZERO,1.24,a.zone)
    a.salt=(posmod(a.id.hash(),20) if w.frontier else people.size())*.374
    people[a.id]=a
    return a

func _points(src:Array) -> PackedVector2Array:
    var result:=PackedVector2Array()
    for row in src:result.append(Vector2(row[0],row[1]))
    return result

func state() -> Dictionary:
    var result:={"heat":heat,"expires":expires,"challenged":challenged,"respite":respite,"warned":warned_inside,"alarm":alarm,"zone":zone,"last":last_crime,"people":{}}
    for a in people.values():
        result.people[a.id]=[a.p.x,a.p.y,a.face.x,a.face.y,a.way,a.pause,a.seek,a.memory.x,a.memory.y,a.suspicion,a.chase,a.mood]
    return result

func load_state(state:Dictionary):
    zone=-1
    heat=int(state.get("heat",0))
    expires=clampf(state.get("expires",0.),0.,52.)
    if heat>0 and expires<=0.:expires=_length()
    challenged=state.get("challenged",false)
    respite=clampf(state.get("respite",0.),.0,7.)
    warned_inside=state.get("warned",false)
    last_crime=state.get("last","")
    alarm=0.
    late=w.time_of_day>=18.5 or w.time_of_day<6.7
    for a in people.values():
        start_route(a,state.get("people",{}).get(a.id,[]))
    arrive()
    if state.get("zone",-2)==zone:alarm=state.get("alarm",0.)

func start_route(a:Dictionary,v:Array=[]):
    a.live=not g.flags.has("lost/"+a.id)
    a.path=a.night if late else a.day
    a.way=1%a.path.size()
    a.p=a.path[0]
    a.face=a.p.direction_to(a.path[a.way])
    if a.get("host",false):a.face=Vector2.DOWN
    a.stride=a.salt
    a.pause=fposmod(a.salt,.826)
    a.seek=.0
    a.memory=a.p
    a.suspicion=.0
    a.mood=.0
    a.chase=.0
    a.next_check=.0
    a.waypoints=[]
    a.speed=.0
    a.side=.0
    a.pass_for=.0
    a.listen=.0
    a.stuck=0.
    a.repath=0.
    a.sees=false
    a.flee=false
    a.moving=false
    a.track=0
    a.distance=0.
    if v.size()>=12:
        a.p=Vector2(v[0],v[1]);a.face=Vector2(v[2],v[3]);a.way=int(v[4])%a.path.size()
        a.pause=v[5];a.seek=v[6];a.memory=Vector2(v[7],v[8]);a.suspicion=v[9];a.chase=v[10];a.mood=v[11]
    a.node.visible=false
    a.shadow.visible=false

func arrive(walking:=false):
    if zone!=w.zone and not walking:
        alarm=0.
        for resident in local:
            resident.sees=false
            resident.seek=0.;resident.chase=0.;resident.suspicion=.0
    zone=w.zone
    local.clear()
    if not walking:
        hunting=false;wary=false;glimpse=.0
    for a in people.values():
        if a.zone!=zone or g.flags.has("lost/"+a.id):continue
        a.p=w.free_spot(a.p,.237)
        a.next_check=.0
        a.track=0
        a.waypoints.clear()
        local.append(a)
        _pose(a)

func _pose(a:Dictionary,visible_through:=false):
    if g.flags.has("lost/"+a.id):return
    var eye:Vector2=g.pos-a.p
    a.distance=eye.length()
    var show:bool=visible_through or a.distance<66.
    a.node.visible=show
    a.shadow.visible=show
    if not show:return
    var frame:=floori(a.stride*5.) if a.moving else floori(g.clock+a.salt)
    if a.ache>0.:w.gesture(a.node,"hurt",int(a.ache<.1),19)
    elif a.get("host",false) and a.distance<3.86 and a.seek<=.0:w.gesture(a.node,"speak",floori(g.clock*2.))
    else:w.gesture(a.node,"advance" if a.moving else "wait",frame)
    a.node.rotation.y=atan2(a.face.x,a.face.y)
    var base:Vector3=Vector3(a.p.x,w.ground(a.p),a.p.y)
    a.node.position=base
    a.shadow.position=base+Vector3.UP*.027

func schedule():
    var night:bool=w.time_of_day>=18.5 or w.time_of_day<6.7
    if late==night:return
    late=night
    for a in people.values():
        if g.flags.has("lost/"+a.id):continue
        a.path=a.night if late else a.day
        a.way=0
        a.pause=0.
        a.waypoints.clear()

func _sees(a:Dictionary,target:Vector2,quiet:=false) -> bool:
    if g.flags.has("lost/"+a.id):return false
    var delta:Vector2=target-a.p
    var dist:=delta.length()
    var cone:float=delta.normalized().dot(a.face)
    var threshold:float=.28 if a.guard else .41
    if a.seek>.0 or a.chase>.0:threshold-=.29
    if dist>.78 and cone<threshold:return false
    var light:float=g.life.exposure
    if not quiet:light=maxf(.32,light)
    var reach:float=1.22+(17.8 if a.guard else 12.1)*light
    if a.chase>0.:reach+=3.43
    if dist>reach:return false
    return g.life.visible(a.p,target,1.54,g.eye_height()+g.feet-w.ground(target))

# Footfalls still inform spirits and the stealth HUD. Townsfolk do not
# abandon their jobs every time a pedestrian walks down the road. A thrown
# object makes a guard check its landing spot, not chase the thrower.
func hear(at:Vector2,loud:float,passing:=false):
    if zone!=w.zone:return
    for a in local:
        if a.chase>0. or a.p.distance_to(at)>loud:continue
        if passing and (not a.guard or (not restricted() and heat==0)):continue
        if a.guard and respite>0.:continue
        var r:float=a.p.distance_to(at)
        if r>loud*.41 and not w.can_see(a.p,at):continue
        if a.listen>0. and loud<15.8:continue
        if a.guard and loud>4.26 and _within_beat(a,at):
            a.pause=.21
            a.face=a.p.direction_to(at)
            a.next_check=0.
            a.memory=at
            a.seek=clampf(1.46+loud*.31,2.1,6.81)
            a.listen=2.87
            a.waypoints.clear()
        elif not a.guard and loud>15.8 and a.seek<=0.:
            a.pause=.09
            a.seek=2.14
            a.flee=true
            a.memory=a.p+at.direction_to(a.p)*3.19
            a.listen=5.3
            a.waypoints.clear()
        elif loud>7.12 and a.listen<=0. and a.seek<=0.:
            a.pause=.67
            a.face=a.p.direction_to(at)
            a.listen=5.8

func _within_beat(a:Dictionary,at:Vector2) -> bool:
    for node in a.path:
        if at.distance_squared_to(node)<324.:return true
    return false

func _length() -> float:return minf(52.,22.+heat*5.)

func escape():
    # Declining a fine (also via Escape) never opens the same conversation
    # again. The player can still approach a guard and settle voluntarily.
    challenged=true
    respite=6.32
    for a in local:
        if not a.guard:continue
        a.pause=1.87;a.mood=respite;a.chase=.0;a.seek=.0;a.suspicion=.0
        a.waypoints.clear()
    hunting=false
    wary=false
    g.dirty=true

func crime(at:Vector2,severity:int,seen_by:Dictionary={}) -> bool:
    var witness:Dictionary={} if seen_by and g.flags.has("lost/"+seen_by.id) else seen_by
    if not witness:
        for a in local:
            if a.p.distance_to(at)<19. and _sees(a,g.pos,true):
                witness=a
                break
    if not witness:
        if zone==32:g.flags.unseen=true
        return false
    last_crime=witness.name
    heat=mini(15,heat+severity)
    expires=_length()
    challenged=false
    respite=.0
    warned_inside=restricted()
    alarm=12.
    g.flags.reported=true
    g.dirty=true
    g.sound.play("wind3",.44,.93)
    hear(g.pos,22.)
    for a in local:
        if a.guard and a.p.distance_to(at)<24. and _within_beat(a,at):
            a.chase=9.18
            a.suspicion=1.
            a.memory=g.pos
            a.next_check=.0
    g.toast("Свидетель: "+last_crime+". Дозор поднят!",2.3)
    return true

func clear_record():
    heat=0
    expires=.0
    challenged=false
    # Do not report a single crossing of the archive threshold every frame.
    warned_inside=restricted()
    wary=false
    glimpse=.0
    respite=.0
    alarm=0.
    hunting=false
    last_crime=""
    for a in people.values():
        a.chase=.0
        a.suspicion=.0
        a.seek=.0
        a.waypoints.clear()
        a.mood=.0
    g.dirty=true

func fee() -> int:return maxi(1,mini(18,heat*2))

func restricted() -> bool:
    return zone==32 and not g.flags.has("mandate") and not g.flags.has("testified") and (g.pos.y< -5.34 or (g.pos.x>8.1 and g.pos.y<2.9))

func _sense(a:Dictionary,dt:float):
    var active:bool=respite<=0. and (heat>0 or (restricted() and not warned_inside)) and _within_beat(a,g.pos)
    a.sees=_sees(a,g.pos,true)
    var chase:bool=a.guard and active
    if a.guard and not active and a.chase>0.:
        a.chase=.0
        a.seek=.0
        a.waypoints.clear()
    if a.sees and chase:
        a.suspicion=minf(1.,a.suspicion+dt*(.412+1.79*g.life.exposure+(.63 if alarm>0. else 0.)))
        if a.suspicion>.23:
            a.face=a.p.direction_to(g.pos)
            a.seek=2.8
            if a.memory.distance_squared_to(g.pos)>1.96:a.waypoints.clear()
            a.memory=g.pos
        if a.suspicion>=1.:
            if heat==0:crime(g.pos,1,a)
            a.chase=7.58
            a.memory=g.pos
    else:
        a.suspicion=maxf(0.,a.suspicion-dt*(.4 if not active else .267))
    if not a.sees and chase and (a.seek>0. or a.chase>0.):
        var boot:Dictionary=g.life.newest_track(a.p,a.face,a.track)
        if boot:
            a.track=boot.stamp
            a.memory=Vector2(boot.spot.x,boot.spot.z)
            a.waypoints.clear()
            a.seek=maxf(a.seek,3.4)
            a.face=a.p.direction_to(a.memory)
    # A resident who sees a blaze retreats. Watch patrols investigate it
    # instead. Neither can use the player's position through smoke or masonry.
    if a.chase<=0. and a.seek<=0.:
        for pool in g.life.pools:
            if pool.zone!=zone or pool.k!="flame":continue
            var at:=Vector2(pool.spot.x,pool.spot.z)
            if a.p.distance_to(at)>6.81 or not w.can_see(a.p,at):continue
            a.flee=not a.guard
            a.seek=3.46
            a.memory=a.p+at.direction_to(a.p)*4.65 if a.flee else at

# Local grid route for a stuck patrol. It uses the current solids, so a crate
# or shutting gate invalidates the old route. Solve only after steering fails.
func _route(a:Dictionary,goal:Vector2):
    a.waypoints.clear()
    a.repath=1.21
    var zero:Vector2=a.p
    var pending:Array[Vector2i]=[Vector2i.ZERO]
    var seen:={Vector2i.ZERO:Vector2i.ZERO}
    var nearest:=Vector2i.ZERO
    var distance:=zero.distance_squared_to(goal)
    var i:=0
    while i<pending.size() and i<380 and distance>.21:
        var b:=pending[i]
        i+=1
        var start:=zero+Vector2(b)*.55
        for side:Vector2i in DIRECTIONS:
            var k:=b+side
            if seen.has(k):continue
            var at:=zero+Vector2(k)*.55
            # A slim stall pole can intersect only part of an edge. Test the
            # whole step and allow the same node via a different predecessor.
            if goal.distance_squared_to(g.pos)>.91 and at.distance_squared_to(g.pos)<.78:continue
            if not w.valid(at,.28) or not w.valid(start.lerp(at,.5),.28):continue
            if b==Vector2i.ZERO and not w.valid(start.lerp(at,.25),.26):continue
            if absf(w.ground(at)-w.ground(start))>.57:continue
            seen[k]=b
            var score:=at.distance_squared_to(goal)
            if score<distance:
                nearest=k
                distance=score
            pending.append(k)
    while nearest!=Vector2i.ZERO:
        a.waypoints.push_front(zero+Vector2(nearest)*.55)
        nearest=seen[nearest]

# A path consists of places a resident wants to visit, not rails to glide
# along. Use a short passing lane when someone's in the way. Both people
# choose their own right on a head-on approach. Keep that decision through
# the encounter so noise in the heading cannot reverse it every frame.
const ROOM:=.862
const VISITOR:=.836
func _steer(a:Dictionary,dir:Vector2,dt:float) -> Vector2:
    var nearest:=1.94
    var across:=0.
    var forward:=0.
    for other in local:
        if a.id==other.id or a.p.distance_squared_to(other.p)>3.77:continue
        var delta:Vector2=other.p-a.p
        var ahead:=delta.dot(dir)
        if ahead<.0 or ahead>=nearest:continue
        var side:=dir.cross(delta)
        if absf(side)>1.03:continue
        nearest=ahead;across=side;forward=ahead
    if a.distance<1.98:
        var delta:Vector2=g.pos-a.p
        var ahead:=dir.dot(delta)
        if ahead>0. and ahead<nearest and absf(dir.cross(delta))<1.04:
            nearest=ahead;across=dir.cross(delta);forward=ahead
    a.pass_for=maxf(0.,a.pass_for-dt)
    if nearest>=1.94:return dir
    if a.pass_for<=0.:
        a.side=1. if across<.184 else -1.
        if not w.valid(a.p+dir.rotated(a.side*1.12)*.81,.26):a.side*=-1.
        a.pass_for=1.15
    var turn:=clampf(1.44-absf(across)*1.19,.0,1.36)*(1.-smoothstep(.51,1.94,forward))
    return dir.rotated(a.side*turn)

func _outside(point:Vector2,other:Vector2,radius:float,alt:Vector2) -> Vector2:
    var gap:=point-other
    if gap.length_squared()>=radius*radius:return point
    var axis:=alt if gap.length_squared()<.00001 else gap.normalized()
    var correction:=axis*radius-gap
    return w.move(point,correction,.238)

# Also runs on idle poses (and after loading a crowded 3.0 save). Only the
# pedestrian gives way to a visitor; their correction never moves the camera.
func _space(a:Dictionary,at:Vector2) -> Vector2:
    for peer in local:
        if peer.id==a.id or at.distance_squared_to(peer.p)>ROOM*ROOM:continue
        at=_outside(at,peer.p,ROOM,Vector2.RIGHT if a.id<peer.id else Vector2.LEFT)
    if a.distance<1.6 and at.distance_squared_to(g.pos)<VISITOR*VISITOR:
        at=_outside(at,g.pos,VISITOR,-g.forward())
    return at

func _turn(a:Dictionary,towards:Vector2,dt:float):
    if towards.length_squared()<.00001:return
    if a.face.length_squared()<.01:a.face=towards.normalized()
    else:a.face=a.face.rotated(clampf(a.face.angle_to(towards),-dt*5.4,dt*5.4))

func _move(a:Dictionary,dt:float):
    a.moving=false
    a.repath=maxf(0.,a.repath-dt)
    a.p=_space(a,a.p)
    if a.get("host",false) and a.seek<=.0 and a.distance<6.31 and g.pos.y>a.p.y+.1:
        a.pause=.0;a.speed=.0
        _turn(a,g.pos-a.p,dt)
        return
    if a.pause>0. and a.chase<=0.:
        a.pause-=dt
        a.speed=0.
        return
    var interrupted:bool=a.chase>0. or a.seek>0.
    var dest:Vector2=a.memory if interrupted else a.path[a.way]
    var speed:float=3.45 if a.chase>0. else (2.01 if a.seek>0. else (.954 if a.guard else .72)+fposmod(a.salt,.41))
    var stop:float=1.18 if interrupted else .21
    var remaining:float=a.p.distance_to(dest)
    if remaining<stop:
        a.speed=0.
        if interrupted:
            if a.chase>0.:
                if a.sees and a.p.distance_to(g.pos)<1.47:
                    _turn(a,g.pos-a.p,dt)
                    if a.mood<=0. and not challenged:_catch(a)
                elif not a.sees:a.face=a.face.rotated(1.13*dt)
            elif a.seek<1.3:a.face=a.face.rotated(1.41*dt)
        else:_next(a)
        return
    if a.waypoints and a.p.distance_to(a.waypoints[0])<.068:a.waypoints.pop_front()
    var goto:Vector2=a.waypoints[0] if a.waypoints else dest
    var dir:Vector2=a.p.direction_to(goto)
    var lane:=dir if a.waypoints else _steer(a,dir,dt)
    a.speed=move_toward(a.speed,speed*(.35+.65*smoothstep(stop,stop+.73,remaining)),dt*4.2)
    # A remote update can cover more than the waypoint radius in a tick.
    var stride:=minf(a.speed*dt,a.p.distance_to(goto))
    var next:=_space(a,w.move(a.p,lane*stride,.238))
    var gap:float=a.p.distance_to(next)
    if gap<stride*.28 or gap<.0001:
        a.stuck+=dt
        if a.stuck>.24 and a.repath<=0.:_route(a,dest)
        if a.stuck>3.38:
            a.stuck=0.
            if not interrupted:_next(a)
        return
    a.stuck=maxf(.0,a.stuck-dt*.75)
    var last:=floori(a.stride*1.61)
    a.stride+=gap
    if a.distance<15.4 and last!=floori(a.stride*1.61):g.sound.steps(next,a.guard,interrupted)
    _turn(a,next-a.p,dt)
    a.p=next
    a.moving=true

func _next(a:Dictionary):
    a.way=(a.way+1)%a.path.size()
    a.pause=(1.14 if a.guard else 2.46)+fposmod(a.salt,1.3)
    a.waypoints.clear()

func _catch(a:Dictionary):
    if g.mode!="play" or g.combat.danger>0. or heat<=0:return
    challenged=true
    a.mood=8.
    g.pact.challenge(a)

func intercept(point:Vector3,power:=22.) -> bool:
    return g.names.contact(point,power)

func description(a:Dictionary) -> String:
    if behind(a):
        if a.job=="warden" and not g.flags.has("kit_watch"):return "Снять отмычки с пояса"
        if a.guard and heat>0:return "Отвлечь дозорного"
        if not g.flags.has("pocket/"+a.id):return "Обчистить карман · "+a.name.get_slice(",",0)
    if a.guard and heat>0:return a.name
    return g.names.greeting(a)

func behind(a:Dictionary) -> bool:
    return g.low and a.p.direction_to(g.pos).dot(a.face)<-.37 and a.p.distance_to(g.pos)<1.93 and a.chase<=0.

func meet(a:Dictionary):
    if not a.alive:return
    if g.combat.danger>.0:
        g.toast("Сейчас не до разговора")
        return
    if behind(a):
        if a.job=="warden" and not g.flags.has("kit_watch"):
            g.flags.kit_watch=true
            crime(g.pos,2)
            g.toast("Латунные отмычки  ·  Подойдут ко всем засовам")
        elif a.guard and heat>0:
            a.pause=2.8
            a.seek=4.2
            a.memory=a.p+a.face*3.
            g.toast("Стражник прислушивается")
            return
        elif not g.flags.has("pocket/"+a.id):
            g.flags["pocket/"+a.id]=true
            g.ash+=2
            crime(g.pos,1)
            g.toast("В кармане две искры")
        else:
            if not g.names.aid(a):g.pact.talk(a)
            return
        g.dirty=true
        g.sound.play("leaf",.27,.93)
        g.life.sound_at(g.pos,1.07)
        return
    a.pause=2.61
    a.face=a.p.direction_to(g.pos)
    _pose(a)
    if a.guard and heat>0:_catch(a)
    elif not g.names.aid(a):g.pact.talk(a)

func update(dt:float):
    if zone!=w.zone:arrive()
    schedule()
    if not restricted():warned_inside=false
    respite=maxf(.0,respite-dt)
    if heat>0:
        # Only a new witnessed act restarts this clock, never detection,
        # hearing the player again, returning through a door or reloading.
        if expires<=.0:expires=_length()
        expires=maxf(0.,expires-dt)
        if expires<=0.:
            clear_record()
            g.toast("Дозор прекратил розыск. Штраф снят.")
    alarm=maxf(0.,alarm-dt)
    glimpse=0.
    hunting=false
    wary=false
    _patrol_threshold(dt)
    for a in local:
        a.distance=a.p.distance_to(g.pos)
        a.listen=maxf(0.,a.listen-dt)
        if a.distance>58.:
            if a.node.visible:a.node.visible=false;a.shadow.visible=false
            # Advance routes at reduced frequency outside the neighbourhood.
            a.next_check-=dt
            if a.next_check>0.:continue
            a.next_check=.42
            a.seek=0.;a.chase=0.;a.suspicion=.0
            _move(a,.42)
            continue
        a.seek=maxf(0.,a.seek-dt)
        a.chase=maxf(.0,a.chase-dt)
        a.mood=maxf(0.,a.mood-dt)
        a.next_check-=dt
        if a.next_check<=.0:
            _sense(a,.137)
            a.next_check=.137
        if a.distance<24.:
            glimpse=maxf(glimpse,a.suspicion)
            hunting=hunting or a.chase>0.
            wary=wary or a.seek>0. and a.guard and (restricted() or heat>0 or g.low)
        _move(a,dt)
        _pose(a)
        if g.mode!="play":break

const Sill=preload("res://code/sill.gd")
func _patrol_threshold(dt:float):
    if not w.joint or not w.joint.clear:return
    var door:Dictionary=w.sill
    var far:Dictionary=w.joint.inner if zone==0 else w.joint.outer
    var contact:Dictionary={}
    var save:=Sill.borrow(g,far.zone)
    # The outdoor collision index is live here, even for someone looking
    # into the lane from a hall. Keep birds in flight on that side too.
    if w.zone==0:w.fauna.tick(w,g.clock)
    var eye:Vector3=w.levels[w.zone].transform.affine_inverse()*w.camera.global_position
    for a in local:
        var gap:float=a.p.distance_to(far.xy)
        if gap>37.:continue
        a.mood=maxf(.0,a.mood-dt)
        a.chase=maxf(0.,a.chase-dt);a.seek=maxf(0.,a.seek-dt)
        if a.chase>0. and a.guard and heat>0 and respite<=.0:
            hunting=true;glimpse=maxf(glimpse,a.suspicion)
            a.memory=far.xy
            var target:Vector2=far.xy+far.out*.302
            if gap>.36:
                var dv:Vector2=(target-a.p).limit_length(dt*3.39)
                var prev:Vector2=a.p
                a.p=w.move(a.p,dv,.238)
                a.stride+=prev.distance_to(a.p);a.moving=a.p!=prev
                _turn(a,target-a.p,dt)
            var at:=Vector3(a.p.x,w.ground(a.p)+1.46,a.p.y)
            if not challenged and a.mood<=.0 and eye.distance_to(at)<1.47 and Sill.passage(w,at,eye,.02)==zone:
                contact=a
        else:
            a.moving=false
            if gap<3.5:_turn(a,far.xy-a.p,dt)
        _pose(a,true)
    Sill.release(g,save)
    if contact and w.can_see(g.pos,door.xy):_catch(contact)
