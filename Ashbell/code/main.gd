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
const INDOOR_SPAWN=[Vector2.ZERO,Vector2(0.,21.21),Vector2(0.,12.9),Vector2(0.,22.15),Vector2(0.,11.6)]
const ENTRIES=["","crypt","manor","crown","grotto"]
const ROOM_NAMES=["Вейра","Склеп девяти свечей","Поместье Мирены","Тронный собор","Лазурный провал"]
const DESCRIPTORS=["ДОЛИНА","ЗАЛ КАМЕННОГО ЯЗЫКА","СЕВЕРНАЯ ГАЛЕРЕЯ","ИГЛЫ ЗАТМЕНИЯ","ЗА СИНЕЙ ЧАШЕЙ"]
const TIPS=["W A S D   идти      ·      Мышь   осмотреться      ·      Shift   бежать", "E   взаимодействовать      ·      M   карта      ·      J   дневник", "ЛКМ   посох      ·      ПКМ   оберег      ·      F   фонарь      ·      Esc / P   меню"]
var land:=LAND.new()
var sound:=SOUND.new()
var story:=TALES.new()
var combat:=BATTLE.new()
var ui:=INTERFACE.new()
var screen:=SubViewport.new()
var testing:=false
var initialized:=false
var started:=false
var save_exists:=false
var leaving:=false
var coarse:=false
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
var field_of_view:=63.
var head_motion:=.7
var gentle:=false
var journal_tab:=0
var mouse_delta:=Vector2.ZERO
var web_drag:=false
var pointer_free:=false
var jitter:=Vector3.ZERO

func _ready():
    Engine.max_fps=90
    pointer_free=OS.get_cmdline_user_args().has("--drag-look")
    screen.size=Vector2i(576,324)
    screen.own_world_3d=true
    screen.gui_disable_input=true
    screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    add_child(screen)
    var display:=TextureRect.new()
    display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    display.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    display.texture=screen.get_texture()
    display.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(display)
    screen.add_child(land)
    add_child(sound)
    sound.silent=testing or DisplayServer.get_name()=="headless"
    load_settings()
    _render_size()
    land.create_world()
    land.add_details()
    story.prepare(self)
    _place_entities()
    combat.prepare(self)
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
    land.camera.rotation=Vector3(.073+.006*sin(clock*.19),.258+.021*sin(clock*.141),0.)
    land.camera.fov=62.
    land.time_of_day=10.58

func _focus_out():
    if initialized and not testing and mode=="play":menu("pause")

func _notification(what):
    if what==NOTIFICATION_WM_CLOSE_REQUEST and initialized and not testing:
        _close()

func _close():
    if leaving:return
    leaving=true
    if started and combat.danger<=0. and hp>0.:save_game()
    set_process(false)
    set_process_input(false)
    sound.shutdown()
    # Give the mixer a few callbacks to release the Vorbis playback instances.
    await get_tree().create_timer(.28).timeout
    get_tree().quit()

func _render_size():
    screen.size=Vector2i(384,216) if coarse else Vector2i(576,324)
    if initialized and mode!="play" and started:screen.render_target_update_mode=SubViewport.UPDATE_ONCE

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
                key=a.id
                e.size=a["size"]
                cast_shadow=1.44
                if a.id!="widow":
                    e.extra=land.thing("voice",e.spot+Vector3.UP*2.08,.24,11,e.zone)
            "page":
                key="page"
                e.size=.44
                halo=.82
            "chest":
                key="cache"
                e.size=.91
                halo=1.28
                cast_shadow=1.69
            "seal","ending":
                key="voice"
                e.size=1.27 if a.k=="seal" else 1.74
                halo=3.62
                variant=11
            "herb":
                key="crystal"
                variant=11
                e.size=.26
            "lever":
                key="switch"
                e.size=1.35
                halo=1.45
            "gate":
                key="gate"
                variant=1
        if key!="":e.node=land.thing(key,e.spot,e.size,variant,e.zone)
        if halo>0.:
            e.ray=land.thing("halo",e.spot+Vector3.UP*e.size*.58,halo,15 if a.k=="seal" else 14,e.zone)
        if cast_shadow>0.:e.grounding=land.shadow_marker(e.spot,cast_shadow,e.zone)
        entities.append(e)
        if e.id!="leave":entity_by_id[e.id]=e
    sync_entities()

