extends Control
## Single-player controller. Simulation is independent of the low-resolution world canvas.
const LAND=preload("res://code/land.gd")
const SOUND=preload("res://code/music.gd")
const TALES=preload("res://code/tales.gd")
const BATTLE=preload("res://code/battle.gd")
const INTERFACE=preload("res://code/interface.gd")
const SAVE="user://ashbell_1.save"
const SETTINGS="user://preferences.cfg"
const START=Vector2(-.74,101.34)
var INDOOR_SPAWN=[Vector2.ZERO,Vector2(0.,21.21),Vector2(0.,12.9),Vector2(0.,22.15),Vector2(0.,11.6)]
var ENTRIES=["","crypt","manor","crown","grotto"]
var ROOM_NAMES=["Вейра","Склеп девяти свечей","Поместье Мирены","Тронный собор","Лазурный провал"]
var DESCRIPTORS=["ДОЛИНА","ЗАЛ КАМЕННОГО ЯЗЫКА","СЕВЕРНАЯ ГАЛЕРЕЯ","ИГЛЫ ЗАТМЕНИЯ","ЗА СИНЕЙ ЧАШЕЙ"]
const TIPS=["W A S D   идти      ·      Мышь   осмотреться      ·      Shift   бежать", "E   действие    ·    I   сумка и навыки    ·    M   карта    ·    J   дневник", "B   красться     ·     G   взять    ·    T   бросить    ·    Пробел   прыжок    ·    F   свет"]
var land:=LAND.new()
var sound:=SOUND.new()
var book:=preload("res://code/worlds.gd").new()
var sail:=preload('res://code/voyage.gd').new()
var atlas:=preload("res://code/atlas.gd").new()
var story:=TALES.new()
var houses:=preload("res://code/dwellings.gd").new()
var combat:=BATTLE.new()
var life:=preload("res://code/life.gd").new()
var watch:=preload("res://code/vigil.gd").new()
var pact:=preload("res://code/pact.gd").new()
var echoes:=preload("res://code/echoes.gd").new()
var names:=preload("res://code/names.gd").new()
var bag:=preload("res://code/satchel.gd").new()
var low:=false
var crouch:=0.
var feet:=0.
var air_speed:=0.
var landed:=true
var ui:=INTERFACE.new()
var pad:=preload("res://code/touch.gd").new()
var screen:=SubViewport.new()
var plate:=SubViewport.new()
var folio:=ShaderMaterial.new()
var atelier=preload("res://code/atelier.gd").new()
var lab=preload("res://code/laboratory.gd").new()
var scout=preload("res://code/scout.gd").new()
var testing:=false
var initialized:=false
var started:=false
var save_exists:=false
var leaving:=false
var coarse:=true
var swift:=false
var menu_history:="title"
var mode:="title"
var tip_timer:=0.
var toast_text:=""
var toast_time:=0.
var place_name:=""
var place_label:=""
var place_time:=0.
var tracking:=""
var waypoint:=Vector2.ZERO
var has_mark:=false
var fade:=0.
var clock:=0.
var real_time:=0.
var elapsed:=0.
var avatar_shift:=0.
var impulse:=0.
var checkpoint:=""
var melody:=0
var dirty:=false
var since_save:=0.
var save_flash:=0.
var interact_cool:=0.
var arrival_grace:=0.
var prompt:Dictionary={}
var entities:=[]
var entity_by_id:Dictionary={}
var flags:Dictionary={}
var pos:=START
var yaw:=-.02
var pitch:=.065
var pace:=0.
var vel:=Vector2.ZERO
var stride:=0.
var step_time:=0.
var reach_time:=0.
var cam_floor:=0.
var hp:=100.
var mana:=100.
var power:=0
var vials:=4
var ash:=0
var relics:=0
var lamp:=false
var lamp_fade:=0.
var photo:=false
var sensitivity:=.0026
var field_of_view:=58.
var head_motion:=.28
var gentle:=false
var journal_tab:=0
var note_page:=0
var mouse_delta:=Vector2.ZERO
var capture_frames:=0
var web_drag:=false
var pointer_free:=false

func _ready():
    if DisplayServer.get_name()!="headless":DisplayServer.window_set_title("Ashbell · Пепельный ветер")
    Engine.max_fps=90
    pad.prepare(self)
    lab.g=self;scout.g=self
    book.prepare(self);atlas.prepare(self)
    pointer_free=pad.enabled or OS.get_cmdline_user_args().has("--drag-look")
    # Fixed perspective → two-by-two samples per ink cell → integer-scaled display.
    plate.size=Vector2i(384,216)
    plate.gui_disable_input=true
    plate.disable_3d=true
    plate.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    add_child(plate)
    screen.size=plate.size*2
    screen.own_world_3d=true
    screen.audio_listener_enable_3d=true
    screen.gui_disable_input=true
    screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    plate.add_child(screen)
    var canvas:=TextureRect.new()
    canvas.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    canvas.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    canvas.texture=screen.get_texture()
    folio.shader=preload("res://shaders/folio.gdshader")
    canvas.material=folio
    plate.add_child(canvas)
    var display:=TextureRect.new()
    display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    display.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    display.texture=plate.get_texture()
    display.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(display)
    screen.add_child(land)
    add_child(sound)
    sound.silent=testing or DisplayServer.get_name()=="headless"
    load_settings()
    _render_size()
    land.create_world()
    land.add_details()
    sound.listen(land)
    story.prepare(self)
    houses.prepare(self)
    _place_entities()
    combat.prepare(self)
    pact.prepare(self)
    watch.prepare(self)
    names.prepare(self)
    life.prepare(self)
    bag.prepare(self)
    echoes.prepare(self)
    sail.prepare(self)
    add_child(ui)
    ui.prepare(self)
    save_exists=not testing and FileAccess.file_exists(SAVE)
    initialized=true
    if not testing and not OS.has_feature("web"):get_tree().auto_accept_quit=false
    if not OS.has_feature("web"):sound.start()
    _title_view()
    land.atmosphere_update(0.)
    get_window().focus_exited.connect(_focus_out)

