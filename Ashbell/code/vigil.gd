extends RefCounted
## There is no global theft trigger. A resident has to see the act; the news
## propagates by ear. Suspicion decays, fines and changes of allegiance persist.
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
var late:=false

func prepare(game):
    g=game
    w=g.land
    for src in w.data.people:
        var a:Dictionary=src.duplicate(true)
        a.k="person"
        a.live=true
        a.style=int(src.style)
        a.dye=int(w.livery.get(a.id,0))
        a.zone=int(src.zone)
        a.guard=a.job in BADGES
        a.day=_points(src.route)
        a.night=_points(src.late)
        a.high=[1.79,1.87,1.69,1.93,1.82,1.74][a.style]
        a.node=w.villager(a.style,Vector3.ZERO,a.high,a.zone)
        a.shadow=w.shadow_marker(Vector3.ZERO,1.24,a.zone)
        a.salt=float(people.size())*.374
        people[a.id]=a
    load_state({})

func _points(src:Array) -> PackedVector2Array:
    var result:=PackedVector2Array()
    for row in src:result.append(Vector2(row[0],row[1]))
    return result

func state() -> Dictionary:
    var result:={"heat":heat,"alarm":alarm,"zone":zone,"last":last_crime,"people":{}}
    for a in people.values():
        result.people[a.id]=[a.p.x,a.p.y,a.face.x,a.face.y,a.way,a.pause,a.seek,a.memory.x,a.memory.y,a.suspicion,a.chase,a.mood]
    return result

func load_state(state:Dictionary):
    zone=-1
    heat=int(state.get("heat",0))
    last_crime=state.get("last","")
    alarm=0.
    late=w.time_of_day>=18.5 or w.time_of_day<6.7
    for a in people.values():
        a.path=a.night if late else a.day
        a.way=1%a.path.size()
        a.p=a.path[0]
        a.face=a.p.direction_to(a.path[a.way])
        a.stride=a.salt
        a.pause=fposmod(a.salt,.826)
        a.seek=.0
        a.memory=a.p
        a.suspicion=.0
        a.mood=.0
        a.chase=.0
        a.next_check=.0
        a.waypoints=[]
        a.stuck=0.
        a.repath=0.
        a.sees=false
        a.flee=false
        a.moving=false
        a.track=0
        a.distance=0.
        var v:Array=state.get("people",{}).get(a.id,[])
        if v.size()>=12:
            a.p=Vector2(v[0],v[1]);a.face=Vector2(v[2],v[3]);a.way=int(v[4])%a.path.size()
            a.pause=v[5];a.seek=v[6];a.memory=Vector2(v[7],v[8]);a.suspicion=v[9];a.chase=v[10];a.mood=v[11]
        a.node.visible=false
        a.shadow.visible=false
    arrive()
    if state.get("zone",-2)==zone:alarm=state.get("alarm",0.)

func arrive():
    if zone!=w.zone:alarm=0.
    zone=w.zone
    local.clear()
    hunting=false
    wary=false
    glimpse=.0
    for a in people.values():
        if a.zone!=zone:continue
        a.p=w.free_spot(a.p,.237)
        a.next_check=.0
        a.track=0
        a.waypoints.clear()
        local.append(a)
        _pose(a)

func _pose(a:Dictionary):
    var eye:Vector2=g.pos-a.p
    a.distance=eye.length()
    var show:bool=a.distance<66.
    a.node.visible=show
    a.shadow.visible=show
    if not show:return
    var front:float=eye.normalized().dot(a.face)
    var bearing:=0 if front>.49 else (2 if front<-.49 else (1 if eye.cross(a.face)>0. else 3))
    var frame:=floori(a.stride*4.21)%8 if a.moving else 8+floori((g.clock+a.salt)*2.41)%4
    a.node.mesh=w.townsfolk(a.style,bearing,frame,a.dye)
    var base:Vector3=Vector3(a.p.x,w.ground(a.p),a.p.y)
    a.node.position=base
    a.shadow.position=base+Vector3.UP*.027

func schedule():
    var night:bool=w.time_of_day>=18.5 or w.time_of_day<6.7
    if late==night:return
    late=night
    for a in people.values():
        a.path=a.night if late else a.day
        a.way=0
        a.pause=0.
        a.waypoints.clear()

func _sees(a:Dictionary,target:Vector2,quiet:=false) -> bool:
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

func hear(at:Vector2,loud:float):
    if zone!=w.zone:return
    for a in local:
        if a.chase>0. or a.p.distance_to(at)>loud:continue
        var r:float=a.p.distance_to(at)
        if r>loud*.41 and not w.can_see(a.p,at):continue
        a.pause=0.
        a.memory=at
        a.face=a.p.direction_to(at)
        a.next_check=0.
        if loud>7.12 or a.guard and loud>4.26:
            a.seek=clampf(1.46+loud*.31,2.1,6.81)
            a.waypoints.clear()
            a.flee=(not a.guard and loud>15.8)
            if a.flee:a.memory=a.p-a.face*4.17
        else:a.pause=.63

func crime(at:Vector2,severity:int,seen_by:Dictionary={}) -> bool:
    var witness:=seen_by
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
    alarm=12.
    g.flags.reported=true
    g.dirty=true
    g.sound.play("bell3",.44,.93)
    hear(g.pos,22.)
    for a in local:
        if a.guard and a.p.distance_to(at)<24.:
            a.chase=9.18
            a.suspicion=1.
            a.memory=g.pos
            a.next_check=.0
    g.toast("Свидетель: "+last_crime+". Дозор поднят!",2.3)
    return true

