# Nightfall system tests. Spawn at the start of each scenario; use the actual
# movement, input dispatch, interaction cone, world clock, reach and collision.
extends SceneTree
const Feet=preload("strides.gd")
var g
var w
var l
var v
var errors:=0
var checks:=0
var tick:=1./30.
func _init():run.call_deferred()
func check(ok:bool,name:String):
    checks+=1
    if not ok:
        errors+=1
        print('FAIL ',name,' (',w.zone,' ',g.pos,', prompt ',g.prompt.get('id','—'),', hand ',l.hand.get('k','—'),', mode ',g.mode,')')
func pass_time(t:float):
    for i in range(ceili(t/tick)):g._process(tick)
func spawn(area:int,p:Vector2,yaw:=0.,pitch:=.0):
    g.menu('play')
    g._relocate(area,p,yaw,pitch)
    g.interact_cool=0.
    g.fade=0.
    check(g.pos.distance_to(p)<.51 and w.valid(g.pos),'stand at '+str(p))
func look(at:Vector3):
    var d:Vector3=at-w.camera.position
    g.yaw=atan2(-d.x,-d.z)
    g.pitch=clampf(atan2(d.y,Vector2(d.x,d.z).length()),-1.32,1.36)
    g._camera(.0)
    g._detect()
func face(id:String):
    var target:Vector3
    if l.cargo.has(id):
        var item:Dictionary=l.cargo[id]
        target=item.spot+Vector3.UP*(1.33 if item.k in l.PLATES else (.67 if item.k in ['tone','cedar'] else .21))
    elif w.wick_index.has(id):target=w.wick_index[id].spot
    elif v.people.has(id):target=v.people[id].node.position+Vector3.UP*1.39
    elif id=="leave":target=g.entities.filter(func(x):return x.id=="leave" and x.zone==w.zone)[0].spot+Vector3.UP*1.31
    else:target=g.entity_by_id[id].spot+Vector3.UP*1.31
    look(target)
func use(id:String):
    face(id)
    check(g.prompt.get('id','')==id,'aim at '+id)
    g.interact_cool=0.
    if g.prompt.has('door'):check(Feet.open(g,g.prompt),'step through '+id)
    else:g.play_action(KEY_E)
func walk(x:float,z:float,fast:=false):
    var destination:=Vector2(x,z)
    var old:Vector2=g.pos
    var speed:=5.24 if fast else (1.56 if g.low else 3.13)
    var steps:=ceili(destination.distance_to(old)/speed/tick)
    if steps>0:
        for j in range(steps):
            g.walk((destination-old)/steps,tick)
            g._camera(tick)
        g._detect()
    check(g.pos.distance_to(destination)<.113,'walk to '+str(destination))
func new_run():
    g.begin(false)
    g.tip_timer=0.
    g.place_time=0.
    g.fade=0.
    g.ash=0
    g.land.time_of_day=22.
    pass_time(.34)
