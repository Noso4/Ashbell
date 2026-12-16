extends RefCounted
## The encounter director. Time advances only in exploration, never behind a map or dialogue.
var g
var world
var units:=[]
var orbs:=[]
var sparks:=[]
var target:Dictionary={}
var boss:Dictionary={}
var danger:=0.
var ward:=false
var guard_blend:=0.
var perfect:=0.
var blocked:=0.
var hit_flash:=0.
var harm:=0.
var direction:=0.
var healing:=0.
var cast:=0.
var stun:=0.
var lock:=.0
var roll:=0.
var roll_cd:=0.
var roll_vector:=Vector2.ZERO
var resonance:=0.
var wave_cd:=0.
var held:=false
var guarding:=false
var medicine_cd:=0.
var spent:=0.
var hit_tick:=0.
var circles:=[]
var waves:=[]
var choir:=preload("res://code/choir.gd").new()
var ring_mat:=ShaderMaterial.new()
const NAMES={"lord":"Олений король", "revenant":"Безгласный", "moth":"Багровая ночница"}
const MAX_LIFE={"lord":672., "revenant":85., "moth":52.}
const HEIGHT={"lord":4.6, "revenant":2.42, "moth":.94}
const RADIUS={"lord":1.42, "revenant":.58, "moth":.62}

func prepare(game):
    g=game
    world=g.land
    choir.prepare(g)
    ring_mat.shader=preload("res://shaders/ring.gdshader")
    for area in range(world.levels.size()):
        world.set_zone(area)
        for src in world.data.foes:
            if int(src.zone)!=area:continue
            enlist(src,Vector2(src.pt[0],src.pt[2]))
    world.set_zone(0)
    reset()

func enemy(tag:String) -> Dictionary:
    for a in units:
        if a.id==tag:return a
    return {}

func reset():
    cancel()
    for a in units:revive(a)

func enlist(src:Dictionary,spot:Vector2) -> Dictionary:
    var area:int=world.zone
    var p:Vector2=world.free_spot(spot,.34)
    var base:=Vector3(p.x,world.ground(p),p.y)
    var high:float=HEIGHT[src.k]
    var body=world.performer(src.k,base,high)
    var halo=world.thing("halo",base,1.9,14)
    var shadow=world.shadow_marker(base,high*(1.37 if src.k=="moth" else .67))
    var foe={"node":body,"halo":halo,"shadow":shadow,"area":area,"k":src.k,"id":src.id,"home":p,"p":p,"max":MAX_LIFE[src.k],"high":high,"seed":src.seed if src.has("seed") else randf()*21.,"delta":.0}
    units.append(foe)
    return foe

func revive(a:Dictionary):
    var seen:bool=g.flags.has(a.id)
    a.alive=not seen
    a.node.visible=not seen
    a.shadow.visible=not seen
    a.halo.visible=false
    a.p=a.home
    a.hp=a.max
    a.phase=0
    a.rift_timer=3.4
    a.timer=.0
    a.awaiting=.9
    a.angry=false
    a.charge=0.
    a.prep=1.
    a.swing=-1.
    a.flinch=0.
    a.glint=0.
    a.left=1 if randf()>.5 else -1
    a.vision=0.
    a.clear=false
    a.last=0.
    a.memory=a.home
    a.face=Vector2.DOWN.rotated(.87*sin(a.home.x*1.13+a.home.y))
    a.seek=.0
    a.soaked=.0
    a.notice=.0
    a.visible_now=false
    a.target_dir=Vector3.ZERO
    choir.reset(a)
    if a.area==world.zone:_stance(a)

func leave_effects(walking:=false):
    if not walking:_clear_flights()
    for c in waves:c.mesh.queue_free()
    waves.clear()
    for c in circles:c.mesh.queue_free()
    circles.clear()
    target={}
    boss={}
    world.flare_sources.fill(Vector4.ZERO)

func _clear_flights():
    for a in orbs:
        a.node.queue_free()
        a.halo.queue_free()
    for a in sparks:a.node.queue_free()
    orbs.clear();sparks.clear()

