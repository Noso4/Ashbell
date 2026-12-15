extends RefCounted
## Hinged thresholds, portcullises, loose cargo, keepsakes and working machinery.
## Every solid that can move or disappear has a matching, saved collision state.
var g
var world
const Sill=preload("res://code/sill.gd")
var moving:Dictionary={}
var closing:=false
var progress:=0.
var chips:=[]
var time:=0.
var doors:=[]
var crates:=[]
var kits:=[]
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
    if e.k=="portal" and not e.has("door"):
        e.door=[2.36,3.42,e.front[0],e.front[1]]
    if e.k in ["entry","escape"]:
        var shop:bool=not e.get("room","").is_empty()
        var thin:bool=e.get("trade",-1)>=8
        e.door=[(1.384 if thin else 1.51) if shop else 2.51,(2.14 if thin else 2.34) if shop else 3.31,e.out.x,e.out.y]
    if e.has("door"):
        var w:float=e.door[0]
        var h:float=e.door[1]
        var axis:=Vector2(e.door[2],e.door[3])
        e.out=axis
        e.bearing=atan2(axis.x,axis.y)
        # Each floor owns half of a stone threshold. Lap the two returns
        # beyond the hinge plane, overlap the stiles and bury the apron
        # into uneven ground. They stay put even with the door shut.
        var block:=world.model("ashlar29",p+Vector3(axis.x*.238,-.405,axis.y*.238),1.,e.zone) as MeshInstance3D
        block.scale=Vector3(w+.192,.458,.556)
        block.rotation.y=e.bearing
        e.threshold=block
        e.panels=[]
        for i in range(2):
            var edge:=Vector3(axis.y,0.,-axis.x)*w*(i-.5)
            var m=world.model("leaf"+str(i),p+edge+Vector3(axis.x,0,axis.y)*.025,1.,e.zone)
            m.scale=Vector3(w,h,1.)
            m.rotation.y=e.bearing
            e.panels.append(m)
        doors.append(e)
    match e.k:
        "crate":
            e.model=e.get("model","parcel")
            e.node=world.model(e.model,p,e.width,e.zone)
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
        "tool":
            e.node=world.model("tools",p+Vector3.UP*.031,.347,e.zone)
            e.node.rotation=Vector3(PI*.5,1.23,.0)
            e.ray=world.thing("halo",p,1.47,14,e.zone)
            kits.append(e)

func prompt_text(e:Dictionary) -> String:
    if e.has("live"):return g.life.describe(e)
    if e.k=="npc":return g.names.greeting(e)
    if e.k=="portal":
        if e.has("jammed") and not g.flags.has("pried_"+e.id):return ("Тихо открыть · " if g.bag.quantity(20)>0 else "Выломать · ")+e.name
        if e.has("blocked") and not g.flags.has(e.blocked):return "Разбить завал"
    if e.has("door"):
        if is_same(world.sill,e):return "Закрыть дверь"
        if e.zone and e.k=="return":
            if e.zone==32:return "Открыть · "+e.name
            return "Открыть · В долину"
        if e.has("balcony"):return "Открыть · Палата мер"
        if e.zone and e.k=="escape" and e.get("gate",0)==0:return "Открыть дверь наружу"
        return "Открыть · "+e.name.trim_prefix("Войти · ").trim_suffix(" · Наверх").trim_suffix(" · Спуститься")
    return e.name

func can_offer(e:Dictionary) -> bool:
    if e.id.begins_with("tomb_"):
        if not g.flags.has(e.id.replace("tomb_","cell_")):return false
    if e.has("door") and is_same(world.sill,e) and (moving or g.pos.distance_to(e.xy)<1.21 or g.forward().dot(e.out)>-.39):return false
    if e.has("out"):
        if Vector2(g.pos-e.xy).dot(e.out)<-.14:return false
        if e.has("blocked") and not g.flags.has(e.blocked):return false
    if e.zone>4 or e.has("balcony"):
        if absf(world.ground(g.pos)-e.spot.y)>1.71:return false
    return true

func _profile(e:Dictionary):
    var w:float=e.width
    e.radius=.473*w
    e.depth=.0
    e.height=1.163*w
    if e.model=="parcel":
        e.radius=.496*w;e.depth=e.radius
        e.height=(1.73 if e.stack else 1.)*w
    elif e.model=="tun":
        e.radius=.696*w;e.depth=.442*w;e.height=1.394*w

func rebuild_blocks():
    world.movable.clear();world.caps.clear()
    var zone:int=world.zone
    for e in crates:
        if e.zone!=zone or not e.active:continue
        _profile(e)
        world.movable_body(Vector4(e.xy.x,e.xy.y,e.radius,e.depth),e.spot.y+e.height)
    for e in doors:
        if e.zone!=zone:continue
        if is_same(e,world.sill) and world.joint.clear:
            if zone==0:
                var span:float=e.door[0]*.5
                var axis:=Vector2(e.out.y,-e.out.x)
                var wide:bool=absf(e.out.x)>.5
                for j in [-1,1]:
                    var l:Vector2=e.xy+axis*(span*j)+e.out*span*.5
                    world.movable_body(Vector4(l.x,l.y,span*.5 if wide else .043,.043 if wide else span*.5))
            continue
        var w:float=e.door[0]*.5
        var side:bool=absf(e.out.x)>.5
        world.movable_body(Vector4(e.xy.x,e.xy.y,.117 if side else w,w if side else .117))
    for e in grilles:
        if e.zone==zone and (e.active or e.slide<.5) and e.k=="grille":world.movable_body(Vector4(e.xy.x,e.xy.y,.092,e.width*.506))
    for e in chests:
        if e.zone==zone:world.movable_body(Vector4(e.xy.x,e.xy.y,.635,.397),e.spot.y+.841)