func _title_view():
    if land.zone!=0:land.set_zone(0)
    var front:=Vector2(-.54,101.39)
    land.camera.position=Vector3(front.x,land.ground(front)+1.6,front.y)
    _bearing(.234+.024*sin(clock*.141),.061+.006*sin(clock*.19),field_of_view)
    land.time_of_day=10.58

func _focus_out():
    if initialized:lab.pointer=lab.NO_POINTER
    if initialized and not testing and mode=="play":menu("pause")

func _notification(what):
    if not initialized or testing:return
    if what==NOTIFICATION_WM_CLOSE_REQUEST:_close()
    elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
        if mode=="title":_close()
        else:back()
    elif what==NOTIFICATION_APPLICATION_PAUSED:
        if mode=="debug":store_settings()
        if started and combat.danger<=0. and hp>0.:save_game()
        if mode=="play":menu("pause")

func _close():
    if leaving:return
    leaving=true
    if mode=="debug":store_settings()
    if started and combat.danger<=0. and hp>0.:save_game()
    set_process(false)
    set_process_input(false)
    sound.shutdown()
    # Give the mixer a few callbacks to release the Vorbis playback instances.
    await get_tree().create_timer(.28).timeout
    get_tree().quit()

func _render_size():
    plate.size=Vector2i(384,216) if coarse else Vector2i(576,324)
    screen.size=plate.size if swift else plate.size*2
    folio.set_shader_parameter("cell",Vector2.ONE/Vector2(plate.size))
    land.set_budget(swift)
    atelier.bind(self)

func _bearing(turn:float,tilt:float,degrees:float):
    # Exactly one rectilinear projection. Walking, looking up, dash and hit reactions
    # cannot change the focal length. No rolling, snapping or post-process warp.
    if land.camera.fov!=degrees:land.camera.fov=degrees
    land.camera.rotation=Vector3(tilt,turn,0.)

func ink_position(pt:Vector3) -> Vector2:
    return land.camera.unproject_position(land.tripod.transform*pt)*Vector2(1152,648)/Vector2(screen.size)

func _place_entities():
    for a in land.data.entities:
        var e:Dictionary=a.duplicate()
        e.zone=int(e.zone)
        e.spot=Vector3(a.pt[0],a.pt[1],a.pt[2])
        e.xy=Vector2(a.pt[0],a.pt[2])
        e.node=null
        e.ray=null
        e.grounding=null
        e.extra=null
        e.active=true
        e.visible=true
        e.size=1.
        var key:=""
        var variant:=8
        var halo:=.0
        var cast_shadow:=.0
        match a.k:
            "npc":
                e.size=a["size"]
                e.node=land.performer(a.id,e.spot,e.size,e.zone)
                cast_shadow=1.44
                # Rada watches the southern lane, Savva the path to the mill.
                e.node.rotation.y={"roadkeeper":.46,"miller":1.12,"widow":.0}[a.id]
            "page","memento":
                key="page"
                e.size=.44
                halo=.82
            "chest":
                e.size=.96
                halo=1.28
                cast_shadow=1.69
            "seal","ending":
                key="voice" if a.k=="seal" else "lancets"
                e.size=1.27 if a.k=="seal" else .491
                halo=3.62
                variant=8
            "glyph":
                e.ray=land.thing("halo",e.spot+Vector3(0,2.01,-1.15),3.1,15,e.zone)
            "herb":
                key="balsam"
                e.size=.64
                halo=.79
            "lever":
                e.size=1.35
                halo=1.45
        houses.place(e)
        if key!="":e.node=land.thing(key,e.spot,e.size,variant,e.zone)
        if halo>0.:
            e.ray=land.thing("halo",e.spot+Vector3.UP*e.size*.58,halo,15 if a.k=="seal" else 14,e.zone)
        if cast_shadow>0.:e.grounding=land.shadow_marker(e.spot,cast_shadow,e.zone)
        entities.append(e)
        if e.id!="leave":entity_by_id[e.id]=e
    sync_entities()
    houses.reset()

func sync_entities():
    if land.frontier:atlas.sync();return
    land.is_locked=not flags.has("winch")
    land.victory=has_ending()
    land.occupied.clear()
    for e in entities:
        var seen:=flags.has(e.id)
        var active:=true
        var shown:=true
        match e.k:
            "chest","grille","lever":active=not seen
            "crate","tool":
                active=not seen
                shown=active
                if e.extra:e.extra.visible=shown
            "glyph":
                shown=flags.has("sung") or story.VERSES.find(int(e.tone))<melody
            "wheel":active=false
            "herb":
                active=not seen
                shown=active
            "seal":
                active=not seen and (e.id!="wind" or flags.has("sung"))
                shown=active
            "ending":
                active=flags.has("lord") and not has_ending()
                shown=active
            "gate":active=land.is_locked
            "npc":
                active=not flags.has("lost/"+e.id)
                if active and e.zone==land.zone:land.occupied.append(e.xy)
                shown=active
        e.active=active
        e.visible=shown
        if e.node:
            if e.k in ["gate","grille"]:e.node.visible=active or e.slide<1.
            else:e.node.visible=shown
        if e.ray:e.ray.visible=shown and active and not seen
        if e.grounding:e.grounding.visible=shown
    houses.rebuild_blocks()
    prompt={}

func animate_entities():
    if mode=="talk" and story.portrait=="citizen" and pact.speaker:
        var a:Dictionary=pact.speaker
        if a.alive:land.gesture(a.node,"speak",0)
    if land.frontier:return
    for e in entities:
        if e.zone!=land.zone or not e.visible or not e.node:continue
        match e.k:
            "npc":
                var speaking:bool=mode=="talk" and story.portrait==e.id
                if e.ache>0.:land.gesture(e.node,"hurt",int(e.ache<.1),19)
                elif speaking:land.gesture(e.node,"speak",0)
                else:land.gesture(e.node,"wait",floori(clock+absf(e.xy.x)*.61))