func cancel():
    leave_effects()
    held=false
    guarding=false
    ward=false
    guard_blend=0.
    world.flare_sources.fill(Vector4.ZERO)
    danger=0.
    cast=0.
    roll=0.
    harm=0.
    healing=0.
    resonance=0.
    lock=0.
    spent=0.
    perfect=0.
    blocked=0.
    stun=0.
    hit_flash=0.
    roll_cd=0.
    wave_cd=0.
    medicine_cd=0.

func _stance(a:Dictionary):
    var p:Vector2=a.p
    var h:float=world.ground(p)
    var t:float=world.exposure(g.clock)+a.seed
    var flying:bool=a.k=="moth"
    var f:=1.11+sin(t*2.6)*.216 if flying else 0.
    if flying and a.flight>0.:f-=.64*sin(PI*a.flight/a.dash_time)
    var v:=Vector3(p.x,h,p.y)
    a.node.position=v+Vector3.UP*f
    a.shadow.position=v+Vector3.UP*.043
    var scale:float=a.high
    var swing:float=1.-smoothstep(0.,.39,a.swing) if a.swing>=0. else 0.
    var charge:float=clampf(a.charge,.0,1.)
    var clip:="wait"
    var cel:=floori(t*1.25)
    if flying:
        clip="flap"
        cel=floori((g.clock+a.seed)*9.)
    elif a.glint>0.:
        clip="hurt"
        cel=int(a.glint<.061)
    elif a.charge>0.:
        clip="summon"
        cel=clampi(floori(6.*(1.-a.charge/maxf(.01,a.prep))),0,4)
    elif swing>0.:
        clip="release"
        cel=clampi(int(a.swing*13.),0,4)
    elif a.angry or a.p.distance_to(a.home)>.54:
        clip="advance"
        cel=floori((g.clock+a.seed)*(10. if a.phase else 7.))
    a.node.rotation.y=atan2(a.face.x,a.face.y)
    world.gesture(a.node,clip,cel,19 if a.glint>0. else (20 if charge>0. or a.phase>0 and a.k=="lord" else 18))
    a.halo.visible=a.angry and (charge>0 or swing>0. or a.k=="lord")
    a.halo.position=a.node.position+Vector3.UP*scale*.62
    a.halo.scale=Vector3.ONE*scale*(1.03+.45*charge+.16*sin(1.37*t))

func focus_point(a:Dictionary) -> Vector3:
    return a.node.position+Vector3.UP*(a.high*.53)

func aim() -> Dictionary:
    var eye:Vector3=world.camera.position
    var look:Vector3=-world.camera.transform.basis.z
    var best:Dictionary={}
    var score:=2.
    for a in units:
        if a.area!=world.zone or not a.alive:continue
        var d:Vector3=focus_point(a)-eye
        var r:=d.length()
        if r>27.5 or r<.1:continue
        var reach:float=(.65*RADIUS[a.k]+.23)/r+.064
        var value:=look.angle_to(d)
        if value<reach and value+.0016*r<score and world.can_see(g.pos,a.p):
            score=value+.0016*r
            best=a
    if best:
        var focus:=focus_point(best)
        var src:=_origin(eye)
        if g.names.in_front(eye,look,eye.distance_to(focus)) or g.names.in_front(src,src.direction_to(focus),src.distance_to(focus)):return {}
    return best

func _origin(eye:Vector3) -> Vector3:
    return eye+world.camera.transform.basis.x*.16-Vector3.UP*.117

func spend(n:float) -> bool:
    if g.mana<n: return false
    g.mana-=n
    spent=.36
    return true

func cast_spell():
    if lock>0. or ward or roll>.07:return
    if not spend(7.):
        if held:lock=.17
        return
    held=true
    g.life.sound_at(g.pos,14.2,true)
    g.life.bright=1.
    cast=.31
    lock=.355
    hit_tick=.0
    var eye:Vector3=world.camera.position
    var right:Vector3=world.camera.transform.basis.x
    var src:=_origin(eye)
    var forward:Vector3=-world.camera.transform.basis.z
    target=aim()
    if target:
        forward=src.direction_to(focus_point(target))
        var err:=Vector3.ZERO
        if target.k=="moth" and target.angry:err=right*.048*target.left
        forward=(forward+err).normalized()
    elif g.prompt.get("k","")=="crate":
        # Against a doorjamb the offset of the hand could fire a visible
        # shot into the wall. Follow the sight line for a selected crate;
        # intervening props are still hit normally, never bypassed.
        src=eye
    var power:float=g.bag.attack()
    _orb(src,forward,32.5,power,true)
    g.sound.play("cast",.48,randf_range(.94,1.09))

