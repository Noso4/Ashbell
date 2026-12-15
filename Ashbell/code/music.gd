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
const LOOPS=["valley","vault","pulse","meadow","water","embers","shower"]
const ONE_SHOTS=["awakening","wind1","wind2","wind3","break","cast","charge","dash","found","fury","heal","hint","hit","hurt","leaf","loss","step","touch","travel","ward","wave","wood","latch","floor","earth","splash"]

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
        if id in ["meadow","water","embers","shower"]:v.bus="Sounds"
        add_child(v)
        players[id]=v
    for i in range(16):
        var v:=AudioStreamPlayer.new()
        v.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
        v.bus="Sounds"
        add_child(v)
        voices.append(v)

# These live under the 3D SubViewport, not the full-resolution canvas. A tap
# in the room to the left should stay on the left as the listener turns.
var sources:Array[AudioStreamPlayer3D]=[]
var channel:=0
var world
func listen(land):
    world=land
    for i in range(9):
        var v:=AudioStreamPlayer3D.new()
        v.bus="Sounds"
        v.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
        v.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
        v.panning_strength=1.42
        v.max_db=-3.
        land.add_child(v)
        sources.append(v)

func offstage():
    for v in sources:
        if v.playing:v.stop()

func at(key:String,position:Vector3,force:float,tone:float=1.,radius:=18.):
    if not started or silent or gain<.001 or fx_level<.001 or not files.has(key):return
    var ear:Vector3=world.camera.position
    var d:=ear.distance_to(position)
    if d>=radius:return
    var now:=Time.get_ticks_msec()
    var stamp:="3d/"+key
    if now-int(last_played.get(stamp,-5000))<91:return
    last_played[stamp]=now
    var hidden:bool=d>1.17 and not world.trace(ear,position,.371)
    var v:=sources[channel]
    channel=(channel+1)%sources.size()
    if v.playing:v.stop()
    v.position=world.tripod.transform*position
    v.stream=files[key]
    v.pitch_scale=tone
    v.attenuation_filter_cutoff_hz=1620. if hidden else 10200.
    v.attenuation_filter_db=-18. if hidden else -3.
    var level:=force*(.37 if hidden else 1.)*(1.-smoothstep(.53,radius,d))
    v.volume_db=linear_to_db(clampf(level,.00001,.83))
    v.play()

func steps(at_point:Vector2,armoured:bool,fast:bool):
    if silent or not started:return
    var k:String=world.surface_at(at_point)
    var pitch:float=(.824 if armoured else 1.095)*randf_range(.94,1.06)
    var volume:float=(.287 if armoured else .167)*(1.52 if fast else 1.)
    at("earth" if k=="water" else k,Vector3(at_point.x,world.ground(at_point)+.18,at_point.y),volume,pitch,15.3 if armoured else 9.4)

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

func footfall(land,at:Vector2,force:=1.):
    if silent:return
    var kind:String=land.surface_at(at)
    if kind=="water":kind="splash"
    play(kind,force*(.354 if kind!="earth" else .31),randf_range(.91,1.045))

func play(key:String,scale:float=.55,pitch:float=1.):
    if silent or gain<.001 or fx_level<.001 or not files.has(key):return
    var now:=Time.get_ticks_msec()
    var interval:int=now-int(last_played.get(key,-9000))
    # Simultaneous hits from an area spell or a crowd share one impact, not N copies.
    if interval<(140 if key in ["hint","hit","charge","break","wood","fury"] else 66):return
    if interval<550 and key in ["cast","hit","charge","hint","ward"]:scale*=.77
    last_played[key]=now
    if key.begins_with("wind") or key in ["awakening","loss","wave"]:duck=.91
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
    var house:bool=land.zone>=5 and land.zone<=31
    if land.frontier and not open:house=land.hall.links.is_empty()
    var dim:float=maxf(land.night*.87,land.curse) if open else (.22 if house else 1.)
    var place:=minf(absf(pos.z-16.-4.*sin(.093*pos.x)),absf(Vector2((pos.x+77.)/39.,(pos.z-1.)/34.).length()-1.)*36.)
    if open:
        place=minf(place,maxf(0.,pos.x+178.+7.*sin(.089*pos.z)))
        place=minf(place,absf(Vector2(pos.x-150.,(pos.z-128.)*1.25).length()-17.))
        place=minf(place,absf(Vector2((pos.x+71.)*.91,(pos.z+153.)*1.23).length()-23.))
    if land.frontier and open:place=land.water_edge(Vector2(pos.x,pos.z))
    var water:float=1.-smoothstep(2.,16.,place) if open else (.46 if land.zone==4 else 0.)
    if open and land.ground(Vector2(pos.x,pos.z))<.22:water=1.37
    var falls:float=land.torrent(Vector2(pos.x,pos.z)) if open and land.frontier else .0
    water=maxf(water,falls*1.84)
    players.water.pitch_scale=1.-.31*falls
    var near:=0.
    for light in land._closest:
        if light.w>0.:near=maxf(near,1.-smoothstep(1.4,6.,pos.distance_to(Vector3(light.x,light.y,light.z))))
    var action:=1.0 if threat and active else 0.0
    var volume:float=music_level*(1.-action*.56)*(1.-duck*.37)
    var desired=[.736*(1.-dim)*volume,.706*dim*volume,.67*music_level*action,.38*(1.-dim) if open else 0.,.449*water,.448*near*(.49+.51*dim)]
    var front:Vector4=land.weather
    desired[3]*=1.-front.w*.77
    desired.append((.65*front.x+.19*front.y+.31*front.z)*(1. if open else .24))
    players.shower.pitch_scale=1.-.421*front.y-.53*front.z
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
    for v in sources:
        v.stop()
        v.stream=null
    for v in voices:
        v.stop()
        v.stream=null