func clear_record():
    heat=0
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
    var active:bool=restricted() or heat>0
    a.sees=_sees(a,g.pos,true)
    var chase:bool=a.guard and active
    if a.sees and chase:
        a.suspicion=minf(1.,a.suspicion+dt*(.412+1.79*g.life.exposure+(.63 if alarm>0. else 0.)))
        if a.suspicion>.23:
            a.face=a.p.direction_to(g.pos)
            a.seek=2.8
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

func _move(a:Dictionary,dt:float):
    a.moving=false
    a.repath=maxf(0.,a.repath-dt)
    if a.pause>0. and a.chase<=0.:
        a.pause-=dt
        return
    var interrupted:bool=a.chase>0. or a.seek>0.
    var dest:Vector2=a.memory if interrupted else a.path[a.way]
    var speed:float=3.64 if a.chase>0. else (2.22 if a.seek>0. else (.881 if a.guard else .632)+fposmod(a.salt,.44))
    var stop:float=(.97 if a.chase>0. else 1.03) if interrupted else .21
    if a.p.distance_to(dest)<stop:
        if interrupted:
            if a.chase>0.:
                if a.sees and a.p.distance_to(g.pos)<1.27 and a.mood<=0.:
                    _catch(a)
                elif not a.sees:a.face=a.face.rotated(1.13*dt)
            elif a.seek<1.3:a.face=a.face.rotated(1.41*dt)
        else:_next(a)
        return
    if a.waypoints and a.p.distance_to(a.waypoints[0])<.049:a.waypoints.pop_front()
    var goto:Vector2=a.waypoints[0] if a.waypoints else dest
    var dir:Vector2=a.p.direction_to(goto)
    # A remote update can cover more than the waypoint radius in a tick.
    # Stop at the intermediate node rather than ping-pong around the target.
    var stride:=minf(speed*dt,a.p.distance_to(goto))
    var travel:=dir*stride
    var next:Vector2=w.move(a.p,travel,.238)
    var gap:float=a.p.distance_to(next)
    if gap<stride*.37:
        a.stuck+=dt
        if a.stuck>.24 and a.repath<=0.:_route(a,dest)
        if a.stuck>2.31:
            a.stuck=0.
            if not interrupted:_next(a)
        return
    a.stuck=maxf(.0,a.stuck-dt*.53)
    var last:=floori(a.stride*.836)
    a.stride+=gap
    if a.distance<15.4 and last!=floori(a.stride*.836):g.sound.steps(next,a.guard,interrupted)
    a.face=a.p.direction_to(next)
    a.p=next
    a.moving=true

func _next(a:Dictionary):
    a.way=(a.way+1)%a.path.size()
    a.pause=(1.14 if a.guard else 2.46)+fposmod(a.salt,1.3)
    a.waypoints.clear()

func _catch(a:Dictionary):
    if g.mode!="play" or g.combat.danger>0. or heat<=0:return
    a.mood=8.
    g.pact.challenge(a)

# Townsfolk use a communal ward. A spell that hits a bystander breaks
# against it. A reported incident still needs an actual line of sight.
func intercept(point:Vector3) -> bool:
    for a in local:
        if not a.node.visible or a.p.distance_squared_to(Vector2(point.x,point.z))>.131:continue
        var h:float=point.y-a.node.position.y
        if h<.03 or h>a.high:continue
        g.sound.at("ward",point,.48,1.24)
        if alarm<=.0:crime(a.p,1)
        hear(a.p,16.8)
        return true
    return false

func description(a:Dictionary) -> String:
    if behind(a):
        if a.job=="warden" and not g.flags.has("captain_key"):return "Снять ключ с пояса"
        if a.guard and heat>0:return "Отвлечь дозорного"
        if not g.flags.has("pocket/"+a.id):return "Обчистить карман · "+a.name.get_slice(",",0)
    return a.name

func behind(a:Dictionary) -> bool:
    return g.low and a.p.direction_to(g.pos).dot(a.face)<-.37 and a.p.distance_to(g.pos)<1.93 and a.chase<=0.

func meet(a:Dictionary):
    if g.combat.danger>.0:
        g.toast("Сейчас не до разговора")
        return
    if behind(a):
        if a.job=="warden" and not g.flags.has("captain_key"):
            g.flags.captain_key=true
            crime(g.pos,2)
            g.toast("Латунный ключ от решётки")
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
        else:g.pact.talk(a);return
        g.dirty=true
        g.sound.play("leaf",.27,.93)
        g.life.sound_at(g.pos,1.07)
        return
    a.pause=2.61
    a.face=a.p.direction_to(g.pos)
    _pose(a)
    if a.guard and heat>0:_catch(a)
    else:g.pact.talk(a)

func update(dt:float):
    if zone!=w.zone:arrive()
    schedule()
    alarm=maxf(0.,alarm-dt)
    glimpse=0.
    hunting=false
    wary=false
    for a in local:
        a.distance=a.p.distance_to(g.pos)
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
        if a.distance<1.52 and a.sees and not a.guard and a.seek<=0. and not g.low:
            a.pause=.15
            a.face=a.p.direction_to(g.pos)
        _move(a,dt)
        _pose(a)
        if g.mode!="play":break
