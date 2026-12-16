# Travel and field regressions. Use verify.py so read/write tests have their own XDG home.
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
    field()
    lamp_page()
    travel()
    bystanders()
    store_and_spend()
    words()
    attacks()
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
            var nw:float=w.heightmap[k]
            var se:float=w.heightmap[k+n+1]
            for corner:float in [w.heightmap[k+1],w.heightmap[k+n]]:
                worst=maxf(worst,Vector2(nw-corner,se-corner).length()/1.5)
    check(worst<.62 and worst>.3,'maximum slope of the shipped terrain: %.4f'%worst)
    # Cross the four spans end to end; the other four decks are jetties.
    for item in w.data.bridges:
        if item[3]<10.:continue
        var p:=Vector2(item[0],item[1])
        locate(p+Vector2(0.,12.1))
        var dry:=true
        for j in range(242):
            g.walk(Vector2(0,-.1),.033)
            dry=dry and g.landed and not g.swimming and g.feet>2.58
        check(dry and g.pos.y<p.y-12.,'on foot across the whole span: '+str(p))
    check(w.sward_count>250000 and w.blades.size()>=450,'planted low grass layer')
    w.atmosphere_update(2.)
    check(w.light_load<=20 and w.light_load>0,'lamp grid density: '+str(w.light_load))

func field_load() -> Vector3i:
    w.atmosphere_update(2.)
    var cost:=Vector3i.ZERO
    for bed in w.beds.values():
        for k in range(2):
            var patch:MultiMesh=bed.lod[k]
            cost[k]+=patch.visible_instance_count
            cost.z+=patch.visible_instance_count*(patch.mesh.surface_get_array_index_len(0)/3)
    return cost

func field():
    var coverage:=0
    var grouped:=true
    for bed in w.beds.values():
        var count:=0
        for cell in bed.cells:
            for plant:Transform3D in bed.cells[cell]:
                var p:Vector3=plant.origin
                if cell!=Vector2i(floori(p.x/w.BED),floori(p.z/w.BED)):grouped=false
                count+=1
        coverage+=count
        if count!=bed.count or bed.lod[0].mesh.surface_get_array_index_len(0)<=bed.lod[1].mesh.surface_get_array_index_len(0):grouped=false
    print('Survey of Veyra: ',coverage,' roots, ',w.beds.size(),' species: ',w.beds.keys())
    check(coverage==53810 and w.beds.size()==15 and grouped,'all fifteen species keep their transforms and a lighter distant solid')
    locate(g.START)
    var normal:=field_load()
    check(normal.x>90 and normal.y>normal.x and normal.z<80000,'both tiers and triangle budget in the village')
    w.set_budget(true)
    var fast:=field_load()
    check(fast.x>0 and fast.y>0 and fast.z<normal.z*.6,'immediate budget change without moving the eye')
    w.set_budget(false)
    check(field_load()==normal,'full field restored at idle')
    locate(Vector2(-63.,72.))
    g._bearing(-1.42,-.062,58.)
    var farm:=field_load()
    check(w.beds.wheat.lod[0].visible_instance_count>30 and farm.z>0,'ears of wheat in the west field')
    locate(Vector2(3.,32.))
    field_load()
    check(w.beds.wheat.lod[0].visible_instance_count==0 and w.beds.wheat.lod[1].visible_instance_count==0,'no wheat behind the bridge camera')
    locate(g.START)
    check(field_load()==normal,'return across bin boundaries restores the same plants')

func in_bin(frame:Image,wick:Dictionary) -> bool:
    var x:=floori((wick.spot.x+w.HALF)/6.)*int(w.LIGHT_STRIDE)
    var y:=floori((wick.spot.z+w.HALF)/6.)
    var count:=int(frame.get_pixel(x,y).r)
    for i in range(1,count+1):
        var pix:=frame.get_pixel(x+i,y)
        if Vector4(pix.r,pix.g,pix.b,pix.a).is_equal_approx(wick.source):return true
    return false

