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
var ring_mat:=ShaderMaterial.new()
const NAMES={"lord":"Олений король", "revenant":"Безгласный", "moth":"Багровая ночница"}
const MAX_LIFE={"lord":672., "revenant":85., "moth":52.}
const HEIGHT={"lord":4.6, "revenant":2.42, "moth":.94}
const RADIUS={"lord":1.42, "revenant":.58, "moth":.62}

func prepare(game):
    g=game
    world=g.land
    ring_mat.shader=preload("res://shaders/ring.gdshader")
    for area in range(world.levels.size()):
        world.set_zone(area)
        for src in world.data.foes:
            if int(src.zone)!=area:continue
            var p:Vector2=world.free_spot(Vector2(src.pt[0],src.pt[2]),.34)
            var base:=Vector3(p.x,world.ground(p),p.y)
            var high:float=HEIGHT[src.k]
            var body=world.performer(src.k,base,high)
            var halo=world.thing("halo",base,1.9,14)
            var shadow=world.shadow_marker(base,high*(1.37 if src.k=="moth" else .67))
            var foe={"node":body,"halo":halo,"shadow":shadow,"area":area,"k":src.k,"id":src.id,"home":p,"p":p,"max":MAX_LIFE[src.k],"high":high,"seed":randf()*21.,"delta":.0}
            units.append(foe)
    world.set_zone(0)
    reset()

func enemy(tag:String) -> Dictionary:
    for a in units:
        if a.id==tag:return a
    return {}

func reset():
    cancel()
    for a in units:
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
        if a.area==world.zone:_stance(a)

func cancel():
    for a in orbs:
        a.node.queue_free()
        a.halo.queue_free()
    for a in sparks:a.node.queue_free()
    for c in circles:c.mesh.queue_free()
    circles.clear()
    orbs.clear()
    sparks.clear()
    target={}
    boss={}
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
    var t:float=g.clock+a.seed
    var flying:bool=a.k=="moth"
    var f:=1.11+sin(t*2.6)*.216 if flying else (.12+.116*sin(t*2.12) if a.k=="revenant" else .014)
    var v:=Vector3(p.x,h,p.y)
    a.node.position=v+Vector3.UP*f
    a.shadow.position=v+Vector3.UP*.043
    var scale:float=a.high
    var swing:float=1.-smoothstep(0.,.39,a.swing) if a.swing>=0. else 0.
    var charge:float=clampf(a.charge,.0,1.)
    var clip:="wait"
    var cel:=floori(t*5.)
    if flying:
        clip="flap"
        cel=floori(t*21.)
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
        cel=floori(t*(12. if a.phase else 9.))
    a.node.mesh=world.pose(a.k+"/"+clip,cel)
    a.node.material_override=world.material(19 if a.glint>0. else (20 if charge>0. or a.phase>0 and a.k=="lord" else 18))
    a.halo.visible=a.angry and (charge>0 or swing>0. or a.k=="lord")
    a.halo.position=a.node.position+Vector3.UP*scale*.62
    a.halo.scale=Vector3.ONE*scale*(1.03+.45*charge+.16*sin(15*t))

func focus_point(a:Dictionary) -> Vector3:
    return a.node.position+Vector3.UP*(a.high*.53)

func aim() -> Dictionary:
    var eye:Vector3=world.camera.position
    var look:Vector3=-world.camera.global_transform.basis.z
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
    return best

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
    var right:Vector3=world.camera.global_transform.basis.x
    var src:=eye+right*.16-Vector3.UP*.117
    var forward:Vector3=-world.camera.global_transform.basis.z
    target=aim()
    if target:
        forward=src.direction_to(focus_point(target))
        var err:=Vector3.ZERO
        if target.k=="moth" and target.angry:err=right*.048*target.left
        forward=(forward+err).normalized()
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

func ring():
    if wave_cd>0.:return
    if not spend(31.):
        g.toast("Для звона нужно 31 ед. света",1.8)
        return
    resonance=.76
    g.life.bell()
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
    orbs.append({"source":source,"at":at,"v":d*speed,"power":damage,"ally":ally,"expire":(1.16 if ally else 4.8),"node":bolt,"halo":light,"height":size,"tail":.0})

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
    g.sound.play("bell"+str(1+g.pact.TONES.find(tone)),.51,1.04)
    _depart(a,focus_point(a),true)
    g.toast("Дух отпущен   ·   Искры +2",2.3)

