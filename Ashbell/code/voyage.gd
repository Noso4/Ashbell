extends RefCounted
## The harbourmaster. Keep the address of a borrowed boat, not a Node or
## a distant floating-point world position. An idle skiff is the same boat
## that becomes the player's seat. Only the oars are animated separately.
const Chart=preload('res://code/strata.gd')
const Yard=preload('res://code/architect.gd')
const Quays=preload('res://code/quays.gd')
const Print=preload('res://code/bill.gd')
var g
var w
var piers:Array=[]
var idle:Dictionary={}
var loan:=''
var vessel:Dictionary={}
var moored:=Vector2.ZERO
var cell:=Vector2i.ZERO
var angle:=.0
var glide:=.0
var rudder:=.0
var phase:=.0
var labour:=.0
var rowing:=false
var counter:Dictionary={}
var sailings:Array=[]
var receipt:Dictionary={}
var selection:=-1
var crossing:=.0
var note:=''
var clearance:=.0

func prepare(game):
    g=game;w=game.land
    if w.frontier:return
    # Campaign: extend two already mapped waterfronts, without changing the
    # addresses of any of the quest props, the gallery, or the old galleons.
    var chart:=Chart.new('Вейра')
    piers=Quays.direct()
    for spec in piers:
        var b:=Yard.new(chart,chart.site(Vector2i.ZERO))
        Quays.build(b,spec)
        for key in b.plan.parts:
            for shape:Transform3D in b.plan.parts[key]:
                var node:MeshInstance3D=w.model(key,shape.origin,1.,0);node.transform=shape
        Quays.rig(w,b.plan,w.levels[0])
        for o:Vector4 in b.plan.walls:w._collide(w._buckets[0],o)
        w.lintels[0].merge(b.plan.tops)
        w.data.zones[0].decks.append_array(b.plan.decks)
        w._emitters[0].append_array(b.plan.lamps)
    w.chart_for(0)
    sync()

func _origin() -> Vector2i:return w.origin if w.frontier else Vector2i.ZERO
func here(p:Dictionary,point:String) -> Vector2:return Vector2(p[point])+Chart.vector(p.cell,_origin())
func _heading() -> Vector2:return Vector2(-sin(angle),-cos(angle))
func waterline() -> Vector2:return g.pos if rowing else moored+Chart.vector(cell,_origin())

func _boat() -> Dictionary:
    var root:MeshInstance3D=w.model('coble',Vector3.ZERO,1.,0)
    var oars:=[]
    for j in [-1,1]:
        var oar:MeshInstance3D=w.model('scull',Vector3.ZERO,1.,0)
        oar.reparent(root,false)
        oar.position=Vector3(j*.708,.509,-.239);oars.append(oar)
    var lamp:MeshInstance3D=w.model('lantern',Vector3.ZERO,.42,0)
    lamp.reparent(root,false);lamp.position=Vector3(.0,.817,-1.632)
    return {'root':root,'oars':oars}

func _rig(boat:Dictionary,p:Vector2,yaw:float,pulling:=false):
    var visible:=p.distance_squared_to(Vector2(w.camera.position.x,w.camera.position.z))<203.*203. or pulling
    boat.root.visible=visible
    if not visible:return
    var t:float=g.clock*1.937
    boat.root.position=Vector3(p.x,.027+.048*sin(t),p.y)
    boat.root.rotation=Vector3(.018*sin(t+.63),yaw,.031*sin(t*.814)+(.047*rudder if pulling else .0))
    for j in [-1,1]:
        var push:float=labour if pulling else .0
        var beat:float=phase+.33*j*rudder
        var lift:=lerpf(.07,-.224-.255*sin(beat),push)
        var sweep:=lerpf(1.187,.581*cos(beat)-.24*rudder*j,push)
        boat.oars[0 if j<0 else 1].rotation=Vector3(.0,(PI if j<0 else .0)-j*sweep,lift)

func _give_back():
    if vessel:vessel.root.queue_free()
    loan='';vessel={};rowing=false;glide=.0;rudder=.0;labour=.0;phase=.0

func sync():
    if w.frontier:
        piers=[]
        for lot in w.homes:
            if lot.has('port'):piers.append(lot.port)
    var keep:={}
    for port in piers:
        if loan==port.id:continue
        keep[port.id]=true
        if not idle.has(port.id):idle[port.id]=_boat()
        _rig(idle[port.id],here(port,'skiff'),PI if port.f>0. else .0)
    for key in idle.keys():
        if not keep.has(key):idle[key].root.queue_free();idle.erase(key)
    if vessel:_rig(vessel,waterline(),angle,rowing)

