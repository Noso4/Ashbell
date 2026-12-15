# Integration tests for the Godot project, run with --headless --path Ashbell -s ../Forge/check.gd
extends SceneTree
const Feet=preload("strides.gd")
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
        var off:Vector2=e.out if i==0 and e.has("door") else Vector2.DOWN.rotated(i*TAU/16.)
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
    if g.houses.moving:
        step(.44);expect(Feet.through(g),"walk to "+id)
func return_to_street():
    for e in g.houses.doors:
        if e.zone!=w.zone or e.has('balcony'):continue
        g.pos=e.xy+e.out*1.84;g.yaw=atan2(e.out.x,e.out.y);g.pitch=-.12
        g._snap_view();g._detect();g.interact_cool=.0
        expect(g.prompt.get('id','')=='leave','visible exit '+str(e.zone))
        expect(Feet.open(g,e),'walk to the street '+str(e.zone))
        return
    expect(false,'missing street exit')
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
# Walk by short collision-tested displacements rather than teleporting across the stairs.
func stroll(to:Vector2,description:String):
    var start:Vector2=g.pos
    var count:=ceili(start.distance_to(to)/.081)
    for j in range(count):
        g.pos=w.move(g.pos,(to-start)/count)
    expect(g.pos.distance_to(to)<.06,description+' : '+str(g.pos)+' vs '+str(to))
    g._snap_view()
    g._detect()

func doorway(e:Dictionary):
    var at:Vector2=e.xy+e.out*(2.73 if e.has('blocked') else 1.91)
    fixture(0,at)
    g.yaw=atan2(e.out.x,e.out.y)
    g._snap_view();g._detect()
    expect(w.valid(g.pos) and g.pos.distance_to(at)<.61,'can stand outside '+e.id)
    expect(g.prompt.get('id','')==e.get('blocked',e.id),'see front of '+e.id+' (got '+g.prompt.get('id','nothing')+')')

