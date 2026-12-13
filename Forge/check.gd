# Integration tests for the Godot project, run with --headless --path Ashbell -s ../Forge/check.gd
extends SceneTree
var g
var w
var b
var checks:=0
var errors:=0
func _init():run.call_deferred()
func expect(ok:bool,why:String):
    checks+=1
    if not ok:
        errors+=1
        print('FAIL  ',why)
func step(seconds:float):
    var n:=int(ceil(seconds*30.))
    for i in range(n):g._process(1./30.)
func key(code:int,down:=true):
    var e:=InputEventKey.new()
    e.pressed=down
    e.physical_keycode=code
    e.keycode=code
    g._input(e)
func near(id:String,dist:=1.48):
    var e:Dictionary=g.entity_by_id[id]
    var best:=false
    for i in range(16):
        var off:=Vector2.DOWN.rotated(i*TAU/16.)
        var here:Vector2=e.xy+off*dist
        if not w.valid(here):continue
        g.pos=here
        g.yaw=atan2(off.x,off.y)
        g._snap_view()
        g._detect()
        if g.prompt.get('id','')==id:
            best=true
            break
    expect(best,'detect and reach '+id+' in area '+str(w.zone))
    g.interact_cool=0.
func take(id:String):
    near(id)
    key(KEY_E)
func watch(a):
    var d:Vector3=b.focus_point(a)-w.camera.position
    g.yaw=atan2(-d.x,-d.z)
    g.pitch=atan2(d.y,Vector2(d.x,d.z).length())
    g._camera(1./30.)
func cast_until(a:Dictionary,seconds:float):
    b.held=true
    var prev:float=g.hp
    for j in range(int(seconds*30)):
        if not a.alive or g.hp==0:break
        watch(a)
        g._process(1./30.)
        if g.hp<49 and g.vials>0:b.drink()
    b.held=false
    print('  duel ',a.id,': hp ',a.hp,'  player ',prev,' -> ',g.hp,'  charges ',g.vials)
    expect(not a.alive,'finish '+a.id+' with player spells')
func fixture(area:int,at:Vector2):
    g.mode='play'
    g._relocate(area,at,0.)
    g.interact_cool=0.
