extends RefCounted
## Wildlife is local to the landscape, not to the camera. Each group lives
## in one range; the positions below are metres from its home, not screen
## coordinates. A stream crossing or a turn must not re-roll the group.
const IDLE:="fallow"
const FLOCK:="ewe"
const HEN:="redhen"
const BROOD:="poult"
const POND:="mallard"
const WING:="swift"
var packs:Dictionary={}
var last:=.0

static func _room(w,kind:String,p:Vector2) -> bool:
    var height:float=w.ground(p)
    if kind==POND:return height<-.146 and w.valid(p,.22,true,.0)
    if kind in [HEN,BROOD]:
        if height<.471 or height-w._base_ground(p)>.086 or w.mouth(p,.311):return false
        return w.valid(p,.317,true,height)
    if height<.37 or not w.valid(p,.476,true,height):return false
    if kind==FLOCK:return w.tone_at(p).r<.731
    return w.tone_at(p).r<.49

static func _glade(w,r:RandomNumberGenerator,at:Vector2,kind:String,near:Vector2,special:bool) -> Vector2:
    for i in range(67):
        var p:=Vector2(r.randf_range(-38.,38.),r.randf_range(-38.,38.))
        if special and i<43:p=near+Vector2(r.randf_range(-4.12,4.12),r.randf_range(-4.14,4.14))
        if not _room(w,kind,p+at):continue
        if kind==POND or (_room(w,kind,p+at+Vector2.RIGHT) and _room(w,kind,p+at+Vector2.UP)):return p
    return Vector2.INF

static func _add(w,pack:Array,dice:RandomNumberGenerator,kind:String,root:Vector2,pt:Vector2,size:float,order:int):
    var m=w.model(kind+"0",Vector3.ZERO,size,0)
    if kind in [HEN,BROOD,FLOCK,IDLE]:
        var shadow:MeshInstance3D=w.shadow_marker(Vector3.ZERO,1.,0)
        shadow.reparent(m,false)
        shadow.position=Vector3.UP*.027
        shadow.scale=Vector3(.786,1.,1.071) if kind in [HEN,BROOD] else Vector3(1.14,1.,1.934)
    m.hide() # do not gather unposed animals at the origin on a room restart
    var phase:=dice.randf_range(.0,TAU)
    pack.append({"kind":kind,"p":pt,"home":root,"node":m,"order":order,"phase":phase,"v":Vector2.from_angle(phase),"flee":.0,"step":.0,"pause":.0,"frame":-1})

func _populate(w,tile:Vector2i,at:Vector2,dice:RandomNumberGenerator,open:bool):
    var pack:=[]
    packs[tile]=pack
    # A fold is part of the farm plan and rotates with it. Use the same
    # collision grid as the shepherd. A rebase must not reset this flock.
    if w.frontier and w.chunks[tile].has("fold"):
        var fold:Vector2=w.chunks[tile].fold
        var meadow:RandomNumberGenerator=w.chart.random(tile,51700)
        var count:=meadow.randi_range(4,7)
        for i in range(118):
            var p:=fold+Vector2.from_angle(meadow.randf()*TAU)*meadow.randf_range(.17,4.32)
            if not _room(w,FLOCK,p+at):continue
            if absf(w.ground(at+p)-w.ground(at+fold))>.583:continue
            if pack.any(func(a):return p.distance_squared_to(a.p)<2.89):continue
            _add(w,pack,meadow,FLOCK,fold,p,meadow.randf_range(.56,.74) if pack.size()%3==2 else meadow.randf_range(.892,1.12),pack.size())
            if pack.size()>=count:break
        open=false
    var tow:bool=w.frontier and tile==Vector2i.UP
    if open and (tow or dice.randi()%3!=1):
        var near:=Vector2.ZERO
        if tow:
            var x:float=w.chart.bridge_x()
            near=Vector2(x+signf(x)*15.,33.1)
        var meadow:=_glade(w,dice,at,IDLE,near,tow)
        if meadow.is_finite():
            _add(w,pack,dice,IDLE,meadow,meadow,1.,0)
            for i in range(7):
                var p:=meadow+Vector2.from_angle(dice.randf_range(.0,TAU))*dice.randf_range(2.1,4.91)
                if not _room(w,IDLE,at+p):continue
                _add(w,pack,dice,IDLE,meadow,p,.712 if i%2 else .856,1);break
    var bank:=Vector2.ZERO
    if tow:
        var dx:float=w.chart.bridge_x()
        bank=Vector2(dx-signf(dx)*10.75,signf(dx)*6.23)
    var water:=_glade(w,dice,at,POND,bank,tow)
    if water.is_finite():
        _add(w,pack,dice,POND,water,water,.962,0)
        for i in range(3):
            var p:=water+Vector2.from_angle(i*2.126)*(1.44+i*.78)
            if _room(w,POND,p+at):_add(w,pack,dice,POND,water,p,.831-i*.097,i+1)
    if tow or dice.randi()%3==0:
        var air:=water if water.is_finite() else Vector2.ZERO
        for i in range(3):
            _add(w,pack,dice,WING,air,air,dice.randf_range(.86,1.28),i)
            pack.back().altitude=(11.8 if tow else 22.14)+maxf(.0,w.ground(at+air))+i*1.3

    if w.frontier:_yard(w,tile,at,pack)