func lamp_page():
    g.begin(false)
    var lamp:Dictionary=w.wick_index.signal_21
    var page:Image=w._light_image()
    check(not lamp.lit and not in_bin(page,lamp),'unlit wick absent from its surface bin')
    w.wick(lamp,true)
    check(w._page_dirty and in_bin(w._light_image(),lamp),'relighting dirties the page even far from the camera')
    locate(Vector2(-157.06,78.42));w.atmosphere_update(21.)
    page=w._light_image()
    var dense:bool=w.light_load>=12 and w.light_load<w.LIGHT_STRIDE
    for source in w.active_lamps:
        if source.lit and not in_bin(page,source):dense=false
    check(dense and in_bin(page,lamp),'all lit lamps remain represented beyond the closest eight')
    var old:=page.get_data()
    g.pos=Vector2(23.,-84.);g._snap_view();w.atmosphere_update(21.)
    check(old==w._light_image().get_data(),'changing viewpoint cannot evict or reorder a lamp')
    w.wick(lamp,false)
    check(not in_bin(w._light_image(),lamp) and not lamp.ray.visible,'extinction removes the light and the halo')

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
        # The old swim line now walks onto the ferry pier. Enter the same
        # lake through the unobstructed ford beside the skiff.
        locate(Vector2(-79.74,37.))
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

func bystanders():
    g.begin(false)
    locate(Vector2(.7,88.6))
    # No group huddles around a runner on a perfectly lawful street.
    var first:Dictionary=v.people.roan
    var second:Dictionary=v.people.watch
    first.p=Vector2(1.44,83.52);second.p=first.p
    first.pause=2.;second.pause=2.
    v.update(.05)
    check(first.p.distance_to(second.p)>.81,'uncouple coincident villagers, including idle actors')
    var close:=99.
    var near:=99.
    var chased:=false
    var route:float=first.stride
    for hour in [11.,20.]:
        w.time_of_day=hour
        for j in range(524):
            if j%5==0:g.life.footstep(5.1)
            v.update(.05)
            close=minf(close,first.p.distance_to(second.p))
            for a in v.local:
                near=minf(near,g.pos.distance_to(a.p))
                if a.seek>0. or a.chase>0.:chased=true
    check(not chased and first.stride-route>16.,'footsteps do not recruit an entourage')
    check(close>.808 and near>.80,'courier and patrol pass one another, including a stationary visitor')
    v.hear(Vector2(0.,84.),14.8)
    check(v.people.lute.seek==0.,'merchant does not pursue an impact')
    # A new offence issues one challenge. Visibility, returning, escaping,
    # or a save and reload may not reset the time or force dialogue again.
    var guard:Dictionary=v.people.watch
    guard.p=g.pos+Vector2.RIGHT*1.05;guard.face=Vector2.LEFT
    g.lamp=true;g.life.exposure=1.
    v.crime(g.pos,2,guard)
    v.update(.05)
    check(g.mode=='talk' and v.challenged and v.heat==2,'one challenge per incident')
    g.command('v:run')
    check(not v.hunting and v.respite>5.,'decline the fine and get a head start')
    wait_for(3.)
    var left:float=v.expires
    check(persist() and left<30.,'finite search while out of immediate pursuit')
    g.begin(true)
    check(absf(left-v.expires)<.03 and v.challenged,'restoring does not renew the fine')
    g.lamp=true
    wait_for(32.,.05)
    check(g.mode=='play' and v.heat==0 and not v.hunting and v.alarm<=0. and v.last_crime=='','seen continuously, still no repeating prompt or indefinite bounty')
    locate(Vector2(0,-8.3),32)
    v.crime(g.pos,1,v.people.duty)
    v.expires=.12
    v.escape()
    wait_for(8.,.05)
    check(v.restricted() and v.heat==0,'one trespass does not become an infinite loop')
    locate(Vector2(0,11.),32);v.update(.05)
    check(not v.warned_inside,'archive now armed for another entry')