func held_door() -> String:
    return str(world.joint.outer.id) if world.joint and not closing else ""

func restore_door(key:String):
    if key.is_empty() or not g.entity_by_id.has(key):return
    var e:Dictionary=g.entity_by_id[key]
    if e.k not in ["portal","entry"] or not e.has("door"):return
    if not world.frontier and world.zone not in [0,int(e.to)]:return
    if e.has("blocked") and not g.flags.has(e.blocked):return
    if e.has("jammed") and not g.flags.has("pried_"+key):return
    Sill.connect_rooms(self,e,true)

func reset():
    Sill.unhook(self)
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
    var u:=snappedf(smoothstep(.0,1.,e.slide),.125)
    if e.k=="chest":e.extra.rotation.x=-1.86*u
    elif e.k=="lever":e.node.rotation.x=.79*u
    else:
        e.node.visible=e.slide<1.
        e.node.position.y=e.spot.y+e.size*u

func tick(dt:float):
    if g.mode!="play":return
    time+=dt
    for e in gears:
        if e.zone==world.zone:e.node.rotation.y=floor(time*5.)*.12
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
    Sill.tick(self,dt)

func cross(e:Dictionary):
    if e.has("jammed") and not g.flags.has("pried_"+e.id):
        if g.bag.quantity(20)>0:
            g.flags["pried_"+e.id]=true
            g.dirty=true
            g.sound.play("latch",.23,1.2)
            g.toast("Засов открыт без шума. Инструменты остались в сумке.")
            return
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
    Sill.swing(self,e)

func _shards(p:Vector3,n:int):
    for j in range(n):
        var size:=randf_range(.13,.463)
        var m=world.model("splinter",p,size)
        m.rotation=Vector3(randf()*4.,randf()*5.,randf()*2.)
        var v:=Vector3(randf_range(-2.31,2.31),randf_range(.46,3.54),randf_range(-2.2,2.2))
        chips.append({"m":m,"v":v,"size":size,"speed":randf_range(-8.,9.),"age":.0})

# A deterministic 8% chance. No repeat rewards for streaming back in,
# carrying a box through a door, firing twice or loading an earlier save.
func spoils(id:String) -> int:
    var salt:String=str(world.chart.key) if world.frontier else "Veyra"
    var roll:=(salt+"/stores/"+id).sha256_text().left(8).hex_to_int()
    return 13+int(roll/100)%6 if roll%100<8 else -1

func _reward(id:String):
    var item:=spoils(id)
    if item<0:return
    g.bag.add(item)
    g.sound.play("found",.52,1.18)
    g.toast("Находка  ·  "+g.bag.ITEMS[item][0]+"  +1",2.53)

func smash(e:Dictionary):
    if not e.active or e.zone!=world.zone or g.flags.has(e.id):return
    g.life.sound_at(e.xy,9.2)
    _shards(e.spot+Vector3.UP*e.height*.54,13 if e.stack else 8)
    g.flags[e.id]=true
    g.sound.play("wood",.67,randf_range(.88,1.02))
    if e.stack:g.toast("Завал рассыпался",1.44)
    _reward(e.id)
    g.sync_entities()
    g.dirty=true

func splinter(e:Dictionary):
    if not g.life.loose(e) or e.k!="cedar":return
    g.life.sound_at(e.xy,9.2)
    _shards(e.spot+Vector3.UP*.48,9)
    g.sound.play("wood",.67,randf_range(.78,.95))
    g.life.consume(e)
    _reward(e.id)
    g.prompt={}

func impact(p:Vector3) -> bool:
    var h:=Vector2(p.x,p.z)
    for e in crates:
        if not e.active or e.zone!=world.zone:continue
        if p.y<e.spot.y-.09 or p.y>e.spot.y+e.height+.094:continue
        if world._contact(h,.086,Vector4(e.xy.x,e.xy.y,e.radius,e.depth)):
            smash(e)
            return true
    for e in g.life.nearby:
        if e.k!="cedar" or not g.life.loose(e):continue
        if p.y<e.spot.y-.09 or p.y>e.spot.y+1.04:continue
        if world._contact(h,.086,Vector4(e.xy.x,e.xy.y,.476,.5)):
            splinter(e)
            return true
    return false

func pulse():
    # Capture the target list; sync() may rebuild it after each break.
    var eye:Vector3=world.camera.position
    for e in crates.duplicate():
        if e.zone!=world.zone or not e.active:continue
        var point:Vector3=e.spot+Vector3.UP*e.height*.58
        if eye.distance_to(point)<4.68 and world.trace(eye,point,1.04):smash(e)
    for e in g.life.nearby:
        if e.k!="cedar" or not g.life.loose(e):continue
        var point:Vector3=e.spot+Vector3.UP*.55
        if eye.distance_to(point)<4.68 and world.trace(eye,point,.94):splinter(e)

func interact(e:Dictionary):
    match e.k:
        "crate":smash(e)
        "grille":
            g.flags[e.id]=true
            g.sound.play("latch",.65,.56)
            g.sync_entities()
        "tool":
            g.flags[e.id]=true
            g.toast("Отмычки  ·  Для засовов и решётки архива",3.23)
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
