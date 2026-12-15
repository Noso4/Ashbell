extends RefCounted
## Debug overlay. The studio uses the real paused camera; neither A nor B
## renders into another gameplay world. A is a single copy of the unscaled
## ink plate, after colour separation and before every piece of interface.
const SWATCHES:=[
    ["102e30","235b39","639842","92ba4c","f1d984","fff3cf"],
    ["070711","202338","222e78","6d4670","e85240","ffe1af"],
    ["0e101c","254b53","83958a","b3b3a1","cd805b","fff1c9"],
    ["201838","4447b5","2abebd","68d663","ffc83e","ff7383"]]
const HOURS:=[-1.,13.25,17.87,22.47]
const SUN:=["Как в игре","День","Закат","Ночь"]
const PANEL:=Rect2(16,12,464,624)
const X:=251.
const LEN:=101.
const Y:=237.
const DY:=42.
const NO_POINTER:=-9
var g
var last:="settings"
var tools:=false
var hidden:=false
var lighting:=0
var preview_lamp:=false
var plate_a:ImageTexture
var editing:=false
var stamp:=-1
var seam:=576.
var ticket:=0
var waiting:=false
var pointer:=NO_POINTER
var drag:=-1

func enter(from:String):
    last=from
    tools=false;hidden=false;lighting=0;preview_lamp=g.lamp
    g.scout.message=""
    refresh()

func leave():
    ticket+=1;waiting=false;plate_a=null;editing=false;hidden=false;lighting=0
    pointer=NO_POINTER
    preview_lamp=g.lamp
    g.store_settings()
    refresh()

func back():
    if hidden:hidden=false
    elif editing:editing=false
    elif plate_a or waiting:
        ticket+=1;waiting=false;plate_a=null
    else:
        g.menu(last);return
    pointer=NO_POINTER;g.ui.reset_focus()

func refresh():
    # Override only for this exposure. The scene clock, AI and player lamp
    # stay put, and even a quit from this menu saves the real time of day.
    var w=g.land
    var original:float=w.time_of_day
    if lighting:w.time_of_day=HOURS[lighting]
    var light:float=g.lamp_fade if preview_lamp==g.lamp else float(preview_lamp)
    g.atelier.bind(g)
    w.world_beat(g.clock)
    w.atmosphere_update(g.clock,light,g.combat.resonance,g.combat.cast*3.4)
    w.time_of_day=original
    g.ui.queue_redraw()

func choose(n:int):
    if waiting:return
    g.atelier.style=posmod(n,4)
    if tools:tools=false;g.ui.reset_focus()
    refresh()

func _compare():
    if waiting or plate_a:return
    waiting=true;ticket+=1
    var request:=ticket
    refresh()
    await RenderingServer.frame_post_draw
    if ticket!=request or g.mode!="debug":return
    waiting=false
    var ink:Image=g.plate.get_texture().get_image()
    if not ink or ink.is_empty():return
    plate_a=ImageTexture.create_from_image(ink)
    stamp=g.atelier.style;seam=576.
    choose(stamp+1)
    g.ui.reset_focus()

func _shift(i:int,by:int):
    if i==7:g.scout.speed=clampi(g.scout.speed+by,2,32)
    else:
        var a=g.atelier
        a.set_value(i,a.values[a.style][i]+by);refresh()

# World time is not a renderer preset. An explicit click here changes
# the hour stored in the save. Simulation elapsed time never jumps.
func hour(n:int):
    if not tools or not g.started or plate_a:return
    lighting=0
    g.land.time_of_day=fposmod(g.land.time_of_day+(1. if n==-1 else -1.) if n<0 else float(n),24.)
    g.dirty=true
    refresh()

func action(id:String):
    if waiting:return
    var command:=id.get_slice(":",1)
    var n:=int(id.get_slice(":",2))
    match command:
        "edit":
            if plate_a:
                pointer=NO_POINTER;editing=not editing;g.ui.reset_focus()
        "studio","world":
            tools=command=="world";g.ui.reset_focus()
            if tools:
                lighting=0;preview_lamp=g.lamp;refresh()
        "hour":hour(n)
        "style":choose(n)
        "minus","plus","dial":_shift(n,-1 if command=="minus" else 1)
        "reset":g.atelier.restore();refresh()
        "light":lighting=(lighting+1)%HOURS.size();refresh()
        "lamp":preview_lamp=not preview_lamp;refresh()
        "hide":hidden=not hidden;g.ui.reset_focus()
        "compare":_compare()
        "fly":
            if g.scout.toggle():refresh()
        "reveal":g.scout.reveal=not g.scout.reveal
        "warp":g.scout.warp=not g.scout.warp
        "map":
            if g.started:g.menu("map")
        "done":g.menu("play" if g.started else "title")
        "back":back()