func forward() -> Vector2:return Vector2(-sin(yaw),-cos(yaw))
func max_hp() -> float:return 100.+relics*12.+bag.ranks[0]*10.
func max_mana() -> float:return 100.+bag.ranks[1]*12.
func capacity() -> int:
    if land.frontier:return 5 if atlas.chapters.has("2") else 4
    return 6 if flags.has("savva_done") else (5 if flags.has("drift") else 4)
func upgrade_cost() -> int:return [6,10,14,18,999][clampi(power,0,4)]
func has_ending() -> bool:return flags.has("freed") or flags.has("oath") or flags.has("rollcall")

func toast(line:String,duration:float=2.24):
    toast_text=line
    toast_time=duration

func landmark(location:String,region:String="ДОЛИНА ВЕЙРА"):
    place_name=location
    place_label=region
    place_time=4.22

func _detect():
    if land.frontier:atlas.detect();sail.offer();return
    prompt={}
    var best:=999.
    var facing:=forward()
    for e in entities:
        if not e.active or e.zone!=land.zone or not houses.can_offer(e):continue
        if e.k in ["herb","crate","chest","lever","page","tool","memento"] and pitch>.48:continue
        var offset:Vector2=e.xy-pos
        var reach:=2.62
        if e.k in ["portal","glyph","gate","return"]:reach=3.36
        if e.k=="herb":reach=2.31
        if e.k=="crate":reach=2.93
        if e.k=="grille":reach=2.44
        if e.k=="npc":reach=3.24
        var d:=offset.length()
        if d>reach:continue
        var alignment:=facing.dot(offset.normalized())
        if d>.94 and alignment<.21:continue
        var cost:=d+(1.-alignment)*1.13
        if e.k=="herb":cost+=.48
        if e.k=="tool":cost-=.156
        if e.k=="crate":
            var loc:Vector3=e.spot+Vector3.UP*(e.height*.62)
            if not land.trace(land.camera.position,loc,1.04):continue
            var aim:float=-land.camera.transform.basis.z.dot(land.camera.position.direction_to(loc))
            cost+=.11 if e.stack else .16+(1.-aim)*1.94
        if e.k=="memento":cost+=.09
        if cost<best:
            best=cost
            prompt=e
    prompt=names.offer(life.offer(prompt))
    sail.offer()
    if land.zone==0:
        for pin in land.data.pins:
            var key:String="seen_"+str(pin.id)
            if flags.has(key): continue
            var d:=pos.distance_to(Vector2(pin.x,pin.z))
            if d<pin["size"]:
                flags[key]=true
                dirty=true
                sound.play("found",.44,.86)
                landmark(pin.name,"ДОЛИНА ВЕЙРА")
        if has_mark and tracking.begins_with("person/"):
            var who:String=tracking.get_slice("/",1)
            if watch.people.has(who) and watch.people[who].zone==0:waypoint=watch.people[who].p
        if has_mark and pos.distance_to(waypoint)<(2.2 if tracking.get_slice("/",0) in ["person","last"] else 4.2):
            tracking=""
            has_mark=false
            toast("Вы на месте",1.63)
    if land.zone==3 and flags.has("lord") and not has_ending() and pos.y< -26. and not flags.has("saw_altar"):
        flags.saw_altar=true
        toast("Откройте окно рассвета между свечами",3.5)

func _snap_view():
    last_floor=land.support(pos)
    swimming=land.zone==0 and last_floor<=FLOAT_LINE
    feet=FLOAT_LINE if swimming else last_floor
    if swimming or feet<-.15:low=false
    splash=0.;stroke=0.;swim_distance=0.;wet_stride=0.;buffer=0.;coyote=0.
    air_speed=0.
    landed=true
    crouch=1. if low else 0.
    cam_floor=feet
    vel=Vector2.ZERO
    step_time=0.
    reach_time=0.
    pace=0.
    stride=0.
    impulse=0.
    lamp_fade=1.0 if lamp else 0.
    _camera(0.)
    animate_entities()

func _relocate(zone:int,spawn:Vector2,angle:float,look:=.057,restore:=false,ajar:=""):
    houses.Sill.unhook(houses)
    land.levels[zone].transform=Transform3D.IDENTITY
    pad.reset()
    sound.offstage()
    land.set_zone(zone)
    sync_entities()
    houses.reset()
    if restore:houses.restore_door(ajar)
    arrival_grace=.0
    pos=spawn
    feet=land.ground(pos)
    watch.arrive()
    life.arrive()
    # Restoring a position on a crate is different from arriving at a door
    # which was blocked from outside. Preserve elevation only on resume.
    if not (restore and land.valid(spawn,.31,false,land.support(spawn),true)):
        pos=land.free_spot(spawn)
    yaw=angle
    pitch=look
    combat.reset()
    _snap_view()
    fade=.69
    tip_timer=0.
    interact_cool=.43
    place_time=0.
    toast_time=0.
    mouse_delta=Vector2.ZERO
    _detect()

func transport(id:String,from_death:=false):
    if sail.rowing:
        if not from_death:toast('Сначала сойдите на берег.');return
        sail._give_back();sail.sync()
    if land.frontier:atlas.travel(atlas.home,from_death);return
    if not from_death:
        if combat.danger>.01 or watch.hunting or land.zone!=0:
            toast(" Переход доступен в долине вне боя ",2.1)
            return
        if not flags.has("rest_"+id):return
    var spawn:=START
    if entity_by_id.has(id):spawn=entity_by_id[id].xy+Vector2.DOWN*1.25
    _relocate(0,spawn,0.)
    menu("play")
    checkpoint=id
    hp=max_hp()
    vials=capacity()
    mana=max_mana()
    sound.play("travel",.71)
    landmark(entity_by_id[id].name if entity_by_id.has(id) else "Златолесье","СВЯТИЛИЩЕ" if not from_death else "СВЕТ ВЕРНУЛСЯ")
    save_game()

