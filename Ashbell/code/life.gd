extends RefCounted
## Shared physical layer. Jars, light, sound, steam, loads and the balance never
## look at the current quest stage. The contracts read the resultant world state.
const SPILL=preload("res://shaders/spill.gdshader")
const PORTABLE=["cedar","water","oil"]
const PLATES=["lock","lift","brace"]
const LABEL={"cedar":"ящик","oil":"масло","water":"воду","purse":"кошель","register":"книгу долгов"}
const PATCH=["water","oil","flame","mist","step","tar","spark"]
var g
var w
var cargo:Dictionary={}
var nearby:Array=[]
var pads:Array=[]
var hand:Dictionary={}
var thrown:Array=[]
var pools:Array=[]
var picking:Dictionary={}
var exposure:=.6
var noise:=0.
var bright:=0.
var cooldown:=0.
var hot_time:=0.
var oil_time:=0.
var light_time:=0.
var bound:=-1
var pulse:=0.
var wet_time:=0.
var flat:=PlaneMesh.new()
var last_noise:=Vector2.ZERO

func prepare(owner):
    g=owner
    w=g.land
    flat.size=Vector2.ONE*2.63
    for wick in w.wick_index.values():wick.live=true
    for src in w.data.stock:
        var e:Dictionary=src.duplicate(true)
        e.live=true
        e.zone=int(e.zone)
        e.home=e.zone
        e.base=Vector3(e.pt[0],e.pt[1],e.pt[2])
        e.spot=e.base
        e.xy=Vector2(e.spot.x,e.spot.z)
        e.hot=0.
        e.wet=0.
        e.open=false
        e.slide=0.
        e.powered=false
        e.spent=false
        e.flight=false
        e.node=null
        e.flare=null
        e.shadow=null
        e.ray=null
        var key:String=e.k
        var size:=1.
        match e.k:
            "lock","lift":key="wicket"
            "brace":key="parcel"
            "flare_chain":
                key="signal"
                size=1.45
                e.spot.y+=.96
            "tone":
                key="quartz"
                size=1.28
                e.ray=w.thing("halo",e.spot+Vector3.UP*.67,2.66,15,e.zone)
            "font":key="water";size=1.64
            "pad":
                key="balance"
                pads.append(e)
            "purse":size=1.28
        e.node=w.model(key,e.spot,size,e.zone)
        if e.k in PLATES:
            e.node.scale=Vector3(e.width,3.42 if e.k=="brace" else 5.72,.64 if e.k=="brace" else 2.33)
        if e.k=="purse" or e.k=="register":e.ray=w.thing("halo",e.spot+Vector3.UP*.21,.91,14,e.zone)
        if e.k in PORTABLE:e.shadow=w.shadow_marker(e.spot,.88 if e.k=="cedar" else .41,e.zone)
        cargo[e.id]=e
    # Reserve restock slots before loading saves, even on a cold start.
    for kind in ["oil","water"]:
        var id:String="supply_"+kind
        var pt:=Vector3.ZERO
        cargo[id]={"k":kind,"id":id,"home":0,"zone":0,"spot":pt,"base":pt,"xy":Vector2.ZERO,"node":w.model(kind,pt),"hot":.0,"spent":true,"live":true,"open":false,"slide":0.,"powered":false,"wet":.0,"flight":false,"shadow":null,"ray":null,"flare":null}
    load_state({})

func _at(e:Dictionary,area:int,pos:Vector3):
    if area!=e.zone:
        e.zone=area
        for m in [e.node,e.shadow,e.ray,e.flare]:
            if m:m.reparent(w.levels[area],false)
        e.node.material_override=w.material(1,0,Vector4.ZERO,area!=0)
        if e.shadow:e.shadow.material_override=w.shade_inside if area else w.shade_mat
    e.spot=pos
    e.xy=Vector2(pos.x,pos.z)
    e.node.position=pos
    if e.shadow:e.shadow.position=pos+Vector3.UP*.021
    if e.flare:e.flare.position=pos+Vector3.UP*.163

func _show(e:Dictionary,on:bool):
    e.node.visible=on
    if e.ray:e.ray.visible=on
    if e.shadow:e.shadow.visible=on and not e.flight
    if e.flare:e.flare.visible=on and e.hot>0.

