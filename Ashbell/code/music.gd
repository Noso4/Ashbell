extends Node
## Three synchronised musical stems, a separate ambience bed and ducked one-shots.
var files:Dictionary={}
var players:Dictionary={}
var voices:Array[AudioStreamPlayer]=[]
var gain:=.84
var music_level:=.69
var fx_level:=.85
var silent:=false
var next:=0
var started:=false
var last_played:Dictionary={}
var duck:=0.
var last_gain:=-1.
var last_fx:=-1.
var bus:=-1
var path_mask:Image
const LOOPS=["valley","vault","pulse","meadow","water","embers"]
const ONE_SHOTS=["awakening","bell1","bell2","bell3","break","cast","charge","dash","found","fury","heal","hint","hit","hurt","leaf","loss","step","touch","travel","ward","wave","wood","latch","floor","earth"]

func _ready():
    for id in LOOPS+ONE_SHOTS:
        files[id]=load("res://audio/"+id+".ogg")
    var limiter:=AudioEffectHardLimiter.new()
    limiter.ceiling_db=-2.5
    limiter.release=.16
    AudioServer.add_bus_effect(0,limiter)
    AudioServer.add_bus()
    bus=AudioServer.bus_count-1
    AudioServer.set_bus_name(bus,"Sounds")
    for id in LOOPS:
        var v:=AudioStreamPlayer.new()
        var stream:AudioStreamOggVorbis=files[id]
        stream.loop=true
        v.stream=stream
        v.volume_db=-80
        v.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
        if id in ["meadow","water","embers"]:v.bus="Sounds"
        add_child(v)
        players[id]=v
    for i in range(16):
        var v:=AudioStreamPlayer.new()
        v.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
        v.bus="Sounds"
        add_child(v)
        voices.append(v)

func levels():
    if last_gain!=gain:
        last_gain=gain
        AudioServer.set_bus_mute(0,gain<.001)
        AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,gain)))
    if last_fx!=fx_level:
        last_fx=fx_level
        AudioServer.set_bus_mute(bus,fx_level<.001)
        AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.0001,fx_level)))

func start():
    if not silent and not started:
        started=true
        levels()
        for v in players.values():v.play()

func footfall(land,at:Vector2):
    if silent:return
    var floor_type:="step"
    if land.zone==0:
        if path_mask==null:
            path_mask=land.FIELD.get_image()
            path_mask.resize(288,288,Image.INTERPOLATE_BILINEAR)
            path_mask.convert(Image.FORMAT_R8)
        if path_mask.get_pixel(floori(at.x+144),floori(at.y+144)).r<.43:floor_type="earth"
    elif land.zone==2 or land.zone>=5 and land.zone not in [10,16,18,19,21,22,24,25] or land.ground(at)>.28:
        floor_type="floor"
    play(floor_type,.354 if floor_type!="earth" else .31,randf_range(.91,1.045))

func play(key:String,scale:float=.55,pitch:float=1.):
    if silent or gain<.001 or fx_level<.001 or not files.has(key):return
    var now:=Time.get_ticks_msec()
    var interval:int=now-int(last_played.get(key,-9000))
    # Simultaneous hits from an area spell or a crowd share one impact, not N copies.
    if interval<(140 if key in ["hint","hit","charge","break","wood","fury"] else 66):return
    if interval<550 and key in ["cast","hit","charge","hint","ward"]:scale*=.77
    last_played[key]=now
    if key.begins_with("bell") or key in ["awakening","loss","wave"]:duck=.91
    var v:=voices[next]
    next=(next+1)%voices.size()
    if v.playing:v.stop()
    v.stream=files[key]
    v.volume_db=linear_to_db(clampf(scale,.00005,.91))
    v.pitch_scale=pitch
    v.play()

func mix_scene(dt:float,land,active:bool,threat:bool):
    if not started or silent:return
    levels()
    duck=maxf(.0,duck-dt*.674)
    var pos:Vector3=land.camera.position
    var open:=int(land.zone)==0
    var house:bool=land.zone>=5 and land.zone<=18
    var dim:float=maxf(land.night*.87,land.curse) if open else (.22 if house else 1.)
    var place:=minf(absf(pos.z-16.-4.*sin(.093*pos.x)),absf(Vector2((pos.x+77.)/39.,(pos.z-1.)/34.).length()-1.)*36.)
    var water:float=1.-smoothstep(2.,16.,place) if open else (.46 if land.zone==4 else 0.)
    var near:=0.
    for light in land.near_lights:
        if light.w>0.:near=maxf(near,1.-smoothstep(1.4,6.,pos.distance_to(Vector3(light.x,light.y,light.z))))
    var action:=1.0 if threat and active else 0.0
    var volume:float=music_level*(1.-action*.56)*(1.-duck*.37)
    var desired=[.736*(1.-dim)*volume,.706*dim*volume,.67*music_level*action,.38*(1.-dim) if open else 0.,.449*water,.448*near*(.49+.51*dim)]
    for i in range(LOOPS.size()):
        var v:AudioStreamPlayer=players[LOOPS[i]]
        var target:float=desired[i]*(1.0 if active else .715)
        var old:=db_to_linear(v.volume_db)
        var amount:=lerpf(old,target,1.-exp(-dt*(1.07 if i<2 else 2.61)))
        if i<3 and music_level<.001:amount=.0
        v.volume_db=linear_to_db(maxf(amount,.0001))

func shutdown():
    silent=true
    for v in players.values():
        v.stop()
        v.stream=null
    for v in voices:
        v.stop()
        v.stream=null