func neighborhood():
    for name in ['clock','boathouse']:
        var entry:Dictionary=g.entity_by_id[name]
        doorway(entry);key(KEY_E);step(.47);expect(Feet.through(g),"walk before tools "+name)
        expect(g.mode=='play' and w.zone==int(entry.to) and g.bag.quantity(20)==0,'free passage before finding tools '+name)
        return_to_street()
    for zone in [5,6,7,8,9,10,11,12,13,14,15,16,18,17,19,20,21,22,23,24,25,26,27,28,29,30,31,32,1,2,3,4]:
        var entry:String=g.ENTRIES[zone]
        var e:Dictionary=g.entity_by_id[entry]
        doorway(e)
        if e.has('blocked'):
            var box:Dictionary=g.entity_by_id[e.blocked]
            expect(not w.valid(box.xy),'stack solid '+entry)
            if entry=='weaver':
                key(KEY_Z);key(KEY_Z,false);step(.28)
            elif entry=='salt':key(KEY_R);step(.24)
            else:key(KEY_E);step(.24)
            expect(g.flags.has(box.id) and not box.node.visible and g.houses.chips.size()>0,'break '+entry)
            expect(w.valid(box.xy) and g.prompt.get('id','')==entry,'access after collapse '+entry)
        elif e.has('jammed'):
            key(KEY_E);step(.26)
            expect(g.flags.has('pried_'+entry) and w.zone==0 and (g.houses.chips or g.bag.quantity(20)>0),'pry '+entry)
        expect(not e.has('required'),'no dedicated key '+entry)
        var old:Vector2=g.pos
        b.danger=1.2;g.watch.hunting=true
        g.interact_cool=0.;key(KEY_E)
        g.houses.tick(.16)
        expect(w.zone==0 and not g.houses.moving.is_empty() and absf(angle_difference(e.panels[0].rotation.y,e.bearing))>.04,'opening during pursuit '+entry)
        g.houses.tick(.31)
        expect(w.joint and w.zone==0 and g.pos==old and w.levels[zone].visible and w.levels[0].visible,'E opens, does not move '+entry)
        expect(Feet.through(g) and b.danger>0. and g.watch.hunting,'continuous crossing '+entry)
        b.danger=.0;g.watch.hunting=false
        expect(w.zone==zone and w.valid(g.pos) and g.mode=='play','cross '+entry)
        if w.zone!=zone:continue
        var spawn:Vector2=g.pos
        if zone>=5:
            take('story_'+entry)
            expect(g.mode=='talk' and g.flags.has('story_'+entry),'examine '+entry)
            g.command('resume')
            if entry=='inn':take('kit_inn')
            if entry=='mill_room':take('kit_mill')
            if w.data.zones[zone].has('loft'):
                var ramp:Array=w.data.zones[zone].loft
                var foot:=Vector2(ramp[0],ramp[2]+ramp[3]+.55)
                var top:=Vector2(ramp[0],ramp[2]-.77)
                g.pos=spawn
                stroll(Vector2(0.,foot.y),'from door '+entry)
                stroll(foot,'to stairs '+entry)
                g.yaw=0.
                stroll(top,'up stairs '+entry)
                expect(w.ground(g.pos)>2.8 and g.prompt.get('id','')=='stash_'+entry,'reach upstairs stash '+entry)
                var c:Dictionary=g.entity_by_id['stash_'+entry]
                g.interact_cool=0.;key(KEY_E);step(.48)
                expect(g.flags.has(c.id) and c.extra.rotation.x< -1.3,'lid lifted '+entry)
                stroll(foot,'down stairs '+entry)
                expect(w.ground(g.pos)<.03,'land '+entry)
        b.danger=1.67;g.watch.hunting=true
        return_to_street()
        expect(g.watch.hunting and b.danger>0.,'can exit in pursuit without cancelling '+entry)
        b.danger=.0;g.watch.hunting=false
        expect(w.zone==0 and g.pos.distance_to(e.xy)<2.72 and g.forward().dot(e.out)>.99 and w.valid(g.pos),'returned to correct porch '+entry)
    fixture(1,g.INDOOR_SPAWN[1])
    for cell in g.houses.grilles:
        if cell.k!='grille':continue
        var direction:=Vector2(signf(cell.xy.x),0.)
        var from:Vector2=cell.xy-direction*1.4
        fixture(1,from);g.yaw=-direction.x*PI*.5;g._detect()
        expect(g.prompt.get('id','')==cell.id and not w.valid(cell.xy) and cell.node.visible,'closed '+cell.id)
        key(KEY_E);step(.82)
        expect(g.flags.has(cell.id) and w.valid(cell.xy) and not cell.node.visible,'lift '+cell.id)
        var stash:String=cell.id.replace('cell_','tomb_')
        var delta:=Vector2(0.,.93) if g.entity_by_id.has(stash) else Vector2.ZERO
        stroll(from+delta,'approach cell '+cell.id)
        stroll(cell.xy+direction*1.73+delta,'enter cell '+cell.id)
        if delta!=Vector2.ZERO:
            g.yaw=0.;g._detect();g.interact_cool=0.;key(KEY_E)
            expect(g.flags.has(stash),'collect inside '+cell.id)
        stroll(from+delta,'leave cell '+cell.id)
    fixture(0,g.START)
    expect(g.flags.has('kit_inn') and g.flags.has('kit_mill'),'both general-purpose kits')
    print('  Threshold passes: 32 main entrances and returns, lofts and iron grilles')

func contact(i:int,p:Vector2,down:bool):
    var e:=InputEventScreenTouch.new()
    e.position=p;e.index=i;e.pressed=down
    g._input(e)

func slide(i:int,p:Vector2,delta:Vector2):
    var e:=InputEventScreenDrag.new()
    e.position=p;e.index=i;e.relative=delta
    g._input(e)

func tap_button(name:String,down:=true,up:=true):
    var pos:Array=g.pad.BUTTONS[name]
    var p:=Vector2(pos[0],pos[1])
    if down:contact(8,p,true)
    if up:contact(8,p,false)