func load_state(state:Dictionary):
    for b in thrown:
        if b.item.is_empty():b.node.queue_free()
    thrown.clear()
    hand={}
    picking={}
    for p in pools:_erase_pool(p)
    pools.clear()
    imprint=0
    w.transient_lights.clear()
    hot_time=0.
    light_time=0.
    oil_time=float(state.get("oil",0))
    wet_time=float(state.get("wet",0))
    noise=0.
    cooldown=0.
    pulse=0.
    bright=0.
    for e in w.wick_index.values():
        e.wet=float(state.get("damp",{}).get(e.id,0))
        w.wick(e,g.flags.has("lit/"+e.id) if e.signal else not g.flags.has("out/"+e.id))
    for e in cargo.values():
        e.hot=0.
        e.wet=0.
        e.spent=g.flags.has("gone/"+e.id) or (e.id.begins_with("supply_") and not state.get("cargo",{}).has(e.id))
        e.open=g.flags.has("open/"+e.id)
        e.slide=1. if e.open else 0.
        e.powered=false
        e.flight=false
        if e.flare:e.flare.queue_free();e.flare=null
        var pt:Vector3=e.base
        var area:int=e.home
        if e.k=="flare_chain":pt.y+=.96
        var record:Array=state.get("cargo",{}).get(e.id,[])
        if record.size()==6:
            area=clampi(int(record[0]),0,w.levels.size()-1)
            pt=Vector3(record[1],record[2],record[3])
            e.hot=record[4];e.wet=record[5]
        _at(e,area,pt)
        if e.id==state.get("hand","") and not e.spent and e.k in PORTABLE:hand=e
        _show(e,not e.spent and not is_same(e,hand))
        if e.k in PLATES:e.node.position.y=e.spot.y+e.slide*5.3
        if e.k=="pad":e.node.position=e.spot
    for record in state.get("pools",[]):
        if record.size()>=6 and record[0] in PATCH:_pool(record[0],Vector3(record[1],record[2],record[3]),record[4],int(record[5]),false,record[6] if record.size()>6 else 0.)
    bound=-1
    arrive()

func state() -> Dictionary:
    var out:={"hand":hand.get("id",""),"cargo":{},"pools":[],"damp":{},"oil":oil_time,"wet":wet_time}
    for e in cargo.values():
        if e.spent or e.k not in PORTABLE+PLATES:continue
        if e.id.begins_with("supply_") or e.zone!=e.home or e.spot!=e.base or e.hot>0. or e.wet>0.:
            out.cargo[e.id]=[e.zone,e.spot.x,e.spot.y,e.spot.z,e.hot,e.wet]
    for p in pools:
        out.pools.append([p.k,p.spot.x,p.spot.y,p.spot.z,p.ttl,p.zone,p.turn])
    for e in w.wick_index.values():
        if e.wet>0.:out.damp[e.id]=e.wet
    return out

func arrive(walking:=false):
    # Nothing is ever duplicated by passing through a threshold with a full hand.
    for b in thrown:
        if walking:break
        if b.item.is_empty():b.node.queue_free()
        else:
            b.item.flight=false
            b.node.position=b.item.spot
            _show(b.item,true)
    if not walking:thrown.clear()
    bound=w.zone
    nearby.clear()
    noise=0.
    if hand:_at(hand,w.zone,Vector3(g.pos.x,w.ground(g.pos),g.pos.y))
    for e in cargo.values():
        if e.zone==w.zone:nearby.append(e)
    rebuild()
    _weigh(0.,true)
    for p in pools:_rest_patch(p)
    _lights()

func loose(e:Dictionary) -> bool:return not e.spent and not e.flight and not is_same(e,hand)

func rebuild():
    w.cargo.clear()
    w.shutters.clear()
    for e in nearby:
        if not loose(e):continue
        if e.k=="cedar":w.cargo.append(e.spot)
        elif e.k in PLATES and e.slide<.56:w.shutters.append(Vector4(e.xy.x,e.xy.y,e.width*.5,.31 if e.k=="brace" else .141))

func _weight(e:Dictionary) -> bool:
    if e.xy.distance_to(g.pos)<.67 and absf(g.feet-e.spot.y)<.224:return true
    for box:Vector3 in w.cargo:
        if e.spot.distance_to(box)<.91:return true
    for unit in g.combat.units:
        if unit.area==bound and unit.alive and unit.k!="moth" and unit.p.distance_to(e.xy)<.64 and absf(w.ground(unit.p)-e.spot.y)<.21:return true
    for a in g.watch.local:
        if a.zone==bound and a.p.distance_to(e.xy)<.64 and absf(w.ground(a.p)-e.spot.y)<.21:return true
    return false

func _weigh(dt:float,immediate:=false):
    for pad in pads:
        if pad.zone!=bound:continue
        var active:=_weight(pad)
        if active!=pad.powered or immediate:
            if not immediate:g.sound.play("latch",.47,.64 if active else 1.15)
            pad.powered=active
            pad.node.position.y=pad.spot.y-(.069 if active else 0.)
            cargo[pad.link].powered=active
    var changed:=false
    for e in nearby:
        if e.k not in PLATES:continue
        var raised:bool=e.powered or e.open
        # Never lower onto a body, nor trap the player in the archive.
        if not raised and e.slide>=.56 and absf(g.pos.x-e.xy.x)<e.width*.5+.43 and absf(g.pos.y-e.xy.y)<.82:raised=true
        var was:bool=e.slide<.56
        e.slide=move_toward(e.slide,1. if raised else 0.,1. if immediate else dt*1.36)
        e.node.position.y=e.spot.y+5.3*smoothstep(.0,1.,e.slide)
        if e.k=="brace":e.node.visible=not e.open
        if (e.slide<.56)!=was:changed=true
    if changed:rebuild()

