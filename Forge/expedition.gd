extends SceneTree
const Feet=preload("strides.gd")
## Two real processes, a directory with real slots and a damaged last write.
## Position helpers replace long journeys, not interaction dispatch, combat,
## door checks, inventory, rest, naming, page navigation or serialization.
const Chart=preload('res://code/strata.gd')
const SEED:='Равенна'
const LABEL:='Семь дорог'
const BETA:='Ледяная пристань'
const WOUND:='folks0.0~0'
const LOST:='folks0.0~1'
const FAR:=Vector2i(-12345678,45678912)
var checks:=0
var errors:=0
var g
var b
var w
var a
var original:String
var peak:=0
func _init():run.call_deferred()
func check(ok:bool,label:String):
    checks+=1
    if not ok:
        errors+=1
        if errors<26:print('FAIL ',label,', ',g.mode,', ',g.pos,', prompt: ',g.prompt.get('id','—'))

func action(id:String):
    check(g.mode=='talk' and g.story.actions.any(func(row):return row[0]==id),'offers '+id)
    g.command(id)

func key(k:Key,ch:=0):
    var e:=InputEventKey.new()
    e.pressed=true;e.keycode=k;e.physical_keycode=k;e.unicode=ch;g._input(e)
    e.pressed=false;g._input(e)

func tap(p:Vector2):
    var e:=InputEventScreenTouch.new()
    e.pressed=true;e.position=p;e.index=3;g._input(e)
    e.pressed=false;g._input(e)

func button(id:String):
    g.ui.queue_redraw()
    await process_frame
    await process_frame
    var xy:=Vector2.ZERO
    for hit in g.ui.hits:
        if hit.id==id:xy=hit.r.get_center();break
    check(xy!=Vector2.ZERO,'button '+id)
    var old:WeakRef=weakref(g.land) if g.land.frontier else null
    tap(xy)
    if g.mode=='passage':await transition(old)

func transition(old:WeakRef=null):
    key(KEY_F5);key(KEY_ESCAPE);tap(Vector2(389,551));g.back()
    check(g.mode=='passage' and not g.started and g.screen.render_target_update_mode==SubViewport.UPDATE_DISABLED,'input and viewport frozen while building')
    var count:=0
    var proper:=true
    while g.mode=='passage' and count<11:
        await process_frame
        if count==1 and old!=null and is_instance_valid(old.get_ref()):proper=false
        step(1)
        if count in [1,2,3,4,5,6] and (not g.land.frontier or g.land.chunks.size()!=(count-1)*5):proper=false
        count+=1
    check(proper and count==9 and g.mode=='play' and g.started and g.screen.render_target_update_mode==SubViewport.UPDATE_ALWAYS,'old world freed before five terrain strips and arrival')

func step(n:=2):
    for i in range(n):g._process(.048)

func rest():
    g.watch.clear_record();g.combat.cancel();g.arrival_grace=4.
    if g.mode!='play':g.menu('play')

func locate(p:Vector2,angle:=0.,tilt:=0.):
    g.pos=p;g.yaw=angle;g.pitch=tilt;g._snap_view();g.interact_cool=.0
    g._detect()

func look(p:Vector2,pt:Vector3):
    var d:=pt-Vector3(p.x,w.ground(p)+1.64,p.y)
    locate(p,atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()))

func find(kind:String,id:='') -> Dictionary:
    for e in g.entities:
        if e.k==kind and (not id or e.site.id==id):return e
    return {}

func use(e:Dictionary,by_touch:=false) -> bool:
    if not e:check(false,'missing entity');return false
    var pt:Vector3=e.spot
    pt.y+=1.17 if e.k in ['entry','escape','verse','haven'] else .51
    if e.k=='wick':pt=e.spot
    var possible:=false
    for j in range(16):
        var p:Vector2=e.xy+(e.out if e.has("door") else Vector2.DOWN.rotated(j*PI/8.))*1.79
        if not w.valid(p,.31):continue
        look(p,pt)
        if g.prompt.get('id','')==e.id:possible=true;break
    check(possible,'reachable '+e.id)
    if not possible:return false
    if e.has("door"):return Feet.open(g,e)
    if by_touch:tap(g.ui.prompt_box().get_center())
    else:key(KEY_E)
    return true