func mark(id:String):
    if id=="":
        tracking=""
        has_mark=false
    else:
        if pact.marker(id):
            menu("play")
            return
        for pin in land.data.pins:
            if pin.id==id:
                waypoint=Vector2(pin.x,pin.z)
                has_mark=true
                tracking=id
                toast("Отмечено: "+pin.name,2.74)
        if id=="dawn" and not flags.has("met_rada") and not names.gone("roadkeeper"):waypoint=entity_by_id.roadkeeper.xy
    menu("play")

func collapse():
    menu("fallen")
    sound.play("loss",.81)

func load_settings():
    if testing:return
    var config:=ConfigFile.new()
    if config.load(SETTINGS)!=OK:return
    atelier.read(config)
    sensitivity=clampf(config.get_value("view","mouse",sensitivity),.0009,.006)
    field_of_view=clampf(config.get_value("view","fov",field_of_view),50.,86.)
    head_motion=clampf(config.get_value("view","step",head_motion),0.,1.)
    sound.gain=clampf(config.get_value("mix","fx",sound.gain),0.,1.)
    sound.fx_level=clampf(config.get_value("mix","effects",sound.fx_level),0.,1.)
    sound.music_level=clampf(config.get_value("mix","music",sound.music_level),0.,1.)
    if config.get_value("view","edition",1)>=3:
        coarse=config.get_value("view","coarse",coarse)
        swift=coarse and config.get_value("view","swift",false)
    # Adopt the new defaults for unmodified v1 profiles, but keep deliberate choices.
    if not config.has_section_key("view","edition"):
        if is_equal_approx(field_of_view,63.):field_of_view=53.
        if is_equal_approx(head_motion,.7):head_motion=.46
    gentle=config.get_value("play","gentle",false)

func store_settings():
    if testing:return
    var config:=ConfigFile.new()
    config.set_value("view","edition",6)
    config.set_value("view","coarse",coarse)
    config.set_value("view","swift",swift)
    config.set_value("view","mouse",sensitivity)
    config.set_value("view","fov",field_of_view)
    config.set_value("view","step",head_motion)
    config.set_value("mix","fx",sound.gain)
    config.set_value("mix","effects",sound.fx_level)
    config.set_value("mix","music",sound.music_level)
    config.set_value("play","gentle",gentle)
    atelier.write(config)
    config.save(SETTINGS)

func save_game(announced:=false) -> bool:
    if not initialized or not started or hp<=0. or combat.danger>0. or watch.hunting or life.thrown or not landed or scout.flying:
        if announced:toast("Сохранение недоступно в прыжке, при броске, в бою и в погоне")
        return false
    bag.settle()
    if land.frontier:
        if not atlas.store():
            toast("Не удалось записать мир",3.2)
            return false
        dirty=false;since_save=.0;save_flash=1.55 if announced else .9
        if announced:toast("Мир сохранён: "+book.headline,1.85)
        return true
    var record={"v":1,"sea":sail.state(),"ajar":houses.held_door(),"fates":names.state(),"satchel":bag.state(),"zone":land.zone,"pos":[pos.x,pos.y],"yaw":yaw,"pitch":pitch,"time":land.time_of_day,"elapsed":elapsed,"flags":flags,"health":hp,"mana":mana,"vials":vials,"relics":relics,"power":power,"ash":ash,"lamp":lamp,"checkpoint":checkpoint,"tracking":tracking,"custom":[waypoint.x,waypoint.y],"mark":has_mark,"living":life.state(),"watch":watch.state(),"low":low}
    if not testing:
        var handle:=FileAccess.open(SAVE,FileAccess.WRITE)
        if not handle:
            toast("Не удалось записать сохранение")
            return false
        handle.store_string(JSON.stringify(record))
        handle.close()
        save_exists=true
    dirty=false
    since_save=0.
    save_flash=1.55 if announced else .9
    if announced:toast("Путь сохранён",1.85)
    return true

func _read_game() -> bool:
    if not FileAccess.file_exists(SAVE):return false
    var info=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
    if not info is Dictionary or info.get("v",0)!=1 or not info.has("pos") or not info.has("zone"):return false
    if info.zone<0 or info.zone>=land.levels.size():return false
    flags=info.flags
    # Old one-door items become reusable tools, including their XP receipts.
    for item in [["time_key","kit_inn"],["water_key","kit_mill"],["captain_key","kit_watch"]]:
        if not flags.has(item[0]):continue
        flags.erase(item[0])
        flags[item[1]]=true
        var earned:Dictionary=info.get("satchel",{}).get("awarded",{})
        if earned.has(item[0]):
            earned.erase(item[0]);earned[item[1]]=true
    ash=int(info.ash)
    relics=int(info.relics)
    power=int(info.power)
    vials=int(info.vials)
    lamp=info.lamp
    checkpoint=info.checkpoint
    elapsed=info.elapsed
    land.time_of_day=info.time
    hp=info.health
    bag.restore(info.get("satchel",{}))
    hp=clampf(hp,.01,max_hp())
    mana=clampf(info.mana,0.,max_mana())
    tracking=info.get("tracking","")
    if info.has("custom"):waypoint=Vector2(info.custom[0],info.custom[1])
    has_mark=info.get("mark",false)
    low=info.get("low",false)
    land.set_zone(int(info.zone))
    sync_entities()
    watch.load_state(info.get("watch",{}))
    names.restore(info.get("fates",{}))
    life.load_state(info.get("living",{}))
    _relocate(info.zone,Vector2(info.pos[0],info.pos[1]),info.yaw,info.pitch,true,info.get("ajar",""))
    sail.restore(info.get('sea',{}))
    if not land.valid(pos,.31,false,feet,true):transport(checkpoint,true)
    return true