func unlatch(e:Dictionary):
    if e.open:return
    e.open=true
    g.flags["open/"+e.id]=true
    g.dirty=true
    g.sound.play("latch",.53,.57)
    sound_at(e.xy,7.)
    if e.k=="brace":
        g.houses._shards(e.spot+Vector3.UP,13)
        e.node.visible=false
        e.slide=1.
        rebuild()
        g.toast("Смоляная нить прогорела. Западный проход открыт.")
    else:g.toast("Засов снят")

func _lamp(e:Dictionary,on:bool,hiss:=false):
    if on and e.wet>.0:
        g.toast("Фитиль промок",1.38)
        return
    if e.lit==on:return
    if e.signal:
        if on:g.flags["lit/"+e.id]=true
        else:g.flags.erase("lit/"+e.id)
    elif on:g.flags.erase("out/"+e.id)
    else:g.flags["out/"+e.id]=true
    w.wick(e,on)
    if e.signal and on:g.pact.signal_lit(e)
    g.sound.play("touch" if on else "dash",.28,1.41 if on else .72)
    if hiss:_pool("mist",e.spot-Vector3.UP*.76,4.4)
    g.dirty=true

func sound_at(p:Vector2,loud:float,passing:=false):
    if loud<=.1:return
    noise=maxf(noise,clampf(loud/12.,0.,1.))
    last_noise=p
    g.watch.hear(p,loud,passing)
    for a in g.combat.units:
        if a.area!=bound or a.angry or a.returning or not a.alive or a.k=="lord":continue
        var r:float=a.p.distance_to(p)
        if r>loud or (r>loud*.42 and not w.can_see(a.p,p)):continue
        a.memory=p
        a.seek=maxf(a.seek,3.6+loud*.15)
        a.face=a.p.direction_to(p)

func footstep(rate:float):
    var kind:String=w.surface_at(g.pos)
    var volume:float={"water":10.,"floor":8.,"step":6.4,"earth":3.9}[kind]
    var factor:float=.215 if g.low else (1.82 if rate>4.48 else 1.)
    if hand and hand.k=="cedar":factor*=1.38
    if wet_time>.0:factor*=1.19
    factor*=g.bag.footfall()
    sound_at(g.pos,volume*factor,true)
    g.sound.footfall(w,g.pos,clampf(factor,.36,1.22))
    _print_step()

func visible(from:Vector2,to:Vector2,from_height:=1.53,to_height:=1.38) -> bool:
    var a:=Vector3(from.x,w.ground(from)+from_height,from.y)
    var b:=Vector3(to.x,w.ground(to)+to_height,to.y)
    if not w.trace(a,b,.22):return false
    if a.distance_to(b)<1.1:return true
    for p in pools:
        if p.zone!=bound or p.k!="mist":continue
        var nearest=Geometry3D.get_closest_point_to_segment(p.spot+Vector3.UP,a,b)
        if nearest.distance_to(p.spot+Vector3.UP)<1.83:return false
    return true

func _lights():
    var ink:Color=w.tone_at(g.pos)
    var sky:float=(.12+.88*(1.-w.night))*(1.-w.curse*.52)
    var strength:float=(.21+.774*ink.g)*sky if bound==0 else .163
    var point:Vector3=Vector3(g.pos.x,g.feet+.91,g.pos.y)
    for l:Vector4 in w._closest:
        if absf(l.w)<.1:continue
        var d:=Vector3(l.x,l.y,l.z).distance_to(point)
        strength+=.88*pow(maxf(0.,1.-d/absf(l.w)),2.)
    if g.lamp:strength+=.92
    if g.combat.ward:strength+=.51
    if g.combat.cast>0.:strength+=.83
    strength+=bright
    var conceal:float=.57 if g.low else 1.
    if g.low and bound==0 and ink.r<.41 and ink.g<.67:conceal*=.57
    if g.bag.worn(5):conceal*=.72
    exposure=clampf((.13+.87*strength)*conceal+.12*g.pace,.063,1.)

func _reach(at:Vector3,distance:float,slack:float,trim:=.27) -> float:
    var eye:Vector3=w.camera.position
    var v:=at-eye
    var dist:=v.length()
    if dist>distance:return 100.
    var dot:float=(-w.camera.transform.basis.z).dot(v/maxf(.001,dist))
    if dist>1.08 and dot<slack:return 100.
    if dist>1.1 and not w.trace(eye,at,trim):return 100.
    return dist*.21+maxf(0.,1.-dot)*2.71

