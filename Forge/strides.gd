extends RefCounted
## Test driver. No transition helper in game code. After pressing E only
## ordinary, collision-resolved walking is allowed to move the camera.
static func through(g,distance:=1.73,reverse:=false) -> bool:
    var w=g.land
    if not w.joint or not w.joint.clear:return false
    var e:Dictionary=w.sill
    var along:Vector2=e.xy-g.pos
    var normal:Vector2=e.out
    var reach:float=(absf(along.dot(normal)) if reverse else along.length())+distance
    var n:=ceili(reach/.069)
    var initial:Vector3=w.camera.global_position
    var sight:Vector3=-w.camera.global_basis.z
    for j in range(n):
        var a:Vector3=w.camera.global_position
        var to:Vector2=g.pos.direction_to(e.xy) if e.zone==w.zone else w.sill.out
        if to.length()<.1:to=-normal
        if reverse:to=-g.forward()
        g.walk(to*(reach/n),.02)
        g._camera(.02)
        var b:Vector3=w.camera.global_position
        if Vector2(b.x-a.x,b.z-a.z).length()>.0705 or absf(b.y-a.y)>.101 or sight.dot(-w.camera.global_basis.z)<.999:
            print('Discontinuous footfall ',e.id,' at ',j,' : ',a,' -> ',b);return false
    g._detect()
    var good:bool=w.zone!=e.zone and w.valid(g.pos,.31,false,g.feet,true) and initial.distance_to(w.camera.global_position)>reach-.21
    if not good:print('Short ',e.id,' at ',g.pos,' start ',initial,' to ',w.camera.global_position,' needed ',reach,' end ',w.zone, ' pivot ',e.xy,' facing ',normal)
    return good

static func open(g,e:Dictionary,distance:=1.73) -> bool:
    var w=g.land
    var before:Vector2=g.pos
    if not is_same(w.sill,e):
        g.interact_cool=.0
        g.play_action(KEY_E)
        for i in range(14):g.houses.tick(1./34.)
    if not is_same(w.sill,e) or w.zone!=e.zone or g.pos!=before:return false
    return through(g,distance)