func movement():
    print('Locomotion / daylight / ash and water')
    new_run()
    spawn(0,Vector2(2.96,96.))
    check(not w.valid(l.cargo.first_weight.xy),'collidable cargo')
    g.play_action(KEY_V)
    check(not g.landed,'takeoff')
    for j in range(25):g.walk(Vector2(0,-.066),tick)
    check(g.landed and absf(g.feet-l.cargo.first_weight.spot.y-.96)<.035 and g.pos.distance_to(l.cargo.first_weight.xy)<.57,'jump on crate')
    walk(2.96,96.27)
    pass_time(.61)
    check(g.landed and absf(g.feet-w.ground(g.pos))<.03,'walk off and land')
    use('first_weight')
    check(l.hand.get('k','')=='cedar' and w.valid(l.cargo.first_weight.xy),'carry removes obstruction')
    g.play_action(KEY_G)
    check(l.hand.is_empty() and not w.valid(l.cargo.first_weight.xy),'put down restores collision')
    face('first_weight');g.play_action(KEY_G);g.play_action(KEY_T);pass_time(1.33)
    check(not l.thrown and not l.cargo.first_weight.flight and l.hand.is_empty() and g.pos.distance_to(l.cargo.first_weight.xy)>1.,'crate follows arc')
    spawn(0,Vector2(-1.54,98.))
    var wick:Dictionary={}
    for e in w.active_lamps:
        if not e.flame and e.xy.distance_to(Vector2(-4.36,93.))<3.:wick=e;break
    check(not wick.is_empty(),'reachable lamplight')
    if wick:
        spawn(0,wick.xy+Vector2(1.24,.12))
        pass_time(.3)
        var lit:float=l.exposure
        use(wick.id);pass_time(.35)
        check(not wick.lit and not wick.ray.visible and l.exposure<lit,'snuff actually lowers exposure')
        g.play_action(KEY_F);use(wick.id);pass_time(.25)
        check(wick.lit and l.exposure>.7,'light the wick again')
        g.play_action(KEY_F)
        g.play_action(KEY_R);pass_time(.29)
        check(not wick.lit,'gust extinguishes nearby wicks')
        g.play_action(KEY_F);use(wick.id);g.play_action(KEY_F)
        l.supply('water');l.spill(wick.spot)
        check(not wick.lit and wick.wet>0.,'a water jar extinguishes')
        check(l.pools.any(func(p):return p.k=='mist'),'steam formed')
        check(not l.visible(wick.xy+Vector2(.32,-1.42),wick.xy+Vector2(.32,1.41)),'steam screens sight')
        g.play_action(KEY_F);use(wick.id);check(not wick.lit,'wet wick cannot light')
    spawn(0,Vector2(1.5,94.3))
    g.lamp=false;pass_time(.35)
    var standing:float=l.exposure
    g.play_action(KEY_CTRL);pass_time(.44)
    check(g.low and w.camera.position.y<g.feet+.9 and l.exposure<standing,'lower viewpoint and silhouette')
    g.play_action(KEY_CTRL);pass_time(.43)
    check(w.camera.position.y>g.feet+1.6,'rise')
    var patrol:Dictionary=v.people.watch
    var path:Vector2=patrol.p
    pass_time(1.83)
    check(path.distance_to(patrol.p)>.28,'walking schedule')
    g.play_action(KEY_T);pass_time(1.7)
    check(l.last_noise.distance_to(g.pos)>3. and not l.thrown,'impact sound at a distance')
    check(patrol.seek>0.,'watch investigates thrown pebble')
    w.time_of_day=9.12;pass_time(.23)
    check(patrol.path==patrol.day and not v.late,'switch morning route')
    w.time_of_day=23.;pass_time(.23)
    check(patrol.path==patrol.night and v.late and patrol.path!=patrol.day,'switch evening route')

func gallery():
    print('Alternate threshold / physical balance route')
    new_run()
    g.low=true
    spawn(0,Vector2(-143.98,67.2))
    check(absf(w.ground(g.pos)-2.33)<.01,'bottom of loading stairs')
    walk(-143.94,58.22)
    check(absf(g.feet-5.23)<.05,'height of balcony')
    walk(-147.29,58.22)
    use('gallery');check(w.zone==32 and g.feet>2.83 and g.pos.x>11.,'enter upper gallery')
    if w.zone!=32:return
    use('from_gallery');check(w.zone==0 and g.pos.distance_to(Vector2(-147.19,58.16))<.21 and g.feet>5.1,'exit onto same landing')
    use('gallery')
    if w.zone!=32:return
    walk(10.52,1.81)
    check(not w.valid(Vector2(10.,-5.)),'weigh gate down')
    use('ballast');check(l.hand.get('id','')=='ballast','carry counterweight')
    use('weight');pass_time(.89)
    check(l.cargo.weight.powered and w.valid(Vector2(10.,-5.)),'weight opens gate')
    walk(10.12,-3.51)
    use('scaffold');pass_time(.44)
    check(l.cargo.scaffold.open,'pin open lift')
    walk(10.12,-10.68)
    walk(8.11,-10.62)
    pass_time(.86)
    check(g.feet<.05,'drop from platform')
    walk(7.42,-7.16);walk(.21,-7.16);walk(0.,-10.58)
    use('register')
    check(g.flags.has('ledger') and l.cargo.register.spent,'recover ledger via upper route')
    g.command('resume');walk(0.,-6.38)
    use('portcullis');pass_time(.87)
    check(w.valid(Vector2(0,-5)),'archive always opens from inside')
    walk(0.,13.91);use('leave')
    check(w.zone==0 and g.pos.distance_to(Vector2(-157.,67.88))<.08,'leave archive through street entrance')