func key(k:int) -> bool:
    if k>=KEY_1 and k<=KEY_4:choose(k-KEY_1);return true
    if k==KEY_H:action("d:hide");return true
    if hidden:return true
    if waiting:return true
    if k==KEY_TAB:
        action("d:edit" if plate_a else ("d:studio" if tools else "d:world"));return true
    if k==KEY_LEFT or k==KEY_RIGHT or k==KEY_A or k==KEY_D:
        var by:=1 if k==KEY_RIGHT or k==KEY_D else -1
        if plate_a and not editing:seam=clampf(seam+by*72.,.0,1152.);return true
        if g.ui.selected<g.ui.hits.size():
            var id:String=g.ui.hits[g.ui.selected].id
            if id.get_slice(":",1) in ["minus","dial","plus"]:
                _shift(int(id.get_slice(":",2)),by);return true
    return false

# Mouse and touch share the same logical canvas and the same capture rule.
# Never assign a slider or the wipe to a second finger mid-gesture.
func press(p:Vector2,id:int) -> bool:
    if pointer!=NO_POINTER or waiting:return true
    if hidden:action("d:hide");return true
    var hit:int=g.ui._at(p)
    var target:String="" if hit<0 else g.ui.hits[hit].id
    if plate_a and not editing and target=="":drag=-1
    elif target.begins_with("d:dial:"):drag=int(target.get_slice(":",2))
    else:return false
    pointer=id;motion(p,id)
    return true

func release(id:int):
    if pointer==id:pointer=NO_POINTER

func motion(p:Vector2,id:int) -> bool:
    if pointer!=id:return false
    if drag<0:seam=clampf(p.x,.0,1152.)
    else:
        var f:=clampf((p.x-X)/LEN,.0,1.)
        if drag==7:g.scout.speed=roundi(2.+f*30.)
        else:
            var a=g.atelier
            var value:=roundi(lerpf(a.low(drag),a.high(drag),f))
            if a.values[a.style][drag]!=value:a.set_value(drag,value);refresh()
    g.ui.queue_redraw()
    return true

func _tab(u,id:String,label:String,x:float,y:float,w:float,active:bool):
    var r:=Rect2(x-w*.5,y-20.,w,40.)
    var over:bool=u._hot(r,"d:"+id)
    u.draw_rect(r,Color("253037") if active else Color("13111ced"))
    u.draw_rect(r,u.HONEY if over else (u.CYAN if active else u.TAUPE),false,1.5)
    if active:u._rect(r.position.x+3,r.end.y-4,w-6,3,u.CYAN)
    u._text(label,x,y,18,u.CYAN if active else (u.HONEY if over else u.PAPER),true,u.FACE,0.,w-12)

func _sample(u,n:int,x:float,y:float,w:float,h:float):
    var active:bool=g.atelier.style==n
    var r:=Rect2(x,y,w,h)
    var over:bool=u._hot(r,"d:style:"+str(n))
    var hue:Color=u.HONEY if over else (u.CYAN if active else u.BRASS)
    u.draw_rect(r,Color("24383a") if active else Color("12101cf7"))
    u.draw_rect(r,hue if active or over else u.TAUPE,false,2. if active else 1.)
    u._text(str(n+1),x+17,y+h*.43,18,hue,true)
    u._text(g.atelier.NAMES[n],x+30,y+h*.43,20,u.CYAN if active else u.PALE,false,u.FACE,.0,w-52)
    if active:u._diamond(x+w-14,y+h*.42,4.2,u.CYAN)
    for j in 6:
        u._rect(x+6+j*(w-12.)/6.,y+h-9.,ceilf((w-12.)/6.),4.,Color(SWATCHES[n][j]))

