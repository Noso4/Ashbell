# In-engine fly-through captured through the same scene, material, movement and combat code.
# No overlays or environment edits; the free camera and shot cuts are only for the preview.
extends SceneTree
const FPS:=24
const SHOTS=[
 # frames, area, x, z, time, yaw A / B, pitch A / B, speed
 [92,0,-.74,101.34,10.2,-.024,.036,.06,.084,3.72],
 [57,0,-1.22,83.66,11.6,-.104,.118,.064,-.09,1.93],
 [72,0,-82.83,40.7,13.1,.252,-.263,.042,.089,1.62],
 [63,0,88.1,2.02,16.69,-.114,.084,.25,.44,2.61],
 [51,2,0.,12.8,16.7,.117,-.116,.093,.209,3.32],
 [71,1,0.,21.02,16.72,-.06,.057,.125,.015,3.21],
 [85,1,.18,11.96,16.75,-.048,-.043,-.021,-.015,1.06],
 [81,0,17.13,-31.83,12.4,-.205,-.012,.184,.496,2.63],
 [73,3,.15,-13.14,12.51,-.043,.025,.147,.074,1.61]]
var g
var a
var b
var n:=0
var output:=""
var proof:=false
func _init():go.call_deferred()
func go():
    var args=OS.get_cmdline_user_args()
    if not args:
        print("Pass the output folder after --")
        quit();return
    output=args[0]
    proof="proof" in args
    DirAccess.make_dir_recursive_absolute(output)
    seed(438)
    g=load('res://valley.tscn').instantiate();g.testing=true
    root.add_child(g)
    g.set_process(false)
    g.begin()
    a=g.land;b=g.combat
    await process_frame
    for shot in range(SHOTS.size()):
        var v:Array=SHOTS[shot]
        var frames:int=v[0]
        g.lamp=shot==6
        g._relocate(v[1],Vector2(v[2],v[3]),v[5],v[7])
        g.mode='play'
        g.fade=0.;g.save_flash=0.;g.tip_timer=0.;g.real_time=n/float(FPS)
        g.clock=4.3+g.real_time
        a.time_of_day=v[4]
        g.impulse=0.;g.mana=100.;g.hp=100.
        for i in range(frames):
            var u:=float(i)/float(frames-1)
            var anim:=lerpf(u,smoothstep(0.,1.,u),.56)
            var dt:=1./FPS
            g.yaw=lerpf(v[5],v[6],anim)
            g.pitch=lerpf(v[7],v[8],anim)
            g.vel=g.forward()*v[9]*exp(dt*14.)
            if shot==5 and i==21:g.lamp=true
            if shot==6:
                if i in [10,23,49,66]:b.cast_spell();b.held=false
                if i==32:b.start_ward()
                if i==44:b.guarding=false
                if i==77:b.gust()
            if shot==8 and i==54:b.start_ward()
            g._process(dt)
            g.place_time=0.;g.toast_time=0.;g.save_flash=0.
            if i%8==0 and g.combat.target and shot==6:
                g.pitch=lerpf(g.pitch,-.035,.15)
            if not proof or i==0 or i==frames/2 or i==frames-1:
                g.ui.queue_redraw()
                await process_frame
                await RenderingServer.frame_post_draw
                var image:=root.get_texture().get_image()
                if proof:
                    image.resize(544,306,Image.INTERPOLATE_LANCZOS)
                    image.save_png(output+'/%02d_%03d.png'%[shot,i])
                else:
                    image.save_jpg(output+'/%04d.jpg'%n,.987)
            n+=1
        print(shot,' ',n,' area ',a.zone,'  pos ',g.pos,'  hp ',g.hp)
    g.free()
    quit()