func fire():
    print('Casks / heat / conduction / wet ground')
    new_run();spawn(32,Vector2(-10.13,2.41))
    use('sealing_oil')
    walk(-10.03,-3.44)
    use('timber')
    check(l.hand.is_empty() and l._fuel(l.cargo.timber.spot) and not l.cargo.timber.open,'oil alone is not fire')
    g.play_action(KEY_F);use('timber');pass_time(.44)
    check(l.cargo.timber.hot>0. or l.cargo.timber.open,'fire catches')
    pass_time(2.49)
    check(l.cargo.timber.open and w.valid(Vector2(-10.1,-5.)),'burned through west entrance')
    walk(-10.03,-8.36)
    new_run();spawn(32,Vector2(-8.,2.63))
    use('sealing_oil');g.play_action(KEY_T);pass_time(1.71)
    var oil:Dictionary={}
    for p in l.pools:
        if p.k=='oil':oil=p
    check(not oil.is_empty() and l.hand.is_empty(),'thrown oil breaks')
    if oil:
        look(oil.spot);g.combat.cast_spell();g.combat.held=false;pass_time(.58)
        check(oil.k=='flame','a spark lights the spill')
        l.supply('water');l.spill(oil.spot);pass_time(.27)
        check(oil.k=='mist','quench fire with water')
    spawn(0,Vector2(-157.,101.))
    var pos:=Vector3(-157.,2.33,99.21)
    var first:Dictionary=l._pool('oil',pos,22.)
    var next:Dictionary=l._pool('oil',pos+Vector3(1.76,0,0),22.)
    l._ignite(first);pass_time(.31)
    check(next.k=='flame' and w.transient_lights.size()>1,'spill-to-spill propagation and temporary light')
    g.play_action(KEY_R);pass_time(.27)
    check(first.k=='mist' and next.k=='mist' and w.transient_lights.is_empty(),'gust stops both fires')