func store_and_spend():
    g.begin(false)
    var q=g.bag
    var start_time:float=w.time_of_day
    press(KEY_I);wait_for(.5)
    check(g.mode=='bag' and q.found.size()==4 and w.time_of_day==start_time,'inventory freezes play')
    press(KEY_RIGHT);press(KEY_E)
    check(q.worn(1) and not q.worn(0) and q.attack()==26.,'choose the second pendant with the keyboard')
    press(KEY_RIGHT);press(KEY_E)
    check(q.worn(1) and q.quantity(2)==0,'cannot equip locked gear')
    press(KEY_I);press(KEY_Z)
    check(b.orbs.size()==1 and b.orbs[0].power==26.,'the equipped effect reaches real spells')
    b.cancel()
    g.story.interact(g.entity_by_id.chest0)
    g.story.collect('wind');g.story.collect('memory');g.story.collect('stone')
    press(KEY_I)
    var got:int=q.xp
    var goods:Array=q.stores.duplicate()
    q.settle();q.settle()
    check(got==q.xp and got>=156 and goods==q.stores and goods.reduce(func(x,y):return x+y)>=7,'one roll per chest, no repeated XP')
    check(q.level()==4 and q.points()==3 and q.found.has(5) and q.found.has(6),'discoveries earn both levels and clothes')
    g.command('bag:look:6');g.command('bag:use')
    check(q.slots[1]==6 and q.pace()<1. and q.mitigation()>.16,'heavy mantle trades speed for protection')
    press(KEY_TAB);press(KEY_TAB)
    for i in range(4):g.command('bag:skill:'+str(i%3))
    check(q.page==2 and q.points()==0 and q.ranks==[1,1,1],'one point per rank, no overspend')
    check(g.max_hp()==110. and g.max_mana()==112. and q.dash_delay()<.89 and q.footfall()<1.,'three distinct paths')
    press(KEY_I);g.hp=110.;b.hurt(20.,w.camera.position+Vector3.FORWARD*2.)
    check(absf(g.hp-93.6)<.001,'actual mitigation')
    press(KEY_I);g.command('bag:page:1');g.command('bag:look:13')
    g.command('bag:use');g.command('bag:use')
    check(g.hp==g.max_hp() and q.quantity(13)==goods[0]-1,'only consume bread when it works')
    g.mana=10.;g.command('bag:look:14');g.command('bag:use')
    check(g.mana==66. and q.quantity(14)==goods[1]-1,'mana consumable')
    press(KEY_I);g.story.interact(g.entity_by_id.wild0);g.story.interact(g.entity_by_id.wild1)
    check(q.quantity(15)==goods[2]+2 and g.flags.has('wild0'),'gather flowers with full flasks')
    g.vials-=1;press(KEY_I);g.command('bag:look:15');g.command('bag:use')
    check(q.quantity(15)==goods[2] and g.vials==g.capacity(),'brew two flowers into a dose')
    g.command('bag:look:18');g.command('bag:use')
    check(g.life.hand.get('k','')=='water' and q.quantity(18)==goods[5]-1 and g.mode=='play','move a jar into the physical hand')
    press(KEY_I);g.command('bag:stash');g.command('bag:stash')
    check(g.life.hand.is_empty() and q.quantity(18)==goods[5] and g.life.cargo.supply_water.spent,'stow without infinite copies')
    g.command('bag:look:16');g.command('bag:use')
    check(g.mode=='play' and g.life.pools.any(func(m):return m.k=='mist'),'smoke creates real cover')
    press(KEY_I);g.command('bag:look:19');g.command('bag:use')
    check(g.tracking=='custom' and g.has_mark and not g.waypoint.is_zero_approx(),'spend needle to mark a chest')
    g.flags.kit_watch=true;g.flags.ledger=true
    g.bag.settle()
    var xp:int=q.xp
    var stacks:Array=q.stores.duplicate()
    check(persist(),'equipment save')
    g.begin(true)
    check(q.stores==stacks and q.slots==[1,6,8] and q.ranks==[1,1,1] and q.xp==xp,'inventory keys, ranks and XP survive JSON')
    check(q.quantity(22)==1 and q.quantity(20)==1,'keychain and register reflect the world')
    g.flags.erase('ledger')
    check(q.quantity(22)==0,'no shadow copy of a sold item')
    var legacy=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
    legacy.erase('satchel')
    var file:=FileAccess.open(g.SAVE,FileAccess.WRITE)
    file.store_string(JSON.stringify(legacy));file.close()
    g.begin(true)
    check(q.xp==xp and q.points()==q.level()-1 and q.found.has(6),'3.0 import grants back credit')
    var before:Array=q.stores.duplicate()
    check(persist(),'save migrated game')
    g.begin(true)
    check(q.xp==xp and q.stores==before,'migration is idempotent')
    g.begin(false)
    var tap:=InputEventScreenTouch.new();tap.index=0;tap.position=Vector2(769.,56.);tap.pressed=true
    g._input(tap)
    check(g.mode=='bag' and q.xp==0 and q.ranks==[0,0,0] and not q.found.has(6),'touch bag and no leakage to new games')
    g.pad.enabled=false;g.pointer_free=false

