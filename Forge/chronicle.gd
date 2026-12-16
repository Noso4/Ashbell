# Run via verify.py. Never open a real save. The fixtures use the actual
# world, prompt selector, spell paths, inventory, dialogue and scene changes.
extends SceneTree
const Feet=preload("strides.gd")
var g
var w
var n
var v
var b
var l
var checks:=0
var errors:=0
func _init():run.call_deferred()
func check(ok:bool,description:String):
    checks+=1
    if ok:return
    errors+=1
    print('FAIL ',description,' [',w.zone,' ',g.pos,' ',g.mode,' ',g.prompt.get('id','-'),' ',g.story.heading,']')
func run():
    if OS.get_environment('ASHBELL_SAVE_QA')!='1' or not 'ashbell-test' in OS.get_user_data_dir():
        printerr('ERROR: only run under verify.py');quit(1);return
    seed(2701)
    g=load('res://valley.tscn').instantiate();g.testing=true
    root.add_child(g);g.set_process(false)
    w=g.land;n=g.names;v=g.watch;b=g.combat;l=g.life
    if 'reload' in OS.get_cmdline_user_args():
        tomorrow()
    else:
        injuries()
        changed_routes()
        silent_town()
        if not errors:voices_after_loss()
        if not errors:last_choice()
    root.remove_child(g);g.free()
    print('CHRONICLE: ',checks-errors,' / ',checks,'  errors: ',errors)
    quit(1 if errors else 0)

func shown(id:String) -> bool:
    return g.mode=='talk' and g.story.actions.any(func(row):return row[0]==id)
func choose(id:String):
    check(shown(id),'offered '+id)
    if shown(id):g.command(id)
func step(seconds:float):
    for i in range(ceili(seconds*30.)):g._process(1./30.)
func store():
    g.testing=false
    check(g.save_game(),'save on disk')
    g.testing=true
func at(area:int,p:Vector2):
    g.menu('play');g._relocate(area,p,0.)
    g.fade=.0;g.interact_cool=.0
func look(pt:Vector3):
    var d:Vector3=pt-w.camera.position
    g.yaw=atan2(-d.x,-d.z)
    g.pitch=clampf(atan2(d.y,Vector2(d.x,d.z).length()),-1.32,1.36)
    g._camera(.0);g._detect()
func approach(id:String) -> bool:
    var item:Dictionary
    if id.begins_with('last/'):item=n.stones.get(id.get_slice('/',1),{})
    elif g.entity_by_id.has(id):item=g.entity_by_id[id]
    elif v.people.has(id):item=v.people[id]
    else:item=l.cargo[id]
    if not item:return false
    var centre:Vector2=item.p if item.k=='person' else item.xy
    at(item.zone,centre+Vector2.DOWN*1.32)
    var point:Vector3=item.node.position if item.k=='person' else item.spot
    var rise:=.24
    if id.begins_with('last/'):rise=.32
    elif item.k in ['person','npc']:rise=1.23
    elif item.k in l.PLATES:rise=1.31
    elif item.k in ['tone','cedar']:rise=.67
    elif item.k=='portal':rise=1.32
    for r in [1.51,1.04,1.95,.77,2.36]:
        for j in range(20):
            var position:Vector2=centre+r*Vector2.DOWN.rotated(j*TAU/20.)
            if not w.valid(position):continue
            g.pos=position;g._snap_view()
            look(point+Vector3.UP*rise)
            if g.prompt.get('id','')==id:return true
    return false
func take(id:String):
    var accessible:=approach(id)
    check(accessible,'find an approach and point at '+id)
    if not accessible:return
    g.play_action(KEY_E)
    if g.houses.moving:
        step(.56);check(Feet.through(g),"walk into "+id)

func lose(id:String):
    var actor:Dictionary=n.cast[id]
    var in_reach:=approach(id)
    check(in_reach,'meet '+id)
    if not in_reach:return
    if actor.k=='npc':check(not w.valid(actor.xy),'real living collision '+id)
    var p:Vector3=actor.node.position
    check(not v.intercept(p+Vector3.UP*(actor.high+.34)),'no ghost collision above '+id)
    # Hold the AI clock while probing the trajectory at a fixed position.
    # A separate suite tests real-time chase, rumour and response latency.
    look(p+Vector3.UP*(actor.high*.62))
    g.tracking=('place/' if actor.k=='npc' else 'person/')+id
    g.has_mark=true
    g.mana=100.
    for j in range(5):
        if not actor.alive:break
        b.lock=.0;g.play_action(KEY_Z);b.held=false;b._update_orbs(.12)
        if j==0:check(actor.alive and actor.hp==actor.max_hp-g.bag.attack() and actor.ache>.0,'first spell only wounds '+id)
    check(n.gone(id) and not actor.alive and actor.hp==0. and not actor.node.visible and not v.local.has(actor),'depart '+id)
    if not n.gone(id):return
    var relic:Dictionary=n.stones[id]
    check(not n.known(id) and relic.spot.distance_to(p)<.001 and relic.node.mesh==w.carvings.token.mesh,'unique token at last position '+id)
    check(g.tracking=='last/'+id and g.waypoint.distance_to(relic.xy if actor.zone==0 else g.entity_by_id[g.ENTRIES[actor.zone]].xy)<.01,'reroute '+id)
    check(not v.intercept(p+Vector3.UP*.82) and is_same(n.stones[id],relic),'cannot strike twice '+id)
    if actor.k=='npc':check(w.valid(actor.xy) and not actor.active and not actor.grounding.visible,'released footprint '+id)
    else:check(not actor.live and not actor.shadow.visible and not v._sees(actor,g.pos),'no hidden witness '+id)