func tide():
    if w.zone and not w.joint:return
    for p in piers:
        if idle.has(p.id):_rig(idle[p.id],here(p,'skiff'),PI if p.f>0. else .0)
    if vessel:_rig(vessel,waterline(),angle,rowing)

func state() -> Dictionary:
    var logbook:={'stubs':receipt.duplicate()}
    if loan:
        var p:Vector2=g.pos if rowing else moored
        logbook.boat=[loan,Chart.address(_origin() if rowing else cell),p.x,p.y,angle,rowing]
    return logbook

func reset():
    _give_back();counter={};sailings=[];receipt={};selection=-1;crossing=.0;note='';sync()

func restore(data:Dictionary):
    reset();receipt=data.get('stubs',{})
    var rec:Array=data.get('boat',[])
    if rec.size()!=6:return
    loan=rec[0];cell=Chart.parse(rec[1]);moored=Vector2(rec[2],rec[3]);angle=rec[4]
    vessel=_boat()
    if rec[5] and not w.zone and _origin()==cell and _sounding(moored,angle):
        rowing=true;g.pos=moored;_seat();g._camera(.0)
    sync();offer()

func _ready_to_leave() -> bool:
    return not w.zone and g.landed and not g.scout.flying and not g.life.thrown and not g.life.hand and not g.watch.hunting and g.combat.danger<=.0 and not g.houses.moving

func _offer(kind:String,label:String,where:Vector2,dock:Dictionary,reach:float) -> bool:
    var d:Vector2=where-g.pos
    if d.length()>reach or (d.length()>1.91 and d.normalized().dot(g.forward())<.118):return false
    g.prompt={'k':kind,'id':kind+dock.get('id',loan),'name':label,'xy':where,'spot':Vector3(where.x,.51,where.y),'dock':dock,'zone':0,'active':true}
    return true

func offer():
    if w.zone or g.scout.flying:return
    if rowing:
        _offer('moor','Причалить / выйти',g.pos,{},1.)
        return
    if g.prompt:return
    if loan and _offer('oars','Вернуться в лодку',waterline(),{},3.76):return
    for p in piers:
        if _offer('ticket','Билеты · «'+p.ship+'»',here(p,'till'),p,4.64):return
        if loan!=p.id and _offer('oars','Сесть в лодку',here(p,'skiff'),p,3.74):return

func use(item:Dictionary):
    if item.k=='moor':
        if rowing:_shore()
        return
    if rowing:return
    if not _ready_to_leave():
        g.toast('Освободите руки и дождитесь конца боя или погони.');return
    var port:Dictionary=item.dock
    if item.k=='ticket':
        if g.swimming:g.toast('Поднимитесь на причал.');return
        _manifest(port);return
    if port:
        var course:=PI if port.f>0. else .0
        if not _sounding(item.xy,course):g.toast('Лодка на мели.');return
        _give_back()
        cell=port.cell;moored=port.skiff;angle=course
        loan=port.id;vessel=idle[loan];idle.erase(loan)
    if not vessel or waterline().distance_to(g.pos)>3.78:return
    g.houses.Sill.unhook(g.houses);g.combat.cancel()
    g.pos=waterline();rowing=true;glide=.0;rudder=.0
    g.yaw=angle;g.pitch=-.317;g.prompt={};g.pad.reset()
    g.mouse_delta=Vector2.ZERO;g.tip_timer=.0;g.interact_cool=.41
    g.low=false;g.crouch=.0;g.air_speed=.0;g.vel=Vector2.ZERO
    _seat();sync();g._camera(.0);offer()
    g.sound.play('splash',.36,.84);g.dirty=true

func _seat():
    g.feet=.36;g.cam_floor=g.feet;g.last_floor=g.feet
    g.swimming=false;g.landed=true;g.buffer=.0;g.splash=.0

# A stern, a bow and three beam circles. Neither a shallow beach nor a
# walkable pier is open water. Conservative at corners and at full speed.
func _sounding(p:Vector2,bearing:float) -> bool:
    var v:=Vector2(-sin(bearing),-cos(bearing))
    for i in [-2,-1,0,1,2]:
        var q:Vector2=p+v*(.823*i)
        var r:=.398 if absi(i)==2 else .695
        if w.ground(q)>-.27 or not w.valid(q,r,true,.02,true):return false
        if not i:
            for hand in [-1,1]:
                if w.ground(q+v.orthogonal()*(hand*.72))>-.12:return false
    return true

