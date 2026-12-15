extends SceneTree
## Run via transfer.py. Phase 0 runs inside the *older* project and uses
## its actual API. Phases 1 and 2 run in independent 11.0 processes, with
## only the user directory shared. Never open an existing player profile.
const Chart=preload('res://code/strata.gd')
var phase:=0
var release:=0
var checks:=0
var errors:=0
var g
var b
var a
var prev:={}

func _init():go.call_deferred()

func test(ok:bool,k:String):
    checks+=1
    if ok:return
    errors+=1;print('FAIL ',k)

func keep(k:String,value):
    var v:=str(value)
    if phase==0:prev[k]=v
    else:test(prev.get(k,'?')==v,k+' '+str(prev.get(k,null)).left(84)+' != '+v.left(84))

func save():
    g.testing=false;test(g.save_game(),'write');g.testing=true

func play():
    g.watch.clear_record();g.combat.cancel();g.menu('play')

func road():
    var w=g.land
    var slots:=0
    var other=Chart.new(b.word)
    for y in range(-6,7):
        for x in range(-6,7):
            var c:=Vector2i(x,y)
            var s=w.chart.site(c)
            test(s==other.site(c),b.headline+' identity '+s.title)
            if s.kind>=0:slots+=1
    test(slots>11 and slots<35,'sparse even on old file')
    for c in [Vector2i.ZERO,Vector2i.UP,Vector2i(0,-2),Vector2i(-1427740,5422331)]:
        var t=w.chart.terrain(w.chart.site(c));var u=other.terrain(other.site(c))
        test(t.ink==u.ink and t.v==u.v and t.paving==u.paving and t.eco==u.eco,'same terrain as brand new '+str(c))
    test(w.valid(g.pos,.31,false,w.support(g.pos),true), 'safe hero '+b.headline)
    test(g.land.zone==0 or not w.hall.links or w.hall.links.has(Vector2i(roundi(g.pos.x/12),roundi(g.pos.y/12))),'no absent chambers')
    test(Chart.parse('3.-7:11')==Vector2i(3,-7),'room syntax')
    if phase==2:test(b.latest(b.current).survey==11,'survey11')

func commit():
    if phase==1:
        var sibling:String=b._name(b.current,b.side)
        var before=FileAccess.get_sha256(sibling)
        g.clock=473.75
        save()
        test(FileAccess.get_sha256(sibling)==before and b.latest(b.current).survey==11,'old generation retained')
    if phase==2:test(abs(g.clock-473.75)<.001,'reloaded new time')
    g.command('title')

func gate(home:=false,preferred:=Vector2i.UP) -> Dictionary:
    for e in g.entities:
        if e.k=='entry' and e.site.cell==preferred and e.has('room')==home:return e
    return {}

func chapter(k:int):
    var w=g.land
    a.trail._record(w.chart.site(w.origin));play()
    test(a.chapters.has(str(k)),'story payment')

func street() -> Vector2i:
    return Vector2i(0,-2) if release>=8 else Vector2i.UP

func inside(e:Dictionary):
    if release<8:
        a.cross(e);return
    # A paired-door writer needs an actual walk through a paired doorway. Leave
    # it open in the save; both hinges must be restored on the opposite side.
    g.pos=e.landing+Chart.vector(e.site.cell,g.land.origin);g.yaw=atan2(e.out.x,e.out.y)
    g._snap_view();g.houses.Sill.swing(g.houses,e);g.houses.tick(.39)
    for k in range(62):g.walk(g.forward()*.057,.02)
    g._snap_view()
    test(g.land.zone==1 and g.land.joint and g.land.joint.clear,'walked through old open door')
    prev['ajar'+str(b.current)]=e.id

func ajar():
    if release<8:return
    test(g.land.joint and g.land.joint.clear and g.land.joint.outer.id==prev['ajar'+str(b.current)],'same hinge pair in the new terrain')

func cavern(slot:int,title:String,rune:String):
    if not phase:
        b.create(title,rune)
        a._slide(street())
        var site=g.land.chart.site(street())
        g.pos=site.p+Vector2.DOWN*10.;g._snap_view();g._detect();play()
        inside(gate(false,street()));g.land.time_of_day=20.5
        chapter(1)
        g.hp=61.;g.ash=51;g.vials=1;g.clock=73.25;g.lamp=true
        g.pos=Vector2(-.47,1.77);g.yaw=.133;g.pitch=.041;g._snap_view();save()
    else:b.open(slot)
    var w=g.land
    test(w.zone==1 and w.hall.links.size()>=9 and w.hall.site.kind==1,'underground')
    test(g.hp==61. and g.ash==51 and g.vials==1 and g.lamp,'hero')
    test(a.chapters.size()==1 and a.chapters['1']==a.under and a.opened.has(a.under) and g.flags.has('entered_'+a.under),'translated milestones')
    keep('hero'+str(slot),[g.power,g.bag.xp,g.bag.quantity(22),g.land.time_of_day,g.pos,g.yaw,g.pitch])
    ajar()
    if release>=7:keep('chamber',[hash(w.hall.links),w.hall.goal,w.hall.depth,w.hall.links.size(),w.hall.items.filter(func(e):return e.k=='verse' or e.k=='chest').map(func(e):return [e.id,e.spot])])
    if phase:
        road();test(a.under!='0.-1' and w.hall.links.size()>=21 and w.hall.exits.size()>=3,'current dungeon')
        var was=g.ash;var xp=g.bag.xp
        a.trail.action('unused');chapter(1);test(was==g.ash and xp==g.bag.xp,'no duplicated story bonus')
    print('archive ',slot,' site ',w.hall.site.title,' room ',a.under,' position ',g.pos,' #',w.hall.links.size(),' xp ',g.bag.xp)
    commit()