func capture_controls():
    fixture(0,g.START)
    var old:bool=g.pointer_free
    g.pointer_free=false
    g.menu('pause');g.menu('play')
    g._mouse_look(Vector2.ZERO);g._mouse_look(Vector2(-273,-303))
    expect(g.mouse_delta==Vector2.ZERO,'ignore cursor warp on resume')
    g._mouse_look(Vector2(-272,155))
    expect(g.mouse_delta==Vector2(-272,155),'fast turn following a pointer warp')
    g.menu('pause');g.menu('play')
    g._mouse_look(Vector2(2,3));g._mouse_look(Vector2(-260,222))
    expect(g.mouse_delta==Vector2(-258,225),'small immediate motion disarms warp filter')
    g.menu('pause');g.menu('play');step(.15)
    g._mouse_look(Vector2(-273,-303))
    expect(g.mouse_delta==Vector2(-273,-303),'first deliberate turn after waiting')
    g.mouse_delta=Vector2.ZERO;g.pointer_free=old

func touch_controls():
    fixture(0,g.START)
    var from:Vector2=g.pos
    var dir:float=g.yaw
    var angle:float=g.pitch
    contact(2,Vector2(146,488),true)
    slide(2,Vector2(146,373),Vector2(0,-115))
    contact(4,Vector2(719,376),true)
    # Report the erroneous relative vector observed in a two-finger Web drag.
    slide(4,Vector2(778,408),Vector2(778,408))
    expect(g.mouse_delta.is_equal_approx(Vector2(59,32)*1.83),'second finger pans only by its own delta')
    step(.28)
    expect(g.pad.enabled and g.pad.run and g.pad.axes.y<-.95 and g.pos.distance_to(from)>1.,'left finger walks and runs')
    expect(g.yaw<dir-.2 and g.pitch<angle-.08,'independent right hand look')
    contact(4,Vector2(778,408),false)
    expect(g.pad.run,'release pan while walking')
    contact(4,Vector2(546,375),true)
    slide(4,Vector2(555,360),Vector2(-223,-48))
    slide(4,Vector2(549,358),Vector2.ZERO)
    expect(g.mouse_delta.is_equal_approx(Vector2(3,-17)*1.83),'reuse finger ID, accumulate actual motion')
    contact(4,Vector2(549,358),false);g.mouse_delta=Vector2.ZERO
    tap_button('cast',true,false);step(.5)
    expect(b.held and b.orbs.size()==2 and g.mana<87. and g.pad.run,'hold spell on the run')
    tap_button('cast',false,true)
    tap_button('block',true,false);step(.1)
    expect(b.guarding and b.ward and not b.held,'raise ward')
    tap_button('block',false,true);step(.05)
    expect(not b.ward,'lower ward')
    tap_button('dodge');expect(b.roll>0,'screen dodge')
    contact(2,Vector2(146,373),false);step(.4)
    expect(g.pad.axes==Vector2.ZERO and not g.pad.run,'no stuck movement')
    tap_button('gust');expect(b.wave_cd>4.,'screen pulse')
    g.hp=g.max_hp()-40.;g.vials=g.capacity();tap_button('drink')
    expect(g.hp==g.max_hp() and b.healing>.0,'screen healing')
    g.lamp=false;tap_button('lamp');step(.31);expect(g.lamp and g.lamp_fade>.99,'screen lamp')
    tap_button('photo');expect(g.photo,'screen hide overlay')
    contact(3,Vector2(743,316),true);contact(3,Vector2(743,316),false);expect(not g.photo,'screen restore overlay')
    for name in ['map','book','menu']:
        tap_button(name)
        expect(g.mode=={'map':'map','book':'journal','menu':'pause'}[name],'screen '+name)
        g.back()
    doorway(g.entity_by_id.inn);tap_button('act');step(.52)
    expect(w.zone==0 and w.joint and w.joint.clear,'tap to open')
    contact(2,Vector2(146,522),true);slide(2,Vector2(146,447),Vector2(0,-75));step(1.11)
    expect(w.zone==5 and g.pad.axes.y<-.9,'touch walk through without releasing')
    slide(2,Vector2(146,597),Vector2(0,150));step(1.38)
    contact(2,Vector2(146,597),false)
    expect(w.zone==0,'back through still-open door')
    g.command('journal_notes')
    expect(g.story.archives().size()>=21,'archive keeps house stories')
    g.command('next_page');expect(g.note_page==1,'page forward')
    g.command('read:story_mill_room');expect(g.mode=='talk' and g.story.heading=='Мучной след','reread a memory')
    g.back();expect(g.mode=='journal' and g.note_page==1,'back to the open page')
    g.command('prev_page');g.command('resume')
    fixture(0,Vector2(-.72,97.53))
    g.yaw=PI*.5;g.pitch=-.44;g._snap_view();g._detect()
    tap_button('low');step(.38);expect(g.low and g.crouch>.95,'screen crouch')
    tap_button('low');step(.38);expect(not g.low and g.crouch<.01,'screen stand')
    tap_button('carry');expect(g.life.hand.get('id','')=='first_jar','pick up with hand button')
    tap_button('carry');expect(g.life.hand.is_empty(),'set down with hand button')
    g.pitch=-.72;g._camera(.03);g._detect();tap_button('carry');tap_button('throw')
    expect(g.life.hand.is_empty() and g.life.thrown.size()==1,'screen throw');step(.96)
    expect(g.life.thrown.is_empty() and g.flags.has('gone/first_jar'),'jar shatters')
    tap_button('jump');expect(not g.landed,'screen jump');step(.94)
    expect(g.landed and g.pad.fingers.is_empty(),'land after jump, button released')
    tap_button('book');g.command('v:contracts');expect(g.mode=='journal' and g.journal_tab==2 and g.pact.contracts().size()==6,'contracts behind touch tab')
    g.command('track:fires');expect(g.has_mark and g.mode=='play','contract tracking from journal')
    g.pad.enabled=false
    print('  Touch: move + look + hold, release, buttons, map, journal and paired doors')

