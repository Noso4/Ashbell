extends SceneTree
## Meet the captain from the actual pier. No level switch helper or forced
## balance change during the trip. Also cross a distant stair keeping the
## same floor open, and verify fresh and restored versions of each journey.
const Feet=preload('strides.gd')
const Chart=preload('res://code/strata.gd')
const Builder=preload('res://code/architect.gd')
var g
var w
var s
var a
var checks:=0
var err:=0
func _init():run.call_deferred()
func expect(ok:bool,msg:String):
    checks+=1
    if ok:return
    err+=1
    if err<30:print('FAIL ',msg,' at ',g.pos,' layer ',w.zone,' floor ',g.feet,' prompt ',g.prompt.get('id','-'),' mode ',g.mode)
func face(at:Vector2,q:Vector2):
    g.pos=at;g.yaw=atan2(at.x-q.x,at.y-q.y);g.pitch=-.18
    g.combat.cancel();g.watch.clear_record();g.arrival_grace=8.
    g._snap_view();g.interact_cool=.0;g._detect()
func port(key:String) -> Dictionary:
    for p in s.piers:
        if p.id==key:return p
    return {}
func fresh():
    w=g.land;s=g.sail;a=g.atlas
func back():
    var floating:bool=s.rowing
    var p:Vector2=g.pos
    var frame:int=w.zone
    var id:int=g.book.current
    var sandbox:bool=w.frontier
    var boathouse:String=s.loan
    var purse:int=g.ash
    g.combat.danger=.0;g.watch.clear_record();g.testing=false;expect(g.save_game(),'can save here');g.testing=true
    g.menu('title');await process_frame
    if sandbox:g.book.scan();g.book.open(id)
    else:g.begin(true)
    fresh()
    expect(g.mode=='play' and w.zone==frame and p.distance_to(g.pos)<.05,'recover exact address '+str(p))
    expect(s.loan==boathouse and s.rowing==floating and g.ash==purse,'recover boat and purse')
func touch(pt:Vector2,down:bool):
    var event:=InputEventScreenTouch.new()
    event.index=0;event.position=pt;event.pressed=down
    g._input(event)

# Press the painted flag, not the map's generic custom marker or a label
# underneath. The paper and the streamed folio use different projections.
func charts(key:String):
    var d:=port(key)
    if not d:expect(false,'missing dock marker');return
    g.menu('map');g.ui.queue_redraw();await process_frame;await process_frame
    var p:Vector2=s.here(d,'at')
    var at:Vector2=a.desk._on_page(p) if w.frontier else g.ui._pin_position(p)
    var hit:int=g.ui._at(at)
    expect(hit>=0 and g.ui.hits[hit].id=='s:port:'+key,'flag over other pins')
    if w.frontier:
        touch(at,true);touch(at,false)
    else:
        var click:=InputEventMouseButton.new()
        click.button_index=MOUSE_BUTTON_LEFT;click.position=at;click.pressed=true
        g._input(click);click.pressed=false;g._input(click)
    expect(g.mode=='play' and g.has_mark and g.waypoint.distance_to(s.here(d,'arrival'))<.01,'waypoint on the pier')
    g.menu('play');g.has_mark=false;g.tracking=''