func settle(c:Vector2i):
    # Change active set without spending minutes of play to reach a boundary.
    # A separate test walks the first 96 m normally and tests the frame shift.
    rest()
    if w.origin!=c:a._slide(c)
    locate(w.free_spot(w.chunks[c].site.p+Vector2.DOWN*8.))
    w.atmosphere_update(g.clock)

func drain():
    var count:=0
    while w.pending or w.planting:
        w.look_ahead();count+=1
        if count>170:break
    var good:bool=w.chunks.size()==49 and a.present.size()==9 and w.homes.size()==9 and w.erased+49==w.erected
    for row in w.homes:
        if not row.sod or row.progress!=6:good=false
    for o in g.entities+g.watch.local+g.combat.units:
        if not a.present.has(o.book):good=false
    check(good and count<=170,'bounded streamer and no orphans')
    peak=maxi(peak,int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))

func journey():
    await button('w:list')
    check(b.rows.size()==0 and g.mode=='worlds','new catalogue')
    await button('w:new')
    await button('w:field:0')
    for c in LABEL:key(KEY_A,c.unicode_at(0))
    key(KEY_TAB)
    for c in SEED:key(KEY_A,c.unicode_at(0))
    key(KEY_ENTER)
    check(b.draft==[LABEL,SEED] and b.field<0,'Cyrillic hardware input')
    await button('w:field:1')
    await button('w:char:Я');await button('w:char:7');await button('w:erase')
    check(b.draft[1]=='Я','on-screen keyboard')
    await button('w:case');await button('w:char:р');await button('w:latin')
    await button('w:char:i');await button('w:char:-');await button('w:char:6')
    check(b.draft[1]=='Ярi-6','mixed alphabet touch seed')
    await button('w:done')
    check(b.draft[0]==LABEL and b.preview==Chart.new('Ярi-6').site(Vector2i.ZERO),'real preview and custom title')
    b.draft[1]=SEED
    await button('w:create')
    w=g.land;step(10)
    check(w.frontier and g.started and w.camera.current and b.current==1 and b.word==SEED,'slot 1')
    check(g.sound.world==w and a.parked.land!=w and not a.parked.land.visible,'campaign parked')
    check(b.serial>0 and b.latest(1).title==LABEL,'first save')
    check(w.origin==Vector2i.ZERO and a.opened.has('0.0') and not w.zone and g.ash==4,'first landing')
    drain()
    var clerk:Dictionary=g.watch.people['folks0.0~2']
    look(clerk.p+Vector2.DOWN*1.71,clerk.node.position+Vector3.UP*1.38)
    check(is_same(clerk,g.prompt),'conversation target')
    tap(Vector2(1054,340))
    check(g.mode=='talk' and g.story.portrait=='citizen' and g.pact.speaker==clerk,'talk by touch')
    await button('m:wares')
    await button('m:buy:18')
    check(g.ash==3 and g.bag.quantity(18)==2 and g.mode=='play','trade')
    key(KEY_J)
    await button('m:clue:1')
    check(a.trail.location.cell==Chart.NORTH and a.trail.location.title in g.story.body and 'север' in g.story.body,'rumour names real site')
    action('resume');key(KEY_M)
    check(g.mode=='map' and a.desk.sites.size()==1 and a.desk.paper.get_width()==160,'map opens')
    await process_frame;tap(Vector2(189,406))
    check(g.mode=='play' and g.has_mark and g.waypoint.distance_to(Vector2(-122.,83.)/1.5)<.01,'tap to pin')
    key(KEY_C);check(not g.has_mark,'cancel marker')
    var case1:=find('chest','0.0')
    g.bag.settle()
    var prior:int=g.bag.xp
    use(case1,true)
    check(g.ash==6 and g.bag.xp==prior+12 and not case1.active and case1.extra.rotation.x<-.5,'chest opens once')
    var xp:int=g.bag.xp
    a.interact(case1)
    check(g.ash==6 and g.bag.xp==xp,'no duplicated loot')
    g.vials=1
    var herb:=find('herb','0.0');use(herb)
    check(g.vials==2 and not herb.node.visible and g.flags.has(herb.id),'gather herb')
    var wick:Dictionary=w.wick_index['wicks0.0~0']
    use(wick);check(not wick.lit and not wick.ray.visible,'snuff lamp')
    use(find('haven','0.0'))
    action('m:rest:2')
    check(g.watch.late and g.vials==4 and a.places.size()==1,'rest at an angel')
    locate(Vector2(0.,5.));key(KEY_M);await button('m:camp')
    check(a.tents.size()==1 and a.home=='camp1' and a.places.size()==2 and g.ash==3,'make camp by touch')
    use(find('camp'));action('m:rest:1')
    check(w.time_of_day>6. and w.time_of_day<7.,'wait for dawn')
    use(find('camp'));action('m:rest:0')
    w.time_of_day=11.;g.watch.schedule()
    var first:Dictionary=g.watch.people[WOUND]
    var second:Dictionary=g.watch.people[LOST]
    g.names.hurt(first,17.)
    check(first.hp==41. and g.combat.danger>.0,'wound')
    check(not g.save_game(),'unsafe save denied')
    rest();g.watch.meet(first);action('n:mend/'+WOUND)
    check(first.hp==first.max_hp and g.vials==3,'heal resident')
    g.names.hurt(first,17.);g.names.hurt(second,90.)
    check(g.names.gone(LOST) and not second.alive and not g.watch.local.has(second) and not second.node.visible,'death')
    rest();use(g.names.stones[LOST]);action('resume')
    check(g.names.known(LOST) and g.names.stones[LOST].node.mesh==w.shape('tribute'),'keep memory and keepsake')
    var guard:Dictionary=g.watch.people['folks0.0~3']
    g.watch.crime(g.pos,1,guard);g.watch.meet(guard)
    var due:int=g.watch.fee();var purse:int=g.ash
    action('v:pay');check(g.ash==purse-due and g.watch.heat==0,'local guard can collect fine')
    g.bag.item=18;g.bag.use();check(g.life.hand.get('k','')=='water','unpack water')
    locate(Vector2(.0,1.3));key(KEY_G)
    check(not g.life.hand and not g.life.cargo.supply_water.spent,'set down jar')
    var jar:Vector3=g.life.cargo.supply_water.spot
    use(find('entry','0.0'))
    check(w.zone==1 and w.hall.links.is_empty() and g.watch.local.size()==3,'open tavern')
    check(g.life.cargo.supply_water.zone==0 and g.life.cargo.supply_water.node.visible and not g.life.cargo.supply_water.spent,'vessel remains visible outside')
    step(14)
    var keeper:Dictionary=g.watch.people['folkd0.0~0']
    look(keeper.p+Vector2.DOWN*2.16,keeper.node.position+Vector3.UP*1.33)
    check(not w.valid(keeper.p+Vector2.DOWN*1.,.21) and is_same(g.prompt,keeper),'solid counter with clear eye line')
    tap(g.ui.prompt_box().get_center());check(g.mode=='talk' and g.pact.speaker==keeper,'speak across bar')
    action('resume');use(find('escape'))
    check(not w.zone and g.life.cargo.supply_water.spot.distance_to(jar)<.001 and not g.life.cargo.supply_water.spent,'find jar left outside')
    verify_village()
    await process_frame
    slide()
    await process_frame
    await pilgrimage()
    if errors:return
    # Re-open the first cell after removing it from the streaming window.
    settle(FAR);drain();var terrain:PackedVector3Array=w.chunks[FAR].field.v
    await process_frame
    settle(FAR+Vector2i(5,-4));drain()
    await process_frame
    settle(FAR);check(terrain==w.chunks[FAR].field.v,'distant random access')
    await process_frame
    key(KEY_M);g.command('m:tents');g.command('m:fast:camp1')
    check(w.origin==Vector2i.ZERO and g.pos.distance_to(Vector2(.0,5.))<.1,'travel to camp')
    verify_village()
    g.bag.item=18;g.life.take(g.life.cargo.supply_water)
    use(find('entry','0.0'))
    check(g.life.hand.get('zone',-1)==1,'take vessel into inn')
    use(find('escape'));check(g.life.hand.get('zone',-1)==0,'carry back out')
    g.bag.stash();check(not g.life.hand,'return jar to bag')
    await process_frame
    settle(Chart.NORTH);use(find('entry','0.-2'))
    check(not g.combat.units.any(func(a):return a.area==w.zone and a.alive),'cleared dungeon remains clear')
    g.bag.item=1;g.bag.use();g.hp=57.;g.ash=58;g.lamp=true;g.low=true
    g.bag.train(0);g.hp=57.;g.yaw=.375;g.pitch=.087
    check(g.save_game(),'save dungeon progress')
    var xp1:int=g.bag.xp
    key(KEY_P);await button('w:list');await button('w:new')
    b.draft=[BETA,SEED];await button('w:create');w=g.land
    check(b.current==2 and b.word==SEED and g.hp==100. and g.bag.xp==10,'separate character with same seed')
    check(a.chapters.is_empty() and not g.flags.has('morning_star') and g.watch.people[LOST].alive and g.watch.people[WOUND].hp==58.,'separate decisions')
    check(find('chest','0.0').active and not a.tents and not a.places and w.wick_index['wicks0.0~0'].lit,'fresh loot, fires and lamps')
    # A second resolution: only three different sources and a different choice.
    for kind in [5,2,10]:seek_account(kind)
    g.command('journal');g.command('m:choose');action('m:fate:night');action('resume')
    check(a.chapters.size()==3 and w.ebon_sky and g.power==4 and not w.bright_sky,'night outcome remains playable')
    rest();g.ash=77;check(g.save_game(),'night save')
    g.command('w:list');check(g.mode=='worlds' and b.rows.size()==2,'list active and parked')
    await button('w:open:1');w=g.land
    check(b.current==1 and a.under=='0.-2' and g.hp==57. and g.bag.xp==xp1 and g.low and g.lamp,'hot switch')
    check(g.ash==58 and w.bright_sky and not w.ebon_sky and g.bag.slots[0]==1 and g.bag.ranks[0]==1,'personal progress')
    g.command('title')
    check(not g.started and g.land.levels.size()==33 and g.names.cast.size()==31 and g.land.camera.current,'campaign restored')
    print('Peak resident nodes (including deferred frees): ',peak)

