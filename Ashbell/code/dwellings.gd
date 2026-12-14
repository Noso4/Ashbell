extends RefCounted
## Hinged thresholds, portcullises, loose cargo, keepsakes and working machinery.
## Every solid that can move or disappear has a matching, saved collision state.
var g
var world
var moving:Dictionary={}
var progress:=0.
var chips:=[]
var time:=0.
var doors:=[]
var crates:=[]
var keys:=[]
var chests:=[]
var grilles:=[]
var gears:=[]
var mechanisms:=[]

func prepare(owner):
    g=owner
    world=g.land
    for area in world.data.zones:
        if int(area.id)<5:continue
        g.INDOOR_SPAWN.append(Vector2(area.spawn[0],area.spawn[1]))
        g.ENTRIES.append(area.entry)
        g.ROOM_NAMES.append(area.title)
        g.DESCRIPTORS.append(area.tag)

func place(e:Dictionary):
    var p:Vector3=e.spot
    if e.has("door"):
        var w:float=e.door[0]
        var h:float=e.door[1]
        var axis:=Vector2(e.door[2],e.door[3])
        e.out=axis
        e.bearing=atan2(axis.x,axis.y)
        e.panels=[]
        for i in range(2):
            var edge:=Vector3(axis.y,0.,-axis.x)*w*(i-.5)
            var m=world.model("leaf"+str(i),p+edge+Vector3(axis.x,0,axis.y)*.025,1.,e.zone)
            m.scale=Vector3(w,h,1.)
            m.rotation.y=e.bearing
            e.panels.append(m)
        doors.append(e)
    elif e.k=="portal":e.out=Vector2(e.front[0],e.front[1])
    match e.k:
        "crate":
            e.node=world.model("parcel",p,e.width,e.zone)
            e.size=e.width
            if e.stack:
                e.extra=world.model("parcel",p+Vector3.UP*e.width,e.width*.727,e.zone)
                e.extra.rotation.y=.223
                e.size=e.width*1.73
            crates.append(e)
        "grille","gate":
            var small:bool=e.k=="grille"
            e.size=4.46 if small else 8.12
            e.slide=.0
            e.node=world.model("wicket",p,1.,e.zone)
            e.node.scale=Vector3(e.width if small else 6.72,e.size,2.61)
            if small:e.node.rotation.y=PI*.5
            grilles.append(e)
        "chest":
            e.size=.96
            e.node=world.model("case",p,e.size,e.zone)
            e.extra=world.model("lid",p+Vector3(0,.6,-.419)*e.size,e.size,e.zone)
            e.slide=.0
            chests.append(e)
        "lever":
            e.node=world.model("winch",p-Vector3.UP*.36,1.31,e.zone)
            e.node.rotation.y=PI*.5
            e.slide=.0
            mechanisms.append(e)
        "wheel":
            e.node=world.model("cog",p,1.26,e.zone)
            gears.append(e)
        "key":
            e.node=world.model("passkey",p,.347,e.zone)
            e.ray=world.thing("halo",p,1.47,14,e.zone)
            keys.append(e)

func prompt_text(e:Dictionary) -> String:
    if e.has("live"):return g.life.describe(e)
    if e.k=="portal":
        if e.has("required") and not g.flags.has(e.required):return "Заперто · "+e.name
        if e.has("jammed") and not g.flags.has("pried_"+e.id):return "Выломать · "+e.name
        if e.has("blocked") and not g.flags.has(e.blocked):return "Разбить завал"
    return e.name

func can_offer(e:Dictionary) -> bool:
    if e.id.begins_with("tomb_"):
        if not g.flags.has(e.id.replace("tomb_","cell_")):return false
    if e.has("out"):
        if Vector2(g.pos-e.xy).dot(e.out)<-.14:return false
        if e.has("blocked") and not g.flags.has(e.blocked):return false
    if e.zone>4 or e.has("balcony"):
        if absf(world.ground(g.pos)-e.spot.y)>1.71:return false
    return true

func rebuild_blocks():
    world.movable.clear()
    var zone:int=world.zone
    for e in crates:
        if e.zone==zone and e.active:world.movable.append(Vector4(e.xy.x,e.xy.y,e.width*.495,e.width*.495))
    for e in grilles:
        if e.zone==zone and (e.active or e.slide<.5) and e.k=="grille":world.movable.append(Vector4(e.xy.x,e.xy.y,.092,e.width*.506))
    for e in chests:
        if e.zone==zone:world.movable.append(Vector4(e.xy.x,e.xy.y,.635,.397))

func reset():
    moving={}
    progress=0.
    for s in chips:s.m.queue_free()
    chips.clear()
    for e in doors:
        for m in e.panels:m.rotation.y=e.bearing
    for e in chests+grilles+mechanisms:
        e.slide=0. if e.active else 1.
        _pose(e)
    rebuild_blocks()

func _pose(e:Dictionary):
    var u:=smoothstep(.0,1.,e.slide)
    if e.k=="chest":e.extra.rotation.x=-1.86*u
    elif e.k=="lever":e.node.rotation.x=.79*u
    else:
        e.node.visible=e.slide<1.
        e.node.position.y=e.spot.y+e.size*u