func pull(thrust:float,turn:float,hurry:bool,dt:float) -> float:
    var work:=maxf(absf(thrust),absf(turn)*.71)
    labour=move_toward(labour,work,dt*2.88)
    var before:=phase
    phase=fposmod(phase+dt*labour*(7.61 if hurry else 5.431),TAU)
    if before<.71 and phase>=.71 and labour>.17:g.sound.play('splash',.212,.8+.137*labour)
    rudder=lerpf(rudder,turn,1.-exp(-5.62*dt))
    var spin:float=-rudder*dt*(1.674-.082*absf(glide))
    var push:=thrust*(9.6 if hurry else 7.38)*(.687+maxf(.0,sin(phase))*.986)
    var drag:=1.76 if absf(thrust)>.1 else .929
    glide=clampf((glide+push*dt)*exp(-drag*dt),-2.83,6.17)
    var count:=maxi(1,ceili((absf(glide)*dt+2.1*absf(spin))/.188))
    var sailed:=.0
    for j in count:
        if absf(spin)>.00001 and _sounding(g.pos,angle+spin/count):
            angle=wrapf(angle+spin/count,-PI,PI)
            g.yaw=wrapf(g.yaw+spin/count,-PI,PI)
        var dv:=_heading()*glide*dt/count
        if dv.length_squared()<.0000001:continue
        if _sounding(g.pos+dv,angle):
            g.pos+=dv;sailed+=dv.length()
        else:
            glide=.0
            break
    _seat()
    if sailed>0. or absf(spin)>.001:g.dirty=true
    return sailed

func steer(dt:float) -> float:
    var drive:=clampf(g._axis(KEY_W,KEY_S)-g.pad.axes.y,-1.,1.)
    var turn:=clampf(g._axis(KEY_D,KEY_A)+g.pad.axes.x,-1.,1.)
    return pull(drive,turn,g.pad.run or Input.is_physical_key_pressed(KEY_SHIFT),dt)

func look():
    var eye:Vector2=g.pos-_heading()*.484
    w.camera.position=Vector3(eye.x,1.317+.046*sin(g.clock*1.937)+.041*labour*cos(phase)*g.head_motion,eye.y)
    w.wake=Vector4(g.pos.x,g.pos.y,minf(1.,absf(glide)*.32),1.)

func _landing() -> Vector2:
    var best:=INF;var pick:=Vector2.INF
    var splash:=Vector2.INF
    for j in range(24):
        var dir:Vector2=g.forward().rotated(j*TAU/24.)
        var gap:=1.23+1.154*pow(absf(dir.dot(_heading())),3.)
        for k in 7:
            var distance:=gap+k*.34
            if distance>3.68:break
            var q:Vector2=g.pos+dir*distance
            var high:float=w.ground(q)
            if not w.valid(q,.332,false,high,true) or w.mouth(q,.34):break
            if high<.055:
                if splash==Vector2.INF:splash=q
                continue
            if high>2.58 or not w.can_see(g.pos,q):break
            if high>=2.1 and not piers.any(func(p):return here(p,'at').distance_to(q)<16.):break
            var cost:=distance-.986*dir.dot(g.forward())+(.63 if high<.51 else .0)
            if cost<best:best=cost;pick=q
            break
    return splash if pick==Vector2.INF else pick

func _shore():
    var to:=_landing()
    if to==Vector2.INF:g.toast('У борта тесно. Сдайте назад.');return
    cell=_origin();moored=g.pos
    rowing=false;labour=.0;glide=.0;rudder=.0
    g.pos=to;g.prompt={};g.pad.reset();g.interact_cool=.37
    g._snap_view();sync();g.sound.play('splash',.32,.9)
    if g.swimming:g.life.wet_time=4.
    g.dirty=true

# The return half of a paid ticket can be redeemed once, even after a
# restart. A remote port must have an actual generated landing and title.
func _manifest(port:Dictionary):
    counter=port;selection=-1;sailings=[];note=''
    var line:Array=[]
    var stub:String=receipt.get(port.id,'')
    if w.frontier:
        if stub:line.append(Quays.named(w.chart,Chart.parse(stub)))
        if port.cell!=Vector2i.UP and stub!='0.-1':line.append(Quays.named(w.chart,Vector2i.UP))
        var c:=Chart.region(port.cell)
        var routes:=[]
        for j in range(-6,7):
            for i in range(-6,7):
                var q:=c+Vector2i(i,j)
                if w.chart.inscription(q)!=5:continue
                var cell2:Vector2i=w.chart.anchor(q)
                if cell2==port.cell or Chart.address(cell2)==stub:continue
                routes.append([cell2,cell2.distance_squared_to(port.cell)])
        routes.sort_custom(func(x,y):return x[1]<y[1])
        for row in routes:
            if line.size()>=3:break
            line.append(Quays.named(w.chart,row[0]))
    else:
        for p in piers:
            if port.id!=p.id:line.append(p)
    for p in line:
        if not p or p.id==counter.id:continue
        var meters:=here(p,'at').distance_to(here(counter,'at'))
        var fare:=0 if stub==p.id else (2 if meters<1481. else 3)
        sailings.append({'to':p,'metres':roundi(meters),'fare':fare,'minutes':ceili(36.+meters*.115)})
    g.menu('tickets')