func verify_village():
    check(not find('chest','0.0').active and not find('herb','0.0').active,'chest and plants stay spent')
    check(g.watch.people[WOUND].hp==41. and not g.watch.people[LOST].alive,'resident lives')
    check(g.names.known(LOST) and g.names.stones[LOST].node.mesh==w.shape('tribute') and g.names.stones[LOST].node.get_child_count()==1,'keepsake remains')
    check(w.wick_index.size()==w.lamps[0].size()+w.lamps[1].size() and not w.wick_index['wicks0.0~0'].lit,'lamp remains off')
    check(a.tents.size()==1 and find('camp').id=='camp1','persistent camp')

func towpath(stop:float,active:=false):
    var segments:Array=w.chart.roads.leaving(w.chart,Vector2i.UP)[0].segments.duplicate()
    segments.reverse()
    for lane in segments:
        var coord:Vector2=g.pos+Vector2(w.origin)*96.
        var from:Vector2=lane[1]+Vector2.UP*192.
        var to:Vector2=lane[0]+Vector2.UP*192.
        if to.y>=coord.y-.0004:continue
        if to.y<stop:to=from.lerp(to,inverse_lerp(from.y,to.y,stop))
        var budget:=ceili((coord.distance_to(to)+2.3)/.194)
        while budget>0 and coord.distance_to(to)>.001:
            budget-=1
            g.walk((to-coord).limit_length(.197),.044)
            if active:g._process(.041)
            else:a.advance()
            coord=g.pos+Vector2(w.origin)*96.
        if not budget:print('Stopped ',coord,' target ',to);break
        if coord.y<=stop+.001:break