func offer(prior:Dictionary) -> Dictionary:
    if bound!=w.zone:arrive()
    var best:=.66 if prior else 2.31
    var result:Dictionary=prior
    var pickup:=100.
    picking={}
    for e in nearby:
        if not loose(e) or e.k in PLATES and e.open:continue
        if e.xy.distance_squared_to(g.pos)>11.:continue
        var delta:=.21
        if e.k=="cedar":delta=.51
        if e.k=="tone":delta=.68
        if e.k in PLATES:delta=1.34
        var score:=_reach(e.spot+Vector3.UP*delta,2.92 if e.k in PLATES else 2.68,.53 if e.k in PORTABLE else .51,.91 if e.k=="cedar" else .58)
        if e.k in PORTABLE and score<pickup and score<2.54:
            picking=e
            pickup=score
        if e.k in PORTABLE and hand:continue
        if e.k in ["pad","font"]:score+=.27
        if score<best:
            best=score
            result=e
    for wick in w.active_lamps:
        if wick.xy.distance_squared_to(g.pos)>6.91:continue
        var score:=_reach(wick.spot,2.73,.94,.49)+.12
        if score<best:
            best=score
            result=wick
    for a in g.watch.local:
        if a.zone!=bound or a.p.distance_squared_to(g.pos)>10.1:continue
        var score:=_reach(a.node.position+Vector3.UP*1.39,3.21,.63,.41)
        if score<best:
            best=score
            result=a
    for p in pools:
        if p.zone==bound and p.k=="oil" and _reach(p.spot,3.,.76)+.19<best:
            result=p
            best=.29
    if g.flags.has("overtone"):
        for a in g.combat.units:
            var tone:String=g.combat.cadence(a)
            if tone.is_empty():continue
            var score:=_reach(g.combat.focus_point(a),3.44,.9)
            if score<best:
                best=score
                result={"id":"release/"+a.id,"k":"release","live":true,"tone":tone,"unit":a}
    if bound==3 and g.flags.has("harmony") and not g.flags.has("lord"):
        var boss:Dictionary=g.combat.enemy("lord")
        if boss.alive and boss.p.distance_to(g.pos)<18. and w.can_see(g.pos,boss.p):return {"live":true,"k":"peace","id":"accord"}
    return result

func describe(e:Dictionary) -> String:
    if e.k=="relic":return g.names.inscription(e)
    if e.k=="person":return g.watch.description(e)
    if e.k=="release":return "Отпустить дух · "+{"tide":"Прилив","heat":"Жар","sky":"Небо"}[e.tone]
    if e.k=="peace":return "Ответить королю созвучием"
    if e.k=="wick":
        if e.signal:return "Погасить сигнальный огонь" if e.lit else "Зажечь огонь дозора"
        if e.wet>0.:return "Мокрый фитиль"
        return "Погасить огонь" if e.lit else "Поджечь фитиль"
    if e.has("ttl"):return "Зажечь разлив • нужен фонарь" if not g.lamp else "Зажечь масло"
    if e.k in PORTABLE:return ("Взять кувшин: "+("вода" if e.k=="water" else "масло")) if e.k!="cedar" else "Поднять ящик  ·  можно разбить посохом"
    if e.k=="register":return "Сверить и забрать книгу" if g.flags.has("mandate") else "Украсть книгу долгов"
    if e.k=="purse":return "Украсть кошель" if e.get("owned",false) else "Подобрать кошель"
    if e.k in ["lock","lift"] and (g.pos.y<e.xy.y or e.powered):return "Поднять засов"
    if e.k=="brace" and e.hot>0.:return "Тлеет смоляная нить"
    if e.k=="tone" and g.flags.has(e.value):return "Камертон настроен"
    return e.get("name","")

func interact(e:Dictionary):
    if e.has("ttl"):
        if not g.lamp:g.toast("Поднимите фонарь и коснитесь разлива")
        else:_ignite(e)
        return
    if e.k in PORTABLE:
        take(e)
        return
    match e.k:
        "relic":g.names.inspect(e)
        "person":g.watch.meet(e)
        "release":g.combat.soothe(e.unit)
        "peace":g.pact.peace()
        "wick":
            if not e.lit and not g.lamp:
                if e.signal:g.pact.speaker={};g.pact.action("fires")
                else:g.toast("Сначала зажгите свой фонарь")
                return
            _lamp(e,not e.lit)
            sound_at(e.xy,1.83)
        "register","purse":
            var theft:bool=e.get("owned",false)
            if e.k=="register" and g.flags.has("mandate"):theft=false
            if theft:g.watch.crime(e.xy,3 if e.k=="register" else 1)
            consume(e)
            if e.k=="register":
                g.flags.ledger=true
                g.pact.book()
            else:
                g.ash+=3
                g.toast("В кошеле три искры",1.64)
            g.sound.play("found",.34,1.09)
        "lock","lift":
            if g.pos.y<e.xy.y or e.powered or e.k=="lock" and (g.bag.quantity(20)>0 or g.flags.has("mandate")):unlatch(e)
            else:g.pact.hint(e)
        "brace":
            if hand and hand.k=="oil":spill(e.spot+Vector3.UP*.61)
            elif g.lamp and _fuel(e.spot):_burn(e)
            else:g.pact.hint(e)
        "pad":
            if hand and hand.k=="cedar":place(e.spot)
            else:g.pact.hint(e)
        "tone":
            if e.value=="heat" and hand and hand.k=="oil":spill(e.spot)
            elif e.value=="tide" and hand and hand.k=="water":spill(e.spot)
            elif e.value=="heat" and g.lamp and _fuel(e.spot):_burn(e)
            else:g.pact.tune(e)
        "font":supply("water")
        "flare_chain":
            if g.names.raise_signal():return
            signal_chain(e)
    g.dirty=true