func oars(key:String,reopen:bool):
    var d:=port(key)
    if not d:expect(false,'missing pier '+key);return
    var start:Vector2=s.here(d,'skiff');var foot:=Vector2(s.here(d,'at').x,start.y)
    face(foot,start)
    print('MOOR ',key,' ',foot,' deck ',g.feet,' berth ',start,' keel ',w.ground(start))
    expect(w.valid(foot) and s._sounding(start,PI if d.f>0 else .0),'wet keel & firm seat')
    expect(g.prompt.get('k')=='oars','pilings clear')
    g.play_action(KEY_E)
    expect(s.rowing and w.valid(g.pos,.31,false,g.feet,true) and s.vessel and not s.idle.has(key),'board')
    if not s.rowing:return
    var basis:Basis=s.vessel.oars[0].basis
    var stick:=Vector2(144,494)
    if w.frontier:
        touch(stick,true)
        var drag:=InputEventScreenDrag.new();drag.position=stick+Vector2.UP*69.;drag.index=0
        g._input(drag)
        expect(g.pad.axes.y<-.8,'touch stick forward')
    for i in range(16):
        if w.frontier:s.steer(.046)
        else:s.pull(1.,.0,false,.046)
        g.clock+=.046;s.tide()
    if w.frontier:
        touch(stick,false);expect(g.pad.axes==Vector2.ZERO,'release touch stick')
    expect(s.vessel.oars[0].basis!=basis and g.pos.distance_to(start)>1.08 and s.glide>1.7,'oars and propulsion')
    if reopen:await back()
    expect(not g.scout.toggle() and not g.scout.flying,'no flight over active craft')
    var initial:float=s.angle
    for i in 12:s.pull(.79,.36,true,.04)
    expect(absf(angle_difference(s.angle,initial))>.121 and s._sounding(g.pos,s.angle),'hull turns safely')
    g.interact_cool=.0;g._detect();g.play_action(KEY_E)
    expect(not s.rowing and w.valid(g.pos,.31,false,g.feet,true),'leave skiff')
    var seat:Vector2=s.waterline()
    face(g.pos,seat);g.play_action(KEY_E)
    expect(s.rowing and g.pos.is_equal_approx(seat),'take back the same hull')
    if s.rowing:
        for i in range(180):s.pull(1.,.0,true,.04)
        expect(s._sounding(g.pos,s.angle),'cannot row over land or boardwalk')
        s._shore()
    expect(not s.rowing,'can always get out')
    s.reset()
func book(d:Dictionary) -> bool:
    if not d:expect(false,'missing destination dock');return false
    var desk:Vector2=s.here(d,'till');var p:Vector2=s.here(d,'at')
    face(p,desk)
    var step:Vector2=Vector2.RIGHT*d.hand*.076
    var t:float=g.feet
    var good:=true
    for i in 58:
        g.walk(step,.026)
        if absf(g.feet-t)>.296 or not g.landed:good=false
        t=g.feet
    print('GANGPLANK ',d.id,' ',p,' to ',g.pos,' height ',t,' asked ',g.prompt.get('k'))
    expect(good and absf(d.hand*(g.pos.x-p.x)-4.408)<.01 and t>2.06 and t<2.55,'walk on deck')
    g._camera(.0);g._detect()
    expect(g.prompt.get('k')=='ticket','booking prompt')
    g.play_action(KEY_E)
    expect(g.mode=='tickets' and s.sailings.size()==(3 if w.frontier else 1),'list of sailings')
    return g.mode=='tickets' and not s.sailings.is_empty()
func sail(d:Dictionary,free:=false) -> String:
    if not book(d):return ''
    var ticket:Dictionary=s.sailings[0]
    var key:String=ticket.to.id
    var before:float=w.time_of_day
    var purse:int=g.ash
    var hour:float=fposmod(before+ticket.minutes/60.,24.)
    var home:String=a.home if w.frontier else g.checkpoint
    g.hp=68.;g.vials=1
    g.command('s:route:0')
    if not free:
        g.ash=0;g.command('s:buy');expect(g.mode=='tickets' and g.ash==0,'no unpaid passage')
        g.ash=purse;g.back();expect(s.selection==-1 and g.ash==purse,'unspent fare')
        g.command('s:route:0')
    expect((ticket.fare==0)==free and key!=d.id,'price and projection')
    g.command('s:buy')
    expect(g.mode=='crossing' and g.ash==purse,'set sail first')
    for i in range(54):
        if g.mode!='crossing':break
        g._process(.094)
        if i%5==3:await process_frame
    print('SAILED ',d.title,' → ',ticket.to.title,' · ',ticket.metres,' m · ',ticket.minutes,' min · ',ticket.fare,' sparks')
    expect(g.mode=='play' and g.ash==purse-ticket.fare and g.pos.distance_to(ticket.to.arrival)<.05 and (not w.frontier or ticket.to.cell==w.origin),'fare on arrival')
    expect(g.hp==68. and g.vials==1 and home==(a.home if w.frontier else g.checkpoint),'no free healing or rebinding')
    expect(g.landed and not g.swimming and absf(w.time_of_day-hour)<.002 and w.valid(g.pos),'destination, landing & travel time')
    expect(not s.receipt.has(d.id) if free else s.receipt.get(key)==d.id,'stamp or redeem')
    return key
