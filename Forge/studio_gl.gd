extends SceneTree
## Real GL, no post-processing in the capture script. Check the high-res scene
## before the canvas shader, then the plate, the settings and the actual wipe.
## Optionally pass -- store=/absolute/path to keep the lossless gallery exposures.
const Chart=preload('res://code/strata.gd')
const Walk=preload('strides.gd')
var g
var w
var a
var errors:=0
var checks:=0
var dest:=""
var scenes:=0
func _init():run.call_deferred()
func check(good:bool,id:String):
    checks+=1
    if not good:errors+=1;print('FAIL ',id)

func redraw(n:=2):
    for k in n:
        g.ui.queue_redraw()
        await process_frame
        await RenderingServer.frame_post_draw

func plate() -> Image:
    var im:Image=g.plate.get_texture().get_image()
    im.convert(Image.FORMAT_RGBA8)
    return im

func record(im:Image,id:String):
    if not dest.is_empty() and im.save_png(dest.path_join(id+'.png'))!=OK:
        print('FAIL write ',id);errors+=1

func portrait(id:String,place:int,at:Vector2,turn:float,tilt:float,hour:float,lamp:=false,rise:=.0):
    g.clock=13.25;g.lamp=lamp
    if w.frontier:
        g.pos=at;g.yaw=turn;g.pitch=tilt;g._snap_view()
    else:g._relocate(place,at,turn,tilt)
    w.time_of_day=hour;w.camera.position.y+=rise
    g.sail.tide()
    for actor in g.watch.local:g.watch._pose(actor)
    g.menu('debug');g.lab.hidden=true
    var eye:Transform3D=w.camera.global_transform
    var source:={};var coded:={}
    for i in 4:
        g.lab.choose(i);await redraw()
        var image:=plate();var k:=id+str(i)
        var data:=image.get_data()
        var inks:={}
        for p in data.to_int32_array():inks[p]=true
        source[hash(g.screen.get_texture().get_image().get_data())]=true
        coded[hash(data)]=true
        check(image.get_size()==g.plate.size and w.camera.global_transform==eye and g.clock==13.25 and w.time_of_day==hour,'same frame '+k)
        check(inks.size()>=4 and inks.size()<=[80,112,80,48][i],'palette '+k+' '+str(inks.size()))
        print(k,': ',inks.size(),' inks, ',image.get_size(),' ',hash(data))
        record(image,k)
    check(source.size()==4 and coded.size()==4,'four distinct spatial and ink passes '+id)
    g.menu('play');scenes+=1

func stamp(input:Image,x:int,width:int) -> PackedByteArray:
    var copy:Image=input.duplicate()
    copy.resize(1152,648,Image.INTERPOLATE_NEAREST)
    copy.convert(Image.FORMAT_RGB8)
    return copy.get_region(Rect2i(x,0,width,648)).get_data()

func wipe():
    g.menu('debug');g.lab.choose(1);await redraw()
    record(root.get_texture().get_image(),'studio')
    var left:=plate()
    g.command('d:compare');await redraw(4)
    check(g.lab.plate_a and g.lab.stamp==1 and a.style==2,'pin and advance')
    var right:=plate()
    check(left.get_data()!=right.get_data(),'two plates')
    record(root.get_texture().get_image(),'wipe')
    g.lab.press(Vector2(190,316),7);g.lab.motion(Vector2(396,360),7);g.lab.release(7)
    check(g.lab.seam==396.,'drag')
    g.command('d:hide');await redraw()
    var merged:Image=root.get_texture().get_image()
    check(stamp(left,0,390)==stamp(merged,0,390),'unchanged A pixels')
    check(stamp(right,402,750)==stamp(merged,402,750),'unchanged B pixels')
    g.lab.choose(3);await redraw()
    check(stamp(left,0,390)==stamp(root.get_texture().get_image(),0,390),'A retained through B switch')
    g.lab.choose(1);await redraw()
    check(plate().get_data()==left.get_data(),'same paused frame after roundtrip')
    g.lab.back();g.lab.key(KEY_TAB);await redraw()
    check(g.lab.editing and g.lab.plate_a and g.lab.stamp==a.style,'tweak B on same style')
    g.lab.press(Vector2(266,237),4);g.lab.motion(Vector2(352,237),4);g.lab.release(4)
    await redraw()
    var changed:=plate();record(root.get_texture().get_image(),'adjust')
    check(a.values[1][0]==10 and changed.get_data()!=left.get_data() and g.lab.seam==396.,'B slider not seam')
    g.command('d:edit');g.command('d:hide');await redraw()
    merged=root.get_texture().get_image()
    check(stamp(left,0,390)==stamp(merged,0,390) and stamp(changed,402,750)==stamp(merged,402,750),'A retained after changing B settings')
    g.lab.back();g.lab.back();g.command('d:reset');g.command('d:world');await redraw()
    record(root.get_texture().get_image(),'navigation')
    g.command('d:studio');g.command('d:lamp')
    for i in 3:g.command('d:light')
    await redraw()
    check(g.land.night>.9 and plate().get_data()!=left.get_data(),'night preview')
    g.command('d:compare');g.menu('play');await redraw(3)
    check(not g.lab.plate_a and not g.lab.waiting and not g.lab.editing,'discard pending capture')
    check(plate().get_data()==left.get_data() and g.land.night<.1 and not g.lamp,'restore day on exit')

