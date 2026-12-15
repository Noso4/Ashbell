extends RefCounted
## The travelling simulation. Resident and encounter IDs include the site
## and layer, not position in an active array. Only choices, wounds, named
## stones, surveyed places, camps and the player's state need saving.
const March=preload("res://code/marches.gd")
const Renewal=preload("res://code/renewal.gd")
const Chart=preload("res://code/strata.gd")
const KEEP:=["land","entities","entity_by_id","houses","combat","watch","life","names","pact","sail"]
const START:=Vector2(.0,18.38)
var g
var w
var trail:=preload("res://code/pilgrim.gd").new()
var desk:=preload("res://code/folio.gd").new()
var parked:Dictionary={}
var present:Dictionary={}
var opened:Dictionary={}
var walked:Dictionary={}
var scars:Dictionary={}
var tents:Dictionary={}
var places:Dictionary={}
var chapters:Dictionary={}
var halls:Dictionary={}
var under:=""
var outside:=Vector2.ZERO
var last_site:=""
var last_step:=""
var last_stamp:=-1
var left_behind:Dictionary={}
var home:="home"
var nearest:Dictionary={}
var camp_serial:=0
var loss_count:=0
var unlatch:=""

func prepare(owner):
    g=owner;trail.g=g;desk.g=g

# Staged in the normal event loop, never in a worker touching the scene.
# Let the old world's deferred frees run before reserving the next window.
var incoming:Dictionary={}
var strip:=-2
var address:=Vector2i.ZERO

func start(data:Dictionary):
    incoming=data
    if data and data.get("survey",6)<Renewal.VERSION:
        incoming=Renewal.new(Chart.new(g.book.word),int(data.get("survey",6))).migrate(data)
    address=Chart.parse(incoming.get("address","0.0"))
    strip=-2
    g.menu("passage")
    # Movie Maker and deterministic screenshots can consume exactly the
    # same steps synchronously, without injecting frames into a take.
    if not g.book.staged:
        while g.mode=="passage":assemble()

func assemble():
    if strip==-1:
        _prepare(incoming)
    elif strip>=0 and strip<5:
        w.first_row(address,strip)
    elif strip==5:
        w.centre(address)
        if under:
            var flat:=under.get_slice(":",1) if ":" in under else ""
            var cell:=Chart.parse(under)
            var lot:Dictionary=w.chunks.get(cell,{})
            var remote:bool=not flat and not w.chart.site(cell).shafts.is_empty()
            if remote or (lot and lot.items.any(func(e):return e.k=="entry" and e.get("room","")==flat)):
                w.interior(cell,flat)
            else:
                # A particular annex no longer exists. Keep the belongings
                # and put the traveller in daylight instead of an empty floor.
                under=""
                incoming.here=[.0,18.38,.0,.108]
                incoming.renewed=true
    elif strip==6:
        _settle(incoming)
        incoming={}
        return
    strip+=1

func _prepare(data:Dictionary):
    # Park Veyra intact. It keeps its own fixed cast and 33 zones. Bind the
    # same input, camera pipeline, equipment and combat to a fresh simulation.
    assert(parked.is_empty())
    g.sound.start();g.sound.offstage()
    for field in KEEP:parked[field]=g.get(field)
    parked.land.hide()
    w=March.new();g.land=w
    g.screen.add_child(w)
    w.create(parked.land,g.book.word)
    w.set_budget(g.swift)
    g.atelier.bind(g)
    w.camera.current=true;g.sound.world=w
    unlatch="";present.clear();nearest={};trail.reset();desk.clear()
    g.entities=[];g.entity_by_id={};g.prompt={}
    g.flags=data.get("flags",{})
    left_behind=data.get("dropped",{})
    opened=data.get("opened",{});walked=data.get("walked",{});scars=data.get("scars",{})
    tents=data.get("tents",{});places=data.get("places",{});chapters=data.get("chapters",{})
    halls=data.get("halls",{});loss_count=int(data.get("loss",0))
    camp_serial=int(data.get("camp_serial",0))
    under=data.get("under","");home=data.get("home","home")
    last_site="";last_step=""
    var hero:Dictionary=data.get("hero",{})
    g.elapsed=hero.get("elapsed",.0);g.clock=hero.get("clock",g.elapsed)
    g.ash=int(hero.get("ash",4));g.relics=int(hero.get("relics",0));g.power=int(hero.get("power",0))
    g.vials=int(hero.get("vials",4));g.hp=hero.get("hp",100.);g.mana=hero.get("mana",100.)
    g.lamp=hero.get("lamp",false);g.low=hero.get("low",false)
    g.tracking=hero.get("tracking","");g.has_mark=not g.tracking.is_empty()
    var track:Array=hero.get("waypoint",[0.,0.]);g.waypoint=Vector2(track[0],track[1])
    var morning:float=[8.21,16.62,7.15,6.26,16.87,17.56,9.4,8.21,15.32,7.15][w.chart.biome(Vector2i.ZERO)]
    w.time_of_day=hero.get("time",morning+float(w.chart.key%33)*.009)
    w.bright_sky=g.flags.has("morning_star");w.ebon_sky=g.flags.has("pale_moon")
    g.bag.restore(hero.get("bag",{}))
    g.hp=clampf(g.hp,.1,g.max_hp());g.mana=clampf(g.mana,.0,g.max_mana())
    g.photo=false;g.journal_tab=0;g.note_page=0;g.melody=0
    g.houses=preload("res://code/dwellings.gd").new();g.houses.prepare(g)
    g.combat=preload("res://code/battle.gd").new();g.combat.prepare(g)
    g.pact=preload("res://code/pact.gd").new();g.pact.prepare(g)
    g.watch=preload("res://code/vigil.gd").new();g.watch.prepare(g)
    g.names=preload("res://code/names.gd").new();g.names.g=g
    g.life=preload("res://code/life.gd").new();g.life.prepare(g)
    g.sail=preload('res://code/voyage.gd').new();g.sail.prepare(g)
    var out:Array=data.get("exit",[.0,.0]);outside=Vector2(out[0],out[1])