func mark(id:String):
    if g.mode!='map' or w.zone:return
    for port in piers:
        if port.id!=id:continue
        var to:=here(port,'arrival')
        if g.scout.warp:g.scout.travel(to);return
        var name:String='Причал · '+port.title
        if w.frontier:g.atlas.mark(to,name)
        else:
            g.waypoint=to;g.has_mark=true;g.tracking='custom';g.dirty=true
            g.menu('play');g.toast(name)
        return

func order(cmd:String):
    if cmd.begins_with('s:port:'):mark(cmd.get_slice(':',2));return
    if g.mode!='tickets' or not counter:return
    var verb:=cmd.get_slice(':',1)
    if verb=='back':selection=-1;note='';g.ui.reset_focus();return
    if verb=='route':
        var k:=cmd.get_slice(':',2).to_int()
        if k<0 or k>=sailings.size():return
        selection=k;note='';g.ui.reset_focus();return
    if verb!='buy' or selection<0 or selection>=sailings.size():return
    var ticket:Dictionary=sailings[selection]
    if g.ash<ticket.fare:note='Недостаточно искр. Поискать их можно в ларцах.';return
    if not _ready_to_leave() or g.pos.distance_to(here(counter,'till'))>4.69:
        g.menu('play');return
    # Take soundings ahead of the stem. Respect a short inlet just as
    # strictly as open water. The rest of the journey elapses off camera.
    clearance=.0
    var launch:=here(counter,'deck')
    for j in range(1,19):
        var dist:=j*.46
        var pt:=launch+Vector2(.0,counter.f*(9.136+dist))
        if w.ground(pt)>-.196 or w.ground(pt+Vector2.RIGHT*1.28)>.24 or w.ground(pt-Vector2.RIGHT*1.28)>.24:break
        clearance=dist
    crossing=.0;g.houses.Sill.unhook(g.houses);g.menu('crossing')
    g.sound.play('splash',.62,.65)

func sail(dt:float):
    var trip:Dictionary=sailings[selection]
    var dest:Dictionary=trip.to
    var loaded:bool=not w.frontier or w.soundings(dest.cell)
    crossing=minf(1. if loaded else .91,crossing+dt*.271)
    var t:=smoothstep(.0,1.,crossing)
    # Pan around the departing packet. It is the same ship and shore
    # seen on foot, not a pre-rendered loading screen. The bow points along f.
    g.clock+=dt;g.elapsed+=dt
    var start:=here(counter,'deck')
    var out:float=counter.f
    var away:float=counter.hand
    var run:=clearance*(.15*t+.85*t*t)
    var centre:=start+Vector2(.0,out*run)
    var ship:Node3D=counter.craft
    ship.position=Vector3(counter.deck.x,.087*sin(g.clock*1.95),counter.deck.y+out*run)
    ship.rotation=Vector3(.011*cos(g.clock*2.),.0,.014*sin(g.clock*1.91))
    # The seaward side of the pier keeps the rigging clear of chimneys.
    var eye:=start+Vector2(away*lerpf(13.24,23.78,t),out*(23.36-12.31*t+run*.31))
    var watch:=centre+Vector2(.0,out*(2.321-.92*t))
    var high:=maxf(8.26+4.81*t,w.ground(eye)+4.72)
    w.camera.position=Vector3(eye.x,high,eye.y)
    g._bearing(atan2(eye.x-watch.x,eye.y-watch.y),atan2(5.71-high,eye.distance_to(watch)),g.field_of_view)
    w.wake=Vector4(centre.x,centre.y+out*7.67,.92,2.16)
    if crossing<1. or not loaded:return
    ship.position=Vector3(counter.deck.x,.0,counter.deck.y);ship.rotation=Vector3.ZERO
    # Commit the fare and the resulting stub on the same frame as arrival.
    # A closed browser during the trip keeps both funds and the old berth.
    if trip.fare>0:receipt[dest.id]=counter.id
    else:receipt.erase(counter.id)
    g.ash-=trip.fare
    w.time_of_day=fposmod(w.time_of_day+trip.minutes/60.,24.)
    var yaw:=PI if dest.f<.0 else .0
    g.low=false;g.prompt={}
    if w.frontier:g.atlas.landfall(dest,yaw)
    else:
        g._relocate(0,dest.arrival,yaw,-.046)
        g.menu('play')
    g.landmark(dest.title,'ПРИБЫТИЕ   ·   «'+counter.ship.to_upper()+'»')
    g.sound.play('travel',.58);g.dirty=true
    counter={};sailings=[];crossing=.0;selection=-1
    g.save_game()
