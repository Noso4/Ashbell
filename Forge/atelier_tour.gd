# 10.0 · Thirty seconds in-engine, including the actual before/after wipe.
# Capture with --fixed-fps 24 --write-movie /path/to/take.png
# No external layers, imported camera paths, saves or settings files.
extends SceneTree
const DT:=1./24.
const LENS:=[63,84,101,68,64,68,61,68,64,79]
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

func take(j:int):
    match j:
        0:begin(-.74,101.34,-.019,.07,14.5,0)
        1:g.command('debug')
        2:g.command('d:compare')
        3:begin(.14,21.4,-.042,.107,12.,1,1)
        4:
            g.command('debug');g.lab.choose(0);g.command('d:compare')
        5:
            g.command('return_title');g.book.create('Земли утра','Равенна');w=g.land
            while w.pending:w.look_ahead()
            begin(.0,18.38,.0,.08,9.598,2)
        6:begin(.0,18.38,.0,.08,9.598,3)
        7:
            begin(.0,18.38,.0,.08,9.598,1)
            g.command('debug');g.command('d:world')
            g.command('d:fly');g.command('d:reveal');g.command('d:warp')
        8:
            # The north road. Click the atlas, then use the normal flight.
            g.atlas.desk.click(g.atlas.desk.CARD+Vector2(w.chart.bridge_x(),-37.)*1.5)
            g.photo=false
        9:
            # Cut ahead over the bridge, on the same 96 m grid.
            g.photo=true
            g.scout.travel(Vector2(w.chart.bridge_x(),7.)+Vector2(Vector2i.UP-w.origin)*96.)
            g.feet=4.13;g.cam_floor=g.feet;g.pitch=.06;g.yaw=.029;w.time_of_day=13.2

func move(j:int,i:int):
    var u:=smoothstep(.0,1.,float(i)/float(LENS[j]-1))
    match j:
        0,5,6:
            g.pad.axes=Vector2.UP
            g.pitch=.064-.092*u
            if j>0:g.yaw=-.134*u
        1:
            if i==23:g.command('d:style:1')
            if i in [45,50,55]:g.command('d:light')
        2:
            if i==47:g.command('d:style:3')
            if g.lab.plate_a:g.lab.seam=576.+417.*sin(2.13*PI*u)
        3:
            g.pad.axes=Vector2.UP
            g.pitch=.112-.153*u;g.yaw=-.048+.171*u
            if i==32:g.play_action(KEY_F)
        4:
            if g.lab.plate_a:g.lab.seam=535.+513.*cos(u*PI)
        7:
            if i==31:g.command('d:map')
        8:
            g.pitch=-.044-.426*u;g.yaw=.06+.235*u
            g.scout.move(DT,Vector2.UP,.92*(1.-u*.48),false)
        9:
            g.pitch=.06+.13*u;g.yaw=.029-.085*u
            g.scout.move(DT,Vector2.UP*.412,-.104,false)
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
            1:verify(j,g.mode=='debug' and g.lab.lighting==3 and g.atelier.style==1)
            2,4:verify(j,g.lab.plate_a!=null and g.lab.stamp==(1 if j==2 else 0))
            7:verify(j,g.mode=='map' and g.scout.reveal and g.scout.flying and g.scout.warp)
            8:verify(j,g.mode=='play' and g.feet>12. and g.scout.flying)
            9:verify(j,g.mode=='play' and w.origin==Vector2i.UP and g.scout.flying)
            _:verify(j,g.mode=='play' and g.pos.distance_to(start)>2.)
    g.sound.shutdown()
    for j in 8:await process_frame
    g.free();quit(1 if failed else 0)
