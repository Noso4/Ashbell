extends Node
## Four horizontal layers, individual hand bells, environmental loops near flames and water.
var files:Dictionary={}
var players:Dictionary={}
var voices:Array[AudioStreamPlayer]=[]
var gain:=.86
var music_level:=.67
var silent:=false
var next:=0
var started:=false
const LOOPS=["valley","vault","pulse","meadow","water","embers"]
const ONE_SHOTS=["awakening","bell1","bell2","bell3","break","cast","charge","dash","found","fury","heal","hint","hit","hurt","leaf","loss","step","touch","travel","ward","wave"]
func _ready():
    for id in LOOPS+ONE_SHOTS:
        files[id]=load("res://audio/"+id+".ogg")
    for id in LOOPS:
        var v:=AudioStreamPlayer.new()
        var stream:AudioStreamOggVorbis=files[id]
        stream.loop=true
        v.stream=stream
        v.volume_db=-80
        v.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
        add_child(v)
        players[id]=v
    for i in range(13):
        var v:=AudioStreamPlayer.new()
        v.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
        add_child(v)
        voices.append(v)

func start():
    if not silent and not started:
        started=true
        for v in players.values(): v.play()

func play(key:String,scale:float=.55,pitch:float=1.):
    if silent or gain<.01 or not files.has(key):return
    var v:=voices[next]
    next=(next+1)%voices.size()
    if v.playing:v.stop()
    v.stream=files[key]
    v.volume_db=linear_to_db(maxf(0.00005,scale*gain))
    v.pitch_scale=pitch
    v.play()

func mix_scene(dt:float,land,active:bool,threat:bool):
    if not started or silent:return
    var pos:Vector3=land.camera.position
    var open:=int(land.zone)==0
    var dim:float=maxf(land.night*.87,land.curse) if open else 1.
    var place:=minf(absf(pos.z-16.-4.*sin(.093*pos.x)),absf(Vector2((pos.x+77.)/39.,(pos.z-1.)/34.).length()-1.)*36.)
    var water:float=1.-smoothstep(2.,16.,place) if open else (.46 if land.zone==4 else 0.)
    var near:=0.
    for light in land.near_lights:
        if light.w>0.:near=maxf(near,1.-smoothstep(1.4,6.,pos.distance_to(Vector3(light.x,light.y,light.z))))
    var action:=1.0 if threat and active else 0.0
    var volume:float=music_level*(1.-action*.51)
    var desired=[.63*(1.-dim)*volume,.72*dim*volume,.67*music_level*action,.49*(1.-dim),.54*water,.586*near*(.49+.51*dim)]
    for i in range(LOOPS.size()):
        var v:AudioStreamPlayer=players[LOOPS[i]]
        var target:float=desired[i]*gain*(1.0 if active else .68)
        var old:=db_to_linear(v.volume_db)
        var new:=lerpf(old,target,minf(1.,dt*(.89 if i<2 else 2.04)))
        v.volume_db=linear_to_db(maxf(new,0.0001))

func shutdown():
    silent=true
    for v in players.values():
        v.stop()
        v.stream=null
    for v in voices:
        v.stop()
        v.stream=null
