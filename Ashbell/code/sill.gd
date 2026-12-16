extends RefCounted
## One open threshold joins two *real* metre-scale floors. The local frames
## also let the old authored halls keep their stairs, patrol paths, lights
## and saved coordinates. Neither opening nor closing the door moves anyone.

static func connect_rooms(h,e:Dictionary,restoring:=false) -> bool:
    var g=h.g
    var w=h.world
    if w.joint or not e.has("door"):return false
    var outer:Dictionary={}
    var inner:Dictionary={}
    if w.frontier:
        var pair:Array=g.atlas.opposite(e)
        if pair.is_empty():return false
        outer=pair[0];inner=pair[1]
    else:
        outer=e if not e.zone else g.entity_by_id["gallery" if e.has("balcony") else g.ENTRIES[e.zone]]
        for f in h.doors:
            if f.zone==int(outer.to) and f.has("balcony")==outer.has("balcony"):
                inner=f;break
    if not inner or not outer:return false
    var frame:=Basis(Vector3.UP,wrapf(outer.bearing-inner.bearing+PI,-PI,PI)).orthonormalized()
    # Preserve the full orthonormal survey for an oblique entrance.
    # Only snap vanishing residues on an actual quarter turn.
    if absf(outer.out.x*outer.out.y)<.00001 and absf(inner.out.x*inner.out.y)<.00001:
        frame=Basis(frame.x.round(),Vector3.UP,frame.z.round())
    var anchor:=Transform3D(frame,outer.spot-frame*inner.spot)
    var wide:=.5*minf(outer.door[0],inner.door[0])
    var high:=minf(outer.door[1],inner.door[1])
    w.levels[inner.zone].transform=anchor
    w.joint={"outer":outer,"inner":inner,"clear":restoring,"width":wide,"height":high}
    w.chart_for(w.zone);w.show_charts()
    # Use the painted face on the observer's side. Both local hinge sets
    # share an axis, with reversed handedness. Never substitute the black
    # back of the exterior for the inside door on its last moving frame.
    for door in [outer,inner]:
        for m in door.panels:m.material_override=w.material(1,w.HINGE,Vector4.ZERO,door.zone!=0)
    h.moving={} if restoring else w.sill
    h.closing=false
    h.progress=1. if restoring else .0
    panels(w,h.progress)
    h.rebuild_blocks()
    # Place and pose actual inhabitants *before* the leaves part. They are
    # the very same nodes that can be approached after walking inside.
    var first:int=w.zone
    w.chart_for(0 if first else inner.zone)
    var at:Vector2=w.sill.xy
    for actor in g.watch.people.values():
        if actor.zone==w.zone and actor.alive and at.distance_squared_to(actor.p)<1560.:
            g.watch._pose(actor,true)
    for actor in g.combat.units:
        if actor.area==w.zone and actor.alive:g.combat._stance(actor)
    w.chart_for(first)
    return true

static func panels(w,t:float):
    var angle:=smoothstep(0.,1.,t)*PI*.503
    for e in [w.joint.outer,w.joint.inner]:
        for j in range(2):
            var m:MeshInstance3D=e.panels[j]
            m.visible=e.zone==w.zone
            m.rotation.y=e.bearing+(angle if j else -angle)*(-1. if e.zone else 1.)

static func unhook(h):
    var w=h.world
    if not w.joint:return
    # Finish projectiles in the adjoining room before a generated room can
    # be freed. Never duplicate or silently throw away the carried object.
    for b in h.g.life.thrown.duplicate():
        if b.zone==w.zone:continue
        var foreign:=borrow(h.g,b.zone)
        h.g.life._impact(b)
        h.g.life.thrown.erase(b)
        release(h.g,foreign)
    for b in h.g.combat.orbs.duplicate():
        if b.zone==w.zone:continue
        b.halo.queue_free();b.node.queue_free();h.g.combat.orbs.erase(b)
    h.moving={};h.progress=.0;h.closing=false
    for e in [w.joint.outer,w.joint.inner]:
        for m in e.panels:
            m.show();m.rotation.y=e.bearing
            m.material_override=w.material(1,0,Vector4.ZERO,e.zone!=0)
    if w.zone==0:w.levels[w.joint.inner.zone].transform=Transform3D.IDENTITY
    w.joint={};w.sill={};w.show_charts()
    if w.frontier:h.g.atlas.shut()
    h.rebuild_blocks()

static func swing(h,e:Dictionary):
    var w=h.world
    if h.moving or e.zone!=w.zone:return
    if w.joint:
        var p:Vector2=h.g.pos-w.sill.xy
        var gap:float=w.joint.width
        if absf(p.cross(w.sill.out))<gap+.24 and absf(p.dot(w.sill.out))<(.48 if w.zone or not is_same(w.sill,e) else gap+.24):
            h.g.toast("Отступите от створки",1.1);return
        if is_same(w.sill,e):
            h.closing=true;h.moving=e
            w.joint.clear=false;h.rebuild_blocks()
        else:unhook(h)
    if not w.joint and not connect_rooms(h,e):return
    h.g.prompt={};h.g.dirty=true
    h.g.sound.play("latch",.71,.81 if e.zone in [1,3] or h.closing else 1.)