func start_ward():
    if blocked>0. or g.mana<6. or roll>.01: return
    if not ward:
        perfect=.42 if g.bag.worn(2) else .32
        g.sound.play("ward",.25,.76)
    ward=true
    guarding=true

func sprint(d:Vector2):
    if roll_cd>.01 or not spend(13. if g.bag.worn(8) else 16.):return
    if d.length()<.01:d=-g.forward()
    roll_vector=d.normalized()
    g.life.sound_at(g.pos,13.11,true)
    roll=.285
    roll_cd=g.bag.dash_delay()
    ward=false
    stun=maxf(stun,.358)
    g.sound.play("dash",.53)

func drink():
    if g.vials<=0:
        g.toast("Фляга пуста. Поищите звездоцвет.")
        return
    if medicine_cd>0. or g.hp>=g.max_hp():return
    g.vials-=1
    g.hp=minf(g.max_hp(),g.hp+g.bag.medicine())
    healing=.74
    medicine_cd=1.19
    g.sound.play("heal",.55)

func gust():
    if wave_cd>0.:return
    if not spend(31.):
        g.toast("Для порыва нужно 31 ед. света",1.8)
        return
    resonance=.76
    g.life.gust()
    wave_cd=g.bag.wave_delay()
    stun=maxf(stun,.41)
    g.sound.play("wave",.87)
    g.impulse=.15
    g.houses.pulse()
    for a in units:
        if a.area==world.zone and a.alive and a.p.distance_to(g.pos)<7.2 and world.can_see(g.pos,a.p):
            a.p=world.move(a.p,g.pos.direction_to(a.p)*1.44,.32)
            strike(a,35.+g.power*6.+(10. if g.bag.worn(3) else 0.),.89)
    for b in orbs:
        if not b.ally and b.at.distance_to(world.camera.position)<8.2:
            b.expire=0.
            burst(b.at,false,5)
    var here:Vector3=world.camera.position
    for i in range(26):
        var dx:=Vector3(cos(TAU*i/26.),randf_range(-.09,.14),sin(TAU*i/26.))
        particle(here+dx*1.25,dx*7.,false,.76,.2)
    g.echoes.bridge()

func _orb(at:Vector3,d:Vector3,speed:float,damage:float,ally:bool,source:=""):
    var size:=.39 if ally else .57
    var bolt=world.thing("crystal" if ally else "fire2",at-Vector3.UP*size*.5,size,11 if ally else 12)
    var light=world.thing("halo",at,size*4.32,15 if ally else 14)
    orbs.append({"zone":world.zone,"source":source,"at":at,"v":d*speed,"power":damage,"ally":ally,"expire":(1.16 if ally else 4.8),"node":bolt,"halo":light,"height":size,"tail":.0})

func particle(p:Vector3,v:Vector3,hot:bool,lifetime:float,size:float):
    if sparks.size()>100:return
    var item=world.thing("fire1" if hot else "crystal",p,size,12 if hot else 11)
    sparks.append({"node":item,"v":v,"time":lifetime,"scale":size})

func burst(p:Vector3,hot:bool,count:int):
    for i in range(count):
        var d:=Vector3(randf_range(-1.7,1.7),randf_range(-.7,2.4),randf_range(-1.7,1.7))
        particle(p,d,hot,randf_range(.24,.85),randf_range(.05,.21))