func _depart(a:Dictionary,p:Vector3,gently:=false):
    a.alive=false
    a.angry=false
    a.timer=.63
    a.node.mesh=world.pose(a.k+"/fade",0)
    a.node.material_override=world.material(19)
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
        g.landmark("Корона пала","ПОДНИМИТЕСЬ К КОЛОКОЛУ")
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
    a.glint=.115
    a.flinch=stagger
    if stagger>.35 or a.k!="lord" and randf()<.22:a.charge=0.
    a.angry=true
    a.last=5.7
    a.memory=g.pos
    hit_flash=.21
    g.sound.play("hit",.58,randf_range(.86,1.05))
    var p:Vector3=focus_point(a)
    burst(p,true,6)
    if a.hp<=0.:_depart(a,p)
    elif a.hp<a.max*.57 and a.phase==0 and a.k=="lord":
        a.phase=1
        a.awaiting=.89
        a.rift_timer=.39
        a.charge=.0
        g.sound.play("bell3",.76,.63)
        g.toast("Король взывает к огню",2.7)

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

func _volley(a:Dictionary):
    var at:=focus_point(a)
    var d:Vector3=Vector3(a.target_dir).normalized()
    var count:=1
    var speed:=5.74
    var power:=18.
    if a.k=="lord":
        count=7 if a.phase else 3
        power=27.
        speed=7.7 if a.phase else 6.5
    elif a.k=="moth":
        count=3
        power=14.
        speed=5.36
    for i in range(count):
        var e:float=i-(count-1)*.5
        var aim_dir:=d.rotated(Vector3.UP,.184*e)
        _orb(at+aim_dir*.42,aim_dir,speed,power,false,a.id)
    g.sound.play("fury",.69 if a.k=="lord" else .45,.82 if a.k=="lord" else 1.11)

func _hostile(a:Dictionary,dt:float):
    var dist:float=a.p.distance_to(g.pos)
    var large:bool=a.k=="lord"
    var flying:bool=a.k=="moth"
    a.soaked=maxf(0.,a.soaked-dt)
    if dist>36. and not a.angry and a.seek<=0.:return
    var awareness:=25.4 if large else (9.5 if flying else 10.46)
    a.vision-=dt
    if a.vision<=0.:
        a.clear=dist<(30. if large else 18.) and g.life.visible(a.p,g.pos,1.48,g.feet+g.eye_height()-world.ground(g.pos))
        a.vision=randf_range(.092,.166)
    var cone:float=a.face.dot(a.p.direction_to(g.pos))
    var range_scale:float=.26+1.16*g.life.exposure
    var visible:bool=a.clear and (large or dist<1.13 or ((cone>(-.05 if flying else .23) or a.angry) and dist<awareness*range_scale))
    if visible and g.arrival_grace<=0.:
        a.notice=minf(1.,a.notice+dt*(.57+g.life.exposure*2.68))
        if large or a.angry or a.notice>=1. or dist<1.14:
            a.angry=true
            a.face=a.p.direction_to(g.pos)
            a.memory=g.pos
            a.seek=.0
            a.last=3.2
    else:
        a.notice=maxf(.0,a.notice-dt*.53)
        a.last-=dt
        a.clear=false
    if a.last<=0. and a.angry:
        a.angry=false
        a.charge=.0
        a.seek=3.16
    a.flinch=maxf(0.,a.flinch-dt)
    a.glint=maxf(0.,a.glint-dt)
    if a.swing>=0.:a.swing+=dt
    if not a.angry:
        if a.seek>0.:
            a.seek=maxf(.0,a.seek-dt)
            if a.p.distance_to(a.memory)>.72:
                a.face=a.p.direction_to(a.memory)
                a.p=world.move(a.p,a.face*1.75*dt,.3)
            else:a.face=a.face.rotated(dt*1.15)
        elif a.p.distance_to(a.home)>.54:
            a.face=a.p.direction_to(a.home)
            a.p=world.move(a.p,a.face*1.3*dt,.3)
        else:a.face=a.face.rotated(dt*.34)
        a.hp=minf(a.max,a.hp+2.7*dt)
        _stance(a)
        return
    danger=2.34
    if large:
        boss=a
        if a.phase:
            a.rift_timer-=dt
            if a.rift_timer<=0.:
                sigil_underfoot(a)
                a.rift_timer=4.56
    a.awaiting=maxf(0.,a.awaiting-dt)
    if a.flinch>0. and not large:
        _stance(a)
        return
    var toward:Vector2=a.p.direction_to(a.memory)
    if a.charge>0.:
        a.charge-=dt
        if a.charge<=0.:
            a.charge=.0
            a.swing=0.
            if a.sweep:
                if a.clear and dist<(4.1 if large else 2.86):hurt(34. if large else 24.,focus_point(a),a)
                else:g.sound.play("dash",.31,.68)
            elif a.clear or large:_volley(a)
            a.awaiting=(.82 if a.phase else 1.41) if large else (2.18 if flying else 1.52)
            a.left=-a.left
    elif a.awaiting<=0 and a.clear and (dist<=(19. if large else 10.88)):
        a.sweep=not flying and dist<(3.55 if large else 2.27)
        a.charge=(.67 if a.phase else 1.06) if large else (.76 if a.sweep else .93)
        a.prep=a.charge
        a.target_dir=focus_point(a).direction_to(world.camera.position-Vector3.UP*.24)
        g.sound.at("charge",focus_point(a),.58 if large else .35,1.12 if a.charge<.9 else .91,33.)
        burst(focus_point(a),true,4)
    else:
        var speed:float=(2.4 if a.phase else 1.88) if large else (2.08 if flying else 1.72)
        var stop:=5.2 if flying else (2.46 if large else 1.48)
        var dir:=toward
        if dist<stop+.62 and a.clear:
            dir=toward.orthogonal()*a.left*.47
            if dist<stop-.32:dir-=toward
        elif a.clear and dist<8.:dir+=toward.orthogonal()*a.left*.24
        var v:=dir*dt*speed
        var moved:Vector2=world.move(a.p,v,.38 if large else .3)
        if moved.distance_squared_to(a.p)<.000001:
            moved=world.move(a.p,v.orthogonal()*a.left,.3)
        a.p=moved
    _stance(a)