func _settle(data:Dictionary):
    var spawn:Array=data.get("here",[START.x,START.y,.0,.108])
    g.pos=Vector2(spawn[0],spawn[1]);g.feet=w.ground(g.pos)
    _join()
    g.watch.load_state(data.get("watch",{}))
    g.life.load_state(data.get("living",{}))
    g.houses.restore_door(data.get("ajar",""))
    _unpack()
    g.started=true
    var renewal:bool=data.get("renewed",false)
    if renewal:g.pos=_resting(g.pos,.31)
    _arrive(g.pos,spawn[2],spawn[3])
    g.sail.restore(data.get('sea',{}))
    g.landmark(g.book.headline,"ПЕСОЧНИЦА   ·   "+("ПРОДОЛЖЕНИЕ" if data else "ПОХИЩЕННАЯ ЗАРЯ"))
    g.tip_timer=0. if data else 16.7
    g.dirty=renewal;g.since_save=.0
    if renewal:g.toast("Земли обновлены. Записи и вещи перенесены.",4.1)
    if not data and not g.save_game():g.toast("Мир открыт на этот сеанс. Сохранение недоступно.",4.)

func leave():
    if not w:return
    g.sound.offstage();g.combat.cancel();g.pact.speaker={}
    w.hide();w.queue_free();w=null
    for field in KEEP:g.set(field,parked[field])
    parked.clear();present.clear();nearest={};trail.reset();desk.clear()
    g.land.show();g.land.camera.current=true;g.land.set_budget(g.swift)
    g.atelier.bind(g)
    g.sound.world=g.land
    g.prompt={};g.started=false;g.lamp=false;g.lamp_fade=.0;g.save_flash=.0
    g.book.current=-1

func _arrive(p:Vector2,angle:float,tilt:float):
    g.pad.reset();g.sound.offstage();g.mouse_delta=Vector2.ZERO
    g.avatar_shift=.0
    g.pos=p if w.valid(p,.31,false,w.support(p),true) else w.free_spot(p)
    g.yaw=angle;g.pitch=tilt;g.fade=.66;g.tip_timer=.0;g.toast_time=.0;g.place_time=.0
    g.arrival_grace=3.03;g.interact_cool=.36;g.prompt={}
    g._snap_view();g.menu("play");detect()
    w.world_beat(g.clock);w.atmosphere_update(g.clock,g.lamp_fade)

func _remember(a:Dictionary):
    var id:String=a.id
    if a.alive and a.hp>=a.max_hp:scars.erase(id);return
    var pt:Vector3=g.names.stones[id].spot if not a.alive else a.node.position
    if a.zone==0:pt-=_shift(a.site.cell)
    scars[id]=[a.hp,pt.x,pt.y,pt.z]