# The three resonances change how *any* restless spirit can be approached.
# A quiet dismissal leaves health untouched and does not alert neighbours.
func cadence(a:Dictionary) -> String:
    if a.area!=world.zone or not a.alive or a.k=="lord" or a.p.distance_to(g.pos)>3.24:return ""
    if a.soaked>0. and g.flags.has("tide"):return "tide"
    if not a.angry and g.low and g.flags.has("sky") and a.face.dot(a.p.direction_to(g.pos))<-.32:return "sky"
    if not g.flags.has("heat"):return ""
    var foot:=Vector3(a.p.x,world.ground(a.p),a.p.y)
    for light in world.active_lamps:
        if light.flame and light.lit and foot.distance_to(light.spot)<3.23:return "heat"
    for p in g.life.pools:
        if p.zone==world.zone and p.k in g.life.BURNING and foot.distance_to(p.spot)<2.44:return "heat"
    return ""

func soothe(a:Dictionary):
    var tone:=cadence(a)
    if tone.is_empty():return
    g.flags["spared/"+a.id]=true
    g.sound.play("wind"+str(1+g.pact.TONES.find(tone)),.51,1.04)
    _depart(a,focus_point(a),true)
    g.toast("Дух отпущен   ·   Искры +2",2.3)

func _depart(a:Dictionary,p:Vector3,gently:=false):
    a.alive=false
    choir.interrupt(a)
    a.angry=false
    a.timer=.63
    world.gesture(a.node,"fade",0,19)
    a.shadow.visible=false
    a.halo.visible=false
    if is_same(a,target):target={}
    g.flags[a.id]=true
    g.dirty=true
    var drop:int=9 if a.k=="lord" else 2
    g.ash+=drop
    g.mana=minf(g.max_mana(),g.mana+21.)
    burst(p,false,16)
    if gently:
        for b in orbs:
            if b.source==a.id and not b.ally:b.expire=0.
        return
    g.sound.play("break",.75,.81)
    if a.k=="lord":
        if world.frontier:g.landmark("Заступник рассыпался","ИСКРЫ   +9")
        else:g.landmark("Корона пала","ПОДНИМИТЕСЬ К ОКНУ РАССВЕТА")
        g.sync_entities()
        for item in circles:item.mesh.queue_free()
        circles.clear()
        boss={}
        for b in orbs:
            if not b.ally:b.expire=0.
    else:g.toast("Искры   +"+str(drop),1.34)

func strike(a:Dictionary,amount:float,stagger:float=.17):
    if not a.alive:return
    if a.soaked>0. and a.k!="lord":amount*=1.46
    a.hp-=amount
    # A fresh hit can provoke a retreating spirit, footsteps alone cannot.
    a.returning=false
    a.glint=.115
    a.flinch=stagger
    if stagger>.35 or a.k!="lord" and randf()<.18:choir.interrupt(a)
    a.angry=true
    a.last=4.37
    if world.zone!=g.watch.zone and world.sill:a.memory=world.sill.xy
    elif choir.sight(a):a.memory=g.pos
    elif a.p.distance_squared_to(g.life.last_noise)<256.:a.memory=g.life.last_noise
    hit_flash=.21
    g.sound.play("hit",.58,randf_range(.86,1.05))
    var p:Vector3=focus_point(a)
    burst(p,true,6)
    if a.hp<=0.:_depart(a,p)
    elif a.hp<a.max*.57 and a.phase==0 and a.k=="lord":
        a.phase=1
        a.awaiting=.89
        a.rift_timer=.39
        choir.interrupt(a)
        g.sound.play("wind3",.76,.63)
        g.toast("Заступник взывает к огню" if world.frontier else "Король взывает к огню",2.7)

func hurt(value:float,source:Vector3,attacker:Dictionary={}) -> bool:
    if stun>0. or g.mode!="play":return false
    var delta:=Vector2(source.x,source.z)-Vector2(g.pos)
    var facing:float=g.forward().dot(delta.normalized())
    if ward and facing>-.05:
        if perfect>.0:
            stun=.31
            g.mana=minf(g.max_mana(),g.mana+24.)
            g.sound.play("ward",.9,1.08)
            resonance=.35
            g.impulse=.055
            g.toast("Отражение",.87)
            if attacker: strike(attacker,29.+g.power*4.,.79)
            return true
        elif spend(9.):
            value*=.14
            g.sound.play("ward",.36,.66)
        else:
            ward=false
            blocked=1.88
            g.toast("Оберег погас",1.3)
    value*=1.-g.bag.mitigation()
    if g.gentle:value*=.44
    g.hp=maxf(0.,g.hp-value)
    g.impulse=clampf(value*.007,.04,.22)
    stun=.46
    harm=.59
    direction=g.forward().angle_to(delta)
    g.sound.play("hurt",.73,randf_range(.86,1.11))
    if g.hp<=0.:g.collapse()
    return false