func sync_entities():
    land.is_locked=not flags.has("winch")
    land.victory=has_ending()
    for e in entities:
        var seen:=flags.has(e.id)
        var active:=true
        var shown:=true
        match e.k:
            "chest":
                e.node.mesh=land.shape("taken" if seen else "cache")
                e.node.scale=Vector3.ONE*(1.15 if seen else .91)
                active=not seen
            "herb":
                active=not seen
                shown=active
            "seal":
                active=not seen and (e.id!="wind" or flags.has("sung"))
                shown=active
            "ending":
                active=flags.has("lord") and not has_ending()
                shown=active
            "lever":
                active=not seen
                e.node.mesh=land.shape("switchon" if seen else "switch")
            "gate":
                active=land.is_locked
                shown=active
            "npc":
                if e.extra:e.extra.visible=not flags.has("met_rada" if e.id=="roadkeeper" else "met_savva")
        e.active=active
        e.visible=shown
        if e.node:e.node.visible=shown
        if e.ray:e.ray.visible=shown and active and not seen
        if e.grounding:e.grounding.visible=shown
    prompt={}

func animate_entities():
    for e in entities:
        if e.zone!=land.zone or not e.visible or not e.node:continue
        match e.k:
            "npc":
                var t:float=floor(clock*8.)/8.+e.xy.x*.61
                e.node.scale=Vector3.ONE*e.size
                e.node.scale.y=e.size*(1.+.008*sin(2.3*t))
                if e.extra:e.extra.position.y=e.spot.y+1.991+.09*sin(2.3*t)
            "seal","ending":
                var v:=.69+.23*sin(2.17*clock)
                e.node.position=e.spot+Vector3.UP*v
                e.ray.position=e.node.position+Vector3.UP*e.size*.51
            "herb":e.node.position.y=e.spot.y+.14+.09*sin(2.58*clock+e.xy.x)

func forward() -> Vector2:return Vector2(-sin(yaw),-cos(yaw))
func max_hp() -> float:return 100.+relics*12.
func capacity() -> int:return 6 if flags.has("savva_done") else 4
func upgrade_cost() -> int:return [6,10,14,18,999][clampi(power,0,4)]
func has_ending() -> bool:return flags.has("freed") or flags.has("oath")

func toast(line:String,duration:float=2.24):
    toast_text=line
    toast_time=duration

func landmark(location:String,region:String="ДОЛИНА ВЕЙРА"):
    place_name=location
    place_label=region
    place_time=4.22

func _detect():
    prompt={}
    var best:=999.
    var facing:=forward()
    for e in entities:
        if not e.active or e.zone!=land.zone:continue
        var offset:Vector2=e.xy-pos
        var reach:=2.62
        if e.k in ["portal","chime","gate","return"]:reach=3.36
        if e.k=="herb":reach=2.31
        if e.k=="npc":reach=3.24
        var d:=offset.length()
        if d>reach:continue
        var alignment:=facing.dot(offset.normalized())
        if d>.94 and alignment<.21:continue
        var cost:=d+(1.-alignment)*1.13
        if e.k=="herb":cost+=.48
        if cost<best:
            best=cost
            prompt=e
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
        if has_mark and pos.distance_to(waypoint)<4.2:
            tracking=""
            has_mark=false
            toast("Вы на месте",1.63)
    if land.zone==3 and flags.has("lord") and not has_ending() and pos.y< -26. and not flags.has("saw_altar"):
        flags.saw_altar=true
        toast("Подойдите к колоколу между свечами",3.5)

func _snap_view():
    cam_floor=land.ground(pos)
    vel=Vector2.ZERO
    pace=0.
    stride=0.
    impulse=0.
    lamp_fade=1.0 if lamp else 0.
    jitter=Vector3.ZERO
    _camera(0.)
    animate_entities()

func _relocate(zone:int,spawn:Vector2,angle:float,look:=.057):
    land.set_zone(zone)
    sync_entities()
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