func tick(dt:float):
    if g.mode!="play":return
    time+=dt
    for e in gears:
        if e.zone==world.zone:e.node.rotation.y=floor(time*14.)*.043
    for e in keys:
        if e.active and e.zone==world.zone:
            e.node.position.y=e.spot.y+.27+.064*sin(time*2.44)
            e.node.rotation.y=.87*sin(time*1.94)
            e.ray.position=e.node.position
    for list in [grilles,chests,mechanisms]:
        for e in list:
            if e.zone!=world.zone or e.active or e.slide>=1.:continue
            var was_solid:bool=e.k=="grille" and e.slide<.5
            e.slide=minf(1.,e.slide+dt*(1.46 if e.k=="grille" else 2.67))
            if was_solid and e.slide>=.5:rebuild_blocks()
            _pose(e)
    for i in range(chips.size()-1,-1,-1):
        var chip:Dictionary=chips[i]
        chip.age+=dt
        if chip.age>.84:
            chip.m.queue_free()
            chips.remove_at(i)
            continue
        chip.v.y-=10.7*dt
        chip.m.position+=chip.v*dt
        chip.m.rotate_object_local(Vector3.RIGHT,chip.speed*dt)
        chip.m.scale=Vector3.ONE*maxf(.002,chip.size*(1.-smoothstep(.39,.84,chip.age)))
    if moving:
        progress=minf(1.,progress+dt*2.54)
        var k:=smoothstep(0.,1.,progress)
        for j in range(2):moving.panels[j].rotation.y=moving.bearing+(.78 if j else -.78)*k
        g.fade=.77*smoothstep(.39,1.,progress)
        if progress>=1.:
            var e:Dictionary=moving
            moving={}
            if e.k=="return":g.leave_room(e.has("balcony"))
            else:g.enter_room(int(e.to),e.has("balcony"))

func cross(e:Dictionary):
    if not e.has("door"):
        g.enter_room(int(e.to))
        return
    if e.has("required") and not g.flags.has(e.required):
        g.sound.play("latch",.47,.74)
        g.story.say(e.name,e.hint,[["resume","Вернуться за ключом"]],"note")
        return
    if e.has("jammed") and not g.flags.has("pried_"+e.id):
        g.life.sound_at(e.xy,12.2)
        g.flags["pried_"+e.id]=true
        _shards(e.spot+Vector3.UP*1.19,11)
        g.sound.play("wood",.74,.732)
        g.toast("Засов сломан. Путь свободен.",1.87)
        g.dirty=true
        return
    if e.has("blocked") and not g.flags.has(e.blocked):
        smash(g.entity_by_id[e.blocked])
        return
    if moving:return
    g.pad.reset()
    moving=e
    progress=0.
    g.prompt={}
    g.vel=Vector2.ZERO
    g.combat.held=false
    g.combat.guarding=false
    g.sound.play("latch",.73,.76 if e.zone in [1,3] else 1.)

func _shards(p:Vector3,n:int):
    for j in range(n):
        var size:=randf_range(.13,.463)
        var m=world.model("splinter",p,size)
        m.rotation=Vector3(randf()*4.,randf()*5.,randf()*2.)
        var v:=Vector3(randf_range(-2.31,2.31),randf_range(.46,3.54),randf_range(-2.2,2.2))
        chips.append({"m":m,"v":v,"size":size,"speed":randf_range(-8.,9.),"age":.0})

func smash(e:Dictionary):
    if not e.active:return
    g.life.sound_at(e.xy,9.2)
    _shards(e.spot+Vector3.UP*e.size*.54,13 if e.stack else 8)
    g.flags[e.id]=true
    g.sound.play("wood",.67,randf_range(.88,1.02))
    if e.stack:g.toast("Завал рассыпался",1.44)
    g.sync_entities()
    g.dirty=true

func impact(p:Vector3) -> bool:
    if world.zone!=0:return false
    for e in crates:
        if not e.active:continue
        var delta:Vector3=(p-e.spot)
        if absf(delta.x)<e.width*.51+.126 and absf(delta.z)<e.width*.51+.126 and delta.y>-.2 and delta.y<e.size+.13:
            smash(e)
            return true
    return false

func pulse():
    for e in crates:
        if e.zone!=world.zone or not e.active:continue
        if g.pos.distance_to(e.xy)<4.5 and world.can_see(g.pos,e.xy.lerp(g.pos,.23)):smash(e)

func interact(e:Dictionary):
    match e.k:
        "crate":smash(e)
        "grille":
            g.flags[e.id]=true
            g.sound.play("latch",.65,.56)
            g.sync_entities()
        "key":
            g.flags[e.id]=true
            g.toast("Получен ключ: "+("часовая башня" if e.id=="time_key" else "лодочный сарай"),3.23)
            g.sound.play("found",.65,.9)
            g.sync_entities()
        "memento":
            if not g.flags.has(e.id):
                g.flags[e.id]=true
                if e.id=="story_herbal":g.vials=g.capacity()
            g.story.say(e.name,e.text,[["resume","Отложить"]],"note")
            g.sound.play("leaf",.46)
        "rest":
            g.hp=g.max_hp()
            g.mana=g.max_mana()
            g.sound.play("heal",.43)
            g.toast("Силы вернулись",2.17)
            g.fade=.57
    g.dirty=true