func _volley(a:Dictionary,after:=false):
    var at:=focus_point(a)
    var d:Vector3=Vector3(a.target_dir).normalized()
    var count:=1
    var speed:=6.58
    var power:=18.
    var shift:=0.
    if a.k=="lord":
        count=5 if a.phase else 3
        power=25.
        speed=7.5 if a.phase else 6.53
        if a.pattern=="cross":
            count=4 if after else 3
            speed=7.17 if after else 7.71
            power=19.
            if not after:a.echo=.58
    elif a.k=="moth":
        count=3
        power=14.
        speed=5.57
        if a.pattern=="pair":
            count=1
            speed=7.31
            power=11.
            if after:shift=.047*a.left
            else:a.echo=.61
    for i in range(count):
        var e:float=i-(count-1)*.5
        var aim_dir:=d.rotated(Vector3.UP,.184*e+shift)
        _orb(at+aim_dir*.33,aim_dir,speed,power,false,a.id)
    g.sound.at("fury",at,.69 if a.k=="lord" else .47,.82 if a.k=="lord" else 1.11,32.)

func _release(a:Dictionary):
    a.swing=.0
    var large:bool=a.k=="lord"
    a.awaiting=float(choir.BEAT[a.pattern][1])*(.78 if large and a.phase else 1.)
    a.left=-a.left
    # Recheck the ray at the moment of release, not just when the actor
    # noticed us. A well-timed steam cloud may spoil even a royal volley.
    if not a.clear or not choir.sight(a):
        g.sound.at("dash",focus_point(a),.27,.71)
        return
    match a.pattern:
        "sweep":
            var delta:Vector2=g.pos-a.p
            var height:float=g.feet-world.ground(a.p)
            if delta.length()<(4.1 if large else 2.74) and a.heading.dot(delta.normalized())>.21 and height<(2.3 if large else 1.14):
                hurt(34. if large else 24.,focus_point(a),a)
            else:g.sound.at("dash",focus_point(a),.31,.68)
        "rush","dive":
            a.dash_time=.46 if a.pattern=="rush" else .36
            a.flight=a.dash_time
            g.sound.at("dash",focus_point(a),.58,1.12)
        "peal":_wave(a)
        _:_volley(a)

func _rush(a:Dictionary,dt:float):
    var dash:bool=a.pattern=="rush"
    var step:float=minf(a.flight,dt)*(11.7 if dash else 10.4)
    a.flight=maxf(.0,a.flight-dt)
    var old:Vector2=a.p
    var at:Vector2=world.move(old,a.heading*step,.34)
    # Sweep the whole segment, even on a slow frame, and stop at cover.
    var contact:=Geometry2D.get_closest_point_to_segment(g.pos,old,at)
    if contact.distance_to(g.pos)<.92 and absf(g.feet-world.ground(contact))<1.31 and choir.sight(a):
        a.flight=0.
        hurt(22. if dash else 15.,focus_point(a),a)
        a.p=old
    else:
        if old.distance_to(at)<step*.69:a.flight=0.
        a.p=at
    a.swing=.12
    particle(focus_point(a),Vector3.UP*.43,true,.28,.37)

func _wave(a:Dictionary):
    var at:Vector2=a.p
    var mesh=world.shadow_marker(Vector3(at.x,world.ground(at),at.y),.6)
    var mat:=ShaderMaterial.new()
    mat.shader=preload("res://shaders/peal.gdshader")
    mesh.material_override=mat
    mesh.extra_cull_margin=14.
    mesh.visibility_range_end=36.
    waves.append({"at":at,"mesh":mesh,"source":a,"radius":.23,"passed":false})
    g.sound.at("wind3",focus_point(a),.67,.74,34.)