static func tick(h,dt:float):
    var w=h.world
    if not w.joint:return
    if not h.moving:
        # A spring catch releases only after the player is well away. Until
        # then an immediate turn, retreat or backwards dodge needs no input.
        if h.g.pos.distance_squared_to(w.sill.xy)>132.25:
            h.closing=true;h.moving=w.sill;w.joint.clear=false
        return
    h.progress=move_toward(h.progress,0. if h.closing else 1.,dt*2.86)
    panels(w,h.progress)
    if h.progress<=.0:unhook(h)
    elif h.progress>=1.:
        h.moving={};w.joint.clear=true;h.rebuild_blocks()

static func rotated(v:Vector2,b:Basis) -> Vector2:
    return Vector2(b.x.x,b.x.z)*v.x+Vector2(b.z.x,b.z.z)*v.y

# Called at a *successful walking substep*, never by the use button. As with
# the floating origin between distant chunks, only the local basis changes.
# The global point, body and eye pose, inertia and unspent part of the stride
# are invariant at the seam, even when moving backwards or at an angle.
static func stride(h,previous:Vector2,dv:Vector2) -> Vector2:
    var w=h.world
    if not w.joint or not w.joint.clear:return dv
    var g=h.g
    var e:Dictionary=w.sill
    var next:Vector2=g.pos-e.xy
    if next.dot(e.out)>=0. or (previous-e.xy).dot(e.out)<-.0001:return dv
    if not w.mouth(g.pos,.31):return dv
    var entering:bool=w.zone==0
    var twin:Dictionary=w.joint.inner if entering else w.joint.outer
    var change:Transform3D=w.levels[twin.zone].transform.affine_inverse()*w.tripod.transform
    var eye:Transform3D=change*w.camera.transform
    g.pos=twin.xy+rotated(next,change.basis)
    g.vel=rotated(g.vel,change.basis)
    g.combat.roll_vector=rotated(g.combat.roll_vector,change.basis)
    g.feet+=change.origin.y;g.last_floor+=change.origin.y;g.cam_floor+=change.origin.y
    g.yaw=wrapf(g.yaw+change.basis.get_euler().y,-PI,PI)
    g.life.last_noise=twin.xy+rotated(g.life.last_noise-e.xy,change.basis)
    w.set_zone(twin.zone);w.camera.transform=eye
    panels(w,h.progress)
    g.combat.leave_effects(true)
    g.sync_entities();g.watch.arrive(true)
    if w.frontier:g.atlas.walked_through(entering)
    else:
        if entering:g.flags["entered_"+str(w.zone)]=true
        g.toast(g.ROOM_NAMES[w.zone],1.36)
    g.life.arrive(true);g.dirty=true;g.prompt={}
    return rotated(dv,change.basis)

# An open sill has two valid spatial indices. A query on the far side must
# not move the eye, advance the clock, change the player's place or rebuild
# either scene. Borrow only that floor's transient collision/prop lists.
static func borrow(g,id:int) -> Array:
    var w=g.land
    if w.zone==id:return []
    var old:=[w.zone,w.movable,w.caps,w.cargo,w.shutters,w.occupied,g.life.nearby,g.life.last_noise,g.watch.local]
    w.chart_for(id)
    old.append(w.hinges);w.hinges={}
    w.movable={};w.caps={};w.cargo=[];w.shutters=[]
    var actors:Array[Vector2]=[]
    if not w.frontier:
        for e in g.entities:
            if e.zone==id and e.active and e.k=="npc":actors.append(e.xy)
    w.occupied=actors
    g.houses.rebuild_blocks()
    g.life.bound=id
    g.life.nearby=g.life.cargo.values().filter(func(e):return e.zone==id)
    g.life.rebuild()
    g.watch.local=g.watch.people.values().filter(func(a):return a.alive and a.zone==id)
    return old

static func release(g,old:Array):
    if not old:return
    var w=g.land
    w.chart_for(old[0])
    w.hinges=old[9];w.movable=old[1];w.caps=old[2];w.cargo=old[3];w.shutters=old[4];w.occupied=old[5]
    g.life.bound=w.zone;g.life.nearby=old[6];g.life.last_noise=old[7];g.watch.local=old[8]

# Return a change of frame only if the swept segment actually pierces the
# *open part* of the doorway. Clicking or looking at it is not sufficient.
static func passage(w,from:Vector3,to:Vector3,r:float) -> int:
    var e:Dictionary=w.sill
    if not e or not w.joint.clear:return w.zone
    var axis:=Vector3(e.out.x,0.,e.out.y)
    var a:=axis.dot(from-e.spot);var b:=axis.dot(to-e.spot)
    if a<0. or b>=0.:return w.zone
    var q:Vector3=from.lerp(to,a/(a-b))-e.spot
    if q.y<0. or q.y+r>w.joint.height or absf(q.x*axis.z-q.z*axis.x)+r>w.joint.width-.038:return w.zone
    return 0 if w.zone else w.joint.inner.zone

static func reframe(w,id:int) -> Transform3D:
    return w.levels[id].transform.affine_inverse()*w.levels[w.zone].transform
