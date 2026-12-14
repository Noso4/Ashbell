extends SceneTree
var g
func _init():run.call_deferred()
func run():
    g=load('res://valley.tscn').instantiate();g.testing=true;root.add_child(g);g.set_process(false);g.begin()
    g.sound.silent=false
    g.sound.started=true
    var cap:=AudioEffectCapture.new()
    cap.buffer_length=3.0
    AudioServer.add_bus_effect(0,cap)
    g._relocate(32,Vector2(0.,8.),0.)
    await create_timer(.2).timeout
    var voiced:=0
    for x in [-1,1]:
        cap.clear_buffer()
        g.sound.at('latch',g.land.camera.position+Vector3(3.*x,.04,0.),.72,1.)
        await create_timer(.83).timeout
        var buf:=cap.get_buffer(cap.get_frames_available())
        var left:=.0;var right:=.0;var peak:=.0
        for f in buf:
            left+=f.x*f.x
            right+=f.y*f.y
            peak=maxf(peak,maxf(absf(f.y),absf(f.x)))
        print('latch on side ',x,' ',buf.size(),' samples: energy ',left,' ',right,' peak ',peak)
        if peak<.82 and peak>.001 and ((x<0 and left>right*1.6) or (x>0 and right>left*1.6)):voiced+=1
    print('Panning checks ',voiced,'/2')
    g.sound.shutdown();await create_timer(.36).timeout;g.free();quit(0 if voiced==2 else 1)