# Check label placement against actual outgoing rays, also near the high-FOV corners.
func projection():
    for field in [51.,53.,63.,84.]:
        for tilt in [-1.25,-.22,0.,.33,1.16]:
            g._bearing(.331,tilt,field)
            for uv in [Vector2(.0,.0),Vector2(-.99,.99),Vector2(.99,-.99),Vector2(.63,.91)]:
                var half:float=tan(deg_to_rad(field*.5))
                var ray:=Vector3(uv.x*half*16./9.,-uv.y*half,-1.)
                var ink:Vector2=g.ink_position(w.camera.to_global(ray*6.))
                var desired:Vector2=(uv+Vector2.ONE)*Vector2(576.,324.)
                expect(ink.distance_to(desired)<.006 and w.camera.fov==field,'rectilinear projection and HUD')
    g._snap_view()
    for i in range(24):
        g.combat.roll=.285*i/24.
        g.pace=i/24.
        g.stride=float(i)
        g.impulse=.31
        g._camera(.01)
        expect(is_equal_approx(w.camera.fov,g.field_of_view) and Vector2(w.camera.position.x,w.camera.position.z)==g.pos,'constant lens through dash, stride and shake')
    g.combat.roll=0.
    g._snap_view()

func detail_levels():
    fixture(0,g.START)
    var edges:PackedInt32Array=w._border_indices(36)
    var area:=0
    var complete:=true
    for i in range(0,edges.size(),3):
        var a:=Vector2i(edges[i]%37,edges[i]/37)
        var b:=Vector2i(edges[i+1]%37,edges[i+1]/37)-a
        var c:=Vector2i(edges[i+2]%37,edges[i+2]/37)-a
        var cross:=b.x*c.y-b.y*c.x
        if cross<=0:complete=false
        area+=cross
    for i in range(37):
        for j in [i,i+36*37,i*37,i*37+36]:
            if edges.find(j)<0:complete=false
    expect(complete and area==2*36*36 and edges.size()<36*36*2,'coarse tile area and fully stitched border')
    expect(w.tiles.size()==64 and w.thickets.oak0.pos[0]!=Vector3.ZERO,'real instance coordinates on headless driver')
    var normal:=Vector2i(384,216)
    var fine:=Vector2i(576,324)
    g._bearing(0.,.057,58.)
    for view in [[true,normal,normal],[false,fine,2*fine],[false,normal,2*normal]]:
        g.command('pixels')
        w.atmosphere_update(0.)
        expect(g.swift==view[0] and w.swift==view[0] and g.plate.size==view[1] and g.screen.size==view[2],'paired buffers '+str(view[2]))
        var ray:=Vector3(1.37,.66,-1.)*tan(deg_to_rad(29.))
        ray.z=-1.
        var expected:=Vector2(576.+1.37*324.,324.-.66*324.)
        expect(g.ink_position(w.camera.to_global(ray)).distance_to(expected)<.01,'fixed projection at '+str(view[2]))
        expect(w.tiles.any(func(m):return m.obj.mesh==m.horizon) and w.tiles.any(func(m):return m.obj.mesh==m.nearby),'mixed terrain detail')
        var chips:Dictionary=w.thickets.rock0
        expect(chips.lod[0].visible_instance_count>0 and chips.lod[1].visible_instance_count>0,'near and mid stones')
    g._snap_view()