func slide():
    g.yaw=.0;g.pitch=.0;locate(Vector2(0.,4.))
    towpath(-51.16)
    check(w.origin==Vector2i.ZERO and absf(g.pos.y+51.16)<.12,'north road on foot')
    g.play_action(KEY_T);g.combat.cast_spell();g.combat.held=false
    var drop:Dictionary=g.life._pool('water',Vector3(.0,g.feet,g.pos.y),11.)
    var resident:Dictionary=g.watch.people[WOUND]
    var old_stone:Vector2=g.names.stones[LOST].xy
    var old_position:Vector2=resident.p
    var old_path:Vector2=resident.day[0]
    var old_sight:Vector2=resident.memory
    var old_light:Vector3=w.wick_index['wicks0.0~0'].spot
    var old_water:Vector3=drop.spot
    var rock:Vector3=g.life.thrown[0].p
    var orb:Vector3=g.combat.orbs[0].at
    var to:Vector2=Vector2.DOWN*96.
    var high:Vector3=Vector3(0.,.0,96.)
    a.mark(Vector2(16.,-93.),'Холм')
    towpath(-52.21)
    check(w.origin==Vector2i.UP and absf(g.pos.y-43.79)<.11,'origin slides')
    check(g.has_mark and g.waypoint==Vector2(16.,3.),'marker translated')
    check(g.names.stones[LOST].xy.is_equal_approx(old_stone+to),'stone translated')
    check(resident.p.is_equal_approx(old_position+to) and resident.memory.is_equal_approx(old_sight+to),'npc translated')
    check(resident.day[0].is_equal_approx(old_path+to) and resident.path[0].is_equal_approx(old_path+to),'resident route translated once')
    check(w.wick_index['wicks0.0~0'].spot.is_equal_approx(old_light+high),'wick translated')
    check(drop.spot.is_equal_approx(old_water+high) and g.life.thrown[0].p.is_equal_approx(rock+high) and g.combat.orbs[0].at.is_equal_approx(orb+high),'in-flight motion preserved')
    towpath(-84.,true)
    check(g.life.thrown.is_empty() and w.origin==Vector2i.UP and g.pos.y<28.,'move on without a threshold')
    check(not g.swimming and absf(g.feet-.713)<.14,'enter timber bridge')
    towpath(-96.,true)
    check(not g.swimming and absf(g.feet-.713)<.16 and w._base_ground(g.pos)<-.89,'cross above water')
    towpath(-116.,true)
    check(not g.swimming and g.pos.y< -19.9,'leave on the far bank')
    drain();a.clear_marker()