func begin(load_saved:=false):
    sail.reset()
    flags={}
    checkpoint=""
    elapsed=0.
    lamp=false
    power=0
    bag.restore({})
    relics=0
    hp=100.
    mana=100.
    vials=4
    ash=0
    has_mark=false
    tracking=""
    photo=false
    low=false
    melody=0
    journal_tab=0
    note_page=0
    sound.start()
    if load_saved:
        if not _read_game():
            toast("Не удалось прочесть сохранение",3.5)
            return
        landmark(ROOM_NAMES[land.zone],"ПРОДОЛЖЕНИЕ ПУТИ")
    else:
        # Enter in daylight. Existing journeys retain the hour from their slot.
        land.time_of_day=14.5
        land.set_zone(0)
        sync_entities()
        watch.load_state({})
        names.restore({})
        life.load_state({})
        _relocate(0,START,-.019,.07)
        tip_timer=16.7
        landmark("Долина Вейра","ПЕПЕЛЬНЫЙ ВЕТЕР")
    started=true
    menu("play")
    dirty=false
    since_save=0.
    if not load_saved:save_game()
    sound.play("touch",.48)

func menu(next:String):
    var previous:=mode
    if previous=="map" and land.frontier:atlas.desk.cuttings.clear()
    if mode=="debug" and next!="debug":lab.leave()
    if next=="title":scout.flying=false;sail.reset()
    if land.frontier and next=="title":atlas.leave()
    if land.frontier and next=="map":atlas.desk.open()
    pad.reset()
    if next in ["help","settings"] and previous!="debug":menu_history=mode
    if next=="bag":
        bag.old_mode="pause" if mode=="pause" else "play"
        bag.settle()
        bag.message=""
        bag.banner_time=.0
    if mode=="talk" and (next=="play" or land.frontier and next!="talk"):sync_entities()
    if next!="play":
        combat.held=false
        combat.guarding=false
        combat.ward=false
        web_drag=false
        if not testing:
            # Request capture on the actual click, not from a later frame.
            Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if next in ["passage","crossing"] and not pointer_free else Input.MOUSE_MODE_VISIBLE
    elif not testing and not pointer_free:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    mouse_delta=Vector2.ZERO
    capture_frames=3 if next=="play" and mode!="play" and not pointer_free else 0
    mode=next
    screen.render_target_update_mode=SubViewport.UPDATE_ONCE if started and mode in ["pause","map","journal","settings","help","fallen","bag","worlds","genesis","shelve","depart","tickets"] else SubViewport.UPDATE_ALWAYS
    if mode=="debug":screen.render_target_update_mode=SubViewport.UPDATE_ONCE
    if mode=="passage":screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
    plate.render_target_update_mode=screen.render_target_update_mode
    ui.reset_focus()
    if next=="debug":lab.enter(previous)
    if next=="bag":ui.selected=1+bag.page
    if mode=="title":
        sound.offstage()
        started=false
        photo=false
        combat.cancel()
        flags={}
        has_mark=false
        tracking=""
        low=false
        swimming=false
        houses.Sill.unhook(houses)
        land.wake=Vector4.ZERO
        land.set_zone(0)
        sync_entities()
        watch.load_state({})
        names.restore({})
        life.load_state({})
        sync_entities()
        combat.reset()
        place_time=0.
        toast_time=0.
        _title_view()

func back():
    match mode:
        "debug":lab.back()
        "title","fallen","passage","crossing":pass
        "tickets":
            if sail.selection>=0:sail.order('s:back')
            else:menu('play')
        "worlds":menu(book.source)
        "depart":menu("pause")
        "genesis","shelve":
            if mode=="genesis" and book.field>=0:book.action("w:done")
            else:menu("worlds")
        "settings","help":
            store_settings()
            menu(menu_history)
        "play":menu("pause")
        "bag":menu(bag.old_mode)
        "confirm":menu("title")
        "epilogue":
            menu("play")
        "talk":
            if story.actions.any(func(row):return row[0]=="v:run"):watch.escape()
            if not story.actions.is_empty() and story.actions[0][0]=="journal_notes":menu("journal")
            else:menu("play")
        _:menu("play")

func command(id:String):
    if id=="" or mode in ["passage","crossing"]:return
    sound.start()
    if id!="quit":sound.play("hint",.16,1.1 if id!="resume" else .84)
    if id.begins_with('s:'):sail.order(id);return
    if id.begins_with("d:") and mode=="debug":lab.action(id);return
    if mode=="map" and scout.warp:
        var key:=id.get_slice(":",1)
        if id=="warp_off":scout.warp=false;ui.reset_focus();return
        if id.begins_with("fast:") and entity_by_id.has(key):
            scout.travel(entity_by_id[key].xy);return
        if id.begins_with("track:"):
            for pin in land.data.pins:
                if pin.id==key:scout.travel(Vector2(pin.x,pin.z));return
            for wick in land.signals:
                if wick.id==key:scout.travel(wick.xy);return
    if id.begins_with("w:"):
        book.action(id);return
    if id.begins_with("m:") and land.frontier:
        atlas.trail.action(id);return
    if id.begins_with("n:"):
        names.action(id.trim_prefix("n:"))
        return
    if id.begins_with("e:"):
        echoes.action(id.trim_prefix("e:"))
        return
    if id.begins_with("bag:"):
        bag.action(id.trim_prefix("bag:"))
        return
    if id.begins_with("v:"):
        pact.action(id.trim_prefix("v:"))
        return
    if id.begins_with("track:"):
        mark(id.get_slice(":",1))
        return
    if id.begins_with("fast:"):
        transport(id.get_slice(":",1))
        return
    if id.begins_with("read:"):
        story.read(id.get_slice(":",1),true)
        return
    if id.begins_with("set:"):
        var step:=float(id.get_slice(":",2))
        match id.get_slice(":",1):
            "fov":field_of_view=clampf(field_of_view+step*3.,51.,84.)
            "sens":sensitivity=clampf(sensitivity+step*.00034,.0009,.006)
            "bob":head_motion=clampf(head_motion+step*.1,0.,1.)
            "gain":sound.gain=clampf(sound.gain+step*.1,0.,1.)
            "effects":sound.fx_level=clampf(sound.fx_level+step*.1,0.,1.)
            "music":sound.music_level=clampf(sound.music_level+step*.1,0.,1.)
        return
    match id:
        "new":
            if save_exists:menu("confirm")
            else:begin(false)
        "reset":begin(false)
        "continue":begin(true)
        "help":
            ui.tricks=false
            menu("help")
        "tricks","how":
            ui.tricks=id=="tricks"
            ui.reset_focus()
        "settings","map","journal","pause","bag","debug":menu(id)
        "resume":menu("play")
        "back":back()
        "journal_pages":
            journal_tab=0
            menu("journal")
        "prev_page","next_page":
            var total:=maxi(1,ceili(story.archives().size()/10.))
            note_page=posmod(note_page+(-1 if id=="prev_page" else 1),total)
            sound.play("leaf",.27)
        "threads":
            journal_tab=3
            menu("journal")
        "journal_notes":
            journal_tab=1
            menu("journal")
        "save":
            if save_game(true):menu("play")
        "title":
            if scout.flying:
                menu("title");return
            if started and land.frontier:
                if not save_game():menu("depart");return
            elif started and combat.danger<=0. and hp>0.:save_game()
            menu("title")
        "return_title":menu("title")
        "respawn":transport(checkpoint,true)
        "remove":mark("")
        "after":
            menu("play")
        "storymode":gentle=not gentle
        "full":_fullscreen()
        "pixels":
            # Crisp ink (default) → single sample → fine ink → crisp ink.
            if swift:
                swift=false
                coarse=false
            elif coarse:swift=true
            else:coarse=true
            _render_size()
        "quit":_close()
        _:story.action(id)