func run():
    seed(194)
    g=load('res://valley.tscn').instantiate()
    g.testing=true
    root.add_child(g)
    g.set_process(false)
    w=g.land;b=g.combat
    expect(g.initialized and g.mode=='title','game boot')
    expect(w.levels.size()==33 and w.heightmap.size()==289*289,'geometry')
    expect(g.entities.size()==302 and b.units.size()==48,'entities and enemies')
    g.command('new')
    expect(g.mode=='play' and w.valid(g.pos),'start')
    step(1.)
    key(KEY_M);expect(g.mode=='map','map');key(KEY_J);expect(g.mode=='journal','journal');key(KEY_ESCAPE);expect(g.mode=='play','resume')
    key(KEY_F);step(.72);expect(g.lamp_fade>.95,'moving light')
    key(KEY_F);step(.42)
    var p:Vector2=g.pos
    key(KEY_ALT);step(.33);expect(g.pos.distance_to(p)>2.1,'dodge');step(.8)
    var h:float=g.feet
    key(KEY_SPACE);step(.34);expect(not g.landed and g.feet>h+1.,'Space is a vertical leap')
    step(.64);expect(g.landed and absf(g.feet-h)<.02,'return to ground')
    for zone in range(w.levels.size()):
        w.set_zone(zone)
        g.houses.rebuild_blocks()
        for e in g.entities:
            if e.zone!=zone or e.id in ['leave','wind','eclipse'] or e.has('blocked') or e.k=='wheel' or e.id.begins_with('tomb_'):continue
            near(e.id,1.8 if e.k=="rest" else 1.48)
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
    take('crown');expect(w.zone==3 and g.mode=='play','open cathedral before any voice')
    return_to_street()
    take('tune');expect(g.flags.has('tune'),'read')
    g.command('resume')
    take('glyph1');expect(g.melody==0,'incorrect trail')
    take('glyph3');take('glyph1');take('glyph2');expect(g.flags.has('sung') and g.entity_by_id.wind.active,'signs in order')
    take('wind');expect(g.story.voices()==1,'voice of wind')
    take('grotto');expect(w.zone==4,'enter grotto')
    take('azure');g.command('resume');take('cave_box');expect(g.max_hp()==112.,'amber heart')
    return_to_street();take('miller');g.command('give_chart');expect(g.capacity()==6 and g.vials==6,'boatman side story')
    take('manor');expect(w.zone==2,'manor')
    take('widow');g.command('resume');take('diary');g.command('resume');take('widow');g.command('name_iva');g.command('resume')
    expect(g.story.voices()==2 and g.flags.has('memory'),'memory trial')
    return_to_street()
    expect(w.zone==0 and w.valid(g.pos),'manor door')
    take('east');g.command('upgrade');expect(g.power==1,'shrine upgrade');g.command('resume')
    take('crypt');expect(w.zone==1,'enter crypt')
    var frozen_time:float=w.time_of_day
    key(KEY_P);step(5.);expect(w.time_of_day==frozen_time and g.mode=='pause','pause freezes world');g.command('resume')
    g.pos=Vector2(0.,11.3);g._snap_view();b.reset()
    g.lamp=true;g.life.sound_at(g.pos,16.);step(.84);expect(b.danger>0.,'guard notices a loud, lit approach')
    g.lamp=false
    var initial:float=g.hp
    g.yaw=0.;b.start_ward();var reflected:bool=b.hurt(20.,w.camera.position-Vector3(0,0,4));expect(reflected and g.hp==initial,'perfect timing')
    b.guarding=false;step(.37);b.hurt(17.,w.camera.position-Vector3(0,0,3));b.drink();expect(g.hp==g.max_hp() and g.vials==5,'drink')
    cast_until(b.enemy("foe21"),4.)
    expect(not w.valid(Vector2(0,-17.6)),'gate blocks movement')
    step(3.)
    g.pos=Vector2(-7.4,-5.55);g._snap_view();cast_until(b.enemy("foe22"),5.);step(3.)
    take('winch');expect(g.flags.has('winch') and w.valid(Vector2(0,-17.6)),'winch unlocks gate')
    g.pos=Vector2(0,-21.41);g._snap_view();cast_until(b.enemy("foe24"),6.);step(2.8)
    take('stone');expect(g.story.voices()==3 and g.has_mark,'third voice')
    fixture(0,Vector2(22,-88));take('crown');expect(w.zone==3,'endgame gate')
    g.pos=Vector2(0,-9.42);g._snap_view();b.reset();step(.25);expect(not b.boss.is_empty(),'final encounter')
    cast_until(b.enemy("lord"),19.)
    step(3.)
    expect(g.flags.has('lord') and g.entity_by_id.eclipse.active,'dawn window can be opened')
    take('eclipse');expect(g.mode=='talk','final choice')
    g.command('end_keep');expect(g.flags.has('oath') and g.mode=='epilogue','ending: vow')
    g.flags.erase('oath');g.story.choose_ending();g.command('end_free');expect(g.flags.has('freed') and w.victory,'ending: release')
    g.command('after');expect(w.zone==3 and g.mode=='play','post-credit exploration continues at the altar')
    return_to_street();step(2.5)
    g.command('fast:start');expect(g.checkpoint=='start' and g.pos.distance_to(g.entity_by_id.start.xy)<2.9,'waystone transport')
    g.hp=1.;b.stun=0.;b.hurt(10.,Vector3.ZERO);expect(g.mode=='fallen','death')
    g.command('respawn');expect(g.mode=='play' and g.hp==g.max_hp() and g.story.voices()==3,'respawn retains story')
    g._process(.04)
    neighborhood()
    if OS.get_environment('ASHBELL_SAVE_QA')=='1' and 'ashbell-test' in OS.get_user_data_dir():
        g.testing=false
        expect(g.save_game(),'save')
        var at:Vector2=g.pos
        g.menu('title');g.testing=true
        g.begin(true)
        expect(g.story.voices()==3 and g.flags.has('freed') and g.pos.distance_to(at)<.01,'read saved world')
        for flag in ['pried_lookout','debris_candler','kit_inn','kit_mill','cell_0w','stash_inn','story_cantor']:
            expect(g.flags.has(flag),'saved '+flag)
        expect(not g.entity_by_id.debris_candler.active and w.valid(g.entity_by_id.debris_candler.xy),'saved open porch')
        fixture(5,g.INDOOR_SPAWN[5]);expect(g.entity_by_id.stash_inn.slide==1.,'saved open lid')
        fixture(1,g.INDOOR_SPAWN[1]);expect(w.valid(g.entity_by_id.cell_0w.xy),'saved gate')
    capture_controls()
    touch_controls()
    projection()
    detail_levels()
    print('PASS COUNT: ',checks-errors,' / ',checks,'  errors: ',errors)
    root.remove_child(g);g.free()
    quit(1 if errors else 0)