func _waves(dt:float):
    for i in range(waves.size()-1,-1,-1):
        var c:Dictionary=waves[i]
        var prev:float=c.radius
        c.radius+=dt*7.12
        if c.radius>14.48 or not c.source.alive:
            c.mesh.queue_free();waves.remove_at(i);continue
        c.mesh.scale=Vector3.ONE*((c.radius+.12)*2.)
        c.mesh.material_override.set_shader_parameter("wave_size",c.radius+.12)
        var d:float=g.pos.distance_to(c.at)
        if not c.passed and d<=c.radius+.29 and d>prev-.86:
            c.passed=true
            if g.feet-world.ground(g.pos)<.57 and world.can_see(c.at,g.pos):hurt(24.,focus_point(c.source),c.source)
        if ticks_signal(c.radius,dt):
            var angle:float=c.radius*8.2
            var spot:Vector2=c.at+Vector2.from_angle(angle)*c.radius
            particle(Vector3(spot.x,world.ground(spot)+.04,spot.y),Vector3.UP*1.43,true,.34,.24)

func warning() -> Dictionary:
    var soon:=10.
    var chosen:Dictionary={}
    for a in units:
        if not a.alive or a.area!=world.zone or a.charge<=0. or a.pattern.is_empty() or not a.clear:continue
        if a.charge<soon and not world.camera.is_position_behind(world.tripod.transform*focus_point(a)):
            chosen=a;soon=a.charge
    return chosen

func _hostile(a:Dictionary,dt:float):
    var dist:float=a.p.distance_to(g.pos)
    var large:bool=a.k=="lord"
    var flying:bool=a.k=="moth"
    a.soaked=maxf(0.,a.soaked-dt)
    if a.area==0 and choir.return_home(a,dt):
        _stance(a)
        return
    if dist>36. and not a.angry and a.seek<=0. and a.p.distance_squared_to(a.home)<.31:return
    var awareness:=25.4 if large else (9.5 if flying else 10.46)
    a.vision-=dt
    if a.vision<=0.:
        a.clear=dist<(30. if large else 18.) and choir.sight(a)
        a.vision=randf_range(.092,.166)
    var cone:float=a.face.dot(a.p.direction_to(g.pos))
    var range_scale:float=.26+1.16*g.life.exposure
    var visible:bool=a.clear and (large or dist<1.13 or ((cone>(-.05 if flying else .23) or a.angry) and dist<awareness*range_scale))
    # Do not acquire an unsuspecting traveller at a threshold. But a spirit
    # the player has already provoked needs sight to stop at duelling range.
    if visible and (g.arrival_grace<=0. or a.angry):
        a.notice=minf(1.,a.notice+dt*(.57+g.life.exposure*2.68))
        if large or a.angry or a.notice>=1. or dist<1.14:
            a.memory=g.pos
            if not a.angry:choir.signal_peers(a)
            a.angry=true
            if a.charge<=0. and a.flight<=0.:a.face=a.p.direction_to(g.pos)
            a.velocity=a.velocity.lerp(g.vel,clampf(dt*8.3,0.,1.))
            a.seek=.0
            a.last=3.2
    else:
        a.notice=maxf(.0,a.notice-dt*.53)
        a.last-=dt
        a.clear=false
    if a.last<=0. and a.angry:
        a.angry=false
        choir.interrupt(a)
        a.velocity=Vector2.ZERO
        a.seek=3.16
    a.flinch=maxf(0.,a.flinch-dt)
    a.glint=maxf(0.,a.glint-dt)
    if a.swing>=0.:a.swing+=dt
    if not a.angry:
        if a.seek>0.:
            a.seek=maxf(.0,a.seek-dt)
            if a.p.distance_to(a.memory)>.72:
                a.face=a.p.direction_to(a.memory)
                choir.step(a,a.memory,1.75,dt)
            else:a.face=a.face.rotated(dt*1.15)
        elif a.p.distance_to(a.home)>.54:
            a.face=a.p.direction_to(a.home)
            choir.step(a,a.home,1.3,dt)
        else:a.face=a.face.rotated(dt*.34)
        a.hp=minf(a.max,a.hp+2.7*dt)
        _stance(a)
        return
    danger=2.34
    if large:
        boss=a
        if a.phase:
            a.rift_timer-=dt
            if a.rift_timer<=0. and a.clear and choir.sight(a):
                sigil_underfoot(a)
                a.rift_timer=5.37
    a.awaiting=maxf(0.,a.awaiting-dt)
    if a.flight>0.:
        _rush(a,dt)
        _stance(a)
        return
    if a.echo>0.:
        a.echo=maxf(0.,a.echo-dt)
        if a.echo<=0. and a.clear and choir.sight(a):_volley(a,true)
        _stance(a)
        return
    if a.flinch>0. and not large and a.charge<=0.:
        _stance(a)
        return
    if a.charge>0.:
        a.charge=maxf(0.,a.charge-dt)
        if a.pattern in ["rush","dive"] and ticks_signal(a.charge,dt):
            var step:float=1.-a.charge/a.prep
            var point:Vector2=a.p+a.heading*step*(5.3 if a.pattern=="rush" else 3.7)
            if world.valid(point,.07):particle(Vector3(point.x,world.ground(point)+.07,point.y),Vector3.UP*.38,true,.41,.25)
        if a.charge<=0.:_release(a)
    elif a.awaiting<=0. and a.clear and dist<=(19. if large else 11.68) and choir.ready(a) and choir.sight(a):
        choir.begin(a,dist)
    else:
        var speed:float=(2.51 if a.phase else 1.92) if large else (2.42 if flying else 1.82)
        choir.step(a,a.memory,speed,dt,true)
    _stance(a)

