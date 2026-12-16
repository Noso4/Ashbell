extends SceneTree
## Input, isolation, survey and streaming checks. No real saves are opened.
## See also studio_gl.gd: the dummy renderer cannot capture the wipe.
const Chart=preload('res://code/strata.gd')
const Profile=preload('res://code/atelier.gd')
var g
var lab
var sc
var checks:=0
var errors:=0
func _init():run.call_deferred()
func check(ok:bool,which:String):
    checks+=1
    if ok:return
    print('FAIL ',which,' at ',g.pos,' ',g.mode,' ',g.land.zone)
    errors+=1

func key(k:Key):
    var e:=InputEventKey.new();e.physical_keycode=k
    e.pressed=true;g._input(e);e.pressed=false;g._input(e)

func finger(p:Vector2,pressed:bool,index:=1):
    var e:=InputEventScreenTouch.new();e.position=p;e.pressed=pressed;e.index=index
    g._input(e)

func touch(p:Vector2):
    finger(p,true);finger(p,false)

func draw():
    g.ui.queue_redraw();await process_frame;await process_frame

func tap(id:String):
    await draw()
    for action in g.ui.hits:
        if action.id==id:touch(action.r.get_center());return
    check(false,'no hit '+id)

func knobs():
    var a=g.atelier
    check(a.values==a.FACTORY and a.values.size()==4,'factory')
    await tap('settings');await tap('debug')
    check(g.mode=='debug' and not g.started and lab.last=='settings','title debug')
    var first:Transform3D=g.land.camera.global_transform
    var clock:float=g.clock
    var day:float=g.land.time_of_day
    await tap('d:light');await tap('d:lamp')
    for i in 4:
        key(KEY_1+i)
        check(a.style==i and g.land.press==i and g.folio.get_shader_parameter('press')==i,'preset '+str(i))
        check(g.land.atmosphere.get_shader_parameter('press')==i,'sky '+str(i))
        for j in 7:
            var tag:='%d.%d'%[i,j]
            var before:Array=a.values.duplicate(true)
            g.command('d:minus:'+str(j))
            check(a.values[i][j]==before[i][j]-1,tag+' decremented')
            g.command('d:plus:'+str(j))
            check(a.values==before,tag+' exact roundtrip')
            a.set_value(j,-100);check(a.values[i][j]==a.low(j),tag+' low')
            a.set_value(j,100);check(a.values[i][j]==a.high(j),tag+' high')
            a.set_value(j,before[i][j]+1)
        lab.refresh()
        g._process(.1)
        check(g.land.camera.global_transform==first and g.land.time_of_day==day and g.clock==clock and not g.lamp,'no drift '+str(i))
        check(g.land.material(1,120+i).get_shader_parameter('press')==i,'late material')
    var file:=ConfigFile.new();a.write(file)
    var c:=Profile.new();var text:=file.encode_to_text()
    check(not 'flight' in text and not 'reveal' in text and not 'warp' in text,'session only')
    file.clear();check(file.parse(text)==OK,'decode');c.read(file)
    check(c.style==3 and a.values==c.values,'28 preferences')
    await tap('d:style:1');await tap('d:reset')
    check(a.values[1]==a.FACTORY[1] and a.values[0]==c.values[0] and a.values[2]==c.values[2] and a.values[3]==c.values[3],'only reset B')
    await draw()
    var start:=Vector2(252,237)
    finger(start,true)
    check(a.values[1][0]==2,'tap low')
    var e:=InputEventScreenDrag.new();e.position=Vector2(450,237);e.index=2;g._input(e)
    check(a.values[1][0]==2,'two fingers do not share a row')
    e.index=1;g._input(e);finger(e.position,false)
    check(a.values[1][0]==10 and lab.pointer==lab.NO_POINTER,'touch drag and release')
    key(KEY_H);await draw();check(lab.hidden and not g.ui.hits,'clean plate')
    touch(start);check(not lab.hidden and a.values[1][0]==10,'unhide without clicking through')
    for i in 3:g.command('pixels');check(g.land.press==1 and a.values[1][0]==10,'independent budget')
    key(KEY_ESCAPE);check(g.mode=='settings' and g.menu_history=='title','back one level')
    key(KEY_ESCAPE);check(g.mode=='title' and g.clock==clock,'back to title')
    file.set_value('atelier','style','unknown');file.set_value('atelier','woodcut',[66])
    file.set_value('atelier','prism',[-1,21,16,0,null,'hi',3])
    c=Profile.new();c.read(file)
    check(not c.style and c.values[1]==[2,20,16,0,15,14,3] and c.values[2]==c.FACTORY[2],'partial or corrupt preferences')