func remember(id:String):
    take('last/'+id)
    check(n.known(id) and n.stones[id].node.mesh==w.carvings.tribute.mesh,'light the tribute '+id)
    check(g.story.body.length()>40 and g.story.archives().has('last/'+id),'personal account '+id)
    g.menu('play')

func injuries():
    print('Injury, first aid, fire, testimony and pre-upgrade slot')
    g.begin(false)
    check(w.time_of_day>12. and w.time_of_day<16.,'a new journey starts in daylight')
    check(n.cast.size()==31 and n.stones.is_empty() and not n.complete(),'entire living cast')
    check(approach('host_baker'),'near Ana')
    var a:Dictionary=n.cast.host_baker
    a.face=a.p.direction_to(g.pos)
    g.play_action(KEY_Z);b.held=false;b._update_orbs(.125)
    check(a.hp==36. and a.flee and v.heat==1 and not n.stones,'one witnessed hit; runs away')
    check(is_same(n.last,a) and n.show_for>2.,'wound visible on HUD')
    at(0,g.START);v.clear_record();store()
    g.begin(true)
    check(a.alive and a.hp==36. and not n.last,'injury crosses save boundary')
    check('36/58' in g.houses.prompt_text(a),'persistent injury in the interaction prompt')
    take('host_baker');choose('n:mend/host_baker')
    g.command('n:mend/host_baker')
    check(a.hp==58. and g.vials==3 and g.mode=='play','single-use aid from the flask')
    check(g.houses.prompt_text(a)==a.name,'ordinary greeting after healing')
    at(0,g.START);store()
    var legacy:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
    legacy.erase('fates')
    var file:=FileAccess.open(g.SAVE,FileAccess.WRITE)
    file.store_string(JSON.stringify(legacy));file.close()
    lose('widow')
    check(not v.crime(g.pos,4) and v.heat==0,'no phantom witnesses in the manor')
    g.begin(true)
    check(n.stones.is_empty() and g.vials==3 and n.cast.values().all(func(x):return x.alive and x.hp==x.max_hp),'4.x slot without fate data')
    check(approach('miller'),'by Savva')
    a=n.cast.miller
    var oil:Dictionary=l._pool('oil',a.spot,20.)
    l._ignite(oil);l._conduction()
    check(a.hp==a.max_hp-4. and not n.stones,'oil wounds nearby people')
    check('69/73' in g.houses.prompt_text(a),'a wounded quest giver can be helped')
    v.clear_record();at(0,g.START)
    var remaining:float=a.hp
    for j in range(4):l._conduction()
    check(a.hp==remaining-16.,'a lit pool stays in the same zone')
    at(1,g.INDOOR_SPAWN[1]);l._conduction()
    check(a.hp==remaining-16.,'no fire across zones')
    check(approach('miller'),'return to the mill')
    l.gust();l._conduction()
    check(a.hp==remaining-16.,'extinguish the pool')
    v.clear_record();g.begin(false)
    lose('host_baker');v.clear_record()
    check(not v.crime(g.pos,2,n.cast.host_baker) and not v.last_crime,'a dead witness cannot make a report')
    g.pact.talk(v.people.host_baker);check(g.mode=='play','no posthumous trade')
    g.story.dialogue('host_baker');check(g.mode=='play','no posthumous dialogue')
    g.command('respawn');check(n.gone('host_baker') and n.stones.size()==1,'even a shrine does not revive a resident')
    g.menu('title');check(n.stones.is_empty() and n.cast.host_baker.alive,'reset preview')