func stealth():
    print('Pockets / sight cones / hearings / economy / legitimacy')
    new_run()
    spawn(32,Vector2(1.1,3.2))
    var captain:Dictionary=v.people.keeper
    var start:Vector2=captain.p-captain.face*1.26
    g.pos=start
    g.low=true;g._snap_view();face('keeper')
    check(v.behind(captain) and not v._sees(captain,g.pos,true),'blind side')
    use('keeper')
    check(g.flags.has('kit_watch') and v.heat==0,'take tools unseen')
    g.low=false
    spawn(32,Vector2(0,-3.18))
    use('portcullis');pass_time(.89)
    check(l.cargo.portcullis.open and w.valid(Vector2(0,-5)),'key opens central gate')
    walk(0.,-10.56);use('register')
    check(g.flags.has('ledger'),'recover ledger via key')
    g.command('resume')
    v.crime(g.pos,3,captain);check(v.heat==3 and v.alarm>0.,'witness reports')
    g.ash=9;g.pact.challenge(captain);g.command('v:pay')
    check(v.heat==0 and v.alarm==0. and g.ash==3,'pay fine')
    g.pact.talk(v.people.enna);g.bag.settle()
    var before_public:int=g.bag.xp
    g.command('v:public')
    check(g.flags.has('testified') and not g.flags.has('ledger') and g.pact.market()==1
        and g.bag.xp==before_public+55 and g.bag.found.has(7),'public ending, town discount and immediate mantle')
    new_run();spawn(0,Vector2(-157,68.))
    use('scales');check(w.zone==32,'street entrance')
    var clerk:Dictionary=v.people.scribe
    g.pact.talk(clerk);g.command('v:buy');check(not g.flags.has('mandate') and g.ash==0,'insufficient funds')
    g.ash=9;g.pact.talk(clerk);g.command('v:buy')
    check(g.flags.has('mandate') and g.ash==3,'purchase writ')
    walk(0.,-3.36);use('portcullis');pass_time(.97);walk(0.,-10.45)
    check(not v.restricted(),'lawful visitor')
    use('register');g.command('resume');g.pact.talk(clerk);g.bag.settle()
    var before_sale:int=g.bag.xp
    g.command('v:sell')
    check(g.flags.has('sold') and not g.flags.has('testified') and g.pact.market()==4
        and g.ash==15 and g.bag.xp==before_sale+45,'sell, price increase and immediate XP')
    new_run();spawn(32,Vector2(0.,-8.3))
    g.lamp=true
    var duty:Dictionary=v.people.duty
    duty.p=Vector2(-2.,-8.3)
    duty.face=Vector2.RIGHT
    duty.pause=3.
    pass_time(1.46)
    check(v.heat>0 and (v.hunting or g.mode=='talk'),'detected inside restricted room')
    if g.mode=='talk':g.command('v:run')
    spawn(1,Vector2(0,11.3));g.lamp=false;g.low=true;g._snap_view()
    var guard:Dictionary=g.combat.enemy('foe21')
    guard.face=guard.home.direction_to(g.pos)*-1.
    pass_time(.55)
    check(not guard.angry,'undetected in crypt')
    l.sound_at(g.pos,14.);pass_time(.21)
    check(guard.seek>0. and not guard.angry,'investigation precedes combat')
    g.lamp=true;pass_time(1.3)
    check(guard.angry and g.combat.danger>0.,'light exposes intruder')

func music():
    print('Three attunements / peaceful audience')
    new_run()
    spawn(0,Vector2(-115.48,-120.43));use('spring_jar')
    walk(-116.87,-121.11);use('pilgrims')
    check(g.flags.has('tide'),'tide tuned with water')
    spawn(0,Vector2(160.,-54.76));use('forge_jar')
    walk(158.,-56.95);g.play_action(KEY_F);use('forge');pass_time(.41)
    check(g.flags.has('heat'),'heat tuned with oil')
    spawn(0,Vector2(-24.83,-156.67));use('astrolabe')
    walk(-19.43,-161.85);use('skyweight');pass_time(.22)
    walk(-20.68,-161.73);use('firmament');pass_time(.23)
    check(g.flags.has('sky') and g.flags.has('harmony'),'counterweight tunes third voice')
    spawn(3,Vector2(0,-9.42));pass_time(.19)
    check(g.prompt.get('id','')=='accord','offer peace to king')
    g.play_action(KEY_E)
    check(g.flags.has('accord') and g.entity_by_id.eclipse.active and g.combat.danger<=0.,'king steps aside')