func ports(first:String):
    g.ash=5
    await oars(first,true)
    var dest:String=await sail(port(first))
    if not dest:return
    await back()
    expect(s.receipt.get(dest)==first,'paid return after restart')
    await oars(dest,false)
    # Re-read the arrival generation: the previous check reset its logbook.
    g.menu('title');await process_frame
    if first=='blue':g.begin(true)
    else:g.book.scan();g.book.open(1)
    fresh()
    expect((await sail(port(dest),true))==first,'return voyage')
func wormhole():
    a._slide(Chart.NORTH);await process_frame
    var start:Dictionary={}
    for door in g.houses.doors:
        if door.site.cell==Chart.NORTH and door.get('gate',-1)==0 and not door.has('room'):start=door;break
    if not start:expect(false,'castle main stair');return
    var guild:Dictionary={}
    for e in g.entities:
        if e.k=='guild' and e.site.cell==Chart.NORTH and e.gate==0:guild=e;break
    if not guild:expect(false,'guild register');return
    var sign:Vector2=guild.xy
    face(sign+start.out*1.92,sign)
    expect(g.prompt.get('id')==guild.id,'register is reachable')
    g.play_action(KEY_E)
    expect(g.mode=='talk' and g.flags.has('register/'+start.site.id),'read the passage ledger')
    g.command('m:lodging')
    var target_inn:Vector2=guild.inn+Chart.vector(guild.site.cell,w.origin)
    expect(g.mode=='play' and g.has_mark and target_inn.is_equal_approx(g.waypoint) and w.valid(target_inn),'ledger marks an unobstructed inn')
    a.clear_marker()
    face(start.landing,start.xy)
    expect(Feet.open(g,start) and a.under=='0.-2','steps inwards')
    if not w.zone:return
    var e:Dictionary=g.entity_by_id[w.hall.exits[1].id]
    var target:Vector2i=e.bank
    var id:String=w.hall.id;var rooms:int=hash(w.hall.links)
    var to:Vector2=e.xy+e.out*1.59
    g.houses.Sill.unhook(g.houses);face(to,e.xy)
    g.book.staged=true
    g.play_action(KEY_E)
    expect(a.unlatch==e.id and g.pos==to and w.zone==1,'door waits, player free')
    for i in 27:
        a.advance();g.houses.tick(.043)
        if i%5==0:await process_frame
    g.book.staged=false;g.houses.tick(.49)
    expect(w.joint and w.origin==target and w.hall.id==id and hash(w.hall.links)==rooms,'distant bank, same inhabitant')
    if not w.joint:return
    await back()
    expect(w.joint and w.sill.id==e.id and w.hall.id==id,'open remote stair on reload')
    expect(Feet.through(g) and not w.zone and a.under=='' and target==w.origin,'distant ascent')
    if not w.joint:return
    print('DISTANCE ',w.origin,' · ',Chart.vector(Chart.NORTH,w.origin).length(),' m')
    var outside:Dictionary=w.sill
    face(g.pos,outside.xy)
    expect(Feet.through(g) and w.zone==1 and w.hall.id==id and a.under=='0.-2','reverse on foot')
    g.houses.Sill.unhook(g.houses);await back()
    expect(w.hall.id==id and not w.joint,'closed stair save')
func debug():
    var before:float=g.clock;var lapse:float=g.elapsed
    g.menu('debug');g.command('d:world');g.command('d:hour:0');g.command('d:hour:-2')
    expect(w.time_of_day==23.,'hour wraps to previous day')
    g.command('d:hour:12');g.command('d:hour:-1');g.menu('play')
    expect(w.time_of_day==13. and g.clock==before and g.elapsed==lapse,'real sun without skipping timers')
    await back();expect(w.time_of_day==13.,'hour after restart')
func run():
    seed(456)
    if OS.get_environment('ASHBELL_SAVE_QA')!='1' or not 'ashbell-test' in OS.get_user_data_dir():quit(2);return
    g=load('res://valley.tscn').instantiate();g.testing=true;root.add_child(g);g.set_process(false)
    g.book.staged=false;g.begin(false);fresh()
    await charts('blue');await charts('salt')
    await ports('blue');await debug();g.menu('title');await process_frame
    g.book.create('Речные ворота','Равенна');fresh()
    a._slide(Vector2i.UP);await process_frame
    await charts('0.-1')
    await ports('0.-1');await debug();await wormhole()
    g.free();print('WATERWAYS: ',checks-err,' / ',checks,'  errors: ',err);quit(1 if err else 0)