func store() -> bool:
    for a in g.names.cast.values():_remember(a)
    var hero:={"clock":g.clock,"hp":g.hp,"mana":g.mana,"lamp":g.lamp,"vials":g.vials,"elapsed":g.elapsed,"time":w.time_of_day,"bag":g.bag.state(),"power":g.power,"relics":g.relics,"ash":g.ash,"low":g.low,"waypoint":[g.waypoint.x,g.waypoint.y],"tracking":g.tracking if g.has_mark else ""}
    # Records use physical ground / room addresses even with both sides of
    # a door visible. Never let a jar in one house appear in the next one.
    var stock:Dictionary=g.life.state()
    var dropped:=left_behind.duplicate(true)
    for e in g.life.cargo.values():
        if not g.life.loose(e):continue
        dropped[e.id]=_parcel(e);stock.cargo.erase(e.id)
    return g.book.write({"sea":g.sail.state(),"survey":Renewal.VERSION,"room_title":w.hall.get("title","") if w.zone else "","ajar":g.houses.held_door(),"dropped":dropped,"address":Chart.address(w.origin),"here":[g.pos.x,g.pos.y,g.yaw,g.pitch],"under":under,"exit":[outside.x,outside.y],"hero":hero,"home":home,"flags":g.flags,"watch":g.watch.state(),"living":stock,"scars":scars,"opened":opened,"walked":walked,"tents":tents,"camp_serial":camp_serial,"places":places,"chapters":chapters,"loss":loss_count,"halls":halls})

func _shift(c:Vector2i) -> Vector3:
    var d:=Chart.vector(c,w.origin)
    return Vector3(d.x,.0,d.y)

func _attach(lot:Dictionary):
    var offset:Vector2=Chart.vector(lot.site.cell,w.origin) if lot.area==0 else Vector2.ZERO
    var jump:=Vector3(offset.x,0.,offset.y)
    present[lot.id]=lot
    for src in lot.items:_prop(src,jump)
    for src:Dictionary in lot.wicks:
        var e:=src.duplicate()
        e.spot+=jump;e.xy=Vector2(e.spot.x,e.spot.z)
        e.k="wick";e.live=true;e.lit=true;e.wet=.0;e.signal=false
        e.body=w.thing("fire1",e.spot-Vector3.UP*.45*e.size,e.size,5) if e.flame else w.model("lantern",e.spot-Vector3.UP*.5*e.size,e.size)
        e.body.rotation.y=e.turn
        e.ray=w.thing("halo",e.spot,e.size*(3.37 if e.flame else 2.61),14)
        e.source=Vector4(e.spot.x,e.spot.y,e.spot.z,e.radius)
        w.lamps[lot.area].append(e);w.wick_index[e.id]=e
        w.wick(e,not g.flags.has("out/"+e.id))
    for source:Dictionary in lot.people:
        var src:=source.duplicate(true)
        for key in ["route","late"]:
            for j in range(src[key].size()):src[key][j]+=offset
        var a:Dictionary=g.watch.enlist(src)
        g.watch.start_route(a)
        a.p=w.free_spot(a.p,.238)
        a.node.position=Vector3(a.p.x,w.ground(a.p),a.p.y)
        var loss:Array=scars.get(a.id,[]).duplicate()
        if loss:
            loss[1]+=offset.x;loss[3]+=offset.y
            if not lot.area and g.names.gone(a.id):
                var stone:=_resting(Vector2(loss[1],loss[3]),.17)
                loss=[.0,stone.x,w.ground(stone),stone.y]
        g.names.enlist(a,loss)
        if a.alive:g.watch.local.append(a);g.watch._pose(a)
    for src in lot.foes:
        if g.flags.has(src.id):continue
        var a:Dictionary=g.combat.enlist(src,src.p+offset)
        a.book=lot.id
        g.combat.revive(a)
    if lot.area==0:
        for id in tents:
            if tents[id][0]==lot.site.id:_hearth(id,lot)

func _prop(src:Dictionary,offset:Vector3):
    var e:=src.duplicate(true)
    e.spot+=offset;e.xy=Vector2(e.spot.x,e.spot.z)
    e.node=null;e.ray=null;e.extra=null
    if e.k in ["entry","escape"]:g.houses.place(e)
    if not e.model.is_empty():
        e.node=w.model(e.model,e.spot,e.size)
        e.node.rotation.y=e.turn
        if e.k=="chest":
            var hinge:Vector3=e.spot+Vector3(.0,.585,-.421).rotated(Vector3.UP,e.turn)
            e.extra=w.model("lid",hinge,e.size)
            e.extra.rotation.y=e.turn
        if e.k in ["chest","verse","herb","haven","note"]:
            var h:=1.07 if e.k in ["verse","haven"] else .49
            e.ray=w.thing("halo",e.spot+Vector3.UP*h,2.34 if h>1. else 1.29,15 if h>1. else 14)
    if e.k=="camp":
        e.extra=w.thing("fire1",e.spot+Vector3.UP*.38,1.28,5)
        e.ray=w.thing("halo",e.spot+Vector3.UP,2.81,14)
    g.entities.append(e);g.entity_by_id[e.id]=e