func _dial(u,i:int,y:float,label:String,f:float,text:String):
    u._text(label,37,y,18,u.PAPER,false,u.FACE,.0,163.)
    u._button("d:minus:"+str(i),"−",221,y,39,37,2,20)
    var active:bool=u._hot(Rect2(X-9.,y-19.,LEN+18.,38.),"d:dial:"+str(i))
    var ink:Color=u.CYAN if active else u.HONEY
    u._rect(X,y-2,LEN,5,Color("594238"))
    u._rect(X,y-2,LEN*f,5,ink if active else u.BRASS)
    u._diamond(X+f*LEN,y,6.2,ink)
    u._text(text,389,y,16,ink,true,u.FACE,.0,55.)
    u._button("d:plus:"+str(i),"+",440,y,39,37,2,20)

func _renderers(u):
    var a=g.atelier
    for n in 4:_sample(u,n,37+(n%2)*216,79+(n/2)*55,207,48)
    u._text(a.CAPTION[a.style],249,200,17,u.GOLD,true,u.FACE,.0,424.)
    for i in 7:
        var ratio:=inverse_lerp(a.low(i),a.high(i),a.values[a.style][i])
        _dial(u,i,Y+DY*i,a.KNOBS[a.style][i],ratio,a.readout(i))
    u._rule(48,517,400)
    u._button("d:reset","Сбросить стиль",137,546,199,42,2,18)
    if editing:_tab(u,"edit","Вернуть шторку",354,546,211,true)
    else:_tab(u,"compare","Сравнить   A / B",354,546,211,true)

func _check(u,id:String,label:String,y:float,checked:bool,enabled:=true):
    var box:=Rect2(37,y-23,423,46)
    var over:bool=u._hot(box,"d:"+id if enabled else "")
    u.draw_rect(box,Color("1b3235") if checked else Color("14111e"))
    u.draw_rect(box,u.HONEY if over else (u.CYAN if checked else u.TAUPE),false,1.5)
    var c:Color=u.CYAN if checked else (u.PALE if enabled else u.MUTED)
    u._text(label,52,y,20,c,false,u.FACE,.0,288.)
    u._text("ВКЛ" if checked else "ВЫКЛ",379,y,15,c,true)
    u._rect(411,y-5,32,10,u.CYAN if checked else u.TAUPE)
    u._diamond(438 if checked else 416,y,9,u.HONEY if over else u.PAPER)

func _world(u):
    var s=g.scout
    _check(u,"fly","Свободный полёт",105,s.flying,g.started)
    _dial(u,7,155,"Скорость · м/с",(s.speed-2.)/30.,str(s.speed))
    u._text("В полёте используйте стрелки высоты." if g.pad.enabled else "Пробел  вверх     Ctrl  вниз     Shift  быстрее",249,193,17,u.GOLD,true,u.FACE,.0,420.)
    u._text("Сядьте, чтобы продолжить игру и сохранения.",249,216,16,u.MUTED,true,u.FACE,.0,413.)
    u._rule(55,239,384)
    _check(u,"reveal","Карта изучена полностью",276,s.reveal)
    u._text("Открывает карту, не меняя историю посещений.",249,319,16,u.MUTED,true,u.FACE,.0,415.)
    _check(u,"warp","Перемещение по карте",366,s.warp)
    u._text("Нажатие на карту переносит вместо метки.",249,410,16,u.MUTED,true,u.FACE,.0,416.)
    u._button("d:map" if g.started else "","Открыть карту  ·  M",249,457,421,48,2,20)
    var reason:String=s.message if s.message else s.blocked()
    if reason:u._text(reason,248,509,17,u.BLOOD,true,u.FACE,.0,418.)
    else:u._text("Полёт и карта действуют только в этом сеансе.",248,509,16,u.CYAN,true,u.FACE,.0,422.)
    u._rule(51,545,394)