func _hit_orb(b:Dictionary) -> bool:
    var p:Vector3=b.at
    if b.ally:
        if g.houses.impact(p) or g.life.spell(p) or g.watch.intercept(p):return true
        for a in units:
            if a.area!=world.zone or not a.alive:continue
            var v:=p-focus_point(a)
            var r:float=RADIUS[a.k]
            if v.x*v.x+v.z*v.z<r*r and absf(v.y)<a.high*.5+.26:
                strike(a,b.power)
                return true
    else:
        var delta:Vector3=p-world.camera.position
        if delta.x*delta.x+delta.z*delta.z<.287 and delta.y<.38 and delta.y> -1.41:
            if hurt(b.power,p-b.v*.26):
                b.ally=true
                b.power+=18.
                b.v=-b.v.normalized()*20.4
                b.node.mesh=world.shape("crystal")
                b.node.material_override=world.material(11)
                b.halo.material_override=world.material(15)
                return false
            return true
    var h:=Vector2(p.x,p.z)
    return not world.valid(h,.042,true,p.y) or world.ground(h)>p.y-.03

func _update_orbs(dt:float):
    var count:=0
    world.flare_sources.fill(Vector4.ZERO)
    for j in range(orbs.size()-1,-1,-1):
        var b:Dictionary=orbs[j]
        b.expire-=dt
        var substeps:=maxi(1,ceili(b.v.length()*dt/.26))
        for s in range(substeps):
            b.at+=b.v*(dt/substeps)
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
            if count<3:
                world.flare_sources[count]=Vector4(b.at.x,b.at.y,b.at.z,-4.8 if b.ally else 5.15)
                count+=1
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
            a.node.mesh=world.pose(a.k+"/fade",clampi(floori((.63-a.timer)*12.7),0,7))
            a.node.material_override=world.material(19 if a.timer>.549 else 18)
    _update_orbs(dt)
    _sigils(dt)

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
            if g.pos.distance_to(c.at)<2.48:hurt(29.,focus_point(c.source),c.source)
            g.sound.play("fury",.66,.67)
            c.mesh.queue_free()
            circles.remove_at(i)
        elif ticks_signal(c.time,dt):
            var t0:float=c.time*17.
            particle(c.mesh.position+Vector3(cos(t0)*2.13,.03,sin(t0)*2.13),Vector3.UP*2.2,true,.57,.24)

func ticks_signal(left:float,dt:float)->bool:return int(left*23)!=int((left+dt)*23)
