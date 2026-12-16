extends SceneTree
## Run with real GL. The dummy renderer supplies no pixel or instance data.
## Freeze the simulation (not the material clock), capture the actual ink plate
## before any text, hands or HUD. Check four scenes and a linear rightward pan.
var g
var w
var failures:=0
var baseline:=false
var store:=""

func _init():run.call_deferred()
func check(test:bool,what:String):
    if not test:
        failures+=1
        print('FAIL ',what)

func render_one(t:float) -> Image:
    w.world_beat(t)
    w.atmosphere_update(t)
    await process_frame
    await RenderingServer.frame_post_draw
    return g.plate.get_texture().get_image()

func sample(entry:Array):
    var key:String=entry[0]
    var shift:=key=='pan'
    g._relocate(entry[1],Vector2(entry[2],entry[3]),entry[4],entry[5])
    w.time_of_day=entry[6]
    var frame:Image
    var previous:=PackedByteArray()
    var changes:=0
    var inks:={}
    var joined:=0
    var total:=0
    var hold:=0
    var delta:=0
    var n:=12 if shift else 24
    await render_one(10.)
    for i in range(n):
        if shift:g._bearing(entry[4]+i*.004,entry[5],g.field_of_view)
        frame=await render_one(10.+i/16.)
        if store!="":frame.save_png(store+'/'+key+str(i)+'.png')
        frame.convert(Image.FORMAT_RGBA8)
        var data:=frame.get_data()
        if i==0 or i==n-1:
            var pixels:=data.to_int32_array()
            for j in range(pixels.size()):
                inks[pixels[j]]=true
                if j>=frame.get_width():
                    total+=1
                    if pixels[j]==pixels[j-frame.get_width()]:joined+=1
        elif data==previous:hold+=1
        else:
            var a:=previous.to_int32_array()
            var b:=data.to_int32_array()
            for j in range(a.size()):
                if a[j]!=b[j]:delta+=1
            changes+=1
        previous=data
    var drift:=100.*delta/((n-2)*frame.get_width()*frame.get_height())
    print('%s: inks=%d, vertical pairs=%.2f%%, same=%d/%d, changed pixels/frame=%.3f%%'%[key,inks.size(),100.*joined/total,hold,n-2,drift])
    if not baseline:
        var bound:int=[80,112,48,48][g.atelier.style]
        check(inks.size()<=bound and inks.size()>=12,key+' palette')
        if shift:check(changes==n-2,'continuous pan')
        else:
            check(changes<=6 and drift<2.2,key+' material exposure')
            if key=='night':check(changes>=2 and drift>.015,'breathing visible')

func run():
    var options=OS.get_cmdline_user_args()
    baseline='baseline' in options
    for arg in options:
        if arg.begins_with('store='):store=arg.trim_prefix('store=')
    seed(501)
    g=load('res://valley.tscn').instantiate();g.testing=true
    root.add_child(g);g.set_process(false);w=g.land
    if not baseline:
        for arg in options:
            if arg.begins_with('style='):
                g.atelier.style=clampi(arg.trim_prefix('style=').to_int()-1,0,3)
        print('Style ',g.atelier.style+1,' ',g.atelier.NAMES[g.atelier.style])
        g.atelier.bind(g)
    g.begin();g.photo=true;g.fade=0.
    check(g.plate.size==Vector2i(384,216),'default raster')
    for scene in [['day',0,-.74,101.34,-.019,.07,10.6],['road',0,1.2,94.5,0.,-.45,10.8],['night',0,-.64,101.,-.025,.1,22.15],['vault',1,0.,21.,0.,.083,10.1],['pan',0,-.74,101.34,-.019,.07,10.6]]:
        await sample(scene)
    g.free();quit(0 if not failures else 1)