func _hit_orb(b:Dictionary) -> bool:
    var p:Vector3=b.at
    if b.ally:
        if g.watch.intercept(p,b.power) or g.houses.impact(p) or g.life.spell(p):return true
        for a in units:
            if a.area!=world.zone or not a.alive:continue
            var v:=p-focus_point(a)
            var r:float=RADIUS[a.k]
            if v.x*v.x+v.z*v.z<r*r and absf(v.y)<a.high*.5+.26:
                strike(a,b.power)
                return true
    elif world.zone==g.watch.zone:
        var delta:Vector3=p-world.camera.position
        if delta.x*delta.x+delta.z*delta.z<.287 and delta.y<.38 and delta.y> -1.41:
            if hurt(b.power,p-b.v*.26):
                b.ally=true
                b.power+=18.
                b.v=-b.v.normalized()*20.4
                b.node.mesh=world.shape("crystal")
                b.node.material_override=world.material(11,0,Vector4.ZERO,world.zone!=0)
                b.halo.material_override=world.material(15,0,Vector4.ZERO,world.zone!=0)
                return false
            return true
    var h:=Vector2(p.x,p.z)
    return not world.valid(h,.042,true,p.y) or world.ground(h)>p.y-.03

const Sill=preload("res://code/sill.gd")
func _update_orbs(dt:float):
    var count:=0
    world.flare_sources.fill(Vector4.ZERO)
    for j in range(orbs.size()-1,-1,-1):
        var b:Dictionary=orbs[j]
        var save:=Sill.borrow(g,b.zone)
        b.expire-=dt
        var substeps:=maxi(1,ceili(b.v.length()*dt/.26))
        for s in range(substeps):
            var next:Vector3=b.at+b.v*(dt/substeps)
            var floor_id:=Sill.passage(world,b.at,next,.052)
            if floor_id!=b.zone:
                var ref:=Sill.reframe(world,floor_id)
                Sill.release(g,save);save=Sill.borrow(g,floor_id)
                b.zone=floor_id;b.v=ref.basis*b.v
                b.node.reparent(world.levels[floor_id],false);b.halo.reparent(world.levels[floor_id],false)
                b.node.material_override=world.material(11 if b.ally else 12,0,Vector4.ZERO,floor_id!=0)
                b.halo.material_override=world.material(15 if b.ally else 14,0,Vector4.ZERO,floor_id!=0)
                next=ref*next
            b.at=next
            if b.expire<=0.:break
            if _hit_orb(b):
                burst(b.at,not b.ally,5)
                b.expire=0.
                break
        if b.expire<=0.:
            b.halo.queue_free()
            b.node.queue_free()
            orbs.remove_at(j)
        else:
            b.node.position=b.at-Vector3.UP*b.height*.48
            b.halo.position=b.at
            b.tail-=dt
            if b.tail<0.:
                b.tail=.084
                particle(b.at,Vector3.UP*.41,not b.ally,.27,.17)
            if not save and count<3:
                world.flare_sources[count]=Vector4(b.at.x,b.at.y,b.at.z,-4.8 if b.ally else 5.15)
                count+=1
        Sill.release(g,save)
    for j in range(sparks.size()-1,-1,-1):
        var item:Dictionary=sparks[j]
        item.time-=dt
        if item.time<=0.:
            item.node.queue_free()
            sparks.remove_at(j)
        else:
            item.node.position+=item.v*dt
            item.v.y-=dt*2.63
            item.node.scale=Vector3.ONE*maxf(.008,item.scale*minf(1.,item.time*3.51))