func _drop(key:String):
    for e:Dictionary in w.wick_index.values():
        if e.book!=key:continue
        w.wick_index.erase(e.id);w.lamps[e.zone].erase(e)
        e.body.queue_free();e.ray.queue_free()
    for a:Dictionary in g.watch.people.values():
        if a.book!=key:continue
        _remember(a)
        g.watch.people.erase(a.id);g.watch.local.erase(a);g.names.cast.erase(a.id)
        if g.names.stones.has(a.id):
            g.names.stones[a.id].node.queue_free();g.names.stones.erase(a.id)
        if is_same(a,g.names.last):g.names.last={}
        if is_same(a,g.pact.speaker):g.pact.speaker={}
        a.node.queue_free();a.shadow.queue_free()
    for a:Dictionary in g.combat.units.duplicate():
        if a.book!=key:continue
        if is_same(a,g.combat.target):g.combat.target={}
        if is_same(a,g.combat.boss):g.combat.boss={}
        g.combat.units.erase(a)
        for m in [a.node,a.halo,a.shadow]:m.queue_free()
    for e:Dictionary in g.entities.duplicate():
        if e.book!=key:continue
        g.entity_by_id.erase(e.id);g.entities.erase(e)
        if e.has("door"):
            g.houses.doors.erase(e)
            e.threshold.queue_free()
            for m in e.panels:m.queue_free()
        for m in [e.node,e.ray,e.extra]:
            if m:m.queue_free()
    present.erase(key)

func _empty():
    g.houses.Sill.unhook(g.houses)
    g.combat.cancel()
    g.houses.crates.clear();w.movable.clear();w.caps.clear()
    for chip in g.houses.chips:chip.m.queue_free()
    g.houses.chips.clear()
    for key in present.keys():_drop(key)
    g.prompt={};nearest={};last_site="";last_step=""
    g.pact.speaker={};trail.focus={}

func _join():
    var active:Array=w.homes.duplicate()
    if w.hall:active.append(w.hall)
    var current:int=w.zone
    if under:_match_plan()
    var keep:={}
    for lot in active:keep[lot.id]=true
    for key in present.keys():
        if not keep.has(key):_drop(key)
    for lot in active:
        if not present.has(lot.id):
            w.chart_for(lot.area)
            _attach(lot)
    w.chart_for(current)
    g.watch.local=g.watch.people.values().filter(func(a):return a.zone==current and a.alive)
    g.sail.sync();sync()

func sync():
    g.prompt={}
    for e in g.entities:
        var seen:bool=g.flags.has(e.id)
        e.active=not seen or e.k not in ["herb","chest","crate"]
        e.visible=e.active or e.k not in ["herb","crate"]
        if e.node:e.node.visible=e.visible
        if e.ray:e.ray.visible=not seen or e.k in ["camp","haven"]
        if e.k=="chest":e.extra.rotation.x=-1.84 if seen else 0.
        if e.k=="verse" and seen:e.name="Перечитать предание"
    g.houses.crates=g.entities.filter(func(e):return e.k=="crate")
    g.houses.rebuild_blocks()
    _fires()

func _fires():
    if w.zone!=0:return
    var lamps:Array=w._emitters[0]
    while lamps and is_equal_approx(lamps[-1].w,8.712):lamps.pop_back()
    for e in g.entities:
        if e.k=="camp":lamps.append(Vector4(e.spot.x,e.spot.y+1.,e.spot.z,8.712))
    w._page_dirty=true