func offers(command:String) -> bool:
    return g.mode=='talk' and g.story.actions.any(func(row):return row[0]==command)

func words():
    g.begin(false)
    var replies:={}
    for a in v.people.values():
        if a.id=='roan':continue
        g.pact.talk(a)
        var ok:bool=offers('e:ask') and g.story.actions.size()<=5
        g.command('e:ask')
        ok=ok and offers('e:more') and g.story.body.length()>45
        g.command('e:more')
        ok=ok and g.flags.has('heard/'+a.id) and offers('e:home') and not replies.has(g.story.body)
        replies[g.story.body]=true
        g.command('e:home')
        check(ok and offers('e:ask'),'personal history, second question, return: '+a.id)
        g.back()
    check(replies.size()==27,'everyone besides the courier has a personal thread')
    for name_tag in ['kus','vela']:
        g.pact.talk(v.people[name_tag]);g.command('e:ask');g.command('e:more')
        check(offers('e:sign'),'willing to be named: '+name_tag)
        g.command('e:sign');g.command('e:sign');g.command('e:threads')
    check(g.mode=='journal' and g.journal_tab==3 and g.echoes.witnesses()==2,'two distinct statements')
    g.flags.ledger=true;g.menu('play');g.pact.talk(v.people.enna)
    check(offers('e:together') and offers('v:public'),'new approach in addition to solo testimony')
    g.command('e:together');g.command('e:stand');g.command('e:stand')
    check(g.flags.has('together') and g.flags.has('testified') and not g.flags.has('ledger') and g.bag.quantity(19)==3,'stand together once')
    for decision in ['tea','bread']:
        g.begin(false)
        g.pact.talk(v.people.roan)
        check(offers('e:seal'),'courier has a story')
        g.command('e:seal');g.command('e:carry');g.command('track:place/baker')
        check(g.flags.has('letter') and g.waypoint==g.entity_by_id.baker.xy and g.story.objective()=='Пекарня','mark a particular doorstep')
        locate(g.INDOOR_SPAWN[11],11)
        g.pact.talk(v.people.host_baker);g.command('e:unseal')
        check(offers('e:tea') and offers('e:bread') and 'last_loaf' in g.story.archives(),'letter available in journal')
        g.command('e:'+decision);g.command('resume');wait_for(.16)
        var goods:int=13 if decision=='bread' else 16
        var n:int=4 if decision=='bread' else 3
        check(g.bag.quantity(goods)==n and g.bag.found.has(10) and g.flags.has('letter_delivered'),'family decision and boots')
        g.pact.talk(v.people.host_baker);g.command('e:'+decision)
        check(not offers('e:unseal') and g.bag.quantity(goods)==n and offers('e:shop'),'return to trade without repeating reward')
        g.pact.talk(v.people.roan)
        check(g.story.body.to_lower().contains('мат') and not offers('e:carry'),'courier remembers')
    for choice in ['release','remain']:
        g.begin(false)
        g.story.dialogue('roadkeeper');g.command('e:rada');g.command('e:pledge')
        check(g.tracking=='road' and g.flags.has('vow'),'request for a signal on the bridge')
        locate(Vector2(3.,28.36))
        press(KEY_R);check(g.mode=='play' and b.wave_cd>0.,'ordinary gust on the approach')
        g.walk(Vector2(0.,-.84),.26)
        press(KEY_R);check(g.mode=='play' and g.echoes.near_bridge(),'cooldown when stepping onto the bridge')
        wait_for(4.38)
        press(KEY_R);check(offers('e:'+choice),'return the bridge signal')
        g.command('e:'+choice);g.command('track:place/roadkeeper')
        check(g.flags.has('old_clasp') and g.flags.has('relieved')==(choice=='release') and g.waypoint==g.entity_by_id.roadkeeper.xy,'promise with a durable choice')
        g.story.dialogue('roadkeeper');g.command('e:rada');g.command('e:give');g.command('resume');wait_for(.2)
        check(g.flags.has('kept_vow') and g.bag.found.has(5) and g.ash==5,'deliver clasp, receive mantle')
    g.begin(false)
    g.story.read('mirror');g.story.dialogue('widow');g.command('royal_letter');g.command('king_answer')
    g.story.choose_ending()
    check(not offers('king_memory') and g.flags.has('ask_king'),'a fallen king cannot answer')
    g.flags.lord=true
    check(g.echoes.threads()[3][2]=='home' and not g.echoes.threads()[3][3],'no marker at an unreachable king')
    g.story.dialogue('widow');g.command('share_memory')
    check(g.flags.has('shared_memory') and g.echoes.threads()[3][3],'keep the memory without a royal answer')
    g.begin(false)
    g.story.read('mirror');g.story.dialogue('widow');g.command('royal_letter');g.command('king_answer')
    g.flags.accord=true;g.flags.lord=true;g.story.choose_ending();g.command('king_memory')
    check(g.flags.has('answered') and offers('return_window'),'king remembers only in the peaceful outcome')
    g.command('return_window');check(offers('end_free') and offers('end_keep'),'both endings remain available')
    g.story.dialogue('widow');g.bag.settle();var xp:int=g.bag.xp
    check(g.flags.has('recalled') and g.echoes.threads()[3][3] and 'рукавом' in g.story.body,'the widow receives the answer')
    g.story.dialogue('widow');g.bag.settle()
    check(g.bag.xp==xp and 'мёда' in g.story.body,'a later visit has new words, not new XP')