func hearth():
    if not phase:
        b.create('Волок','Иней')
        g.ash=45;g.vials=3;a.make_camp();g.land.time_of_day=13.02;g.bag.add(16)
        var resident=g.watch.people['folks0.0~0']
        g.names.hurt(resident,11.);play()
        g.life.supply('water');g.life.place(Vector3(.0,g.land.ground(Vector2(.0,13.2)),13.2))
        save()
    else:b.open(2)
    var w=g.land
    test(not w.zone and g.ash==42 and b.word=='Иней' and g.vials==3,'second hero')
    keep('camp',[g.pos,w.origin,w.time_of_day,a.home,g.bag.quantity(16),a.tents.size(),g.yaw,g.pitch,g.watch.people['folks0.0~0'].hp])
    if phase:
        road()
        test(a.tents.has('camp1') and a.places.has(a.home) and g.entity_by_id.has('camp1'),'lit hearth')
        var e=g.life.cargo.supply_water
        test(not e.spent and e.zone==0 and absf(e.spot.y-w.ground(e.xy))<.02,'water jar re-bedded')
        if phase==2:
            a._slide(Vector2i(8,-7));test(e.spent and a.left_behind.has(e.id),'packed at a great distance')
            a._slide(Vector2i.ZERO);test(not e.spent and e.xy.distance_to(Vector2(.0,13.2))<.08,'unpacked outdoors')
    print('camp ',a.home,' hero ',g.pos,' tents ',a.tents,' jar ',g.life.cargo.supply_water.spot)
    commit()

func rented():
    if not phase:
        b.create('Дом','Равенна');a._slide(street())
        var e:=gate(true,street())
        test(not e.is_empty(),'lease exists')
        if not e:return
        prev.flat=e.room;prev.label=e.target
        inside(e);g.land.time_of_day=8.75
        g.ash=87;g.flags['commission/'+g.watch.local[0].id]=true
        test(g.life.supply('water') and g.life.place(Vector3(.0,.0,g.pos.y-.9)),'put the jar on the leased floor')
        save()
    else:b.open(3)
    var w=g.land
    ajar()
    test(w.zone==1 and a.under.ends_with(':'+prev.flat) and prev.label==w.hall.title and g.ash==87,'lease')
    test(g.flags.has('commission/'+g.watch.local[0].id),'commission')
    var e=g.life.cargo.supply_water
    test(not e.spent and e.zone==1 and e.node.visible,'inside jar')
    if phase:
        test(a.under=='0.-2:'+prev.flat and w.origin==Vector2i(0,-2),'relocated lease key')
        road()
    print('lease ',a.under,' ',w.hall.title,' at ',g.pos,' jar ',e.spot)
    commit()

func go():
    var args:=OS.get_cmdline_user_args()
    var root_path:=OS.get_environment('XDG_DATA_HOME')
    if OS.get_environment('ASHBELL_SAVE_QA')!='1' or not 'ashbell-test-renew-' in root_path or not OS.get_user_data_dir().begins_with(root_path+'/'):
        quit(5);return
    if args.size()!=2 or not args[0] in ['0','1','2'] or not args[1] in ['6','7','8','9','10']:
        quit(5);return
    phase=int(args[0]);release=int(args[1])
    var v=ProjectSettings.get_setting('application/config/version')
    if v!=(str(release)+'.0' if phase==0 else '11.0'):
        quit(6);return
    var receipt='user://old.json'
    if phase==0 and (FileAccess.file_exists(receipt) or FileAccess.file_exists('user://ashbell_1.save') or DirAccess.dir_exists_absolute('user://marches')):
        quit(5);return
    if phase>0:prev=JSON.parse_string(FileAccess.get_file_as_string(receipt))
    seed(77359)
    g=load('res://valley.tscn').instantiate();g.testing=true
    root.add_child(g);g.set_process(false);b=g.book;b.staged=false;a=g.atlas
    test(v==(str(release)+'.0' if phase==0 else '11.0'),'version')
    g.begin(phase!=0)
    if not phase:
        g.story.interact(g.entity_by_id.chest0)
        g.flags.sung=true;g.story.collect('wind')
        g.names.hurt(g.names.cast.miller,13.);g.combat.danger=0.;g.watch.clear_record()
        g.land.time_of_day=22.431;g.lamp=true;g.hp=67.;g.vials=2
        g._relocate(0,Vector2(.88,87.26),-.37,.134,true)
        save()
    test(g.lamp and g.hp==67. and g.vials==2,'equipment')
    test(g.flags.has('chest0') and g.flags.has('sung') and g.flags.has('wind') and g.story.voices()==1,'saved voices')
    keep('campaign',[g.names.cast.miller.hp,g.land.time_of_day,g.pos,g.yaw,g.pitch,g.bag.xp,g.bag.slots])
    if phase==1:save()
    var campaign:=FileAccess.get_sha256(g.SAVE)
    g.menu('title');b.scan()
    if phase:test(b.rows.size()==3,'three original world records')
    cavern(1,'Договор','Равенна');await process_frame
    hearth();await process_frame
    if release==6:cavern(3,'Переезд','Ярь')
    else:rented()
    await process_frame
    if not phase:
        var file=FileAccess.open(receipt,FileAccess.WRITE);file.store_string(JSON.stringify(prev));file.close()
    test(FileAccess.get_sha256(g.SAVE)==campaign,'campaign bytes')
    print('PASS v',v,' ',checks-errors,'/',checks,'  ERRORS=',errors)
    g.free();quit(1 if errors else 0)