# A remote spell rings the alarm but cannot write a deposition or accept
# a commission. Those require the player to be standing beside the chain.
func signal_chain(e:Dictionary):
    g.sound.play("wind1",.66,.92)
    sound_at(e.xy,24.)
    g.toast("Цепь скрежещет. Над портом вспыхнул сигнал")

func take(e:Dictionary):
    if hand or not loose(e) or e.k not in PORTABLE:return
    if e.hot>0.:
        g.toast("Обжигает! Нужна вода.")
        return
    hand=e
    _show(e,false)
    rebuild()
    g.reach_time=.47
    g.dirty=true
    g.sound.play("wood",.23,1.19)
    if not g.flags.has("first_carry"):
        g.flags.first_carry=true
        g.toast("Ладонь — положить. Дуга — бросить." if g.pad.enabled else "G  поставить     ·     T  бросить",3.31)

func supply(kind:String) -> bool:
    if hand:
        g.toast("Сначала освободите руки")
        return false
    var id:String="supply_"+kind
    var item:Dictionary=cargo[id]
    if item.flight:return false
    if not item.spent and item.zone==bound and item.xy.distance_to(g.pos)<24.:
        g.toast("Запасной кувшин уже стоит рядом")
        return false
    g.flags.erase("gone/"+id)
    if w.frontier:g.atlas.left_behind.erase(id)
    item.spent=false
    item.hot=0.
    item.wet=0.
    _at(item,bound,Vector3(g.pos.x,g.feet,g.pos.y))
    if not nearby.has(item):nearby.append(item)
    take(item)
    return true

func consume(e:Dictionary):
    e.spent=true
    e.hot=0.
    e.flight=false
    g.flags["gone/"+e.id]=true
    if is_same(hand,e):hand={}
    _show(e,false)
    rebuild()
    g.dirty=true

func carry():
    if not hand:
        offer({})
        if picking:take(picking)
        else:g.toast("Наведите взгляд на кувшин или ящик",1.55)
        return
    var point:Vector2=g.pos+g.forward()*1.37
    for e in pads:
        if e.zone==bound and e.xy.distance_to(point)<.86:point=e.xy
    place(Vector3(point.x,w.ground(point),point.y))

func place(at:Vector3) -> bool:
    if hand.is_empty():return false
    var p:=Vector2(at.x,at.z)
    var box:bool=hand.k=="cedar"
    var r:=.47 if box else .178
    var height:float=w.ground(p)
    var allowed:bool=w.valid(p,r) and g.pos.distance_to(p)>r+.28 and absf(height-g.feet)<1.65
    if not allowed or not w.trace(w.camera.position,Vector3(p.x,height+.27,p.y),.34):
        g.toast("Здесь нет места. Отступите на шаг.",1.68)
        return false
    var e:=hand
    hand={}
    _at(e,bound,Vector3(p.x,height,p.y))
    _show(e,true)
    rebuild()
    g.reach_time=.47
    g.sound.play("wood" if box else "latch",.31,.93)
    sound_at(p,3.52 if box else 1.5)
    g.dirty=true
    return true

func throw_item():
    if cooldown>0.:return
    cooldown=.47
    var dir:Vector3=-w.camera.transform.basis.z
    var from:Vector3=w.camera.position-Vector3.UP*.174
    var e:=hand
    var is_box:bool=e.get("k","")=="cedar"
    var speed:=4.83 if is_box else (8.62 if e else 11.8)
    var v:=dir*speed+Vector3.UP*(2.03 if is_box else 2.86)
    var node:MeshInstance3D
    if e:
        hand={}
        node=e.node
        e.flight=true
        _show(e,true)
    else:node=w.model("pebble",from,.92)
    node.position=from
    thrown.append({"zone":w.zone,"item":e,"p":from,"v":v,"node":node,"timer":0.,"crate":is_box,"last":Vector2(g.pos.x,g.pos.y)})
    g.reach_time=.47
    g.sound.play("dash",.27,1.3)
    sound_at(g.pos,1.62)

func _impact(b:Dictionary):
    var p:Vector3=b.p
    var e:Dictionary=b.item
    var here:=Vector2(p.x,p.z)
    if not e:
        b.node.queue_free()
        sound_at(here,14.8)
        for device in nearby:
            if device.k=="flare_chain" and device.spot.distance_to(p)<1.2:interact(device)
        g.sound.at("latch",p,.47,1.50,24.)
        g.combat.burst(p,false,3)
    elif b.crate:
        e.flight=false
        var safe:Vector2=b.last
        if w.zone!=g.watch.zone and w.sill:
            if not w.valid(safe,.48):safe=_landing(w.sill.xy+w.sill.out*1.52)
        elif safe.distance_to(g.pos)<.86 or not w.valid(safe,.48):safe=_landing(g.pos)
        _at(e,bound,Vector3(safe.x,w.ground(safe),safe.y))
        _show(e,true)
        rebuild()
        g.sound.at("wood",e.spot,.49,.72)
        sound_at(safe,11.4)
    else:
        _break_jar(e,p)
    g.dirty=true