func clear_spirits():
    for foe in g.combat.units.duplicate():
        if foe.alive and foe.area==w.zone:g.combat.strike(foe,1000.)
    rest()

func path_to(goal:Vector2i) -> bool:
    var links:Dictionary=w.hall.links
    var queue:=[Vector2i.ZERO]
    var via:={Vector2i.ZERO:Vector2i.ZERO}
    while queue:
        var c:Vector2i=queue.pop_front()
        for i in range(4):
            if not links[c]&(1<<i):continue
            var next:Vector2i=c+Chart.CARDINAL[i]
            if not via.has(next):via[next]=c;queue.append(next)
    var route:=[goal]
    while route.front()!=Vector2i.ZERO:route.push_front(via[route.front()])
    for cell in route:
        var pt:=Vector2(cell)*12.
        var n:=ceili(g.pos.distance_to(pt)*5.)
        var delta:Vector2=(pt-g.pos)/maxi(1,n)
        for i in range(n):g.walk(delta,.042)
        if pt.distance_to(g.pos)>.13:return false
        g._camera(.0);g._detect()
    return true

# The first seconds after loading are safe unless we provoke a spirit.
# A provoked sentinel must still see us and leave room for the camera.
func wake_sentinel():
    var at:Vector2=g.pos
    var lord:Dictionary={}
    for foe in g.combat.units:
        if foe.k=='lord' and foe.area==w.zone:lord=foe
    check(not lord.is_empty(),'citadel sentinel')
    if not lord:return
    locate(Vector2(w.hall.goal)*12.+Vector2(-1.64,4.83))
    lord.vision=.0;g.combat._hostile(lord,.04)
    check(not lord.angry and g.arrival_grace>0.,'arrival grace')
    g.combat.strike(lord,1.)
    lord.awaiting=4.
    for i in range(58):g.combat._hostile(lord,.04)
    check(lord.clear and lord.p.distance_to(g.pos)>2.,'provoked sentinel sees us without walking through us')
    locate(at)