func run():
    seed(194)
    g=load('res://valley.tscn').instantiate()
    g.testing=true
    root.add_child(g)
    g.set_process(false)
    w=g.land;b=g.combat
    expect(g.initialized and g.mode=='title','game boot')
    expect(w.levels.size()==5 and w.heightmap.size()==193*193,'geometry')
    expect(g.entities.size()==81 and b.units.size()==30,'entities and enemies')
    g.command('new')
    expect(g.mode=='play' and w.valid(g.pos),'start')
    step(1.)
    key(KEY_M);expect(g.mode=='map','map');key(KEY_J);expect(g.mode=='journal','journal');key(KEY_ESCAPE);expect(g.mode=='play','resume')
    key(KEY_F);step(.72);expect(g.lamp_fade>.95,'moving light')
    key(KEY_F);step(.42)
    var p:Vector2=g.pos
    key(KEY_SPACE);step(.33);expect(g.pos.distance_to(p)>2.1,'dodge');step(.8)
    for zone in range(5):
        w.set_zone(zone)
        for e in g.entities:
            if e.zone!=zone or e.id in ['leave','wind','eclipse']:continue
            near(e.id)
        for a in b.units:
            if a.area==zone:expect(w.valid(a.home,.3),'valid spawn '+a.id)
    fixture(0,g.START)
    g.pos=Vector2(3,30)
    for j in range(146):g.pos=w.move(g.pos,Vector2(0,-.18))
    expect(g.pos.y<4.2,'main bridge')
    expect(not w.valid(Vector2(-75,-5)),'lake boundary')
    expect(not w.valid(Vector2(-8.05,92.1)),'village wall')
    expect(w.valid(Vector2(115,13)),'ford')
    take('roadkeeper');expect(g.flags.has('met_rada') and g.ash==2 and g.mode=='talk','meet Rada')
    g.command('rada_path');g.command('resume')
    take('start');expect(g.checkpoint=='start','shrine')
    g.command('evening');step(.3);expect(w.night>.8,'wait until night')
    take('start');g.command('morning');step(.32);expect(w.night<.14,'morning')
    take('crown');expect(w.zone==0 and g.mode=='talk','seal holds closed')
    g.command('resume')
    take('tune');expect(g.flags.has('tune'),'read')
    g.command('resume')
    take('chime1');expect(g.melody==0,'incorrect ring')
    take('chime3');take('chime1');take('chime2');expect(g.flags.has('sung') and g.entity_by_id.wind.active,'ring sequence')
    take('wind');expect(g.story.voices()==1,'voice of wind')
    take('grotto');expect(w.zone==4,'enter grotto')
    take('azure');g.command('resume');take('cave_box');expect(g.max_hp()==112.,'amber heart')
    g.leave_room();take('miller');g.command('give_chart');expect(g.capacity()==6 and g.vials==6,'boatman side story')
    take('manor');expect(w.zone==2,'manor')
    take('widow');g.command('resume');take('diary');g.command('resume');take('widow');g.command('name_iva');g.command('resume')
    expect(g.story.voices()==2 and g.flags.has('memory'),'memory trial')
    g.pos=Vector2(0,13.4);g.yaw=PI;g.interact_cool=.0;key(KEY_E)
    expect(w.zone==0 and w.valid(g.pos),'manor door')
    take('east');g.command('upgrade');expect(g.power==1,'shrine upgrade');g.command('resume')
    take('crypt');expect(w.zone==1,'enter crypt')
    var frozen_time:float=w.time_of_day
    key(KEY_P);step(5.);expect(w.time_of_day==frozen_time and g.mode=='pause','pause freezes world');g.command('resume')
    g.pos=Vector2(0.,11.3);g._snap_view();b.reset()
    step(.32);expect(b.danger>0.,'aggro')
    var initial:float=g.hp
    g.yaw=0.;b.start_ward();var reflected:bool=b.hurt(20.,w.camera.position-Vector3(0,0,4));expect(reflected and g.hp==initial,'perfect timing')
    b.guarding=false;step(.37);b.hurt(17.,w.camera.position-Vector3(0,0,3));b.drink();expect(g.hp==g.max_hp() and g.vials==5,'drink')
    cast_until(b.units[21],4.)
    expect(not w.valid(Vector2(0,-17.6)),'gate blocks movement')
    step(3.)
    g.pos=Vector2(-7.4,-5.55);g._snap_view();cast_until(b.units[22],5.);step(3.)
    take('winch');expect(g.flags.has('winch') and w.valid(Vector2(0,-17.6)),'winch unlocks gate')
    g.pos=Vector2(0,-21.41);g._snap_view();cast_until(b.units[24],6.);step(2.8)
    take('stone');expect(g.story.voices()==3 and g.has_mark,'third voice')
    fixture(0,Vector2(22,-88));take('crown');expect(w.zone==3,'endgame gate')
    g.pos=Vector2(0,-9.42);g._snap_view();b.reset();step(.25);expect(not b.boss.is_empty(),'final encounter')
    cast_until(b.units[27],19.)
    step(3.)
    expect(g.flags.has('lord') and g.entity_by_id.eclipse.active,'final bell can be rung')
    take('eclipse');expect(g.mode=='talk','final choice')
    g.command('end_keep');expect(g.flags.has('oath') and g.mode=='epilogue','ending: vow')
    g.flags.erase('oath');g.story.choose_ending();g.command('end_free');expect(g.flags.has('freed') and w.victory,'ending: release')
    g.command('after');expect(w.zone==0 and g.mode=='play','post-credit exploration')
    g.command('fast:start');expect(g.checkpoint=='start' and g.pos.distance_to(g.entity_by_id.start.xy)<2.9,'waystone transport')
    g.hp=1.;b.stun=0.;b.hurt(10.,Vector3.ZERO);expect(g.mode=='fallen','death')
    g.command('respawn');expect(g.mode=='play' and g.hp==g.max_hp() and g.story.voices()==3,'respawn retains story')
    g._process(.04)
    if OS.get_environment('ASHBELL_SAVE_QA')=='1' and 'ashbell-test' in OS.get_user_data_dir():
        g.testing=false
        expect(g.save_game(),'save')
        var at:Vector2=g.pos
        g.menu('title');g.testing=true
        g.begin(true)
        expect(g.story.voices()==3 and g.flags.has('freed') and g.pos.distance_to(at)<.01,'read saved world')
    print('PASS COUNT: ',checks-errors,' / ',checks,'  errors: ',errors)
    root.remove_child(g);g.free()
    quit(1 if errors else 0)