# Slide every transient in exactly the same frame, including combat in
# progress. No teleport, save, reload, velocity reset or camera resnap here.
func _slide(next:Vector2i):
    g.houses.Sill.unhook(g.houses)
    _pack(0)
    var delta:=Chart.vector(w.origin,next)
    var jump:=Vector3(delta.x,.0,delta.y)
    for key in present.keys():
        if w._edge(present[key].site.cell-next)>1:_drop(key)
    g.pos+=delta;g.waypoint+=delta
    for unit in g.watch.people.values():
        unit.p+=delta;unit.memory+=delta
        for route in [unit.day,unit.night,unit.waypoints]:
            for i in range(route.size()):route[i]+=delta
        unit.path=unit.night if g.watch.late else unit.day
        unit.node.position+=jump;unit.shadow.position+=jump
    for a in g.combat.units:
        for key in ["home","p","memory","mark","last_goal"]:a[key]+=delta
        for i in range(a.detour.size()):a.detour[i]+=delta
        for m in [a.node,a.halo,a.shadow]:m.position+=jump
    for e in g.entities+g.names.stones.values():
        e.spot+=jump;e.xy+=delta
        for leaf in e.get("panels",[]):leaf.position+=jump
        if e.has("threshold"):e.threshold.position+=jump
        for m in [e.node,e.get("ray"),e.get("extra")]:
            if m:m.position+=jump
    for light in w.wick_index.values():
        light.spot+=jump;light.xy+=delta
        light.body.position+=jump;light.ray.position+=jump
        light.source+=Vector4(delta.x,.0,delta.y,.0)
    for b in g.combat.orbs:b.at+=jump;b.node.position+=jump;b.halo.position+=jump
    for b in g.combat.sparks:b.node.position+=jump
    for b in g.combat.waves+g.combat.circles:b.at+=delta;b.mesh.position+=jump
    for q in g.houses.chips:q.m.position+=jump
    g.life.last_noise+=delta
    for e in g.life.cargo.values():
        if e.zone==0 and not e.spent:
            e.spot+=jump;e.xy+=delta
            for m in [e.node,e.ray,e.shadow,e.flare]:
                if m:m.position+=jump
    for b in g.life.thrown:
        b.p+=jump;b.last+=delta
        if not b.item:b.node.position+=jump
    for p in g.life.pools:
        if p.zone!=0:continue
        p.spot+=jump;p.node.position+=jump
        for m in p.particles:m.position+=jump
    for v in g.sound.sources:
        if v.playing:v.position+=jump
    w.centre(next)
    g.life.rebuild();_join();_unpack()
    g.dirty=true

# If the hero walks away, abandon their request, not their room. Loading
# a far hillside never pauses combat, a chase, the door swing or the clock.
func _anticipate():
    var focus:Dictionary={};var near:=18.1*18.1
    for stair in w.hall.exits:
        var gap:float=g.pos.distance_squared_to(Vector2(stair.spot.x,stair.spot.z))
        if gap<near:focus=stair;near=gap
    if not focus or focus.id!=unlatch or near>15.:unlatch=''
    if not focus or focus.bank==w.origin:return
    if w.soundings(focus.bank) and unlatch and not g.houses.moving:
        var door:Dictionary=g.entity_by_id.get(unlatch,{})
        unlatch=''
        if door:g.houses.Sill.swing(g.houses,door)

func advance():
    if w.zone:
        if w.hall.links and g.book.staged:_anticipate()
        return
    if (absf(g.pos.x)>52. or absf(g.pos.y)>52.) and (not w.joint or g.pos.distance_to(w.sill.xy)>9.):
        _slide(w.origin+Chart.offset(g.pos))
    else:w.look_ahead()

func detect():
    var best:=1.44
    g.prompt={}
    for e in g.entities:
        if e.zone!=w.zone or not e.active or e.xy.distance_squared_to(g.pos)>12.25:continue
        if e.has("door") and not g.houses.can_offer(e):continue
        if e.has("out") and (g.pos-e.xy).dot(e.out)<-.274:continue
        if e.k=="crate":
            var score:float=g.life._reach(e.spot+Vector3.UP*e.height*.56,2.83,.73,.98)+.081
            if score<best:best=score;g.prompt=e
            continue
        var hand:bool=e.k in ["herb","chest","camp","note"]
        var high:float=.694 if e.k=="chest" else (.39 if hand else 1.31)
        var aim:Vector3=e.spot+Vector3.UP*high
        var score:float=g.life._reach(aim,2.96 if hand else 3.43,.31,.77 if e.k=="haven" else .5)
        if score<best:best=score;g.prompt=e
    g.prompt=g.names.offer(g.life.offer(g.prompt))
    if w.zone==1:
        if w.hall.links:
            var room:=Vector2i(roundi(g.pos.x/12.),roundi(g.pos.y/12.))
            var key:=Chart.address(room)
            if not halls.has(under):halls[under]={}
            if not halls[under].has(key):halls[under][key]=true;g.dirty=true
        return
    var off:=Chart.offset(g.pos)
    var local:Vector2=g.pos-Vector2(off)*96.
    var plot:Dictionary=w.chunks[w.origin+off].pin
    var id:String=plot.id
    # One mark every 12 m, packed as four small exact JSON integers. A
    # short detour or a step across a streaming seam cannot light a district.
    var stamp:=clampi(floori((local.x+48.)/12.),0,7)+8*clampi(floori((local.y+48.)/12.),0,7)
    if last_step!=id or last_stamp!=stamp:
        last_step=id;last_stamp=stamp
        if not walked.get(id) is Array:walked[id]=[0,0,0,0]
        var line:=stamp>>4
        var bit:=1<<(stamp&15)
        var mask:=int(walked[id][line])
        if (mask&bit)==0:walked[id][line]=mask|bit;g.dirty=true
    var feature:int=plot.get("feature",0)
    var reach:float=maxf(38. if plot.tier>=2 else (26. if plot.tier else 13.),plot.pad+5.3)
    if feature:reach=6.1 if feature==w.chart.relief.TOR else 29.6
    if (plot.kind>=0 or plot.hold or feature) and local.distance_to(plot.p)<reach:
        nearest=plot
        if not opened.has(id):
            opened[id]=true;g.flags["seen_"+id]=true
            g.dirty=true;g.sound.play("found",.41,.87)
            if id!="0.0":g.landmark(plot.title,plot.county.name.to_upper()+"   ·   "+Chart.BIOMES[plot.bio])
        last_site=id
    if g.has_mark and g.pos.distance_squared_to(g.waypoint)<12.25:
        clear_marker();g.toast("Вы на месте")