func _landing(centre:Vector2) -> Vector2:
    for radius in [1.15,1.82,2.78,4.2,5.3]:
        for i in range(18):
            var x:Vector2=centre+g.forward().rotated(TAU*i/18.)*radius
            if w.valid(x,.48):return x
    return w.free_spot(centre,.46)

const Sill=preload("res://code/sill.gd")
func _fly(dt:float):
    for i in range(thrown.size()-1,-1,-1):
        var b:Dictionary=thrown[i]
        var save:=Sill.borrow(g,b.zone)
        b.timer+=dt
        var n:=maxi(1,ceili(b.v.length()*dt/.125))
        for j in range(n):
            b.v.y-=11.72*dt/n
            var pt:Vector3=b.p+b.v*(dt/n)
            var area:=Sill.passage(w,b.p,pt,.43 if b.crate else .079)
            if area!=b.zone:
                var change:=Sill.reframe(w,area)
                b.zone=area;b.p=change*b.p;b.v=change.basis*b.v;pt=change*pt
                if b.item:_at(b.item,area,b.p)
                else:
                    b.node.reparent(w.levels[area],false)
                    b.node.material_override=w.material(1,0,Vector4.ZERO,area!=0)
                Sill.release(g,save);save=Sill.borrow(g,area)
                b.last=w.sill.xy+w.sill.out*1.26
                if b.item:
                    if not nearby.has(b.item):nearby.append(b.item)
                    if save:save[6].erase(b.item)
            var flat_pos:=Vector2(pt.x,pt.z)
            var collision:bool=not w.valid(flat_pos,.401 if b.crate else .079,true,pt.y)
            if not b.item:
                for device in nearby:
                    if device.k=="flare_chain" and device.spot.distance_to(pt)<.7:
                        collision=true
                        break
            if not collision:b.p=pt
            b.node.position=b.p
            if b.crate and w.valid(flat_pos,.48):b.last=flat_pos
            if collision or pt.y<w.ground(flat_pos)+.038 or b.timer>3.:
                _impact(b)
                thrown.remove_at(i)
                break
        Sill.release(g,save)

# Water and oil travel on soles. These are short-lived evidence, part of the
# same patch list and saved in the same room as the spill that created them.
var imprint:=0
const PRINTS=["step","tar","spark"]
const BURNING=["flame","spark"]

func _print_step():
    if wet_time<=0. and oil_time<=0.:return
    if w.surface_at(g.pos)=="water":return
    var toe:Vector2=g.pos+g.forward().orthogonal()*(.106 if imprint%2==0 else -.106)
    var pt:=Vector3(toe.x,g.feet,toe.y)
    for p in pools:
        if p.zone==bound and p.spot.distance_to(pt)<(.36 if p.k in PRINTS else .89):return
    var oily:=oil_time>0.
    _pool("tar" if oily else "step",pt,9.37 if oily else 6.47,bound,false,g.yaw)

func newest_track(origin:Vector2,front:Vector2,last:int) -> Dictionary:
    for j in range(pools.size()-1,-1,-1):
        var p:Dictionary=pools[j]
        if p.zone!=bound or p.k not in ["step","tar"] or p.stamp<=last:continue
        var pt:=Vector2(p.spot.x,p.spot.z)
        var distance:=origin.distance_to(pt)
        if distance<.54 or distance>4.72 or origin.direction_to(pt).dot(front)<-.09:continue
        if visible(origin,pt,1.48,p.spot.y-w.ground(pt)+.09):return p
    return {}

func _rest_patch(p:Dictionary):
    if p.zone!=w.zone or p.k=="mist":return
    var at:=Vector2(p.spot.x,p.spot.z)
    var dx:float=w.ground(at+Vector2(.5,0))-w.ground(at-Vector2(.5,0))
    var dz:float=w.ground(at+Vector2(0,.5))-w.ground(at-Vector2(0,.5))
    var basis:=Basis(Vector3.UP,p.turn)
    var grade:=Vector2(dx,dz).limit_length(.57)
    if absf(p.spot.y-w.ground(at))<.1:
        basis.x.y=grade.dot(Vector2(basis.x.x,basis.x.z))
        basis.z.y=grade.dot(Vector2(basis.z.x,basis.z.z))
    if p.k in PRINTS:basis=basis.scaled(Vector3.ONE*.229)
    p.node.basis=basis

func _erase_pool(p:Dictionary):
    for m in p.particles:m.queue_free()
    p.node.queue_free()

func _paint_pool(p:Dictionary):
    p.node.basis=Basis.IDENTITY
    p.node.mesh=w.carvings.aura0.mesh if p.k=="mist" else flat
    _rest_patch(p)
    p.mat.set_shader_parameter("kind",PATCH.find(p.k))
    for m in p.particles:m.queue_free()
    p.particles=[]
    if p.k=="spark":
        p.particles.append(w.thing("fire0",p.spot,.53,5,p.zone))
    if p.k=="flame":
        for j in range(5):
            var pt:Vector3=p.spot+Vector3(.57*sin(j*2.24),.01,.49*cos(j*2.24))
            if p.zone==w.zone:pt.y=w.ground(Vector2(pt.x,pt.z))
            p.particles.append(w.thing("fire0",pt,.74+.19*(j%3),5,p.zone))
        p.particles.append(w.thing("halo",p.spot+Vector3.UP*.49,3.27,14,p.zone))