func campaign():
    g.begin();g.hp=47.;g.ash=21;g.mana=32.;g.vials=1
    var old:Dictionary=g.flags.duplicate(true)
    var point:String=g.checkpoint
    key(KEY_P);await tap('settings');await tap('debug');key(KEY_TAB)
    check(lab.tools and g.menu_history=='pause','pause route')
    await tap('d:reveal');await tap('d:warp');await tap('d:map')
    check(sc.reveal and sc.warp and g.mode=='map' and g.flags==old,'reversible survey')
    await draw();var pins:=0
    for hit in g.ui.hits:
        if hit.id.begins_with('track:'):pins+=1
    check(pins==g.land.data.pins.size()+g.land.signals.size(),'all campaign pins')
    await tap('fast:ring')
    check(g.mode=='play' and g.pos.distance_to(g.entity_by_id.ring.xy)<4. and g.land.valid(g.pos,.31,false,g.feet,true),'jump to hidden shrine')
    check(g.flags==old and g.hp==47. and g.ash==21 and g.mana==32. and g.vials==1 and g.checkpoint==point,'no activations and no heal')
    g._relocate(1,Vector2(.0,21.),.0)
    key(KEY_M);touch(g.ui._pin_position(Vector2(-52.,54.)))
    check(g.mode=='play' and not g.land.zone and g.pos.distance_to(Vector2(-52.,54.))<5.,'leave indoor chart')
    g.combat.danger=1.
    check(not sc.toggle() and not sc.flying,'reject combat')
    g.combat.danger=.0;g.life.thrown.append({})
    check(not sc.toggle() and not sc.flying,'reject airborne item')
    g.life.thrown.clear()
    var hold:Vector2=g.pos
    check(not sc._land(Vector2(998,998)) and g.pos==hold and not sc.flying,'no free spot: no invalid coordinates')
    key(KEY_F3);key(KEY_TAB);await tap('d:fly');await tap('d:done')
    var first:float=g.feet
    check(sc.flying and not g.landed and not g.save_game(),'no aerial save')
    var hand:Dictionary=g.bag.state().duplicate(true)
    key(KEY_I);g.command('bag:use')
    check(g.mode=='bag' and hand==g.bag.state() and g.bag.message.begins_with('Приземлитесь'),'no new cargo in flight')
    key(KEY_ESCAPE);check(g.mode=='play' and sc.flying,'return to flight')
    var time:float=g.elapsed
    var hour:float=g.land.time_of_day
    var pause:float=g.clock
    key(KEY_F3);g.command('d:lamp');g.command('d:light');g.command('d:light');g.command('d:light')
    check(not g.lamp and lab.preview_lamp and is_equal_approx(g.land.time_of_day,hour) and g.land.night>.9,'preview seen, not saved')
    key(KEY_F3);check(g.clock==pause and lab.lighting==0 and not lab.preview_lamp and g.land.night<.1,'restore real lighting in flight')
    finger(Vector2(1052,427),true);g.adventure(.1);finger(Vector2(1052,427),false)
    check(g.feet>first+.8 and g.air_speed==0.,'touch up')
    finger(Vector2(1052,550),true);g.adventure(.1);finger(Vector2(1052,550),false)
    check(absf(g.feet-first)<.003,'touch down')
    g.scout.move(1.,Vector2.RIGHT,1.,true)
    var held:float=g.feet
    for i in 8:g.adventure(.1)
    check(absf(held-g.feet)<.0001 and g.hp==47.,'hover and suspend')
    check(g.elapsed==time and g.land.time_of_day==hour and not g.watch.hunting,'freeze adventure in flight')
    var lamp:bool=g.lamp;key(KEY_F);check(g.lamp!=lamp,'lamp in flight')
    key(KEY_M);await draw();touch(Vector2(588,586))
    check(sc.flying and g.mode=='play' and g.pos.x<=202. and g.pos.y<=202.,'bounded airborne warp')
    check(sc.toggle() and g.landed and g.land.valid(g.pos,.31,false,g.feet,true) and g.save_game(),'safe touchdown')
    key(KEY_M);await tap('warp_off');await draw();touch(Vector2(274,302))
    check(not sc.warp and g.has_mark and g.mode=='play','restore click-to-mark')
    g.menu('title')