func clear_marker():
    g.has_mark=false;g.tracking="";g.dirty=true

func mark(p:Vector2,label:String):
    g.has_mark=true;g.waypoint=p;g.tracking=label;g.dirty=true
    g.menu("play");g.toast("Отмечено: "+label)

# Re-seat only obsolete positions, searching in widening rings. A chamber
# missing from a sheared maze is *not* valid even inside its bounding box.
func _usable(p:Vector2,r:float,bonfire:bool) -> bool:
    if w.zone and w.hall.links and not w.hall.links.has(Vector2i(roundi(p.x/12.),roundi(p.y/12.))):return false
    if not w.valid(p,r):return false
    if w.zone:return true
    if w.ground(p)<(.451 if bonfire else .145):return false
    for d in Chart.CARDINAL:
        if absf(w.ground(p+Vector2(d)*.75)-w.ground(p))>(.256 if bonfire else .708):return false
    return true

func _resting(p:Vector2,r:float,bonfire:=false) -> Vector2:
    if _usable(p,r,bonfire):return p
    if w.zone:return w.hall.landing
    for i in range(1,56):
        for j in range(29):
            var v:=p+Vector2.from_angle(j*TAU/29.)*(i*.66)
            if _usable(v,r,bonfire):return v
    var s:Dictionary=w.chunks[w.origin+Chart.offset(p)].site
    return w.free_spot(Chart.vector(s.cell,w.origin)+s.p+Vector2.DOWN*8.1,r)

func _room_code() -> String:
    var lease:String=w.hall.id
    return w.hall.site.id+(":"+lease.get_slice(":",1).trim_suffix("~") if ":" in lease else "")

func _parcel(e:Dictionary) -> Array:
    var off:=Vector2i.ZERO if e.zone else Chart.offset(e.xy)
    var where:String=_room_code() if e.zone else Chart.address(w.origin+off)
    var local:Vector2=e.xy-Vector2(off)*96.
    return [e.zone,where,local.x,e.spot.y,local.y,e.hot,e.wet]

func _pack(area:=-1):
    if area<0:area=w.zone
    for e in g.life.cargo.values():
        if e.zone!=area or not g.life.loose(e):continue
        left_behind[e.id]=_parcel(e)
        e.spent=true;g.life._show(e,false)

func _unpack(area:=-1):
    if area<0:area=w.zone
    if area and not w.hall:return
    var active:int=w.zone
    w.chart_for(area)
    for id in left_behind.keys():
        if not g.life.cargo.has(id):continue
        var e:Dictionary=g.life.cargo[id]
        if not e.spent or g.flags.has("gone/"+id):left_behind.erase(id);continue
        var row:Array=left_behind[id]
        if area!=int(row[0]):continue
        if area and row[1]!=_room_code():continue
        var offset:=Vector2.ZERO if area else Chart.vector(Chart.parse(row[1]),w.origin)
        if offset.length_squared()>148.*148.:continue
        var pt:=Vector2(row[2],row[4])+offset
        var h:float=row[3]
        if row.size()>7 and row[7]:
            pt=_resting(pt,.21);h=w.ground(pt)
        e.spent=false;e.hot=row[5] if row.size()>5 else .0;e.wet=row[6] if row.size()>6 else .0
        g.life._at(e,area,Vector3(pt.x,h,pt.y));g.life._show(e,true)
        if area==active and not g.life.nearby.has(e):g.life.nearby.append(e)
        left_behind.erase(id)
    w.chart_for(active)
    g.life.rebuild()