func seek_account(k:int):
    if w.zone:use(find('escape'))
    a.trail.clue(k)
    var s:Dictionary=a.trail.location
    check(s.kind==k and a.trail.LORE.has(k),'site exists in this world')
    settle(s.cell)
    var interior:=k not in [2,5]
    if interior:
        use(find('entry',s.id))
        check(w.zone and a.under==s.id and w.hall.links.size()>=9,'enter '+s.title)
        if not w.zone:return
        if k==1:wake_sentinel()
        clear_spirits()
        check(path_to(w.hall.goal),'walk through open arches '+s.title)
        check(a.halls[s.id].size()==w.hall.depth+1,'survey underground '+s.title)
    else:
        locate(s.p+Vector2.DOWN*3.)
    var verse:=find('verse',s.id)
    var prior:int=a.trail.count()
    use(verse);check(g.mode=='talk' and g.story.heading==a.trail.LORE[k][0],'heard '+str(k))
    action('resume');check(a.trail.count()==prior+1 and a.chapters[str(k)]==s.id,'discovery '+str(k))
    var ash:int=g.ash
    use(verse);action('resume');check(a.trail.count()==prior+1 and g.ash==ash,'no repeat prize')
    if w.zone:use(find('escape'))

func pilgrimage():
    for k in [1,5,2,3,4,6,10]:
        seek_account(k)
        if errors:return
        await process_frame
        if k==2:
            key(KEY_J);await button('m:choose');action('m:fate:day');action('resume')
            check(w.bright_sky and g.max_hp()==124. and a.chapters.size()==3 and not w.ebon_sky,'three independent voices, daylight')
    check(g.bag.quantity(22)==7 and g.capacity()==5 and g.max_hp()==136. and g.flags.has('tide'),'all seven gifts')
    check(g.bag.found.has(2) and g.bag.found.has(7) and g.bag.found.has(11),'three equipment gifts')
    key(KEY_J);await button('m:reread:5');action('resume')
    check(g.mode=='play' and a.chapters.size()==7 and not g.has_ending(),'reading is not game over')
    key(KEY_M);check(a.desk.sites.size()>=7 and a.desk._pages()>=2,'atlas paginated')
    await button('m:next');check(a.desk.sheet==1,'second page');key(KEY_ESCAPE)

