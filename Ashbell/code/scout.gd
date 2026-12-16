extends RefCounted
## Session-only survey controls. Do not substitute revealed places for visits,
## or use the ordinary shrine/respawn path (it heals and changes the checkpoint).
const Chart=preload("res://code/strata.gd")
var g
var flying:=false
var reveal:=false
var warp:=false
var speed:=12
var message:=""

func blocked() -> String:
    if not g.started:return "Сначала откройте мир или начните путь."
    if g.sail.rowing:return 'Сначала выйдите из лодки.'
    if g.life.hand:return "Сначала положите предмет из рук."
    if g.life.thrown or not g.landed and not flying:return "Дождитесь приземления."
    if g.combat.danger>.0 or g.watch.hunting:return "Дождитесь конца боя или погони."
    return ""

func _bed() -> float:
    return maxf(-.37,g.land.ground(g.pos))

func _camera(y:float):
    g.low=false;g.crouch=.0;g.landed=false;g.swimming=false
    g.vel=Vector2.ZERO;g.air_speed=.0;g.impulse=.0;g.pace=.0;g.splash=.0
    g.buffer=.0;g.coyote=.0;g.prompt={}
    var ground:=_bed()
    g.feet=clampf(y,ground,maxf(145.,ground+56.) if not g.land.zone else ground+14.)
    g.cam_floor=g.feet
    g._camera(.0)
    g.mouse_delta=Vector2.ZERO

func toggle() -> bool:
    message=blocked()
    if message:return false
    if flying:return _land(g.pos)
    # Only the last position on the ground may go to disk. Quitting from
    # high above a roof must not spawn the player inside that roof.
    if (g.dirty or g.since_save>.0) and not g.save_game():
        message="Не удалось сохранить исходную точку.";return false
    g.houses.Sill.unhook(g.houses)
    g.combat.cancel();g.pad.reset()
    g.place_time=.0;g.tip_timer=.0;g.toast_time=.0
    flying=true
    _camera(g.feet+(.38 if g.land.zone else 1.47))
    return true

func move(dt:float,direction:Vector2,vertical:float,boost:bool):
    var rate:=speed*dt*(2.65 if boost else 1.)
    if g.land.zone:rate*=.49
    var w=g.land
    var next:Vector2=g.pos+direction*rate
    if w.zone:
        var bounds:=Rect2()
        for r in w.data.zones[w.zone].rooms:
            var rect:=Rect2(r[0],r[1],r[2]-r[0],r[3]-r[1])
            bounds=rect if not bounds.has_area() else bounds.merge(rect)
        g.pos=next.clamp(bounds.position,bounds.end)
    elif w.frontier:
        g.pos=next
        g.atlas.advance()
    else:g.pos=next.clamp(-Vector2.ONE*w.LIMIT,Vector2.ONE*w.LIMIT)
    g.lamp_fade=move_toward(g.lamp_fade,1. if g.lamp else .0,dt*4.14)
    _camera(g.feet+vertical*rate*.81)
    # Culling is normally done by the patrol simulation. Only show their
    # poses in flight; don't tick perception, quest triggers, or footsteps.
    for a in g.watch.local:g.watch._pose(a)

func _safe(p:Vector2) -> bool:
    var w=g.land
    if w.frontier and w.zone and w.hall.links:
        var cell:=Vector2i(roundi(p.x/12.),roundi(p.y/12.))
        if not w.hall.links.has(cell):return false
    # An open patch of water is a valid swimming position. Tree trunks,
    # tables, shutters and occupied squares are not safe landing sites.
    return w.valid(p,.32,false,-999.,true)

func _nearest(p:Vector2) -> Vector2:
    if _safe(p):return p
    for i in range(1,65):
        var samples:=mini(72,12+i*2)
        for j in samples:
            var q:=p+Vector2.from_angle(TAU*j/samples)*(.34375*i)
            if _safe(q):return q
    return Vector2.INF

func _land(p:Vector2) -> bool:
    var spot:=_nearest(p)
    if not spot.is_finite():
        message="Нет места для посадки. Сместитесь в сторону."
        return false
    flying=false
    g.pos=spot;g.pad.reset();g.mouse_delta=Vector2.ZERO
    g.sound.offstage();g.land.wake=Vector4.ZERO
    g.combat.cancel();g.life.arrive();g.watch.arrive()
    g._snap_view();g.dirty=true;g.arrival_grace=2.4
    g.interact_cool=.26;g.tip_timer=.0;g.place_time=.0
    g.prompt={};g.toast_time=.0
    return true

# p is relative to the current 96 m origin, or to the hall chart. The
# visible page may be several districts away. Slide before looking up its
# obstacle table and back out if the destination has no valid patch at all.
func travel(p:Vector2):
    if not warp or not p.is_finite():return
    var reason:=blocked()
    if reason:
        g.toast(reason);return
    var w=g.land
    var old:Vector2=g.pos
    var floor_id:int=w.zone
    var height:float=g.feet-_bed()
    g.houses.Sill.unhook(g.houses)
    var shift:=Vector2i.ZERO
    if w.frontier and not w.zone:
        shift=Chart.offset(p)
        if shift!=Vector2i.ZERO:
            g.pos=p
            g.atlas._slide(w.origin+shift)
            p=g.pos
    elif not w.frontier:
        # Veyra always shows the outdoor parchment, including from a cellar.
        p=p.clamp(-Vector2.ONE*w.LIMIT,Vector2.ONE*w.LIMIT)
        if floor_id:
            w.set_zone(0);g.sync_entities();g.life.arrive();g.watch.arrive()
    if flying:
        g.pos=p;_camera(_bed()+height)
    elif not _land(p):
        if shift!=Vector2i.ZERO:g.atlas._slide(w.origin-shift)
        g.pos=old
        if w.zone!=floor_id:
            w.set_zone(floor_id);g.sync_entities();g.life.arrive();g.watch.arrive()
        g.toast("Место занято. Выберите другую точку.");return
    g.fade=.0;g.mouse_delta=Vector2.ZERO
    w.world_beat(g.clock);w.atmosphere_update(g.clock,g.lamp_fade)
    g.menu("play")
    g.toast("Перенос к ближайшей свободной точке" if p.distance_to(g.pos)>.52 else "Перенос по карте",1.62)