func enter_room(id:int):
    _relocate(id,INDOOR_SPAWN[id],0.,.108 if id!=4 else .045)
    flags["entered_"+str(id)]=true
    sound.play("travel",.64,.76)
    landmark(ROOM_NAMES[id],DESCRIPTORS[id])
    save_game()
    if id==1 and not flags.has("winch"):toast("F   поднять фонарь",3.)

func leave_room():
    var id:=land.zone
    var portal:Dictionary=entity_by_id[ENTRIES[id]]
    var north:=id==4
    _relocate(0,portal.xy+(Vector2.UP if north else Vector2.DOWN)*1.38,0. if north else PI)
    sound.play("travel",.52)
    save_game()

func transport(id:String,from_death:=false):
    if not from_death:
        if combat.danger>.01 or land.zone!=0:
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
    mana=100.
    sound.play("travel",.71)
    landmark(entity_by_id[id].name if entity_by_id.has(id) else "Златолесье","СВЯТИЛИЩЕ" if not from_death else "СВЕТ ВЕРНУЛСЯ")
    save_game()

func mark(id:String):
    if id=="":
        tracking=""
        has_mark=false
    else:
        for pin in land.data.pins:
            if pin.id==id:
                waypoint=Vector2(pin.x,pin.z)
                has_mark=true
                tracking=id
                toast("Отмечено: "+pin.name,2.74)
        if id=="dawn" and not flags.has("met_rada"):waypoint=entity_by_id.roadkeeper.xy
    menu("play")

func collapse():
    menu("fallen")
    sound.play("loss",.81)

func load_settings():
    if testing:return
    var config:=ConfigFile.new()
    if config.load(SETTINGS)!=OK:return
    sensitivity=clampf(config.get_value("view","mouse",sensitivity),.0009,.006)
    field_of_view=clampf(config.get_value("view","fov",field_of_view),50.,86.)
    head_motion=clampf(config.get_value("view","step",head_motion),0.,1.)
    sound.gain=clampf(config.get_value("mix","fx",sound.gain),0.,1.)
    sound.music_level=clampf(config.get_value("mix","music",sound.music_level),0.,1.)
    coarse=config.get_value("view","coarse",false)
    gentle=config.get_value("play","gentle",false)

func store_settings():
    if testing:return
    var config:=ConfigFile.new()
    config.set_value("view","coarse",coarse)
    config.set_value("view","mouse",sensitivity)
    config.set_value("view","fov",field_of_view)
    config.set_value("view","step",head_motion)
    config.set_value("mix","fx",sound.gain)
    config.set_value("mix","music",sound.music_level)
    config.set_value("play","gentle",gentle)
    config.save(SETTINGS)

func save_game(announced:=false) -> bool:
    if not initialized or not started or hp<=0. or combat.danger>0.:
        if announced:toast("Нельзя сохранить во время боя")
        return false
    var record={"v":1,"zone":land.zone,"pos":[pos.x,pos.y],"yaw":yaw,"pitch":pitch,"time":land.time_of_day,"elapsed":elapsed,"flags":flags,"health":hp,"mana":mana,"vials":vials,"relics":relics,"power":power,"ash":ash,"lamp":lamp,"checkpoint":checkpoint,"tracking":tracking,"custom":[waypoint.x,waypoint.y],"mark":has_mark}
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
    ash=int(info.ash)
    relics=int(info.relics)
    power=int(info.power)
    vials=int(info.vials)
    lamp=info.lamp
    checkpoint=info.checkpoint
    elapsed=info.elapsed
    land.time_of_day=info.time
    hp=info.health
    mana=info.mana
    tracking=info.get("tracking","")
    if info.has("custom"):waypoint=Vector2(info.custom[0],info.custom[1])
    has_mark=info.get("mark",false)
    _relocate(info.zone,Vector2(info.pos[0],info.pos[1]),info.yaw,info.pitch)
    if not land.valid(pos):transport(checkpoint,true)
    return true