func changed_routes():
    print('One survivor; unfinished letters, witnesses, papers, vow and memory')
    g.begin(false);lose('roan');remember('roan');v.clear_record()
    take('host_baker');choose('n:mail')
    check(g.flags.has('letter_delivered') and g.flags.has('empty_seat') and not g.flags.has('night_tea'),'the mother survives')
    g.begin(false);lose('host_baker');v.clear_record()
    take('roan');choose('e:carry');choose('track:place/baker')
    check(g.flags.has('letter') and g.tracking=='place/baker','letter from surviving son')
    take('last/host_baker');choose('n:mail')
    check(g.flags.has('last_loaf') and not g.flags.has('breakfast'),'lay the letter by the oven')
    g.begin(false)
    g.pact.talk(v.people.snail);choose('e:ask');choose('e:more');choose('e:sign')
    lose('snail');remember('snail')
    check(g.echoes.witnesses()==1 and not g.flags.has('copy/snail'),'a signature is not counted twice')
    lose('kus');remember('kus');v.clear_record()
    check(g.echoes.witnesses()==2 and g.flags.has('copy/kus'),'a receipt stands in for its owner')
    take('register');v.clear_record();take('enna');choose('e:together');choose('e:stand')
    var reward:int=g.bag.quantity(19)
    g.command('e:stand')
    check(g.flags.has('together') and g.flags.has('testified') and g.bag.quantity(19)==reward,'evidence is accepted once')
    g.begin(false);take('diary');take('widow');choose('name_iva');lose('widow')
    take('memorial')
    check(g.flags.has('memory') and not shown('n:iva') and not g.flags.has('carved'),'keep the original memory')
    g.begin(false);take('azure');take('miller');choose('give_chart');lose('miller');take('ship')
    check(g.capacity()==6 and not shown('n:chart') and not g.flags.has('drift'),'not two rewards for one map')
    g.begin(false);take('roadkeeper');choose('e:rada');choose('e:pledge')
    at(0,Vector2(3.,17.1));g.play_action(KEY_R);choose('e:release')
    lose('roadkeeper');take('last/roadkeeper');choose('n:clasp')
    check(g.flags.has('empty_post') and g.flags.has('relieved'),'lose Rada between the two sides of the bridge')
    g.begin(false);lose('enna');v.clear_record();take('register');v.clear_record()
    take('brin');choose('v:sell');take('alarum')
    check(g.flags.has('sold') and not g.flags.has('printed') and g.mode=='play','sale closes alternate delivery')

func silent_town():
    print('All 31 original spawn points; markers, schedules, all 31 possessions')
    g.begin(false)
    for id in n.cast:lose(id)
    check(n.stones.size()==31 and not n.complete() and n.written()==0,'all missing; all unresolved')
    v.clear_record()
    for area in [0,2,11,16,26,27,30,32]:
        at(area,g.INDOOR_SPAWN[area] if area else g.START)
        w.time_of_day=23.;v.update(.1);w.time_of_day=11.;v.update(.1)
        check(v.local.is_empty() and not v.hunting and not v.crime(g.pos,4),'empty shift '+str(area))
    var tasks:Array=g.story.tasks()+g.echoes.threads()+g.pact.contracts()
    for task in tasks:
        g.mark('');g.mark(task[2]);check(g.has_mark,'waypoint for '+task[0])
        check(g.ui._wrap(task[1],435.,17).size()<=3,'fits journal '+task[0])
    g.mark('person/host_baker')
    check(g.tracking=='last/host_baker' and g.waypoint==g.entity_by_id.baker.xy,'indoor location projects to bakery door')
    g.mark('watch');check(g.tracking=='place/scales','no watch left on the roads')
    at(0,g.START);store();g.begin(true)
    check(n.stones.size()==31 and v.local.is_empty(),'all 31 losses survive loading')
    if errors:return
    for id in n.cast:
        if id!='widow':remember(id)
    check(n.written()==30 and not n.complete() and g.echoes.witnesses()==3,'exactly one name outstanding')
    g.story.choose_ending()
    check(shown('end_keep') and shown('end_free') and not shown('end_names'),'no third choice yet')
    g.command('end_names');check(not g.has_ending(),'no premature ending')
    g.command('read:last/host_baker')
    check(shown('track:last/host_baker') and not shown('n:mail'),'archived note does not finish a quest')
    choose('track:last/host_baker')
    check(g.tracking=='last/host_baker' and g.flags.has('letter'),'trace the envelope from a journal page')
    remember('widow');check(n.complete() and n.written()==31,'all names')