func _fullscreen():
    if testing:return
    if pointer_free:
        toast("Откройте игру в отдельном окне")
        return
    if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
    else:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _axis(a:Key,b:Key) -> float:return float(Input.is_physical_key_pressed(a))-float(Input.is_physical_key_pressed(b))
func _move_dir() -> Vector2:
    var f:=forward()
    var v:=_axis(KEY_W,KEY_S)*f+_axis(KEY_D,KEY_A)*Vector2(-f.y,f.x)
    if v!=Vector2.ZERO:return v.normalized()
    return -pad.axes.y*f+pad.axes.x*Vector2(-f.y,f.x)

# A newly locked cursor can report a synthetic jump from a menu button
# to the window origin, especially after reloading a browser tab. Only a
# large first sample qualifies; preserve small input and later fast turns.
func _mouse_look(motion:Vector2):
    if capture_frames>0 and not motion.is_zero_approx():
        capture_frames=0
        if motion.length_squared()>180.*180.:return
    mouse_delta+=motion

func _input(event):
    if not initialized or mode in ["passage","crossing"]:return
    if event is InputEventScreenTouch or event is InputEventScreenDrag:
        pad.consume(event)
        return
    # Do not turn an emulated release on a button into a second game action.
    if pad.enabled and event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:return
    if event is InputEventMouseMotion:
        if mode=="debug" and lab.motion(event.position,-1):return
        if mode=="play":
            if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or web_drag:_mouse_look(event.relative)
        else:ui.hover(event.position)
        return
    if event is InputEventMouseButton:
        var down:bool=event.pressed
        if down:sound.start()
        if mode=="debug" and event.button_index==MOUSE_BUTTON_LEFT:
            if not down:lab.release(-1)
            elif lab.press(event.position,-1):return
        if not down:
            if event.button_index==MOUSE_BUTTON_LEFT:combat.held=false
            if event.button_index==MOUSE_BUTTON_RIGHT:combat.guarding=false
            if event.button_index==MOUSE_BUTTON_MIDDLE:web_drag=false
        if mode!="play":
            if down and event.button_index==MOUSE_BUTTON_LEFT:ui.click(event.position)
            if down and event.button_index==MOUSE_BUTTON_RIGHT:back()
        elif down:
            if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and not testing and not pointer_free:
                capture_frames=3
                Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
            if (scout.flying or sail.rowing) and event.button_index!=MOUSE_BUTTON_MIDDLE:return
            match event.button_index:
                MOUSE_BUTTON_LEFT:combat.cast_spell()
                MOUSE_BUTTON_RIGHT:combat.start_ward()
                MOUSE_BUTTON_MIDDLE:web_drag=true
        return
    if not event is InputEventKey:return
    var key:int=event.physical_keycode if event.physical_keycode else event.keycode
    if not event.pressed:
        if key==KEY_Z:combat.held=false
        if key==KEY_X:combat.guarding=false
        return
    if mode=="genesis" and book.typed(event):return
    if event.echo:return
    sound.start()
    if key==KEY_F11:
        _fullscreen()
        return
    if key==KEY_ESCAPE or key==KEY_P and mode in ["play","pause"]:
        back()
        return
    if key==KEY_F3 and mode in ["play","pause","title","settings","debug"]:
        if mode=="debug":menu("play" if started else lab.last)
        else:menu("debug")
        return
    if mode=="debug":
        if key==KEY_M and started:menu("map");return
        if lab.key(key):return
    if mode=="map" and land.frontier and not land.zone and scout.reveal:
        var move:=[KEY_W,KEY_D,KEY_S,KEY_A].find(key)
        if move>=0:
            atlas.desk.pan(move);return
    if key==KEY_I and mode in ["play","map","journal","pause","bag"]:
        if mode=="bag":back()
        else:menu("bag")
        return
    if key==KEY_TAB and mode in ["play","bag"]:
        if mode=="play":menu("bag")
        else:command("bag:page:"+str((bag.page+1)%3))
        return
    if key==KEY_M and mode in ["play","map","journal","bag"]:
        menu("play" if mode=="map" else "map")
        return
    if key==KEY_J and mode in ["play","map","journal","bag"]:
        menu("play" if mode=="journal" else "journal")
        return
    if mode=="bag" and key==KEY_E and bag.page!=2:
        if ui.selected>=4 and ui.selected<16:bag.item=bag.page*12+ui.selected-4
        command("bag:use")
        return
    if mode=="bag" and bag.page!=2 and key in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_W,KEY_A,KEY_S,KEY_D]:
        var index:int=bag.item%12
        if key in [KEY_UP,KEY_W]:index=posmod(index-4,12)
        if key in [KEY_DOWN,KEY_S]:index=posmod(index+4,12)
        if key in [KEY_LEFT,KEY_A]:index=posmod(index-1,12)
        if key in [KEY_RIGHT,KEY_D]:index=posmod(index+1,12)
        ui.selected=4+index
        command("bag:look:"+str(index+12*bag.page))
        return
    if mode!="play":
        if key in [KEY_UP,KEY_W,KEY_LEFT,KEY_A]:ui.change_focus(-1)
        elif key in [KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D,KEY_TAB]:ui.change_focus(1)
        elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]:ui.accept()
        elif key>=KEY_1 and key<=KEY_9:ui.select(key-KEY_1)
        return
    play_action(key)