func reload():
    g.command('w:list');check(b.rows.size()==2,'two worlds after restart')
    await button('w:open:1');w=g.land
    check(g.started and w.frontier and b.word==SEED and b.headline==LABEL and b.current==1,'load first world')
    check(w.zone==1 and a.under=='0.-2' and w.origin==Chart.NORTH and not g.combat.units.any(func(a):return a.area==w.zone and a.alive),'dungeon after restart')
    check(absf(g.yaw-.375)<.0001 and absf(g.pitch-.087)<.0001 and g.low and g.lamp,'camera after restart')
    check(a.chapters.size()==7 and a.trail.ended() and w.bright_sky and not w.ebon_sky and g.ash==58,'day resides in its own record')
    check(g.hp==57. and g.bag.worn(1) and g.bag.ranks[0]==1 and g.max_hp()==146.,'equipment after restart')
    check(a.halls[a.under].size()>1 and a.home=='camp1','dungeon survey and last camp')
    var cash:int=g.ash
    g.hp=.0;g.collapse();await button('respawn');w=g.land
    check(g.hp==g.max_hp() and g.ash==cash and g.landed and g.mode=='play' and a.loss_count==1,'respawn')
    check(w.origin==Vector2i.ZERO and not w.zone and g.pos.distance_to(Vector2(.0,5.))<.1,'back to camp')
    verify_village()
    await process_frame
    g.command('w:list');await button('w:open:2');w=g.land
    check(b.headline==BETA and a.trail.ended() and not w.bright_sky and w.ebon_sky and g.ash==77 and a.chapters.size()==3,'other choice after restart')
    g.ash=81;check(g.save_game(),'good generation')
    var good:int=b.serial
    g.ash=83;check(g.save_game(),'newer generation')
    var current:String=b._name(2,b.side)
    g.menu('title')
    var cut:=FileAccess.open(current,FileAccess.WRITE);cut.store_string('interrupted');cut.close()
    check(b.latest(2).revision==good and b.latest(2).hero.ash==81,'reject torn generation')
    g.command('w:list');g.command('w:open:2');await transition();w=g.land
    check(g.ash==81 and b.serial==good and w.ebon_sky,'recover complete earlier generation')
    check(g.save_game() and b.latest(2).revision==good+1,'repair damaged sibling')
    g.command('title');g.command('w:list');await button('w:hide:2');await button('back')
    check(b.rows.size()==2,'archive cancelled')
    await button('w:hide:2');await button('w:archive')
    check(b.rows.size()==1 and b.latest(2).is_empty() and b.latest(1).hero.ash==58,'archive only selected world')
    check(Array(DirAccess.get_files_at(b.ROOT)).filter(func(path):return path.ends_with('.old')).size()==2,'both files preserved')
    g.back();check(g.mode=='title','back to title')
    g.begin(false)
    check(g.land.levels.size()==33 and g.land.zone==0 and g.names.cast.size()==31 and g.life.cargo.size()>5 and g.combat.units.size()==48,'Veyra reinstated')
    check(g.ash==0 and g.bag.xp<35 and not g.flags.has('morning_star') and not g.land.frontier,'no data leakage')

func run():
    if OS.get_environment('ASHBELL_SAVE_QA')!='1' or not 'ashbell-test-' in OS.get_user_data_dir():
        print('Use Forge/verify.py with an isolated save directory.');quit(2);return
    seed(1928)
    g=load('res://valley.tscn').instantiate();g.testing=true
    root.add_child(g);g.set_process(false);a=g.atlas;b=g.book;b.staged=true
    var reloading:bool='reload' in OS.get_cmdline_user_args()
    original=FileAccess.get_sha256(g.SAVE) if FileAccess.file_exists(g.SAVE) else ''
    if reloading:await reload()
    else:await journey()
    check(original==(FileAccess.get_sha256(g.SAVE) if FileAccess.file_exists(g.SAVE) else ''),'campaign save is byte-identical')
    root.remove_child(g);g.free()
    print('EXPEDITION: ',checks-errors,' / ',checks,'  errors: ',errors)
    quit(1 if errors else 0)