func advance(dt:float):
    danger=maxf(0.,danger-dt)
    lock=maxf(0.,lock-dt)
    roll=maxf(0.,roll-dt)
    roll_cd=maxf(0.,roll_cd-dt)
    cast=maxf(0.,cast-dt)
    medicine_cd=maxf(0.,medicine_cd-dt)
    resonance=maxf(0.,resonance-dt)
    wave_cd=maxf(0.,wave_cd-dt)
    healing=maxf(0.,healing-dt)
    perfect=maxf(0.,perfect-dt)
    blocked=maxf(0.,blocked-dt)
    hit_flash=maxf(0.,hit_flash-dt)
    harm=maxf(0.,harm-dt)
    stun=maxf(0.,stun-dt)
    spent=maxf(0.,spent-dt)
    if not guarding:ward=false
    guard_blend=move_toward(guard_blend,1. if ward else 0.,dt*(9.7 if ward else 6.3))
    if ward:
        g.mana=maxf(0.,g.mana-dt*(5. if g.bag.worn(2) else 10.))
        if g.mana<=0.:
            ward=false
            blocked=1.07
            spent=.4
    elif spent<=0.:
        g.mana=minf(g.max_mana(),g.mana+dt*((22.6 if danger<=0. else 17.6)+g.bag.recovery()))
    target=aim()
    if held and not ward and lock<=0. and g.mana>=7.:cast_spell()
    boss={}
    for a in units:
        if a.area!=world.zone:continue
        if a.alive:_hostile(a,dt)
        elif a.timer>0.:
            a.timer=maxf(0.,a.timer-dt)
            a.node.visible=a.timer>0.
            world.gesture(a.node,"fade",clampi(floori((.63-a.timer)*12.7),0,7),19 if a.timer>.549 else 18)
    _update_orbs(dt)
    _sigils(dt)
    _waves(dt)

func sigil_underfoot(a:Dictionary):
    var here:Vector2=g.pos
    var marker=world.shadow_marker(Vector3(here.x,world.ground(here),here.y),5.61)
    marker.material_override=ring_mat
    circles.append({"mesh":marker,"time":1.47,"at":here,"source":a})
    g.toast("Печать под ногами   ·   Уходите рывком!",1.46)
    g.sound.play("charge",.53,.87)

func _sigils(dt:float):
    for i in range(circles.size()-1,-1,-1):
        var c:Dictionary=circles[i]
        c.time-=dt
        c.mesh.rotation.y+=dt*(2.-c.time)
        if c.time<=0.:
            var p:Vector3=c.mesh.position
            burst(p+Vector3.UP*.45,true,16)
            c.mesh.queue_free()
            circles.remove_at(i)
            g.sound.play("fury",.66,.67)
            # A perfect ward can end the fight and free all remaining seals.
            if g.pos.distance_to(c.at)<2.48 and world.can_see(c.at,g.pos):hurt(29.,focus_point(c.source),c.source)
            if not c.source.alive:return
        elif ticks_signal(c.time,dt):
            var t0:float=c.time*17.
            particle(c.mesh.position+Vector3(cos(t0)*2.13,.03,sin(t0)*2.13),Vector3.UP*2.2,true,.57,.24)

func ticks_signal(left:float,dt:float)->bool:return int(left*23)!=int((left+dt)*23)