func persist():
    if not (OS.get_environment('ASHBELL_SAVE_QA')=='1' and 'ashbell-test' in OS.get_user_data_dir()):return
    print('File round trip / legacy defaults')
    new_run();g.low=true;spawn(32,Vector2(10.6,1.9))
    use('ballast');use('weight');pass_time(.95)
    l.supply('water');g.low=true
    var wick:Dictionary=w.active_lamps[0]
    l._lamp(wick,false)
    var warden:Dictionary=v.people.keeper
    v.clear_record()
    v.heat=2
    l._pool('oil',Vector3(0,0,8.),15.)
    var position:Vector2=warden.p
    g.testing=false
    check(g.save_game(),'store simulation')
    g.testing=true
    g.begin(false)
    check(l.hand.is_empty() and wick.lit and v.heat==0 and not l.pools and not g.low,'new run isolated')
    g.testing=false;g.begin(true);g.testing=true
    check(l.hand.get('id','')=='supply_water' and v.heat==2 and not wick.lit and g.low,'held jar, fines, light, stance')
    check(warden.p.distance_to(position)<.01 and l.pools.size()==1,'patrol and spill persistence')
    check(l.cargo.weight.powered and w.valid(Vector2(10,-5)),'pressure and collision after load')
    var old=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
    for key in ['living','watch','low']:old.erase(key)
    old.zone=0;old.pos=[-.74,101.34];old.flags={'met_rada':true,'wind':true,'foe21':true};old.ash=13
    var handle:=FileAccess.open(g.SAVE,FileAccess.WRITE)
    handle.store_string(JSON.stringify(old));handle.close()
    g.begin(true)
    check(w.zone==0 and g.story.voices()==1 and not g.combat.enemy('foe21').alive and not l.hand and v.heat==0 and g.ash==13,'old format: story and enemy IDs')

func reachable(e:Dictionary) -> bool:
    var centre:Vector2=e.p if e.k=='person' else e.xy
    for d in [1.36,1.76,2.13,.97,.69]:
        for a in range(16):
            var spot:Vector2=centre+Vector2.DOWN.rotated(a*TAU/16.)*d
            if not w.valid(spot):continue
            g.pos=spot;g._snap_view()
            if e.k=="person":v._pose(e)
            face(e.id)
            if g.prompt.get('id','')==e.id:return true
    return false

func inspect():
    print('Wardrobes, approach rays & prompt ownership')
    new_run()
    var used:Dictionary={}
    var total:=0
    for i in range(w.levels.size()):
        g._relocate(i,g.START if i==0 else g.INDOOR_SPAWN[i],0.)
        for a in v.local:
            check(not used.has(a.dye) and w.livery.has(a.id),'individual livery '+a.id)
            used[a.dye]=true
            check(reachable(a),'address '+a.id)
        for e in l.nearby:
            if e.spent:continue
            check(reachable(e),'handle '+e.id)
            total+=1
    check(total==w.data.stock.size() and used.size()==w.data.people.size(),'each physical prop and resident tested')
    print('  ',used.size(),' people and ',total,' live props')

func lanterns():
    print('Watchfire network, guards and the price of pardon')
    new_run();spawn(0,g.START)
    check(w.signals.size()==12 and g.pact.fires()==0,'twelve dormant fires')
    g.command('track:person/enna')
    var person:Dictionary=v.people.enna
    check(g.has_mark and g.waypoint.distance_to(person.p)<.01,'point to living person')
    person.p+=Vector2.DOWN*.3
    g._detect();check(g.waypoint.distance_to(person.p)<.01,'follow moving target')
    g.command('track:fires')
    check(g.has_mark and g.tracking.begins_with('signal_') and w.wick_index[g.tracking].xy==g.waypoint,'marker for closest dormant bracket')
    for j in range(w.signals.size()):
        var e:Dictionary=w.signals[j]
        check(reachable(e),'aim at '+e.id)
        if j==0:
            use(e.id)
            check(g.mode=='talk' and g.story.heading=='Огни дозора','learn about fire on site')
            g.command('resume')
            g.play_action(KEY_F)
            use(e.id)
            g.play_action(KEY_F)
        elif j==1:
            face(e.id);g.play_action(KEY_Z);g.combat.held=false;pass_time(.68)
        elif j==2:
            l.supply('oil');l.spill(e.spot)
            for p in l.pools:
                if p.k=='oil':l._ignite(p)
            pass_time(.6)
        else:
            g.lamp=true;use(e.id);g.lamp=false
        check(e.lit and e.beacon.visible and e.crown.mesh==w.carvings.lantern.mesh,'relight '+e.id)
        if j==2:
            check(g.pact.favour(),'credit valid at three')
            l._lamp(e,false);check(not g.pact.favour(),'a quenched fire suspends credit')
            l._lamp(e,true)
            check(g.pact.favour() and g.ash==3,'no farming repeat lights')
    var guard:Dictionary=v.people.watch
    g.pact.talk(guard);g.command('v:favour')
    check(g.flags.has('mandate') and g.flags.has('favour') and not g.pact.favour(),'trade light for papers only once')
    new_run();spawn(0,g.START)
    for j in range(3):l._lamp(w.signals[j],true)
    v.crime(g.pos,2,guard);g.pact.challenge(guard);g.command('v:absolve')
    check(not g.flags.has('mandate') and g.flags.has('favour') and v.heat==0 and not g.pact.favour(),'or trade light for one pardon')

