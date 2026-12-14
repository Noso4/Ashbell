# 4.0 regressions. Use verify.py so read/write tests have their own XDG home.
extends SceneTree
var g
var w
var b
var v
var errors:=0
var checks:=0
func _init():run.call_deferred()
func check(ok:bool,what:String):
    checks+=1
    if not ok:
        errors+=1
        print('FAIL ',what,' (',w.zone,' ',g.pos,' ',g.mode,')')
func run():
    if OS.get_environment('ASHBELL_SAVE_QA')!='1' or not 'ashbell-test' in OS.get_user_data_dir():
        printerr('ERROR: this suite needs the isolated directory created by verify.py')
        quit(1);return
    seed(1917)
    g=load('res://valley.tscn').instantiate();g.testing=true
    root.add_child(g);g.set_process(false)
    w=g.land;b=g.combat;v=g.watch
    g.begin(false)
    terrain()
    travel()
    root.remove_child(g);g.free()
    print('JOURNEYS: ',checks-errors,' / ',checks,'  errors: ',errors)
    quit(1 if errors>0 else 0)

func wait_for(t:float,dt:=.03333333):
    for j in range(roundi(t/dt)):g._process(dt)
func locate(p:Vector2,area:=0):
    g.menu('play');g._relocate(area,p,.0,.0,true)
    g.tip_timer=0.;g.place_time=0.;g.interact_cool=.0;g.fade=.0
func press(k:Key):
    var e:=InputEventKey.new()
    e.pressed=true;e.keycode=k;e.physical_keycode=k;g._input(e)
func persist() -> bool:
    g.testing=false
    var ok:bool=g.save_game()
    g.testing=true
    return ok

func terrain():
    var worst:=0.
    var n:int=w.GRID
    # Test both triangles individually. An axis difference alone misses a
    # sharp diagonal. Bridges, stairs, boxes & rails are separate supports.
    for j in range(n-1):
        for i in range(n-1):
            var k:=j*n+i
            var x:float=w.heightmap[k+1]
            var z:float=w.heightmap[k+n]
            for y:float in [w.heightmap[k],w.heightmap[k+n+1]]:
                worst=maxf(worst,Vector2(x-y,z-y).length()/1.5)
    check(worst<.62 and worst>.3,'maximum slope of the shipped terrain: %.4f'%worst)
    check(w.sward_count>250000 and w.blades.size()>=450,'planted low grass layer')
    w.atmosphere_update(2.)
    check(w.light_load<=20 and w.light_load>0,'lamp grid density: '+str(w.light_load))

func travel():
    for hz:int in [20,30,60]:
        g.begin(false)
        var dt:=1./hz
        var src:=Vector2(-3.33,86.58)
        locate(src)
        var step:=Vector2.LEFT*dt*3.13
        for j in range(hz):g.walk(step,dt)
        check(g.pos.x> -4.5,'low fence blocks a walker')
        locate(src)
        press(KEY_B);press(KEY_SPACE)
        check(not g.low and not g.landed and not persist(),'jump up from crouch, no midair save')
        var high:float=g.feet
        for j in range(hz):
            if j==int(hz*.19):press(KEY_V)
            g.walk(step,dt)
            high=maxf(high,g.feet)
        check(g.pos.x< -5.65 and high-w.ground(src)<1.32 and g.landed,'clear a fence; no double jump at %d Hz'%hz)
        locate(Vector2(-75.,37.))
        g.pad.axes=Vector2.UP
        wait_for(5.2,dt)
        check(g.swimming and g.pos.y<25. and w.camera.position.y>.34 and w.camera.position.y<.8,'ford to lake transition')
        check(not w.valid(g.pos) and w.valid(g.pos,.31,false,g.feet,true) and g.life.wet_time>0.,'water still impassable to pedestrians')
        press(KEY_SPACE);press(KEY_B)
        check(g.stroke>0. and g.landed and not g.low,'power stroke, head above water')
        wait_for(.24,dt)
        check(g.vel.length()>2.82 and w.wake.w>.9,'propulsion and wake')
        var saved:Vector2=g.pos
        check(persist(),'save afloat')
        g.begin(true)
        check(g.pos.distance_to(saved)<.01 and g.swimming and g.low==false,'resume afloat without moving to shore')
        g.pad.axes=Vector2.DOWN
        wait_for(6.4,dt)
        check(not g.swimming and g.pos.y>34.6 and g.feet>0.,'leave by the bank')
        locate(Vector2(3.,17.1))
        check(not g.swimming and g.feet>2.8,'walk over rather than in the river on a bridge')