func _pool(kind:String,pt:Vector3,lifetime:float,area:=-1,combine:=true,turn:=.0) -> Dictionary:
    if area<0:area=bound
    if combine:
        for prev in pools:
            if prev.zone!=area or prev.spot.distance_to(pt)>1.27:continue
            if prev.k==kind:
                prev.ttl=maxf(lifetime,prev.ttl)
                return prev
            if kind=="water" and prev.k in ["flame","oil"]:
                var smoking:bool=prev.k=="flame"
                prev.k="mist" if smoking else "water"
                prev.ttl=4.72 if smoking else 8.15
                _paint_pool(prev)
                return prev
    var m:=MeshInstance3D.new()
    m.mesh=flat
    m.position=pt+Vector3.UP*.034
    m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    m.extra_cull_margin=3.
    var mat:=ShaderMaterial.new()
    mat.shader=SPILL
    m.material_override=mat
    w.levels[area].add_child(m)
    var p:={"k":kind,"id":"spill","zone":area,"spot":pt,"ttl":lifetime,"age":0.,"node":m,"particles":[],"mat":mat,"live":true}
    p.turn=turn
    if kind in PRINTS:imprint+=1
    p.stamp=imprint
    _paint_pool(p)
    pools.append(p)
    return p

func _fuel(at:Vector3) -> bool:
    for p in pools:
        if p.zone==bound and p.k in ["oil","flame"] and p.spot.distance_to(at)<1.95:return true
    return false

func _burn(e:Dictionary):
    if e.spent or e.open or e.wet>0. or e.hot>0.:return
    if e.k=="tone":
        if e.value=="heat":g.pact.tune(e,true)
        return
    if e.k not in ["brace","cedar"]:return
    e.hot=2.96
    if e.k=="brace":e.hot=1.97
    g.sound.play("dash",.29,.67)

func _ignite(p:Dictionary):
    if p.k not in ["oil","tar"]:return
    var print_on_ground:bool=p.k=="tar"
    p.k="spark" if print_on_ground else "flame"
    p.ttl=2.45 if print_on_ground else 6.41
    _paint_pool(p)
    if print_on_ground:return
    sound_at(Vector2(p.spot.x,p.spot.z),8.73)
    g.sound.at("fury",p.spot,.27,1.43)
    g.dirty=true

func _break_jar(e:Dictionary,pt:Vector3):
    var k:String=e.k
    consume(e)
    var p:=Vector2(pt.x,pt.z)
    pt.y=w.ground(p)
    g.combat.burst(pt+Vector3.UP*.21,k=="oil",9)
    g.sound.at("break",pt,.44,1.22)
    sound_at(p,11.3)
    var patch:=_pool(k,pt,36. if k=="oil" else 11.)
    if k=="water":
        for e2 in w.active_lamps:
            if e2.xy.distance_to(p)<2.46:
                _lamp(e2,false,true)
                e2.wet=8.
        for item in nearby:
            if item.xy.distance_to(p)>2.36:continue
            if item.k=="tone" and item.value=="tide":g.pact.tune(item,true)
            if item.hot>0.:
                item.hot=.0
                if item.flare:item.flare.visible=false
                _pool("mist",item.spot,4.7)
            item.wet=7.
        for x in pools:
            if x.zone!=bound or x.spot.distance_to(pt)>=2.54:continue
            if x.k=="flame":x.k="mist";x.ttl=5.33;_paint_pool(x)
            if x.k in ["tar","spark"]:x.k="step";x.ttl=2.44;_paint_pool(x)
        for a in g.combat.units:
            if a.area==bound and a.alive and a.p.distance_to(p)<2.09:a.soaked=6.2
    elif g.lamp and g.pos.distance_to(p)<2.77:_ignite(patch)

func spill(at:Vector3):
    if not hand or hand.k=="cedar":return
    _break_jar(hand,at)

func spell(at:Vector3) -> bool:
    for e in w.active_lamps:
        if e.spot.distance_to(at)<.43:
            if not e.lit:_lamp(e,true)
            return true
    for patch in pools:
        if patch.zone==bound and patch.k in ["tar","oil"] and patch.spot.distance_to(at)<(.53 if patch.k=="tar" else 1.34):
            _ignite(patch)
            return true
    for item in nearby:
        if not loose(item):continue
        if item.k=="flare_chain" and item.spot.distance_to(at)<1.03:
            signal_chain(item)
            return true
        if item.k in ["oil","water"] and (item.spot+Vector3.UP*.21).distance_to(at)<.37:
            _break_jar(item,item.spot)
            return true
    return false