func voices_after_loss():
    print('No quest givers; map, letter, port, chain, bridge, three voices')
    take('last/host_baker');choose('n:mail')
    check(g.flags.has('letter_delivered') and g.bag.found.has(10),'letter without either correspondent')
    take('last/host_baker');check(not shown('n:mail'),'letter consumed once')
    at(0,Vector2(3.,17.1));g.play_action(KEY_R);choose('n:relieve')
    take('last/roadkeeper');choose('n:clasp')
    check(g.flags.has('kept_vow') and g.bag.found.has(5),'post without Rada')
    take('ship');check(not shown('n:chart'),'need the chart first')
    take('azure');check(g.bag.quantity(23)==1,'the wet chart');take('ship');choose('n:chart')
    check(g.capacity()==5 and g.vials==5 and g.bag.quantity(23)==0,'paper boat: distinct reward')
    take('ship');check(not shown('n:chart'),'no second boat')
    at(0,g.START)
    for j in range(3):l._lamp(w.signals[j],true)
    check(g.pact.favour() and not n.living_guard() and g.flags.has('kit_watch'),'writ without guards; tools on the buckle')
    take('alarum');choose('n:writ')
    check(g.flags.has('mandate') and g.flags.has('favour') and not g.pact.favour(),'a single service')
    take('portcullis');step(.98);check(l.cargo.portcullis.open and w.valid(Vector2(0.,-5.)),'central passage opens')
    take('register');check(g.flags.has('ledger') and g.story.heading=='Вместо лоцмана','ledger without a pilot')
    at(32,Vector2(-3.2,-1.97));l.spell(l.cargo.alarum.spot);l.gust()
    check(g.mode=='play' and g.flags.has('ledger'),'remote signal is just noise')
    take('alarum');choose('n:posters')
    var xp:int=g.bag.xp
    g.command('n:posters');take('alarum')
    check(g.mode=='play' and g.flags.has('printed') and not g.flags.has('ledger') and g.flags.has('testified') and g.bag.xp==xp,'a single public notice')
    take('memorial');check(not shown('n:iva'),'no guessing without papers')
    take('diary');take('memorial');check(not shown('n:iva'),'one record is not enough')
    take('mirror')
    check(g.story.tasks().any(func(row):return row[2]=='place/memorial'),'memorial in the journal')
    g.command('read:memorial');check(not shown('n:iva'),'cannot carve the stone from the journal')
    take('memorial');choose('n:miss');check(not g.flags.has('memory'),'wrong name is harmless')
    take('memorial');choose('n:iva')
    check(g.flags.has('carved') and g.story.voices()==1 and g.bag.found.has(2),'memory without Mirena')
    take('glyph3');take('glyph1');take('glyph2');take('wind')
    take('winch');take('stone')
    check(g.story.voices()==3 and g.tracking=='king','all voices without NPCs')
    for row in g.echoes.threads():check(row[3],'resolved '+row[0])

func last_choice():
    print('No quest givers; three physical resonances, audience and roll call')
    take('spring_jar');take('pilgrims')
    take('forge_jar');g.lamp=true;take('forge');step(.45)
    take('astrolabe');take('skyweight');step(.28);take('firmament')
    check(g.flags.has('harmony') and g.pact.harmony()==3,'no living teachers required')
    take('crown');check(w.zone==3,'enter through the seal')
    at(3,Vector2(0.,-17.))
    look(b.focus_point(b.enemy('lord')))
    check(g.prompt.get('id','')=='accord','peaceful audience prompt')
    g.play_action(KEY_E)
    check(g.flags.has('accord') and g.flags.has('lord'),'peaceful audience')
    take('eclipse');check(shown('end_free') and shown('end_keep') and shown('end_names'),'all three choices unlocked')
    check(g.ui._wrap(g.story.body,646.,19).size()<=4,'last dialogue fits')
    choose('end_names')
    check(g.mode=='epilogue' and g.has_ending() and w.victory and not g.entity_by_id.eclipse.active,'third ending')
    check('Некому' in n.epilogue() and g.ui._wrap(n.epilogue(),824.,19).size()<=7,'empty world epilogue')
    g.command('after');check(g.mode=='play' and w.zone==3,'keep walking at the altar')
    store()

func tomorrow():
    g.begin(true)
    check(g.started and g.flags.has('rollcall') and w.victory and g.has_ending(),'standalone cold start after roll call')
    check(n.written()==31 and n.stones.size()==31 and n.complete() and v.local.is_empty(),'31 remembered residents')
    check(g.flags.has('printed') and g.flags.has('empty_seat') and g.flags.has('empty_post') and g.flags.has('drift') and g.flags.has('carved'),'alternative routes persisted')
    check(g.capacity()==5 and g.bag.quantity(23)==0 and not g.bag.quantity(22) and g.story.voices()==3,'no duplicate quest items')
    var old:int=g.bag.xp
    for id in n.stones:
        var e:Dictionary=n.stones[id]
        check(e.node.get_child_count()==1 and e.node.get_child(0).mesh==w.carvings['mark_'+id].mesh,'restored personal object '+id)
        check(e.node.mesh==w.carvings.tribute.mesh and not n.cast[id].node.visible and g.story.archives().has('last/'+id),'restored tribute '+id)
    take('last/host_baker');check(not shown('n:mail') and old==g.bag.xp,'revisit after relaunch')
    g.begin(false)
    check(n.stones.is_empty() and v.local.size()==20 and not g.has_ending() and g.capacity()==4,'a new save starts cleanly')
