extends SceneTree
## Doorways in motion. Pin the camera in *global metres*, not the room's
## local chart. Catch a fade, a reset or an involuntary extra stride.
var g
var w
var checks:=0
var failures:=0
const Feet=preload('strides.gd')
func _init():run.call_deferred()
func expect(ok:bool,label:String):
    checks+=1
    if not ok:
        print('FAIL ',label,' on ',w.zone,' @ ',g.pos,' ',w.camera.global_position)
        failures+=1
func run():
    seed(8732)
    g=load('res://valley.tscn').instantiate();g.testing=true
    root.add_child(g);g.set_process(false);w=g.land;g.begin()
    var h=g.houses
    var v=g.watch
    var e=g.entity_by_id.inn
    var start:Vector2=e.xy+e.out*2.3+e.out.orthogonal()*.21
    g._relocate(0,start,atan2(e.out.x,e.out.y),-.016)
    g.fade=0.;g.interact_cool=0.;g._detect()
    var eye:Vector3=w.camera.global_position
    var ray:Vector3=-w.camera.global_basis.z
    var guard:Dictionary=v.local.filter(func(a):return a.guard)[0]
    guard.p=e.xy+e.out*6.5;guard.chase=7.56;guard.sees=true;guard.suspicion=1.
    v.heat=2;v.alarm=10.;v.expires=35.;v.hunting=true;v.challenged=true
    var b=g.combat
    b.danger=4.72;b.guarding=true;b.ward=true;b.roll_cd=.77
    expect(g.prompt.get('id','')==e.id and not w.valid(e.xy),'closed')
    g.play_action(KEY_E);h.tick(.15)
    expect(h.moving and not w.valid(e.xy) and w.levels[5].visible and w.levels[0].visible,'hinge')
    h.tick(.23)
    expect(w.joint and w.joint.clear and w.valid(e.xy,.31,false,g.feet) and g.pos==start and g.fade==0. and w.camera.global_position==eye,'open without a step')
    expect(not w.valid(e.xy+Vector2.DOWN*1.75,.31,false,g.feet),'wall beside door')
    var loc:Vector3=w.camera.position
    b._orb(loc,ray,24.,8.,true);b._update_orbs(.134)
    expect(b.orbs.size()==1 and b.orbs[0].zone==5 and (b.orbs[0].halo.global_position-eye-ray*24.*.134).length()<.016,'light passes into hall')
    g.life.throw_item();g.life._fly(.242)
    expect(g.life.thrown.size()==1 and g.life.thrown[0].zone==5,'pebble crosses')
    g.vel=g.forward()*3.17
    for j in range(18):
        g.walk(g.forward()*.18,.048);g._camera(.048)
        var now:Vector3=w.camera.global_position
        var motion:Vector3=now-eye
        expect(absf(Vector2(motion.x,motion.z).length()-.18*(j+1))<.002 and absf(motion.y)<.25 and ray.dot(-w.camera.global_basis.z)>.99999 and g.fade==0.,'world stride '+str(j))
    expect(w.zone==5 and absf(g.vel.length()-3.17)<.0001 and b.ward and b.guarding and b.roll_cd>.76 and b.danger>4. and v.hunting and v.heat==2 and v.alarm>9.9,'no break in pursuit or movement')
    expect(g.life.thrown.size()==1 and b.orbs.size()==1,'no cancellation')
    var d:float=guard.p.distance_to(e.xy)
    for j in range(14):v.update(.03)
    expect(v.hunting and guard.p.distance_to(e.xy)<d-.92 and guard.chase>0. and v.expires<35.,'watch follows to the sill')
    g.life._fly(.71)
    expect(g.life.thrown.is_empty(),'stone lands in the room')
    expect(Feet.through(g,2.3,true) and w.zone==0 and start.distance_to(g.pos)<.006,'walk backwards without a turn')
    expect(ray.dot(-w.camera.global_basis.z)>.99999,'heading conserved')
    g.interact_cool=.0;g._detect();g.play_action(KEY_E);h.tick(.44)
    expect(not w.joint and not w.valid(e.xy) and w.camera.global_position.distance_to(eye)<.044,'close without moving')
    print('SILLS: ',checks-failures,' / ',checks,'  errors: ',failures)
    g.free();quit(int(failures>0))