func _discard_ephemera():
    # Only transient effects expire on a change of floor, not possessions.
    for p in g.life.pools:g.life._erase_pool(p)
    g.life.pools.clear();_unpack()
    g.life.arrive();g.watch.arrive();g.combat.cancel()

# Exchange the closed outdoor floor while standing in a dungeon. There is
# still only ONE copy of the underground room. Every wound, object, spell,
# pursuer, and open latch stays in its own local frame and on its own floor.
func _other_shore(cell:Vector2i):
    _pack(0)
    for p in g.life.pools.duplicate():
        if p.zone==0:g.life._erase_pool(p);g.life.pools.erase(p)
    for key in present.keys():
        if not present[key].area:_drop(key)
    if g.has_mark:g.waypoint+=Chart.vector(w.origin,cell)
    g.prompt={};last_site='';last_step='';nearest={}
    w.centre(cell)
    w.set_zone(1)
    _join();g.life.rebuild()
    g.dirty=true

# Gate numbers belong to a pair of mouths, not to the rendering origin.
# Down the same stair always leads back to the exact hall and exit cell.
func opposite(e:Dictionary) -> Array:
    var outer:Dictionary={}
    var inner:Dictionary={}
    var flat:String=e.get("room","") if not e.zone else (under.get_slice(":",1) if ":" in under else "")
    var gate:int=e.get("gate",0)
    var other:Vector2i=e.get('bank',e.site.cell)
    var surface:Vector2i=other if e.zone else e.site.cell
    var chamber:Vector2i=e.site.cell if e.zone else other
    if not w.hall:
        if e.zone:return []
        w.interior(chamber,flat,false)
        _join()
    if e.zone and w._edge(surface-w.origin)>1:
        if g.book.staged and (w.destination!=surface or w.far_bank.size()<25):
            unlatch=e.id
            g.toast('За створкой · '+w.chart.site(surface).name,1.1)
            return []
        _other_shore(surface)
    unlatch=''
    _unpack(1-w.zone)
    for a in g.houses.doors:
        if a.get("gate",0)!=gate:continue
        if a.k=="escape" and a.site.cell==chamber:inner=a
        elif a.k=="entry" and a.site.cell==surface and a.get("room","")==flat:outer=a
    if not inner or not outer:return []
    return [outer,inner]

func shut():
    if not w.hall:return
    _pack(1-w.zone)
    if w.zone:return
    for p in g.life.pools.duplicate():
        if p.zone==1:g.life._erase_pool(p);g.life.pools.erase(p)
    _drop(w.hall.id);w.clear_hall()
    sync()

# A legacy floor may have fewer (or different) halls. Filter its ink not
# only on restoration indoors but also on the first visit from outside.
func _match_plan():
    if w.hall.links and halls.has(under):
        for id in halls[under].keys():
            if not w.hall.links.has(Chart.parse(id)):halls[under].erase(id)

func walked_through(entering:bool):
    var door:Dictionary=w.joint.outer
    if entering:
        var flat:String=door.get("room","")
        under=w.hall.site.id+(":"+flat if flat else "")
        outside=door.landing+Chart.vector(door.site.cell,w.origin)
        _match_plan()
        g.flags["entered_"+under]=true
    else:
        under="";outside=door.landing+Chart.vector(door.site.cell,w.origin)
        if door.has('bank'):opened[door.site.id]=true;g.flags["seen_"+door.site.id]=true
    unlatch=""
    g.toast(door.target if entering else door.site.title,1.48)
    _unpack()

func action_allowed() -> bool:
    return not g.sail.rowing and g.combat.danger<=.0 and not g.watch.hunting and g.landed and not g.life.thrown

func interact(e:Dictionary):
    if not e:return
    if e.k in ["haven","camp","verse"] and not action_allowed():
        g.toast("Нужен привал вне боя и погони.");return
    match e.k:
        "entry","escape":g.houses.cross(e)
        "crate":g.houses.smash(e)
        "verse","note","haven","camp","relic","guild":trail.read(e)
        "chest":
            if g.flags.has(e.id):return
            g.flags[e.id]=true;g.ash+=3;g.dirty=true
            var extra:=""
            if not g.bag.found.has(e.loot):
                g.bag.found.append(e.loot);extra="   ·   "+g.bag.ITEMS[e.loot][0]
            g.bag.settle();sync();g.sound.play("found",.54)
            g.toast("Ларец   ·   Искры +3"+extra,3.17)
        "herb":
            if g.flags.has(e.id):return
            g.flags[e.id]=true;g.dirty=true;sync();g.sound.play("found",.39)
            if g.vials<g.capacity():g.vials+=1;g.toast("Звездоцвет   ·   Настой +1")
            else:g.bag.add(15);g.toast("Звездоцвет в сумке")
        _:
            if e.has("live"):g.life.interact(e)