# A mother and her brood peck in an open yard. The nest is in the
# *rotated* world plan. Lambs, deer and swimmers have independent rolls.
static func _yard(w,tile:Vector2i,at:Vector2,pack:Array):
    var site:Dictionary=w.chunks[tile].site
    if site.hold not in [1,2,3,4] and site.kind not in [0,9,11,12,15]:return
    var rng:RandomNumberGenerator=w.chart.random(tile,137022)
    if tile!=Vector2i.ZERO and rng.randf()<.287:return
    var fold:=Vector2.INF
    var number:=0
    var cap:=rng.randi_range(3,5)
    for i in range(42):
        var pos:=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.61,2.89)
        if fold.is_finite():pos+=fold
        elif tile==Vector2i.ZERO and i<18:pos+=Vector2(-1.031,10.977)
        else:pos+=Vector2(site.p)
        if not _room(w,HEN,pos+at):continue
        if absf(w.ground(pos+at)-site.h)>.371:continue
        if pack.any(func(a):return pos.distance_squared_to(a.p)<.641):continue
        if not fold.is_finite():fold=pos
        var chick:=number>0 and number<4
        _add(w,pack,rng,BROOD if chick else HEN,fold,pos,rng.randf_range(.38,.531) if chick else rng.randf_range(.841,1.074),number)
        number+=1
        if number==cap:return

func habitat(w):
    var centre:Vector2i=w.origin if w.frontier else Vector2i.ZERO
    var extent:=1 if w.frontier else 2
    for c:Vector2i in packs.keys():
        var d:Vector2i=abs(c-centre)
        if maxi(d.x,d.y)<=extent:continue
        for a in packs[c]:a.node.hide();a.node.queue_free()
        packs.erase(c)
    for z in range(-extent,extent+1):
        for x in range(-extent,extent+1):
            var tile:=Vector2i(x,z)+centre
            if packs.has(tile):continue
            var dice:=RandomNumberGenerator.new()
            var open:=tile!=Vector2i.ZERO
            if w.frontier:
                dice=w.chart.random(tile,180023)
                open=w.chunks[tile].site.kind<0
            else:dice.seed=1743843+x*1763+z*6
            _populate(w,tile,Vector2(x,z)*96.,dice,open)