func streamed():
    g.book.create('Краски','Равенна')
    var w=g.land;var a=g.atlas
    check(w.frontier and w.press==1 and w.material(24).get_shader_parameter('press')==1,'coats in second world')
    var visited:Dictionary=a.opened.duplicate(true);var path:Dictionary=a.walked.duplicate(true)
    var flags:Dictionary=g.flags.duplicate(true)
    sc.reveal=false;key(KEY_M)
    var chart=a.desk
    var unknown:Image=chart.paper.get_image()
    key(KEY_M);sc.reveal=true;sc.warp=true;key(KEY_M)
    var shown:Image=chart.paper.get_image()
    var change:=0
    for y in 160:
        for x in 160:
            if unknown.get_pixel(x,y)!=shown.get_pixel(x,y):change+=1
    check(change>20000 and chart.sites.size()>3,'uncharted terrain and sites')
    var before:int=w.erected
    key(KEY_W);key(KEY_A)
    check(chart.page_cell==Vector2i(-1,-1) and not w.origin,'physical map keys')
    key(KEY_S);key(KEY_D)
    check(chart.page_cell==Vector2i.ZERO and not w.origin,'physical map keys back')
    for j in 4:await tap('m:pan:3')
    check(w.erected==before and not w.origin and chart.page_cell==Vector2i(-4,0) and chart.cuttings.size()==25,'pan west without streaming')
    check(a.opened==visited and a.walked==path and g.flags==flags,'no memory written')
    var here:=Vector2(110,380)
    var requested:Vector2=chart.page_offset+(here-chart.CARD)/1.5
    await draw();touch(here)
    check(g.mode=='play' and w.origin==Chart.offset(requested),'new origin at target')
    var delta:Vector2=g.pos+Vector2(w.origin)*96.-requested
    check(delta.length()<6. and w.valid(g.pos,.31,false,g.feet,true),'accurate safe placement')
    check(g.save_game(),'save ground position')
    var world:Dictionary=g.book.latest(g.book.current);var address:Vector2i=w.origin
    check(sc.toggle() and sc.flying,'take off in sandbox')
    var p:Vector2=g.pos
    for i in 43:sc.move(.1,Vector2.UP,.33,true)
    check(w.origin.y<address.y and g.pos.distance_to(p+Vector2.UP*136.74+Chart.vector(address,w.origin))<.01,'fly over local origin')
    check(not g.save_game() and g.book.latest(g.book.current).here==world.here,'air did not replace disk')
    check(a.opened==visited and a.walked==path,'flyover not a visit')
    key(KEY_M);chart.pan(1);var relative:float=g.feet-sc._bed()
    chart.click(Vector2(489,390));check(sc.flying and absf((g.feet-sc._bed())-relative)<.01,'height kept during warp')
    check(sc.toggle() and g.landed and w.valid(g.pos,.31,false,g.feet,true),'land in new origin')
    check(w.chunks.size()<=49 and a.present.size()==9,'bounded resident cast')
    key(KEY_M);chart.pan(2);chart.pan(-1);check(chart.page_cell==w.origin,'recenter')
    key(KEY_M);sc.reveal=false;sc.warp=false;key(KEY_M)
    check(chart.sites.size()==visited.size(),'old ink only')
    key(KEY_M);g.menu('title')
    check(g.land.press==1 and not sc.flying,'original world updated')
    g.book.open(1);check(g.land.origin==address and g.pos.distance_to(Vector2(world.here[0],world.here[1]))<.02,'reload safe position')
    # Stand inside a real, generated hall. Its floor plan has its own affine
    # transform, negative cells and impassable gaps inside the bounding box.
    var cell:=Chart.NORTH
    a._slide(cell);w=g.land;w.interior(cell)
    a.under=Chart.address(cell);a._join();a._arrive(w.hall.landing,.0,.0)
    var rooms:Dictionary=a.halls.duplicate(true)
    sc.reveal=true;sc.warp=true;key(KEY_M);await draw()
    var axes:Array=chart._hall_chart(w.hall)
    var goal:=Vector2(w.hall.goal)*12.
    touch(axes[0]+goal*axes[1])
    check(w.zone and a.halls==rooms and g.mode=='play','no room credit for reading a plan')
    check(w.valid(g.pos) and g.pos.distance_to(goal)<4.,'reachable room on floor plan')
    check(sc.toggle(),'flight indoors')
    sc.move(.3,Vector2.LEFT,1.,false);check(sc.toggle() and w.valid(g.pos),'room landing')
    g.menu('title')

func run():
    seed(215);g=load('res://valley.tscn').instantiate();g.testing=true
    root.add_child(g);g.set_process(false);lab=g.lab;sc=g.scout;g.book.no_disk=true
    await knobs();await campaign();await streamed()
    print('Studio and survey: ',checks-errors,' / ',checks,'  errors: ',errors)
    g.free();quit(1 if errors else 0)