func begin(load_saved:=false):
    flags={}
    checkpoint=""
    elapsed=0.
    lamp=false
    power=0
    relics=0
    hp=100.
    mana=100.
    vials=4
    ash=0
    has_mark=false
    tracking=""
    photo=false
    melody=0
    sound.start()
    if load_saved:
        if not _read_game():
            toast("Не удалось прочесть сохранение",3.5)
            return
        landmark(ROOM_NAMES[land.zone],"ПРОДОЛЖЕНИЕ ПУТИ")
    else:
        land.time_of_day=10.12
        _relocate(0,START,-.019,.07)
        tip_timer=16.7
        landmark("Долина Вейра","ПЕПЕЛЬНЫЙ ЗВОН")
    started=true
    menu("play")
    dirty=false
    since_save=0.
    if not load_saved:save_game()
    sound.play("touch",.48)

func menu(next:String):
    if next in ["help","settings"]:menu_history=mode
    if mode=="talk" and next=="play":sync_entities()
    if next!="play":
        combat.held=false
        combat.guarding=false
        combat.ward=false
        web_drag=false
        if not testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    elif not testing and not pointer_free:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    mouse_delta=Vector2.ZERO
    mode=next
    screen.render_target_update_mode=SubViewport.UPDATE_ONCE if started and mode in ["pause","map","journal","settings","help","fallen"] else SubViewport.UPDATE_ALWAYS
    ui.reset_focus()
    if mode=="title":
        started=false
        photo=false
        combat.cancel()
        flags={}
        sync_entities()
        combat.reset()
        place_time=0.
        toast_time=0.
        _title_view()

func back():
    match mode:
        "title","fallen":pass
        "settings","help":
            store_settings()
            menu(menu_history)
        "play":menu("pause")
        "confirm":menu("title")
        "epilogue":
            leave_room()
            menu("play")
        "talk":
            if not story.actions.is_empty() and story.actions[0][0]=="journal_notes":menu("journal")
            else:menu("play")
        _:menu("play")

func command(id:String):
    if id=="":return
    sound.start()
    if id!="quit":sound.play("hint",.16,1.1 if id!="resume" else .84)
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
            "music":sound.music_level=clampf(sound.music_level+step*.1,0.,1.)
        return
    match id:
        "new":
            if save_exists:menu("confirm")
            else:begin(false)
        "reset":begin(false)
        "continue":begin(true)
        "help","settings","map","journal","pause":menu(id)
        "resume":menu("play")
        "back":back()
        "journal_pages":
            journal_tab=0
            menu("journal")
        "journal_notes":
            journal_tab=1
            menu("journal")
        "save":
            if save_game(true):menu("play")
        "title":
            if started and combat.danger<=0. and hp>0.:save_game()
            menu("title")
        "return_title":menu("title")
        "respawn":transport(checkpoint,true)
        "remove":mark("")
        "after":
            leave_room()
            menu("play")
        "storymode":gentle=not gentle
        "full":_fullscreen()
        "pixels":
            coarse=not coarse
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
    return v.normalized()

func _input(event):
    if not initialized:return
    if event is InputEventMouseMotion:
        if mode=="play":
            if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or web_drag:mouse_delta+=event.relative
        else:ui.hover(event.position)
        return
    if event is InputEventMouseButton:
        var down:bool=event.pressed
        if down:sound.start()
        if not down:
            if event.button_index==MOUSE_BUTTON_LEFT:combat.held=false
            if event.button_index==MOUSE_BUTTON_RIGHT:combat.guarding=false
            if event.button_index==MOUSE_BUTTON_MIDDLE:web_drag=false
        if mode!="play":
            if down and event.button_index==MOUSE_BUTTON_LEFT:ui.click(event.position)
            if down and event.button_index==MOUSE_BUTTON_RIGHT:back()
        elif down:
            if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and not testing and not pointer_free:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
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
    if event.echo:return
    sound.start()
    if key==KEY_F11:
        _fullscreen()
        return
    if key==KEY_ESCAPE or key==KEY_P and mode in ["play","pause"]:
        back()
        return
    if key==KEY_M and mode in ["play","map","journal"]:
        menu("play" if mode=="map" else "map")
        return
    if key==KEY_J and mode in ["play","map","journal"]:
        menu("play" if mode=="journal" else "journal")
        return
    if mode!="play":
        if key in [KEY_UP,KEY_W,KEY_LEFT,KEY_A]:ui.change_focus(-1)
        elif key in [KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D,KEY_TAB]:ui.change_focus(1)
        elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]:ui.accept()
        elif key>=KEY_1 and key<=KEY_9:ui.select(key-KEY_1)
        return
    match key:
        KEY_E:
            if interact_cool<=0.:
                _detect()
                if prompt:
                    interact_cool=.17
                    tip_timer=0.
                    story.interact(prompt)
        KEY_F:
            lamp=not lamp
            sound.play("touch",.35,.74 if lamp else .92)
        KEY_R:combat.ring()
        KEY_Q:combat.drink()
        KEY_SPACE:combat.sprint(_move_dir())
        KEY_Z:combat.cast_spell()
        KEY_X:combat.start_ward()
        KEY_H:photo=not photo
        KEY_F5:save_game(true)
        KEY_C:
            if tracking!="":mark("")
            else:mark("king" if story.voices()==3 else "dawn")