func _hearth(id:String,lot:Dictionary):
    var a:Array=tents[id]
    var p:=Vector2(a[1],a[2])
    if a.size()>4:
        var shift:=Chart.vector(lot.site.cell,w.origin)
        var fixed:=_resting(p+shift,.71,true)-shift
        if places.has(id):
            var row:Array=places[id]
            var rest:=_resting(fixed+shift+(Vector2(row[1],row[2])-p).limit_length(2.1),.31)-shift
            row[1]=rest.x;row[2]=rest.y
        a[1]=fixed.x;a[2]=fixed.y;a.resize(4);p=fixed
    var h:float=w.ground(p+Chart.vector(lot.site.cell,w.origin))
    var src:={"id":id,"k":"camp","name":"Привал · "+str(a[3]),"spot":Vector3(p.x,h,p.y),"model":"pit","size":.81,"turn":.0,"zone":0,"site":lot.site,"book":lot.id}
    _prop(src,_shift(lot.site.cell))

func make_camp():
    g.menu("play")
    if not action_allowed() or w.zone or g.swimming or g.ash<3:
        g.toast("Костёр: 3 искры, суша, открытое небо и тишина.");return
    var p:Vector2=g.pos+g.forward()*1.79
    if not w.valid(p,.71) or w.ground(p)<.45 or not w.can_see(g.pos,p):
        g.toast("Здесь не развести огонь. Выберите сухую поляну.");return
    for d in Chart.CARDINAL:
        if absf(w.ground(p+Vector2(d)*.75)-w.ground(p))>.256:
            g.toast("Костру нужна ровная площадка");return
    for e in g.entities:
        if e.xy.distance_to(p)<(8. if e.k=="camp" else 2.14):
            g.toast("Слишком близко. Отойдите чуть дальше.");return
    var off:=Chart.offset(p)
    var lot:Dictionary=w.chunks[w.origin+off]
    var local:=p-Vector2(off)*96.
    g.ash-=3;camp_serial+=1
    var key:="camp"+str(camp_serial)
    tents[key]=[lot.site.id,local.x,local.y,"Костёр №"+str(camp_serial)]
    _hearth(key,lot);sync();bind(g.entity_by_id[key]);g.sound.play("found",.51)
    g.save_game();g.toast("Костёр отмечен на карте. Здесь можно возродиться.",3.74)

func bind(e:Dictionary):
    if w.zone:return
    home=e.id
    var p:Vector2=g.pos-Chart.vector(e.site.cell,w.origin)
    var label:String=tents[e.id][3] if tents.has(e.id) else e.site.title
    places[home]=[e.site.id,p.x,p.y,label]
    g.flags["rest_"+home]=true;g.dirty=true

# A fare is not fast travel to a haven. Preserve the chosen camp, health,
# flask and inventory, along with any loose things on the departing quay.
func landfall(port:Dictionary,yaw:float):
    _pack(0);_empty();w.clear_hall();under='';unlatch=''
    g.waypoint+=Chart.vector(w.origin,port.cell)
    w.centre(port.cell);g.pos=port.arrival
    _join();_discard_ephemera()
    _arrive(_resting(g.pos,.31),yaw,-.055)

func travel(id:String,fallen:=false):
    if g.sail.rowing:
        if not fallen:g.toast('Сначала сойдите на берег.');g.menu('play');return
        g.sail._give_back()
    if not fallen and (not action_allowed() or w.zone or not places.has(id)):
        g.toast("Переходы доступны на поверхности вне боя.");g.menu("play");return
    var row:Array=places.get(id,["0.0",START.x,START.y,"Начало дороги"])
    _pack();_empty();w.clear_hall();under=""
    g.sound.offstage();g.low=false
    var cell:=Chart.parse(row[0])
    g.waypoint+=Chart.vector(w.origin,cell)
    w.centre(cell);g.pos=Vector2(row[1],row[2])
    if fallen:
        g.watch.clear_record();loss_count+=1
        g.life.wet_time=.0;g.life.oil_time=.0
    home=id
    _join();_discard_ephemera()
    g.vials=g.capacity();g.hp=g.max_hp();g.mana=g.max_mana()
    _arrive(_resting(Vector2(row[1],row[2]),.31),.0,.04)
    g.landmark(row[3],"СВЕТ ВЕРНУЛСЯ" if fallen else "ПЕРЕХОД")
    g.sound.play("travel",.54);g.save_game()