func gust():
    sound_at(g.pos,17.73)
    for e in w.active_lamps:
        if e.lit and e.xy.distance_to(g.pos)<4.44 and w.trace(w.camera.position,e.spot,.46):_lamp(e,false)
    for e in nearby:
        if e.k=="flare_chain" and e.xy.distance_to(g.pos)<6.41:signal_chain(e)
        if e.hot>0. and e.xy.distance_to(g.pos)<5.12:
            e.hot=0.
            if e.flare:e.flare.visible=false
            _pool("mist",e.spot,3.72)
    for patch in pools:
        if patch.zone==bound and patch.k in BURNING and patch.spot.distance_to(w.camera.position)<5.4:
            if patch.k=="spark":patch.ttl=.0
            else:patch.k="mist";patch.ttl=3.89;_paint_pool(patch)

func _conduction():
    # Queue the next flame front. Fuel cannot flash across the entire room in
    # one tick, and the spread rate does not depend on the order of the list.
    var spreading:=[]
    for p in pools.duplicate():
        if p.zone!=bound or p.ttl<=.0 or p.k not in ["flame","oil","water","spark","tar"]:continue
        if p.k=="oil" or p.k=="tar":
            for e in w.active_lamps:
                if e.lit and e.flame and e.spot.distance_to(p.spot)<2.23:spreading.append(p);break
        if p.k in BURNING:
            g.names.fire(p.spot)
            for other in pools:
                if other.zone==bound and other.k in ["oil","tar"] and other.spot.distance_to(p.spot)<2.19:
                    # Sparks rise above a low crate but not a dividing wall.
                    if w.trace(p.spot+Vector3.UP*1.06,other.spot+Vector3.UP*1.06,.1):spreading.append(other)
            for e in nearby:
                if not loose(e) or e.spot.distance_to(p.spot)>1.78:continue
                if e.k=="oil":_break_jar(e,e.spot);continue
                _burn(e)
            for e in w.active_lamps:
                if not e.lit and e.wet<=0. and e.spot.distance_to(p.spot)<2.12:_lamp(e,true)
        if p.spot.distance_to(Vector3(g.pos.x,g.feet,g.pos.y))<1.18:
            if p.k=="water":wet_time=4.;oil_time=0.
            if p.k=="oil" and wet_time<=0.:oil_time=3.4
            if p.k in BURNING and hot_time<=0. and wet_time<=0.:
                hot_time=.81
                if not g.combat.ward:g.combat.hurt(8.,p.spot)
        for a in g.combat.units:
            if a.area!=bound or not a.alive or a.p.distance_to(Vector2(p.spot.x,p.spot.z))>1.14:continue
            if p.k=="water":a.soaked=4.
            if p.k in BURNING and a.soaked<=0. and a.k!="lord":g.combat.strike(a,3.,.03)
    for other in spreading:_ignite(other)

func update(dt:float):
    if bound!=w.zone:arrive()
    cooldown=maxf(.0,cooldown-dt)
    noise=move_toward(noise,.0,dt*1.26)
    bright=move_toward(bright,0.,dt*1.15)
    hot_time=maxf(.0,hot_time-dt)
    wet_time=maxf(.0,wet_time-dt)
    oil_time=maxf(.0,oil_time-dt)
    if w.surface_at(g.pos)=="water":wet_time=4.;oil_time=0.
    if g.lamp and oil_time>.0:
        oil_time=.0
        _ignite(_pool("oil",Vector3(g.pos.x,g.feet,g.pos.y),4.57))
    for e in w.active_lamps:
        if e.wet>.0:e.wet=maxf(.0,e.wet-dt)
    _fly(dt)
    _weigh(dt)
    var has_heat:bool=not w.transient_lights.is_empty()
    w.transient_lights.clear()
    for e in nearby:
        if e.wet>.0:e.wet=maxf(.0,e.wet-dt)
        if e.hot>0.:
            if not e.flare:e.flare=w.thing("fire0",e.spot+Vector3.UP*.34,1.81,5)
            e.flare.visible=true
            w.transient_lights.append(Vector4(e.spot.x,e.spot.y+.9,e.spot.z,5.78))
            e.hot-=dt
            if e.hot<=0.:
                e.flare.visible=false
                if e.k=="brace":unlatch(e)
                else:g.houses.splinter(e)
    for j in range(pools.size()-1,-1,-1):
        var p:Dictionary=pools[j]
        if p.zone!=bound:continue
        p.ttl-=dt;p.age+=dt
        if p.ttl<=.0:
            _erase_pool(p)
            pools.remove_at(j)
            continue
        p.mat.set_shader_parameter("age",p.age)
        p.mat.set_shader_parameter("power",minf(1.,p.ttl))
        if p.k=="spark":w.transient_lights.append(Vector4(p.spot.x,p.spot.y+.36,p.spot.z,2.2))
        if p.k=="flame":w.transient_lights.append(Vector4(p.spot.x,p.spot.y+.65,p.spot.z,6.27))
    if has_heat and w.transient_lights.is_empty():w._last_camera=Vector3(999,999,999)
    pulse-=dt
    if pulse<=0.:
        pulse=.17
        if pools:_conduction()
    light_time-=dt
    if light_time<=0.:
        light_time=.064
        _lights()