func evidence():
    print('Wet boots / fresh tracks / spreading fire / blocked sightlines')
    new_run();spawn(32,Vector2(.21,9.42))
    var guard:Dictionary=v.people.keeper
    guard.p=Vector2(0,11.34);guard.face=Vector2.UP;guard.seek=4.
    v.heat=1;l.wet_time=4.
    l.footstep(2.)
    check(l.pools.size()==1 and l.pools[0].k=='step','water leaves mark')
    walk(.21,7.93);l.footstep(2.)
    walk(.21,5.94)
    var track:Dictionary=l.newest_track(guard.p,guard.face,0)
    check(not track.is_empty() and track.stamp==2,'last visible print')
    if not track.is_empty():
        l.exposure=.074
        v._sense(guard,.15)
        check(not guard.sees and guard.track==2 and absf(guard.memory.y-7.93)<.1,'investigate evidence, not hidden coordinates')
        check(l.newest_track(guard.p,guard.face,2).is_empty(),'old prints ignored')
    check(not l.visible(Vector2(0,-4),Vector2(0,-7)),'shutter blocks eye ray')
    g.flags.mandate=true;l.unlatch(l.cargo.portcullis);v.clear_record();pass_time(.9)
    check(l.visible(Vector2(0,-4),Vector2(0,-7)),'open shutter restores sight')
    new_run();spawn(32,Vector2(.04,11.52))
    var oil:Dictionary=l._pool('oil',Vector3(.04,0,11.52),30.)
    l._conduction()
    check(l.oil_time>0.,'oil sticks')
    for j in range(3):
        walk(.04,10.-1.52*j);l.footstep(3.)
    check(l.pools.size()==4 and l.pools[3].k=='tar','three prints make a fuse')
    l._ignite(oil);l._conduction()
    check(l.pools[1].k=='spark' and l.pools[2].k=='tar','fire advances one step, not the whole list')
    l._conduction();l._conduction()
    check(l.pools[3].k=='spark','fire reaches last step')
    l.supply('water');l.spill(l.pools[2].spot)
    check(l.pools[2].k=='step' and l.pools[3].k=='step','water breaks the fuse')
    new_run();spawn(32,Vector2(0.,-3.13))
    oil=l._pool('oil',Vector3(0,0,-4.36),30.)
    var other:Dictionary=l._pool('oil',Vector3(.1,0,-5.86),30.)
    l._ignite(oil);pass_time(.42)
    check(other.k=='oil','iron interrupts spread')
    g.lamp=true;g.low=true;g.play_action(KEY_B);pass_time(.5)
    check(not g.low and g.landed,'stand')

