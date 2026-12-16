# 11.0 · Thirty seconds in-engine, from the first jetty to the far shore.
# Capture with --fixed-fps 24 --write-movie /path/to/take.png
# No external layers, imported camera paths, saves or settings files.
extends SceneTree
const DT:=1./24.
const Chart=preload('res://code/strata.gd')
const LENS:=[65,64,64,72,73,80,82,64,91,65]
var pier:Dictionary={}
var crossing:Dictionary={}
var departure:Vector2i
var g
var w
var failed:=0
var proof:=""
var start:=Vector2.ZERO
func _init():run.call_deferred()
func verify(i:int,ok:bool):
    if not ok:failed+=1
    print('take ',i,' ',g.mode,' renderer ',g.atelier.style+1,' position ',g.pos,' result ',ok)

func begin(x:float,z:float,yaw:float,pitch:float,hour:float,press:int,area:=0):
    if g.mode!='play':g.menu('play')
    g.atelier.style=press;g.atelier.bind(g)
    w.time_of_day=hour
    start=Vector2(x,z)
    g.lamp=false
    if w.frontier:
        g.pos=start;g.yaw=yaw;g.pitch=pitch;g._snap_view()
    else:g._relocate(area,start,yaw,pitch)
    g.tip_timer=.0;g.place_time=.0;g.save_flash=.0;g.toast_time=.0
    g.photo=true;g.fade=.0;g.arrival_grace=7.;g.pad.reset()

func anchor(seedword:String,tile:Vector2i):
    g.menu('title');g.book.create(seedword,seedword);w=g.land
    if tile!=w.origin:g.atlas._slide(tile)
    while w.pending:w.look_ahead()
    g.watch.clear_record();g.combat.cancel()

func stand(p:Vector2,to:Vector2,tilt:float,hour:float,press:=1):
    begin(p.x,p.y,atan2(p.x-to.x,p.y-to.y),tilt,hour,press)
    g.interact_cool=.0;g._detect()

func take(j:int):
    match j:
        0:
            anchor('Равенна',Vector2i.UP)
            pier=g.sail.piers.filter(func(e):return e.id=='0.-1')[0]
            stand(pier.at+Vector2(-.41,16.09),pier.at+Vector2(.21,.0),.171,8.33)
        1:
            stand(pier.at+Vector2(-.23,6.),pier.skiff,-.59,12.56)
            g.play_action(KEY_E)
        2:
            anchor('99',Vector2i.ZERO)
            stand(Vector2(1.,19.61),Vector2(-.59,1.),.0,11.576)
        3:
            anchor('Ярь',Chart.NORTH)
            var p:Vector2=w.chunks[w.origin].site.p
            stand(p+Vector2(3.,19.),p+Vector2(6.,2.),.297,9.6)
        4:
            anchor('Равенна',Chart.NORTH)
            var p:Vector2=w.chunks[w.origin].site.p
            stand(p+Vector2(-2.,36.7),p,.105,13.)
        5:
            crossing=g.houses.doors.filter(func(v):return v.site.cell==Chart.NORTH and v.get('gate',-1)==0 and not v.has('room'))[0]
            stand(crossing.landing,crossing.xy,.073,13.)
            g.play_action(KEY_E)
        6:
            if not w.zone:return
            g.houses.Sill.unhook(g.houses)
            crossing=g.entity_by_id[w.hall.exits[1].id]
            stand(crossing.xy+crossing.out*6.74,crossing.xy,.101,13.)
        7:
            anchor('Равенна',Vector2i.UP)
            pier=g.sail.piers.filter(func(e):return e.id=='0.-1')[0]
            stand(pier.at+Vector2.RIGHT*4.393*pier.hand,pier.till,-.283,12.45)
            g.play_action(KEY_E)
        8:
            departure=w.origin
            g.command('s:buy')
        9:
            pier=g.sail.piers.filter(func(e):return e.cell==w.origin)[0]
            stand(pier.arrival,pier.arrival+Vector2.UP*19.,.043,w.time_of_day)

func move(j:int,i:int):
    var u:=smoothstep(.0,1.,float(i)/float(LENS[j]-1))
    match j:
        0:
            g.pad.axes=Vector2.UP;g.pitch=.171+.077*u
        1:
            g.pitch=-.559+.251*u;g.pad.axes=Vector2(-.288+.531*u,-.96)
        2:
            g.pad.axes=Vector2.UP;g.pitch=-.102+.189*u;g.yaw=.071-.152*u
        3:
            g.pad.axes=Vector2(1.,-.097);g.yaw=-.18+.481*u;g.pitch=.306+.106*u
        4:
            g.pad.axes=Vector2.UP;g.pitch=.107+.212*u
        5:
            if i>6:g.pad.axes=Vector2.UP
            g.pitch=.073-.593*sin(PI*.89*u)
        6:
            g.pad.axes=Vector2.UP;g.pitch=.117-.186*u
            if i==33:g.play_action(KEY_E)
        7:
            if i==29:g.command('s:route:0')
        9:
            g.pad.axes=Vector2.UP;g.pitch=.043+.081*u
    g._process(DT)
    g.place_time=0.;g.toast_time=0.;g.tip_timer=0.;g.save_flash=0.

func run():
    if DisplayServer.get_name()=='headless':quit(3);return
    seed(221)
    var args:=OS.get_cmdline_user_args()
    if args:proof=args[0];DirAccess.make_dir_recursive_absolute(proof)
    g=load('res://valley.tscn').instantiate();g.testing=true;root.add_child(g);g.set_process(false)
    g.sound.silent=not proof.is_empty();g.book.no_disk=true;g.begin();w=g.land
    await process_frame;await RenderingServer.frame_post_draw;await process_frame
    for j in LENS.size():
        take(j)
        for i in LENS[j]:
            move(j,i)
            if not proof:await process_frame
            elif i in [0,LENS[j]/2,LENS[j]-1] or i%16==1:
                await process_frame;await RenderingServer.frame_post_draw
                var img:=root.get_texture().get_image()
                img.resize(576,324,Image.INTERPOLATE_LANCZOS)
                img.save_png(proof.path_join('%02d-%03d.png'%[j,i]))
        match j:
            1:verify(j,g.sail.rowing and g.pos.distance_to(start)>5.)
            5:verify(j,g.mode=='play' and w.zone==1 and g.atlas.under=='0.-2')
            6:verify(j,g.mode=='play' and not w.zone and w.origin==crossing.bank and w.origin!=Chart.NORTH)
            7:verify(j,g.mode=='tickets' and g.sail.selection==0)
            8:verify(j,g.mode=='play' and w.origin!=departure and g.ash==2)
            _:verify(j,g.mode=='play' and g.pos.distance_to(start)>2.)
    g.sound.shutdown()
    for j in 8:await process_frame
    g.free();quit(1 if failed else 0)