func face_foe(id:String,zone:int,spot:Vector2) -> Dictionary:
    locate(spot,zone)
    var a:Dictionary=b.enemy(id)
    a.angry=true;a.clear=true;a.memory=g.pos;a.last=3.2;a.face=a.p.direction_to(g.pos)
    g.life.exposure=1.;g.lamp=true
    return a

func attacks():
    g.begin(false)
    var chooser=b.choir
    var wild:Dictionary=b.enemy('foe0')
    var home:Vector2=wild.home
    # Shift only the territory in a clear part of the world to isolate
    # the leash from terrain path-finding. Never reset the combat state.
    locate(Vector2(.3,93.));wild.p=Vector2(.3,89.);wild.home=Vector2(.3,65.)
    wild.angry=true;wild.memory=g.pos;wild.seek=2.;wild.charge=.81
    b._hostile(wild,.05);g.life.sound_at(g.pos,16.,true)
    check(wild.returning and wild.p.y<89. and not wild.angry and wild.charge==0. and wild.seek==0.,'spirits leave their quarry outside their clearing')
    wild.p=Vector2(.3,70.);wild.vision=0.;b._hostile(wild,.05)
    check(not wild.returning and not wild.angry,'only resume patrol inside the home radius')
    wild.home=home
    var a:=face_foe('foe21',1,Vector2(.5,9.))
    check(chooser.choose(a,2.)=='sweep' and chooser.choose(a,5.)=='rush' and chooser.choose(a,8.)=='bolt','tactics by range')
    a.soaked=1.;check(chooser.choose(a,5.)=='bolt','wet spirits cannot rush');a.soaked=.0
    a.velocity=Vector2(3.,0.);chooser.begin(a,5.3)
    var predicted:Vector2=a.mark
    check(predicted.x>g.pos.x+.5 and b.warning().get('pattern','')=='rush','velocity leads locked direction; read telegraph')
    g.pos.x-=1.85;g._snap_view();b._hostile(a,.1)
    check(a.mark==predicted and a.memory==g.pos,'movement during windup does not rotate the charge')
    var prev:Vector2=a.p
    a.charge=.0;b._release(a)
    for i in range(14):
        if a.flight>0.:b._rush(a,.05)
    check(a.p.distance_to(prev)>3. and g.hp==100. and a.flight==0.,'sidestep a committed charge')
    a=face_foe('foe21',1,Vector2(.5,8.2))
    chooser.begin(a,4.5);a.charge=.0;b._release(a)
    for j in range(10):
        if a.flight>0.:b._rush(a,.05)
    check(g.hp==78. and w.valid(a.p,.3),'swept rush collision hits once')
    a=face_foe('foe21',1,Vector2(.5,12.))
    chooser.begin(a,8.3)
    g.life._pool('mist',Vector3(.5,0.,8.),4.)
    a.charge=.0;b._release(a)
    check(not b.orbs and not chooser.sight(a),'steam interrupts a locked bolt at release')
    var remembered:Vector2=a.memory
    g.pos.x+=.6;g._snap_view();a.vision=0.;b._hostile(a,.05)
    check(a.memory==remembered and not a.clear,'no tracking through steam')
    a=face_foe('foe21',1,Vector2(.0,-15.))
    a.p=Vector2(0.,-20.);a.memory=g.pos;b._stance(a)
    chooser.begin(a,5.);a.charge=.0;b._release(a)
    check(a.flight==0. and not chooser.sight(a),'no rush through the portcullis')
    a=face_foe('foe22',1,Vector2(-14.4,-.2))
    check(chooser.choose(a,2.)=='dive' and chooser.choose(a,7.)=='fan','moth dives when cornered')
    chooser.begin(a,6.8);a.charge=.0;b._release(a)
    check(b.orbs.size()==3 and b.orbs[0].v!=b.orbs[2].v,'three distinct fan directions')
    b.cancel();chooser.begin(a,6.8);a.charge=.0;b._release(a)
    check(a.pattern=='pair' and b.orbs.size()==1 and a.echo>.5,'first of a staggered pair')
    for i in range(14):b._hostile(a,.05)
    check(b.orbs.size()==2 and a.echo<=0.,'second note follows the first')
    b.cancel();a.previous='fan';chooser.begin(a,6.8);a.charge=.0;b._release(a)
    b.strike(a,1.,.81)
    check(a.echo<=0. and a.flight<=0.,'strong stagger cancels the follow-up')
    a=face_foe('foe28',4,Vector2(-2.,-11.))
    var fellow:Dictionary=b.enemy('foe29')
    chooser.signal_peers(a)
    check(fellow.seek==0. and not fellow.angry,'a stone arch blocks the warning')
    fellow.p=Vector2(2.,-16.)
    chooser.signal_peers(a)
    check(fellow.seek>0. and not fellow.angry and fellow.memory==g.pos,'a local warning prompts investigation, not omniscience')
    chooser.begin(a,5.)
    check(not chooser.ready(fellow),'neighbours stagger their gestures')
    a=face_foe('lord',3,Vector2(0.,-17.))
    a.turns=1;chooser.begin(a,9.)
    check(a.pattern=='peal' and b.warning().id=='lord','king chooses a low wave')
    a.charge=.0;b._release(a)
    check(b.waves.size()==1,'an expanding wave is a world object')
    g.hp=100.
    for j in range(45):
        if j==26:press(KEY_SPACE)
        g.walk(Vector2.ZERO,.033);b._waves(.033)
    check(g.hp==100. and b.waves[0].passed,'jump over the wave')
    g._snap_view();b._wave(a)
    for j in range(45):b._waves(.033)
    check(g.hp==76.,'staying on the ground is hit just once')
    a.phase=1;chooser.begin(a,9.)
    check(a.pattern=='cross','second royal phase changes the next pattern')
    a.charge=.0;b._release(a)
    for j in range(13):b._hostile(a,.05)
    check(b.orbs.size()==7 and a.echo<=0.,'two interleaved volleys')
    b.sigil_underfoot(a);b._wave(a);b.reset()
    check(not b.waves and not b.circles and not b.orbs,'no lingering effects on a room change')
    # Killing the caster by returning a seal removes the *other* queued
    # seal, too. Do not erase the current index again after the callback.
    a=face_foe('lord',3,Vector2(0.,-17.))
    var before:float=g.hp
    a.hp=1.;b.sigil_underfoot(a);b.sigil_underfoot(a);b._wave(a)
    b.start_ward();b._sigils(1.48);b._waves(.04)
    check(g.flags.has('lord') and not b.circles and not b.waves and g.hp==before,'parry wins during overlapping royal effects')