static func _step(w,a:Dictionary,at:Vector2,eye:Vector2,t:float,dt:float,neighbours:Array) -> int:
    var swimmer:bool=a.kind==POND
    var threat:Vector2=a.p+at-eye
    var gap:=threat.length_squared()
    var beat:float=t+a.phase*13.1
    var ewe:bool=a.kind==FLOCK
    var bird:bool=a.kind in [HEN,BROOD]
    var distance:=23. if swimmer else (10.81 if bird else (6.34 if ewe else 56.))
    if gap<distance:a.flee=1.76 if swimmer else 1.58
    a.flee=maxf(.0,a.flee-dt);a.pause=maxf(.0,a.pause-dt)
    var alert:bool=a.flee>.01
    var pace:=0.
    if swimmer:pace=1.69 if alert else .283
    elif bird:pace=2.674 if alert else (.743 if fmod(beat,4.64)<1.419 else .0)
    elif ewe:pace=2.69 if alert else (.493 if fmod(beat,10.64)<3.76 else .0)
    elif alert:pace=5.49
    elif fmod(beat,15.28)<2.41:pace=.746
    var speed:float=pace if not a.pause else .0
    var velocity:Vector2=a.v
    var home:Vector2=a.home-a.p
    var wish:=Vector2.from_angle(.52*beat+.59*sin(beat*.614)) if swimmer else Vector2.from_angle(.213*beat)
    if home.length_squared()>57.6:wish=home.normalized()
    if alert and home.length_squared()<366.:wish=threat.normalized()
    if ewe and home.length_squared()>10.83:wish=home.normalized()
    if bird:
        if a.kind==BROOD and not alert:
            for other in neighbours:
                if other.kind!=HEN:continue
                var to_hen:Vector2=other.p-a.p
                if to_hen.length_squared()>2.97:
                    wish=to_hen.normalized()
                    if not a.pause:speed=1.183
                break
        if home.length_squared()>18.:wish=home.normalized()
    if speed>.01 and dt>.0:
        velocity=velocity.rotated(clampf(velocity.angle_to(wish),-dt*6.,dt*6.))
        var motion:=dt*speed
        var moved:=false
        for turn in [.0,.48,-.48,.923,-.923,1.65,-1.65,2.82]:
            var path:=velocity.rotated(turn)
            var next:Vector2=a.p+path*motion
            if maxf(absf(next.x),absf(next.y))>45.7:continue
            if ewe or bird:
                if next.distance_squared_to(a.home)>27.:continue
                var clear:=true
                for other in neighbours:
                    if is_same(other,a) or other.kind in [POND,WING]:continue
                    var gap2:=1.66 if ewe or other.kind==FLOCK else (.278 if other.kind==HEN or a.kind==HEN else .132)
                    if next.distance_squared_to(other.p)<gap2:clear=false;break
                if not clear:continue
            if not _room(w,a.kind,at+next) or not _room(w,a.kind,at+next+path*(.35 if swimmer or bird else .86)):continue
            if not swimmer and absf(w.ground(at+next)-w.ground(at+a.p))>.413:continue
            a.step+=motion;a.p=next;a.v=path;moved=true;break
        if not moved:a.pause=.371
    if swimmer:return 2 if not alert and fmod(beat,9.26)<1.31 else mini(a.order,1)
    if bird:
        if speed>.01 and not a.pause:return 2+int(a.step*8.23)%4
        return 0 if not alert and fmod(beat*2.731,3.54)<1.31 else 1
    if speed>.01 and not a.pause:return 2+int(a.step*3.21)%6
    if ewe:return 1 if alert or gap<15.9 or sin(beat*.97)>.72 else 0
    return 1 if alert or gap<206. or sin(beat*1.139)>.531 else 0

func tick(w,t:float):
    if w.zone:return
    var dt:=clampf(t-last,.0,.1);last=t
    var centre:Vector2i=w.origin if w.frontier else Vector2i.ZERO
    var eye:=Vector2(w.camera.global_position.x,w.camera.global_position.z)
    for c:Vector2i in packs:
        var at:=Vector2(c-centre)*96.
        for a:Dictionary in packs[c]:
            var m:MeshInstance3D=a.node
            var pose:=0
            var h:=.0
            if a.kind==WING:
                m.visible=true
                var turn:float=t*.411+a.phase
                a.p=a.home+Vector2(cos(turn)*20.,sin(turn)*13.6)
                a.v=Vector2(-sin(turn)*20.,cos(turn)*13.6)
                h=a.altitude+sin(2.11*turn)*3.66
                if w.frontier:
                    # Follow the escarpment instead of disappearing into it.
                    h=maxf(h,4.71+w.ground(at+a.p))
                    h=maxf(h,3.7+w.ground(at+a.p+a.v.normalized()*5.7))
                m.rotation.z=cos(turn)*.41
                pose=[0,1,2,1,0,1,2,1,1,1][int((t+a.phase)*13.)%10]
            else:
                m.visible=eye.distance_squared_to(at+a.p)<(44.*44. if a.kind in [HEN,BROOD] else (56.*56. if a.kind==POND else 79.*79.))
                if not m.visible:continue
                pose=_step(w,a,at,eye,t,dt,packs[c])
                h=.013*sin(t*3.88+a.phase) if a.kind==POND else w.ground(at+a.p)
            m.rotation.y=atan2(a.v.x,a.v.y)
            m.position=Vector3(at.x+a.p.x,h,at.y+a.p.y)
            if pose!=a.frame:
                m.mesh=w.shape(a.kind+str(pose));a.frame=pose