func play_action(key:int):
    if sail.rowing and key not in [KEY_E,KEY_H,KEY_F,KEY_F5,KEY_Q]:return
    if scout.flying and key not in [KEY_H,KEY_F]:return
    match key:
        KEY_E:
            if interact_cool<=0.:
                _detect()
                if prompt:
                    interact_cool=.17
                    tip_timer=0.
                    if prompt.k in ['ticket','oars','moor']:
                        sail.use(prompt);return
                    var movable:bool=prompt.k in ["portal","return","tool","lever","grille","chest","glyph","crate","herb","seal"]
                    if land.frontier:
                        atlas.interact(prompt)
                        movable=true
                    elif prompt.has("live"):
                        life.interact(prompt)
                        movable=true
                    else:story.interact(prompt)
                    if movable and mode=="play":reach_time=.47
        KEY_CTRL,KEY_B:
            if not swimming and feet>-.15:low=not low
            tip_timer=0.
        KEY_G:life.carry()
        KEY_T:life.throw_item()
        KEY_SPACE,KEY_V:jump()
        KEY_F:
            lamp=not lamp
            sound.play("touch",.35,.74 if lamp else .92)
        KEY_R:combat.gust()
        KEY_Q:combat.drink()
        KEY_ALT,KEY_1:
            if swimming:jump()
            else:combat.sprint(_move_dir())
        KEY_Z:combat.cast_spell()
        KEY_X:combat.start_ward()
        KEY_H:photo=not photo
        KEY_F5:save_game(true)
        KEY_K:
            if land.frontier:atlas.make_camp()
        KEY_C:
            if land.frontier:atlas.trail.action("m:remove" if has_mark else "m:home")
            elif tracking!="":mark("")
            else:mark("king" if story.voices()==3 else "dawn")

# The player alone has buoyancy. Never treat the river as dry ground for an
# NPC, thrown crate or spawning logic. The water plane is at world y = 0.
const FLOAT_LINE:=-1.075
var swimming:=false
var stroke:=0.
var splash:=0.
var coyote:=.0
var buffer:=.0
var swim_distance:=.0
var wet_stride:=0.
var last_floor:=0.
func eye_height() -> float:return 1.64-.831*crouch

func jump():
    # Small input buffer for presses just before touchdown. Walking off an
    # edge leaves a grace period; an actual jump consumes it immediately.
    if swimming:
        if stroke<=0.:
            stroke=.71
            sound.play('splash',.41,1.13)
            life.sound_at(pos,8.,true)
        return
    if combat.roll>.0 or (not landed and coyote<=0.):
        buffer=.138
        return
    low=false
    air_speed=(6.58 if bag.worn(11) else 6.14) if life.hand.get("k","")!="cedar" else 4.34
    buffer=0.
    coyote=0.
    landed=false
    life.sound_at(pos,2.64,true)
    sound.play('earth',.22,1.31)

func walk(step:Vector2,dt:float) -> float:
    var travelled:=.0
    var n:=maxi(1,maxi(ceili(dt*72.),ceili(step.length()/.107)))
    var dv:=step/n
    for i in range(n):
        var tick:=dt/n
        var last:=feet
        var previous:=pos
        var was_wet:=swimming
        buffer=maxf(.0,buffer-tick)
        coyote=maxf(.0,coyote-tick)
        if landed and not swimming:coyote=.107
        if buffer>0. and landed and combat.roll<=0. and not swimming:jump()
        if not landed:
            air_speed-=14.89*tick
            feet+=air_speed*tick
        pos=land.move(pos,dv,.31,maxf(feet,last),true)
        var bed:=land.support(pos,.31)
        if bed>feet+.32:
            pos=previous
            bed=land.support(pos,.31)
        var floor_y:=maxf(FLOAT_LINE,bed) if land.zone==0 else bed
        if feet<=floor_y or (landed and feet-floor_y<.17):
            if not landed and air_speed< -3.9:
                life.sound_at(pos,absf(air_speed)*1.75,true)
                if floor_y>=0.:sound.footfall(land,pos,1.14)
            feet=floor_y
            landed=true
            air_speed=0.
        else:landed=false
        swimming=land.zone==0 and bed<=FLOAT_LINE+.001 and landed
        if land.zone==0 and feet<-.15:low=false
        if was_wet!=swimming:
            life.wet_time=4.
            life.oil_time=0.
            life.sound_at(pos,8.7,true)
            splash=.94
            stroke=.0
            step_time=.0
            wet_stride=.0
            if swimming:
                sound.play('splash',.62,.91)
                buffer=0.
                combat.roll=0.
                if not flags.has('crossed_water'):
                    flags.crossed_water=true
                    toast('Плывите к берегу.   Прыжок в воде — сильный гребок.',3.45)
        if swimming:
            coyote=0.
            var metres:=pos.distance_to(previous)
            swim_distance+=metres
            wet_stride+=metres
            if wet_stride>1.61:
                wet_stride-=1.61
                life.sound_at(pos,7.2,true)
                sound.play('splash',.255,randf_range(.89,1.11))
        last_floor=bed
        travelled+=pos.distance_to(previous)
        if land.joint:dv=houses.Sill.stride(houses,previous,dv)
    return travelled