func _wipe(u):
    var w:=plate_a.get_width()
    var col:=roundf(seam*w/1152.)
    var cut:=roundf(1152.*col/w)
    if col>.0:u.draw_texture_rect_region(plate_a,Rect2(0,0,cut,648),Rect2(0,0,col,plate_a.get_height()))
    if cut>.0 and cut<1152.:
        u._rect(cut-2,0,4,648,u.COAL)
        u._rect(cut-1,0,2,648,u.HONEY)
    if hidden:return
    u._diamond(cut,315,15,u.COAL);u._diamond(cut,315,12,u.HONEY,false)
    u._diamond(cut,315,4,u.HONEY)
    for j in 2:
        var x:=142 if not j else 1010
        u._rect(x-125,16,250,42,Color("100e1cf2"))
        var label:String=("A   ·   "+g.atelier.NAMES[stamp]) if j==0 else ("B   ·   "+g.atelier.NAMES[g.atelier.style])
        u._text(label,x,37,20,u.HONEY if not j else u.CYAN,true)
    u._rect(0,567,1152,81,Color("0b0a14e8"))
    u._button("d:edit","Настроить B" if g.pad.enabled else "Настроить B · Tab",760,37,216,43,2,18)
    u._button("d:back","Закончить A / B",106,607,181,48,2,18)
    for i in 4:_sample(u,i,210+i*189,582,181,50)
    u._button("d:hide","Скрыть" if g.pad.enabled else "Скрыть · H",1056,607,163,48,2,18)
    u._rect(407,528,338,33,Color("110f20e6"))
    u._text("Перетащите границу двух кадров",576,544,16,u.PAPER,true)

func draw(u):
    if plate_a and not editing:_wipe(u);return
    if hidden:return
    u._frame(PANEL)
    u._star(49,47,7,u.HONEY)
    u._text("DEBUG",66,47,25,u.GOLD)
    if editing:
        # A remains an immutable photo. B can be the very same press with
        # different knobs. Leave the camera, sky and lamp matched to A.
        u._text("Настройка B",325,47,22,u.CYAN,true,u.FACE,.0,249.)
    else:
        _tab(u,"studio","Рендеры",241,47,139,not tools)
        _tab(u,"world","Мир и карта",389,47,141,tools)
    if tools:
        _world(u)
        var active:bool=g.started
        var minutes:=posmod(floori(g.land.time_of_day*60.+.0001),1440)
        u._frame(Rect2(621,12,515,153))
        u._text("Время в игре" if active else "Сначала начните игру",647,43,22,u.GOLD)
        u._button("d:hour:-2" if active else "","− 1 ч",897,43,85,40,2,18)
        u._text("%02d:%02d"%[minutes/60,minutes%60] if active else "—",978,43,20,u.PAPER,true)
        u._button("d:hour:-1" if active else "","+ 1 ч",1064,43,85,40,2,18)
        for j in 4:
            u._button("d:hour:"+str([6,12,18,0][j]) if active else "",["Рассвет","Полдень","Закат","Полночь"][j],702+j*118,94,112,42,2,18)
        u._text("Меняет мир и войдёт в следующее сохранение.",878,136,17,u.MUTED,true,u.FACE,.0,476.)
    else:_renderers(u)
    u._button("d:back","Назад",137,596,199,43,2,19)
    u._button("d:done","В полёт" if g.started and g.scout.flying else ("В игру" if g.started else "Готово"),354,596,211,43,2,20)
    if not tools:
        if editing:
            u._rect(743,18,383,42,Color("100e19ed"))
            u._text("Кадр A сохранён   ·   "+g.atelier.NAMES[stamp],934,39,19,u.HONEY,true,u.FACE,.0,367.)
        else:
            _tab(u,"light","Свет: "+SUN[lighting],824,39,181,lighting>0)
            _tab(u,"lamp","Фонарь: "+("вкл" if preview_lamp else "выкл"),1027,39,197,preview_lamp)
            u._rect(736,65,386,29,Color("100e19c3"))
            u._text("Только для сравнения · время в игре не идёт",929,79,15,u.MUTED,true,u.FACE,0.,380.)
        var w:int=g.plate.size.x
        var hint:="%d×%d   ·   %s"%[w,g.plate.size.y,"Замерший кадр" if g.pad.enabled else "1–4    сменить стиль"]
        u._rect(605,579,300,44,Color("100e19eb"))
        u._text(hint,755,601,17,u.PAPER,true,u.FACE,.0,286.)
        u._button("d:hide","Скрыть меню" if g.pad.enabled else "Скрыть меню · H",1022,601,208,45,2,18)
