extends SceneTree
## The collision tests below query the actual packed world. A moving shape is
## removed by game input/impact and the absence must survive a fresh process.
var g
var w
var checks:=0
var errors:=0
func _init():run.call_deferred()
func expect(ok:bool,why:String):
    checks+=1
    if ok:return
    if errors<15:print('FAIL ',why)
    errors+=1

func glancing():
    var room=load('res://code/land.gd').new()
    room.zone=1;room.data={'zones':[{}, {'rooms':[[-15.,-15.,15.,15.]]}]}
    room.is_locked=false;room._buckets=[{},{}]
    room.movable_body(Vector4(0.,0.,1.,.0))
    var p:=Vector2(-.942,-.942)
    for i in range(40):p=room.move(p,Vector2(.069,.031))
    expect(room.valid(p) and p.x>1. and p.y<-.64,'glide on a bole at an oblique angle '+str(p))
    room.movable.clear();room.movable_body(Vector4(0.,0.,.15,3.1))
    p=Vector2(-.461,-2.6)
    for i in range(48):p=room.move(p,Vector2(.073,.084))
    expect(absf(p.x+.46)<.004 and absf(p.y-1.432)<.003,'retain the parallel component '+str(p))
    var q:Vector2=room.move(Vector2(-5.,0.),Vector2(15.73,0.))
    expect(q.x<-.459 and q.x>-.465,'no tunnelling or early invisible stop '+str(q))
    expect(room.valid(Vector2(-.385,3.33)) and not room.valid(Vector2(-.35,3.3)),'round a convex corner')
    room.camera.free();room.tripod.free()
    room.free()

func outside():
    var count:=0
    for key:String in w.thickets:
        if key in ['bramble','rock0','rock1']:continue
        var visible:=0
        for point:Vector3 in w.thickets[key].pos:
            var p:=Vector2(point.x,point.z)
            count+=1
            var ok:=false
            var cell:=Vector2i(floori(p.x*.25),floori(p.y*.25))
            for o:Vector4 in w._buckets[0].get(cell,[]):
                if o.w==0. and o.z>.04 and p.distance_to(Vector2(o.x,o.y))<.002:ok=true;break
            if ok and not w.valid(p,.16,true,point.y+1.13):visible+=1
            else:print('unbound ',key,' ',p)
        expect(visible==w.thickets[key].pos.size(),'every trunk '+key)
    print('Trunks: ',count)
    for b in w.data.bridges:
        if b[3]<10.:continue
        for s in [-1,1]:
            for t in [-1,1]:
                var p:=Vector2(b[0]+s*b[2],b[1]+10.*t)
                var cap:=4.74 if b[2]>2. else 4.77
                expect(not w.valid(p,.18,true,cap-.19) and absf(w.support(p)-cap)<.008,'bridge caps '+str(p))
            var v:=Vector2(b[0]+s*b[2],b[1]+5.26)
            expect(w.valid(v,.02,true,4.51) and not w.valid(v,.015,false,3.06,true),'parapet, not an infinite plane')

func freight(reload:bool):
    var count:=0;var boxes:=0;var rewards:=0
    var plan:Dictionary={}
    var roll:=0
    for j in range(10000):roll+=int(g.houses.spoils(str(j))>=0)
    expect(roll>700 and roll<900,'rare loot')
    for zone in range(33):
        w.set_zone(zone);g.life.arrive();g.sync_entities()
        for e in g.houses.doors:
            if e.zone==zone:expect(not w.valid(e.xy,.06,true,e.spot.y+.81),'closed leaf '+e.id)
        for e in g.houses.crates+g.life.nearby:
            if e.zone!=zone or e.k not in ['crate','cedar']:continue
            var box:bool=e.k=='cedar'
            if box:boxes+=1
            else:count+=1
            var item:int=g.houses.spoils(e.id)
            if item>=0:rewards+=1
            if reload:
                expect(g.flags.has(('gone/' if box else '')+e.id) and not e.node.visible,'destroyed across launch '+e.id)
                continue
            var before:int=g.bag.quantity(item) if item>=0 else 0
            expect(not w.valid(e.xy,.18,true,e.spot.y+.24),'solid '+e.id)
            g.houses.impact(e.spot+Vector3.UP*.47)
            expect(not e.node.visible and (e.spent if box else not e.active),'break by impact '+e.id)
            if box:g.houses.splinter(e)
            else:g.houses.smash(e)
            if item>=0:expect(g.bag.quantity(item)==before+1,'one reward '+e.id)
            for key:Vector4 in w.caps:
                if Vector2(key.x,key.y).distance_to(e.xy)<.019:plan[e.id]=false
    expect(count==66 and boxes>=10 and rewards>0,'freight manifest')
    expect(not plan,'no residual collision '+str(plan))
    print('Freight: ',count,' fixed, ',boxes,' movable, ',rewards,' finds. 10k rolls: ',roll)
    if not reload:
        g._relocate(0,g.START,0.)
        g.testing=false;expect(g.save_game(),'store broken cargo')

func run():
    if OS.get_environment('ASHBELL_SAVE_QA')!='1' or not 'ashbell-test' in OS.get_user_data_dir():quit(2);return
    var reload:bool='reload' in OS.get_cmdline_user_args()
    g=load('res://valley.tscn').instantiate();g.testing=true
    root.add_child(g);g.set_process(false);w=g.land
    g.begin(reload)
    if not reload:glancing();outside()
    freight(reload)
    root.remove_child(g);g.free()
    print('SOLIDS: ',checks-errors,' / ',checks,'  errors: ',errors)
    quit(1 if errors else 0)