func _camera(dt:float):
    var dh:=land.ground(pos)
    cam_floor=lerpf(cam_floor,dh,minf(dt*15.,1.))
    var bob:=.048*sin(stride)*pace*head_motion
    avatar_shift=lerpf(avatar_shift,clampf(-mouse_delta.x*.023,-1.,1.),minf(dt*5.,1.))
    var pulse:=sin(PI*clampf(combat.roll/.285,0.,1.))
    var shake:=Vector3(sin(clock*137.),sin(clock*87.),cos(clock*81.))*impulse*.143
    land.camera.position=Vector3(pos.x,cam_floor+1.64+bob-.176*pulse,pos.y)+shake
    land.camera.rotation=Vector3(pitch+shake.x,yaw+shake.y,.009*pace*cos(stride*.5)*head_motion+shake.z)
    var sprint:=Input.is_physical_key_pressed(KEY_SHIFT) and pace>.6
    land.camera.fov=lerpf(land.camera.fov,field_of_view+5.*pulse+(1.9 if sprint else 0.),minf(1.,dt*8.))
    impulse=maxf(0.,impulse-dt*.76)

func adventure(dt:float):
    elapsed+=dt
    var diff:=mouse_delta.clamp(Vector2(-420,-370),Vector2(420,370))
    yaw=wrapf(yaw-diff.x*sensitivity+_axis(KEY_LEFT,KEY_RIGHT)*dt*1.94,-PI,PI)
    pitch=clampf(pitch-diff.y*sensitivity+_axis(KEY_UP,KEY_DOWN)*dt*1.36,-1.32,1.36)
    var max_speed:=6.38 if Input.is_physical_key_pressed(KEY_SHIFT) else 3.65
    if combat.ward:max_speed*=.48
    vel=vel.lerp(_move_dir()*max_speed,1.-exp(-dt*14.))
    var step:=vel*dt
    if combat.roll>0.:step=combat.roll_vector*dt*11.27
    var old:=pos
    pos=land.move(pos,step)
    var covered:=pos.distance_to(old)
    var rate:=covered/maxf(.001,dt)
    pace=lerpf(pace,minf(1.,rate/3.6),minf(1.,dt*9.))
    stride+=covered*4.67
    step_time+=covered
    if step_time>=1.51:
        step_time-=1.51
        sound.play("step",.27 if land.zone==0 else .37,randf_range(.84,1.03)*(1.11 if land.zone else 1.))
    if not flags.has("oath"):land.time_of_day=fposmod(land.time_of_day+dt*.0133,24.)
    lamp_fade=move_toward(lamp_fade,1. if lamp else 0.,dt*4.14)
    _camera(dt)
    mouse_delta=Vector2.ZERO
    combat.advance(dt)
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
    if mode=="play" or not started:clock+=dt
    if not started:_title_view()
    elif mode=="play":adventure(dt)
    elif mode in ["talk","epilogue"]:clock+=dt*.33
    animate_entities()
    land.world_beat(clock)
    var cool:=.83 if combat.ward else .0
    land.atmosphere_update(clock,lamp_fade*(.958+.043*sin(clock*12.16)),cool+combat.resonance,combat.cast*3.4)
    sound.mix_scene(dt,land,mode=="play",combat.danger>0.)
    save_flash=maxf(0.,save_flash-dt)
    fade=maxf(0.,fade-dt*1.34)
    if mode!="talk":toast_time=maxf(0.,toast_time-dt)
    ui.queue_redraw()