func bargains():
    print('Free writ / refused purchase / rights and restitution')
    new_run();spawn(0,Vector2(-.72,97.53))
    var seller:Dictionary=v.people.lute
    g.ash=7
    g.pact.talk(seller);g.command('v:heal')
    check(g.ash==7,'no charge for full vial')
    g.vials-=1;g.pact.talk(seller);g.command('v:heal')
    check(g.ash==5 and g.vials==g.capacity(),'buy at ordinary price')
    g.pact.talk(seller);g.command('v:water');g.pact.talk(seller);g.command('v:oil')
    check(g.ash==5 and l.hand.get('k','')=='water','both hands occupied')
    spawn(5,g.INDOOR_SPAWN[5])
    check(l.hand.get('id','')=='supply_water' and l.hand.zone==5 and not l.hand.node.visible,'carry through threshold')
    g.play_action(KEY_T);pass_time(1.35)
    check(l.pools.size()>0 and not l.hand,'break in new room')
    spawn(26,g.INDOOR_SPAWN[26])
    g.story.interact(g.entity_by_id.story_pilot)
    check(g.flags.has('story_pilot'),'read copy in pilot house')
    g.command('resume');spawn(32,Vector2(0,13.))
    g.pact.talk(v.people.scribe);g.command('v:writ')
    check(g.ash==5 and g.flags.has('mandate'),'obtain writ by corroborating a record')
    spawn(32,Vector2(0,-10.56));use('register');g.command('resume')
    check(g.flags.has('ledger') and not v.heat,'book with warrant')
    v.crime(g.pos,2,v.people.duty);g.pact.challenge(v.people.duty);g.command('v:return')
    check(not g.flags.has('ledger') and not v.heat and l.cargo.register.node.visible and not l.cargo.register.spent,'give back the physical book')
    use('register');check(g.flags.has('ledger'),'can take it again')
    g.command('resume')


func release_test():
    print('The same resonances have field uses: tide, weight of sky and heat')
    var b=g.combat
    for tone in ['tide','sky','heat']:
        new_run()
        spawn(1,Vector2(.47,5.79))
        var foe:Dictionary=b.enemy('foe21')
        var hp:float=foe.hp
        var reward:int=g.ash
        if tone=='tide':
            l.supply('water');l.spill(b.focus_point(foe))
            check(foe.soaked>0.,'water touches spirit')
        elif tone=='sky':
            g.low=true
            g._snap_view()
            foe.face=foe.p.direction_to(g.pos)
        else:
            var at:Vector3=foe.node.position+Vector3(1.46,0,0)
            l._ignite(l._pool('oil',at,7.))
        check(b.cadence(foe)=='','learn the resonance before using it')
        g.flags.overtone=true;g.flags[tone]=true
        if tone=='sky':
            check(b.cadence(foe)=='','no dismissal face to face')
            foe.face=-foe.face
        look(b.focus_point(foe))
        check(g.prompt.get('id','')=='release/foe21' and g.prompt.get('tone','')==tone,'correct motif: '+tone)
        if tone=='tide':
            foe.target_dir=b.focus_point(foe).direction_to(w.camera.position)
            b._volley(foe)
            check(not b.orbs.is_empty(),'a hostile note is in flight')
        g.play_action(KEY_E)
        check(not foe.alive and foe.hp==hp and g.flags.has('spared/foe21'),'no damage: '+tone)
        pass_time(.96)
        check(not foe.node.visible and not foe.shadow.visible and g.ash==reward+2,'departure: '+tone)
        check(g.hp==g.max_hp() and b.orbs.is_empty(),'dispel hostile notes on release')
        b.soothe(foe)
        b.reset()
        check(not foe.alive and g.ash==reward+2,'cannot claim twice')
    spawn(3,Vector2(0,-9.42))
    check(b.cadence(b.enemy('lord'))=='','royal audience is separate')
    new_run();spawn(32,Vector2(2.56,3.14))
    var person:Dictionary=v.people.keeper
    person.face=person.p.direction_to(g.pos)
    person.pause=3.
    check(not v.intercept(person.node.position+Vector3.UP*3.),'no contact above the head')
    face('keeper')
    g.play_action(KEY_Z);b.held=false
    pass_time(.24)
    check(person.node.visible and person.hp==person.max_hp-g.bag.attack() and v.heat==1 and v.alarm>0.,'witnessed nonlethal hit')