func _camera(dt:float):
    crouch=move_toward(crouch,1. if low else 0.,dt*4.7)
    cam_floor=lerpf(cam_floor,feet,1.-exp(-dt*(11. if landed else 24.)))
    var bob:=.021*sin(stride)*pace*head_motion
    if swimming:
        bob=.019*sin(clock*2.36)+.061*pace*sin(swim_distance*1.95)*head_motion+.047*stroke
    land.wake=Vector4(pos.x,pos.y,pace if swimming else .0,1. if swimming else splash)
    avatar_shift=lerpf(avatar_shift,clampf(-mouse_delta.x*.023,-1.,1.),minf(dt*5.,1.))
    var shake:=Vector2(sin(clock*137.),sin(clock*87.))*impulse*head_motion*.04
    land.camera.position=Vector3(pos.x,cam_floor+eye_height()+bob,pos.y)
    if sail.rowing:sail.look()
    _bearing(yaw+shake.y,pitch+shake.x,field_of_view)
    impulse=maxf(0.,impulse-dt*.76)

func adventure(dt:float):
    if capture_frames>0:capture_frames-=1
    var diff:=mouse_delta.clamp(Vector2(-420,-370),Vector2(420,370))
    yaw=wrapf(yaw-diff.x*sensitivity+_axis(KEY_LEFT,KEY_RIGHT)*dt*1.94,-PI,PI)
    pitch=clampf(pitch-diff.y*sensitivity+_axis(KEY_UP,KEY_DOWN)*dt*1.36,-1.32,1.36)
    if scout.flying:
        var lift:=float(Input.is_physical_key_pressed(KEY_SPACE) or pad._held("rise"))
        lift-=float(Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_B) or pad._held("dive"))
        scout.move(dt,_move_dir(),lift,pad.run or Input.is_physical_key_pressed(KEY_SHIFT))
        return
    elapsed+=dt
    var max_speed:=5.85 if pad.run or Input.is_physical_key_pressed(KEY_SHIFT) else 3.26
    stroke=maxf(0.,stroke-dt)
    splash=maxf(0.,splash-dt)
    if low:max_speed=1.61
    if swimming:max_speed=(3.07 if max_speed>5. else 2.36)+2.17*stroke
    elif land.zone==0 and feet<.0:max_speed*=1.+.285*feet
    max_speed*=(1.4 if bag.worn(11) else 1.) if swimming else bag.pace()
    if life.hand.get("k","")=="cedar":max_speed*=.76
    if combat.ward:max_speed*=.48
    vel=vel.lerp(_move_dir()*max_speed,1.-exp(-dt*(4.86 if swimming else (13.87 if landed else 5.8))))
    var step:=vel*dt
    if combat.roll>0.:step=combat.roll_vector*dt*11.27
    var covered:=sail.steer(dt) if sail.rowing else walk(step,dt)
    if land.frontier:atlas.advance()
    var rate:=covered/maxf(.001,dt)
    pace=lerpf(pace,minf(1.,rate/3.6),minf(1.,dt*9.))
    stride+=covered*3.94
    if landed and not swimming and not sail.rowing:step_time+=covered
    if step_time>=1.51:
        step_time-=1.51
        life.footstep(rate)
    if not flags.has("oath"):land.time_of_day=fposmod(land.time_of_day+dt*.0133,24.)
    lamp_fade=move_toward(lamp_fade,1. if lamp else 0.,dt*4.14)
    _camera(dt)
    mouse_delta=Vector2.ZERO
    arrival_grace=maxf(0.,arrival_grace-dt)
    names.tick(dt)
    life.update(dt)
    if mode!="play":return
    combat.advance(dt)
    if mode!="play":return
    watch.update(dt)
    if mode!="play":return
    interact_cool-=dt
    tip_timer=maxf(0.,tip_timer-dt)
    since_save+=dt
    place_time=maxf(0.,place_time-dt)
    _detect()
    if (since_save>45. or (dirty and since_save>4.1)) and combat.danger<=0.:save_game()

func _process(delta:float):
    if not initialized:return
    var dt:=minf(delta,.1)
    real_time+=dt
    if mode=="debug":
        # Only the controls need a redraw. Both 3D and the plate are exposed
        # once per edit. Even the drifting title camera is held for the wipe.
        ui.queue_redraw()
        return
    if mode=="passage":
        atlas.assemble()
        ui.queue_redraw()
        return
    if mode=="play" or not started:clock+=dt
    if not started:_title_view()
    elif mode=="play":adventure(dt)
    elif mode=="crossing":sail.sail(dt)
    elif mode in ["talk","epilogue"]:clock+=dt*.33
    # Finish hinge motion (including a possible detach) BEFORE synchronising
    # the depth masks and lighting tables for this frame. A stale aperture
    # used to discard the fully shut door for exactly one rendered frame.
    if not scout.flying:houses.tick(dt)
    sail.tide()
    animate_entities()
    land.world_beat(clock)
    var cool:=.83 if combat.ward else .0
    land.atmosphere_update(clock,lamp_fade,cool+combat.resonance,combat.cast*3.4)
    sound.mix_scene(dt,land,mode=="play",combat.danger>0. or watch.hunting)
    save_flash=maxf(0.,save_flash-dt)
    fade=maxf(0.,fade-dt*1.34)
    if mode=="play":
        reach_time=maxf(.0,reach_time-dt)
        bag.banner_time=maxf(.0,bag.banner_time-dt)
        if bag.observed!=flags.size():bag.settle()
    if mode!="talk":toast_time=maxf(0.,toast_time-dt)
    ui.queue_redraw()