func adjustments():
    g.menu('debug')
    for i in 4:
        g.lab.choose(i);await redraw()
        var stamp0:=hash(plate().get_data())
        var observed:=0
        for j in 7:
            a.set_value(j,a.low(j));g.lab.refresh();await redraw()
            if hash(plate().get_data())!=stamp0:observed+=1
            a.restore()
        check(observed==7,'independent live knobs '+str(i)+' count='+str(observed))
        g.lab.refresh();await redraw()
        check(stamp0==hash(plate().get_data()),'exact reset '+str(i))
    g.menu('play')

func run():
    if DisplayServer.get_name()=='headless':print('Use a graphics context');quit(2);return
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with('store='):dest=arg.trim_prefix('store=')
    root.size=Vector2i(1152,648)
    seed(501);g=load('res://valley.tscn').instantiate();g.testing=true
    root.add_child(g);g.set_process(false);g.book.no_disk=true;g.begin(false)
    w=g.land;a=g.atelier
    await portrait('valley',0,Vector2(-.74,101.34),-.019,.07,14.5)
    await adjustments();await wipe()
    await portrait('lamps',0,Vector2(-.64,101.),-.025,.1,22.15)
    await portrait('crypt',1,Vector2(.0,21.),.0,.083,10.1)
    await portrait('blue',0,Vector2(-75.41,39.),-.228,.15,13.074,false,1.4)
    g.command('pixels');await portrait('swift',0,g.START,-.019,.07,14.5)
    g.command('pixels');await portrait('fine',0,g.START,-.019,.07,14.5)
    g.command('pixels')
    g.menu('title');g.book.create('Равенна','Равенна');w=g.land
    for i in 28:g._process(.05)
    await portrait('market',0,g.atlas.START,.0,.108,9.598)
    await portrait('country',0,Vector2(-28.,-37.),-.36,-.514,14.33,false,28.)
    g.atlas._slide(Vector2i.UP)
    while w.pending:w.look_ahead()
    var span:=Vector2(w.chart.bridge_x(),2.)
    await portrait('citadel',0,span,-.012,.181,12.6)
    var ship:Dictionary=g.sail.piers.filter(func(p):return p.id=='0.-1')[0]
    await portrait('boarding',0,ship.at+Vector2(-3.,18.08),-.369,.181,8.33,false,1.)
    g.atlas._slide(Chart.NORTH)
    while w.pending:w.look_ahead()
    var at:Vector2=w.chunks[w.origin].site.p
    await portrait('castle',0,at+Vector2(3.,-41.),PI-.12,-.283,13.,false,17.)
    await portrait('fair',0,at+Vector2(-2.,35.),-.04,.19,13.)
    var door:Dictionary=g.houses.doors.filter(func(e):return e.site.cell==Chart.NORTH and e.get('gate',-1)==0 and not e.has('room'))[0]
    g.pos=door.landing;g.yaw=.0;g.pitch=.02;g._snap_view()
    if not Walk.open(g,door):print('FAIL stair threshold');quit(1);return
    g.houses.Sill.unhook(g.houses)
    var rise:Dictionary=g.entity_by_id[w.hall.exits[1].id]
    await portrait('stairs',1,rise.xy+rise.out*6.73,atan2(rise.out.x,rise.out.y),.098,13.074)
    g.menu('title');g.book.create('99','99');w=g.land
    while w.pending:w.look_ahead()
    await portrait('ice',0,Vector2(2.,19.68),.262,-.062,11.576)
    g.menu('title');g.book.create('Ярь','Ярь');w=g.land
    g.atlas._slide(Chart.NORTH)
    while w.pending:w.look_ahead()
    at=w.chunks[w.origin].site.p
    await portrait('mill',0,at+Vector2(3.,19.),-.231,.365,9.6)
    check(scenes==15,'plate count')
    print('Studio GL: ',scenes*4,' captures, ',checks-errors,' / ',checks,'  errors: ',errors)
    g.free();quit(1 if errors else 0)