func shifts():
    # Transition twice in place. The courier and guards use a coarse update
    # beyond sight; the clerk needs to sidestep a stall to reach the square.
    print('Residents: morning / night / morning and distant simulation')
    new_run()
    var visited:={}
    for zone in [0,11,16,26,27,30,32]:
        spawn(zone,Vector2(-157.,82.) if zone==0 else g.INDOOR_SPAWN[zone])
        for hour in [11.,20.,10.]:
            w.time_of_day=hour
            v.schedule()
            var legs:={}
            var miss:={}
            var way:={}
            for a in v.local:
                visited[a.id]=true
                legs[a.id]=0
                miss[a.id]=.0
                way[a.id]=a.way
            for i in range(1460):
                v.update(.05)
                for a in v.local:
                    if way[a.id]==a.way:continue
                    legs[a.id]+=1
                    miss[a.id]=maxf(miss[a.id],a.p.distance_to(a.path[way[a.id]]))
                    way[a.id]=a.way
            for a in v.local:
                check(legs[a.id]>0 and miss[a.id]<.24 and w.valid(a.p,.23),'itinerary %s at %dh: %d legs, worst miss %.3f'%[a.id,hour,legs[a.id],miss[a.id]])
    check(visited.size()==v.people.size(),'every resident walked a shift')

func cold(reading:bool):
    if not (OS.get_environment('ASHBELL_SAVE_QA')=='1' and 'ashbell-test' in OS.get_user_data_dir()):
        check(false,'cold start tests require isolated ASHBELL_SAVE_QA=1 profile')
        return
    if reading:
        g.begin(true)
        check(w.zone==0 and g.ash==33 and l.hand.get('id','')=='supply_oil','new process: purchased jar')
        check(g.pos.distance_to(l.cargo.first_weight.xy)<.05 and absf(g.feet-l.cargo.first_weight.spot.y-.96)<.03,'new process: still standing on crate')
        check(w.signals[2].lit and not w.signals[3].lit and v.heat==1,'new process: individual beacons and fines')
        check(l.pools.size()==1 and l.pools[0].k=='step' and is_equal_approx(l.pools[0].turn,.64),'new process: footprint')
        check(g.tracking=='person/enna' and g.has_mark and g.waypoint.distance_to(v.people.enna.p)<.1,'new process: waypoint')
        return
    new_run()
    l.supply('oil');l._lamp(w.signals[2],true)
    g.pos=l.cargo.first_weight.xy;g._snap_view()
    g.ash=33;v.heat=1;v.last_crime='Фрол'
    l._pool('step',Vector3(0.,6.2,92.),6.5,0,false,.64)
    g.mark('person/enna');g.testing=false
    check(g.save_game(),'prepare cold restart')
    g.testing=true


func run():
    seed(134)
    g=load('res://valley.tscn').instantiate()
    g.testing=true
    root.add_child(g);g.set_process(false)
    w=g.land;l=g.life;v=g.watch
    new_run()
    check(g.initialized and w.lamps.size()==33 and w.wick_index.size()>320,'world loaded')
    var args:=OS.get_cmdline_user_args()
    if args.has('store') or args.has('reload'):cold(args.has('reload'))
    else:
        movement();gallery();fire();stealth();music();persist()
        inspect();lanterns();evidence();bargains();release_test();shifts()
    print('SYSTEMS: ',checks-errors,' / ',checks,'  errors: ',errors)
    root.remove_child(g);g.free()
    quit(1 if errors else 0)
