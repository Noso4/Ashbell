extends Control
## All illuminated manuscript and cut-paper layers use a fixed 1152 x 648 page.
const FACE=preload("res://fonts/pixel.ttf")
const BOOK=preload("res://fonts/book.ttf")
const LININGS=preload("res://art/linings.png")
const DRINK=preload("res://art/vial.png")
const FIG=preload("res://art/things.png")
const CREST=preload("res://art/sigil.png")
const CHART=preload("res://art/chart.png")
const SHADOW=preload("res://art/edges.png")
const HURT=preload("res://art/hurt.png")
const HALO=preload("res://art/halo.png")
const CURTAIN=preload("res://art/curtain.png")
const RIBBON=preload("res://art/ribbon.png")
const INK=preload("res://art/ink.png")
const PAPER=Color("f4e4be")
const PALE=Color("fff4d8")
const GOLD=Color("efbd69")
const BRASS=Color("b88844")
const HONEY=Color("ffdd91")
const COAL=Color("0e0d19")
const MUTED=Color("bfac93")
const TAUPE=Color("735538")
const CYAN=Color("87e7db")
const BLOOD=Color("eb6855")
const MID=Vector2(576,324)
const ALL=Rect2(0,0,1152,648)
const MAP=Rect2(55,54,540,540)
var g
var hits:=[]
var selected:=0
var cursor:=Vector2(-99,-99)
var map_pins:=[]
var tricks:=false
var hovering:=false
var menu_time:=0.
var t:=0.

func prepare(game):
    g=game
    name="Illuminations"
    texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    reset_focus()

# Cut-paper speaking cels. No duplicate 3D stage or invisible light rig.
const SITTERS=preload("res://art/sitters.png")
var sittings:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://art/sittings.json"))
func _likeness(key:String,y:float):
    var rows:Array=sittings.get(key,sittings.enna)
    # Full-body cels contain shifts of weight. A portrait sits still;
    # the dialogue box must not loop the walk/breath cycle under the text.
    var f:Array=rows[0]
    var scale:float=331./f[6]
    var where:=Rect2(roundf(203.-f[4]*scale),roundf(y+339.-f[5]*scale),roundf(f[2]*scale),roundf(f[3]*scale))
    draw_texture_rect_region(SITTERS,where,Rect2(f[0],f[1],f[2],f[3]))

func reset_focus():
    selected=0
    hits.clear()
    map_pins.clear()
    hovering=false
    menu_time=g.real_time
    queue_redraw()

func _at(pt:Vector2) -> int:
    for i in range(hits.size()-1,-1,-1):
        if hits[i].r.has_point(pt):return i
    return -1

func hover(pt:Vector2):
    cursor=pt
    var i:=_at(pt)
    if i>=0:
        if selected!=i and hovering:g.sound.play("hint",.077,.96)
        selected=i
        hovering=true

func click(pt:Vector2):
    var i:=_at(pt)
    if i>=0:
        select(i)
        return
    if g.mode=="map" and g.land.frontier:g.atlas.desk.click(pt);return
    if g.mode=="map" and MAP.has_point(pt):
        var p0:Vector2=(pt-MAP.position)/MAP.size*(2.*g.land.HALF)-Vector2.ONE*g.land.HALF
        if g.scout.warp:g.scout.travel(p0);return
        g.waypoint=p0.clamp(Vector2.ONE*-g.land.LIMIT,Vector2.ONE*g.land.LIMIT)
        g.has_mark=true
        g.tracking="custom"
        g.menu("play")
        g.toast("Метка на карте",1.55)
        g.sound.play("touch",.32)

func select(id:int):
    if id>=0 and id<hits.size():g.command(hits[id].id)

func change_focus(by:int):
    if hits.size()>0:
        selected=posmod(selected+by,hits.size())
        hovering=false
        g.sound.play("hint",.12,.97)

func accept():select(selected)
func _hot(r:Rect2,id:String) -> bool:
    if id=="":return false
    var active:=selected==hits.size()
    hits.append({"id":id,"r":r})
    return active

func _rect(x:float,y:float,w:float,h:float,c:Color):
    draw_rect(Rect2(round(x),round(y),round(w),round(h)),c)
func _line(x:float,y:float,X:float,Y:float,c:Color,w:float=1.):
    draw_line(Vector2(round(x),round(y)),Vector2(round(X),round(Y)),c,w,false)
func _diamond(x:float,y:float,r:float,c:Color,inside:bool=true):
    var p:=PackedVector2Array([Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y),Vector2(x,y-r)])
    if inside:draw_colored_polygon(p,c)
    else:draw_polyline(p,c,1.)
func _star(x:float,y:float,r:float,c:Color):
    _diamond(x,y,r*.6,c)
    _line(x,y-r*1.45,x,y+r*1.45,c,1.6)
    _line(x-r,y,x+r,y,c,1.6)
func _rule(x:float,y:float,w:float,c:Color=BRASS):
    _line(x,y,x+w*.5-11,y,c)
    _line(x+w*.5+11,y,x+w,y,c)
    _diamond(x+w*.5,y,6,c,false)
    _diamond(x+w*.5,y,2,HONEY)
    for a in [x,x+w]:_diamond(a,y,2.7,c)
func _frame(r:Rect2,alpha:float=.975):
    draw_rect(r.grow(4.),Color("090812dc"))
    draw_texture_rect(INK,r,false,Color(1.,1.,1.,alpha))
    draw_rect(r,TAUPE,false,2.)
    draw_rect(r.grow(-6),Color("6f5137"),false,1.)
    for sx in [1,-1]:
        for sy in [1,-1]:
            var a:float=r.position.x if sx==1 else r.end.x
            var b:float=r.position.y if sy==1 else r.end.y
            _line(a+sx*3,b+sy*4,a+sx*32,b+sy*4,BRASS,2.)
            _line(a+sx*4,b+sy*3,a+sx*4,b+sy*32,BRASS,2.)
            _line(a+sx*19,b+sy*6,a+sx*6,b+sy*19,BRASS,1.7)
            _diamond(a+sx*11,b+sy*11,3.3,GOLD)
            _diamond(a+sx*4,b+sy*4,3.08,HONEY)

func _width(s:String,n:int=22,face:Font=FACE)->float:
    return face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
func _text(s:String,x:float,y:float,n:int=22,c:Color=PAPER,center:bool=false,face:Font=FACE,outline:float=0.,limit:float=0.):
    if s=="":return
    if limit>0.:
        while n>11 and _width(s,n,face)>limit:n-=1
    if center:x-=_width(s,n,face)*.5
    var p:=Vector2(round(x),round(y+(face.get_ascent(n)-face.get_descent(n))*.5))
    if outline>0.:
        draw_string_outline(face,p+Vector2(1,1),s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,int(outline),Color(.041,.028,.077,c.a*.84))
    draw_string(face,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)
func _big(s:String,x:float,y:float,n:int=44,c:Color=PALE,center:bool=true,limit:float=0.):
    _text(s,x,y,n,c,center,BOOK,2,limit)
func _wrap(s:String,w:float,n:int,face:Font=FACE) -> Array:
    var result:=[]
    for line in s.split("\n"):
        var row:=""
        for word in line.split(" ",false):
            var cand:=word if row=="" else row+" "+word
            if row!="" and _width(cand,n,face)>w:
                result.append(row)
                row=word
            else:row=cand
        result.append(row)
    return result
func _prose(s:String,x:float,y:float,w:float,n:int=22,c:Color=PAPER,center:bool=false,space:float=1.29,face:Font=FACE) -> float:
    for line in _wrap(s,w,n,face):
        _text(line,x,y,n,c,center,face)
        y+=round(n*space*(.47 if line=="" else 1.))
    return y
func _stamp(key:String,x:float,y:float,height:float,c:Color=Color.WHITE):
    var f:Array=g.land.frames[key]
    var width:float=round(height*f[2]/f[3])
    var r:=Rect2(round(x-width*.5),round(y-height),width,round(height))
    draw_texture_rect_region(FIG,r,Rect2(f[0],f[1],f[2],f[3]),c)
func _ribbon(x:float,y:float,w:float,h:float,opacity:float=.84):
    draw_texture_rect(RIBBON,Rect2(x-w*.5,y-h*.5,w,h),false,Color(1.,1.,1.,opacity))
func _glow(x:float,y:float,width:float,c:Color):
    draw_texture_rect(HALO,Rect2(x-width*.5,y-width*.5,width,width),false,c)

func _button(id:String,label:String,x:float,y:float,w:float=270.,h:float=44.,style:int=0,n:int=23):
    if g.pad.enabled:label=label.trim_suffix("  ·  M").trim_suffix("  ·  J")
    var rect:=Rect2(x-w*.5,y-h*.5,w,h)
    var over:=_hot(rect,id)
    var disabled:=id==""
    var c:Color=HONEY if over else PAPER
    if style==2 or style==3:
        draw_rect(rect.grow(-1),Color("4b2525") if over else Color("17141f"))
        draw_rect(rect.grow(-1),GOLD if over else Color("685038"),false,1.5)
        if over:_rect(x-w*.5+2,y-h*.5+5,3,h-10,GOLD)
    elif over:
        _ribbon(x,y,w*1.32,h*1.22,.92)
        _line(x-w*.49,y-h*.39,x+w*.49,y-h*.39,BRASS)
        _line(x-w*.49,y+h*.39,x+w*.49,y+h*.39,TAUPE)
        for a in [-1,1]:
            _diamond(x+a*w*.49,y,8,GOLD,false)
            _star(x+a*w*.49,y,5,HONEY)
    if disabled:c=Color("75675b")
    if style==1:
        _text(label,x,y-1,n+4,c,true,BOOK,4,w-26)
    else:_text(label,x,y,n,c,true,FACE,3 if style==0 else 0,w-22)

func _title():
    draw_texture_rect(CURTAIN,ALL,false)
    var x:=273.
    for i in range(34):
        var a:=fposmod(107.*i+15.*sin(.28*t+i),556.)
        var b:=fposmod(641.-t*(3.+i%7)+71.*i,661.)
        _rect(a,b,2,2,Color(1.,.69,.32,.36+.26*sin(t*1.7+.15*i)))
    _glow(x,96,273,Color(1.,.57,.2,.145))
    draw_texture_rect(CREST,Rect2(x-58,30,116,108),false)
    _text("Пепельный",x+2,179+4,88,Color("21121f"),true,BOOK,4,474)
    _text("Пепельный",x,179,88,PALE,true,BOOK,2,474)
    _text("В Е Т Е Р",x,245,59,HONEY,true,BOOK,3,226)
    for side in [-1,1]:
        _line(x+side*123,249,x+side*210,249,BRASS,1.)
        _line(x+side*117,245,x+side*177,245,TAUPE,1.)
        _diamond(x+side*216,249,4.1,GOLD)
        _diamond(x+side*122,249,2.5,GOLD)
    var y:=303. if g.save_exists else 323.
    if g.save_exists:
        _button("continue","Продолжить",x,y,297,56,1,29)
        y+=57
    _button("new","Начать путь",x,y,297,56,1,29)
    _button("w:list","Песочница",x,y+54,297,52,1,29)
    _button("help","Управление",x,y+104,297,46,1,25)
    _button("settings","Настройки",x,y+149,297,44,1,25)
    if not OS.has_feature("web"):_button("quit","Выйти",x,y+193,297,43,1,23)
    _star(x,591,5,BRASS)
    _text(str(ProjectSettings.get_setting("application/config/version")),1111,618,17,MUTED,true,FACE,3)
    _text("Коснитесь пункта меню" if g.pad.enabled else "W  S    выбрать       Enter    принять",x,618,16,MUTED,true,FACE,3)

func _bar(x:float,y:float,w:float,h:float,f:float,a:Color,b:Color):
    _rect(x-3,y-3,w+6,h+6,Color("100d19e8"))
    _rect(x-1,y-1,w+2,h+2,Color("876448"))
    _rect(x,y,w,h,Color("201727"))
    if f>.016:
        _rect(x+1,y+1,maxf(0.,(w-2)*f),h-2,a)
        _rect(x+1,y+1,maxf(0.,(w-2)*f),maxf(1.,(h-2)*.4),b)
        _rect(x+maxf(1.,(w-2)*f),y+1,1.6,h-2,Color("fddeb3"))

func _gauges():
    var c=g.combat
    var a:=Color("c0343d")
    if g.hp<.31*g.max_hp():a=a.lerp(BLOOD,.5+.44*sin(t*5.))
    _bar(60,32,157,12,g.hp/g.max_hp(),a,Color("f76c53"))
    _bar(62,50,126,8,g.mana/g.max_mana(),Color("188795"),Color("73dcd0"))
    _diamond(48,44,24,Color("14101e"))
    _diamond(48,44,21,BRASS,false)
    _diamond(48,44,17,TAUPE,false)
    _diamond(48,44,13,Color("561926"))
    _diamond(48,43,9,Color("bf3d33"))
    _star(48,44,8,HONEY)
    _diamond(221,38,4.4,BRASS)
    _diamond(193,54,3.4,BRASS)
    if not g.pad.enabled and (c.danger>.0 or g.hp<g.max_hp() or g.vials<g.capacity()):
        _ribbon(86,86,136,36,.62)
        draw_texture_rect(DRINK,Rect2(35,71,20,29),false)
        _text(str(g.vials),64,85,22,PAPER,false,FACE,3)
        _text("Q",103,85,18,GOLD,true,FACE,3)
        if c.wave_cd<=0. and g.mana>=31.:_text("R",145,85,18,CYAN,true,FACE,3)
        if c.wave_cd>.01:_bar(136,82,46,6,1.-c.wave_cd/g.bag.wave_delay(),BRASS,HONEY)
        if c.roll_cd>.01:_bar(136,94,46,4,1.-c.roll_cd/g.bag.dash_delay(),Color("388a94"),CYAN)
    if g.save_flash>.05:
        _stamp("page",349 if g.pad.enabled else 1106,60,27,Color(1.,.91,.67,minf(1.,g.save_flash*2.)))

func _sleeve(pos:Vector2,drinking:bool,tint:Color):
    var cloth:int=g.bag.slots[1]-4 if g.bag.slots[1]>=4 else 4
    draw_texture_rect_region(LININGS,Rect2(pos,Vector2(128,192)),Rect2(cloth*128,384 if drinking else 192,128,192),tint)

func _hands():
    var b=g.combat
    var cycle:float=g.land.exposure(g.clock)
    if g.swimming and not g.life.hand and not g.lamp and not b.ward and b.cast<=0. and b.healing<=0.:
        # Alternating strokes. Use the same glove, reflected across the waterline.
        for side in [-1.,1.]:
            var phase:float=g.swim_distance*1.95+side*PI*.5
            var reach:float=snappedf(.5+.5*sin(phase),.088)
            var above:float=snappedf((.52+.5*cos(phase))*g.pace,.083)
            var hand:=Vector2(576.+side*(348.-145.*reach),642.-110.*above+19.*sin(cycle*2.))
            draw_set_transform(hand,side*(.25+.53*reach),Vector2(-side,1.)*1.76)
            _sleeve(Vector2(-89,-71),false,Color(.65,.813,1.))
            draw_set_transform(Vector2.ZERO)
            for j in range(7):
                _rect(hand.x+side*(10*j-36),609.-above*(48+j*7),float(4+j%3*5),3.,Color(CYAN,.82*above))
        return
    var ft:float=snappedf(g.stride*.5,.176)
    var sway:float=g.pace*g.head_motion
    var k:float=floor(9.*sway*sin(ft)+2.*sin(cycle*.69)+g.avatar_shift*17.)*2.
    var h:float=floor(6.5*sway*sin(ft*2.)+2.*cos(cycle*.75))*2.
    var ward:=snappedf(b.guard_blend,.125)
    var cast:=float([0.,.58,1.,.78,.43,.21,.08,0.][clampi(roundi((1.-b.cast/.31)*7.),0,7)])
    var drinking:bool=b.healing>.001
    var reach:float=sin(PI*(b.healing/.74 if drinking else g.reach_time/.47))
    reach=snappedf(maxf(.0,reach),.0833)
    var warm:float=g.lamp_fade
    var dusk:float=maxf(g.land.night,g.land.curse*.68)
    if g.land.zone>0:dusk=.76
    var tint:=Color.WHITE.lerp(Color(.71,.739,.874),dusk)
    for source:Vector4 in g.land._closest:
        var span:float=g.land.camera.position.distance_to(Vector3(source.x,source.y,source.z))
        var bounce:=1.-smoothstep(.0,absf(source.w),span)
        tint=tint.lerp(Color(1.19,.89,.71) if source.w>0. else Color(.7,1.07,1.17),bounce*.46)
    tint=tint.lerp(Color(1.15,.905,.726),warm*.53)
    var pulse:float=sin(b.roll*PI/.285)
    var sx:=roundf((872.+k-(84. if g.pad.enabled else 0.)-106.*cast-98.*ward+36.*pulse+23.*reach)*.5)*2.
    var sy:=roundf((298.+h+12.*cast-39.*ward+117.*pulse+52.*reach+16.*g.pace)*.5)*2.
    sx=snappedf(sx+15.*g.crouch,3.)
    sy=snappedf(sy+22.+132.*g.crouch,3.)
    var mid:=Vector2(sx+75,sy+75)
    var jewel:int=posmod(g.bag.slots[0],5)
    var gleam:Color=[Color("25ecff"),Color("ff5532"),Color("c2d3ff"),Color("ce71ff"),Color("8ba6c9")][jewel]
    _glow(mid.x,mid.y,221.,Color(gleam,.19+.029*sin(cycle*.829)))
    var angle:float=-.237*cast-.38*ward+.015*sin(ft+.6)*sway
    if absf(angle)>.01:draw_set_transform(mid,angle,Vector2.ONE)
    var p:=Vector2(sx,sy) if absf(angle)<=.01 else Vector2(-73,-74)
    var cloth:int=g.bag.slots[1]-4 if g.bag.slots[1]>=4 else 4
    var cloth_origin:=p-Vector2(105,0)
    draw_texture_rect_region(LININGS,Rect2(cloth_origin,Vector2(384,156)),Rect2(jewel*128,0,128,52),tint.lerp(Color.WHITE,.33))
    draw_texture_rect_region(LININGS,Rect2(cloth_origin+Vector2(0,156),Vector2(384,420)),Rect2(cloth*128,52,128,140),tint)
    if absf(angle)>.01:draw_set_transform(Vector2.ZERO)
    _glow(mid.x+5,mid.y-5,123.,Color(gleam,.183+ward*.26+cast*.39))
    for i in range(4):
        var phase:=fposmod(cycle*(.39+.036*i)+i*1.284,1.)
        var dx:=sin(phase*4.5+i*1.73)*58.
        _rect(mid.x+dx,mid.y+34-131.*phase,2.+2.*(i%2),3,gleam*Color(1.,1.,1.,sin(phase*PI)*.87))
    if g.life.hand:
        var item:int=["water","oil","cedar"].find(g.life.hand.k)
        var x:=snappedf((-80. if not g.pad.enabled else 1.)+k*.64,3.)
        var y:=snappedf((346. if item==2 else 339.)-h*.86+216.*reach+12.*pulse,3.)
        if g.lamp:_glow(x+142.,y+138.,393.,Color(1.,.54,.19,.38))
        draw_texture_rect_region(LININGS,Rect2(x,y,384,576),Rect2(cloth*128,(4+item)*192,128,192),tint)
    elif warm>.002:
        var x:=snappedf(-110.+.53*k+cos(cycle*2.)*6.+(78. if g.pad.enabled else 0.),3.)
        var y:=roundf((318.-h+(1.-warm)*369.+pulse*52.+389.*smoothstep(0.,.61,reach))*.5)*2.
        _glow(x+286,y+193,429.,Color(1.,.55,.21,.31))
        draw_texture_rect_region(LININGS,Rect2(x,y,384,576),Rect2(cloth*128,576,128,192),tint.lerp(Color.WHITE,.82))
        _glow(x+286,y+193,229.,Color(1.,.63,.26,.28+.073*sin(cycle*2.3)))
    if reach>.01 and (not g.life.hand or drinking):
        var hand_x:=snappedf(227.+reach*(229. if drinking else 245.),2.)
        var hand_y:=snappedf(789.-reach*(358. if drinking else 345.),2.)
        var tilt:=snappedf((.353 if drinking else -.173)*reach,.048)
        if drinking:_glow(hand_x,hand_y-30.,218.,Color(1.,.29,.1,.3*reach))
        draw_set_transform(Vector2(hand_x,hand_y),tilt,Vector2.ONE*(2.85 if drinking else 2.22))
        _sleeve(Vector2(-83,-62),drinking,tint)
        draw_set_transform(Vector2.ZERO)
    if ward>.5:
        var c:Color=CYAN if b.perfect<=0. else HONEY
        # Split heraldic wings leave the centre of the reticle clear.
        for side in [-1.,1.]:
            for j in range(6):
                var x:float=576.+side*(67.+j*11.)
                var y:float=387.-j*18.+2.*sin(cycle*3.7+j)
                var tint2:=Color(c,.79-.083*j)
                _diamond(x,y,4.,tint2,false)
                draw_line(Vector2(x,y),Vector2(x+side*(24.+j*4.),y-36.),tint2,2.)
        _glow(MID.x,MID.y,315.,Color(.11,.67,.78,.114))
    if b.resonance>0.:
        var spread:float=1.-b.resonance/.76
        for i in range(24):
            var ray:=Vector2.from_angle(i*2.41)
            var d:=MID+ray*(112.+spread*(322.+float(i%5)*63.))
            draw_line(d,d+ray*(37.+i%7*9.),Color(CYAN,b.resonance*.82),float(1+i%4))

func _compass():
    if g.land.zone!=0 or g.place_time>.26:return
    if not g.has_mark:
        if not g.land.frontier or g.combat.boss or g.watch.hunting or g.watch.wary or g.watch.glimpse>.04:return
        # Bearings correspond to the directions used by local storytellers.
        var pole:float=Vector2.UP.angle_to(g.forward())*4./PI
        var names:=["С","СВ","В","ЮВ","Ю","ЮЗ","З","СЗ"]
        _ribbon(576,35,304,48,.56)
        for k in range(roundi(pole)-1,roundi(pole)+2):
            var u:=k-pole
            var a:=1.-smoothstep(.21,1.39,absf(u))*.93
            var point:=576+u*86.
            _text(names[posmod(k,8)],point,33,16,Color(HONEY,a),true,FACE,2.)
            if u<1.:_line(point+29,34,point+56,34,Color(BRASS,a*.69))
        _diamond(576,49,3.,GOLD)
        return
    var v:Vector2=g.waypoint-g.pos
    var dx:=clampf(g.forward().angle_to(v)*117.,-174.,174.)
    var x:=576.+dx
    _ribbon(576,40,437,46,.63)
    _line(407,40,745,40,Color(BRASS,.69))
    for i in range(-8,9):_line(576+i*20,35,576+i*20,43 if i%2 else 46,BRASS,1.)
    _diamond(x,40,11,COAL)
    _diamond(x,40,9,HONEY)
    _diamond(x,40,5,Color("185168"))
    _text(str(roundi(v.length()))+" м",x,67,17,PALE,true,FACE,4)

func _fighting():
    var b=g.combat
    if b.circles.size()>0:
        var floor_trap=b.circles[0]
        if floor_trap.at.distance_to(g.pos)<2.48:
            draw_texture_rect(HURT,ALL,false,Color(1.,.85,.471,.32+.14*cos(4.*t)))
            draw_arc(MID,42.,-PI*.5,TAU*floor_trap.time/1.47-PI*.5,36,BLOOD,3.)
    if b.harm>0. or g.hp<g.max_hp()*.24:
        draw_texture_rect(HURT,ALL,false,Color(1.,1.,1.,maxf(b.harm*1.62,.22+.13*sin(t*4.))))
        if b.harm>.06:draw_arc(MID,127.,b.direction-PI*.61,b.direction-PI*.39,13,Color(BLOOD,b.harm*1.5),5.)
    if b.healing>.0:draw_texture_rect(HALO,ALL,false,Color(.27,.96,.67,b.healing*.39))
    if b.boss:
        _ribbon(576,42,593,82,.83)
        _big("Рогатый заступник" if g.land.frontier else "Олений король",576,28,32,HONEY)
        _bar(366,55,420,10,b.boss.hp/b.boss.max,Color("861d2a"),BLOOD)
        for x in [360,792]:_diamond(x,60,6,GOLD)
    elif b.target:
        var a:Dictionary=b.target
        var p:Vector3=a.node.position+Vector3.UP*(a.high+.056)
        var q:Vector2=g.ink_position(p)
        q.y=clampf(q.y-43.,78.,422.)
        _text("Рогатый заступник" if a.k=="lord" and g.land.frontier else b.NAMES[a.k],q.x,q.y,18,PALE,true,FACE,5)
        _bar(q.x-54,q.y+16,108,6,a.hp/a.max,Color("ae2d38"),BLOOD)
    elif g.names.last:
        var a:Dictionary=g.names.last
        if a.zone==g.land.zone and a.node.visible and not g.land.camera.is_position_behind(a.node.global_position):
            var q:Vector2=g.ink_position(a.node.position+Vector3.UP*a.high)
            q.y=clampf(q.y-29.,87.,407.)
            _text(g.names.short_name(a.id),q.x,q.y,18,HONEY,true,FACE,4)
            _bar(q.x-54,q.y+16,108,6,a.hp/a.max_hp,Color("964344"),BLOOD)
    var danger:Dictionary=b.warning()
    var wave_soon:=false
    for ring in b.waves:
        var lag:float=g.pos.distance_to(ring.at)-ring.radius
        if not ring.passed and lag<3.9 and lag>-.24:wave_soon=true
    if danger or wave_soon:
        var label:String="Прыжок!" if wave_soon else b.choir.BEAT[danger.pattern][2]
        var c:Color=HONEY if wave_soon or danger.pattern in ["dive","rush","peal"] else Color("ffb6a1")
        _ribbon(576,414,483,55,.84)
        _text(label,576,411,18,c,true,FACE,3,413.)
        if not wave_soon:
            var fill:float=clampf(1.-danger.charge/danger.prep,0.,1.)
            _line(478,429,674,429,TAUPE,2.)
            _line(478,429,478.+fill*196.,429,c,3.)
    var col:Color=PALE if not b.target else Color("ffb165")
    _diamond(576,324,4.,Color("131021b8"))
    _rect(574,322,4,4,col)
    if b.target or b.hit_flash>.01:
        for s in [-1,1]:
            for e in [-1,1]:
                _line(576+s*7,324+e*7,576+s*(11+b.hit_flash*22.),324+e*(11+b.hit_flash*22.),PALE if b.hit_flash>0. else GOLD,2.)

func prompt_box()->Rect2:
    if not g.prompt:return Rect2()
    var w:=minf(516.,_width(g.houses.prompt_text(g.prompt),22)+113.)
    return Rect2(576.-w*.5,453.,w,70.)

func _game():
    if g.photo:return
    if g.sail.rowing:g.sail.Print.afloat(g.sail,self);return
    if g.scout.flying:
        if g.mode=="play":
            _compass()
            var hint:="Высота: стрелки" if g.pad.enabled else "Пробел / Ctrl   ·   Shift   ·   F3"
            _rect(333,588,486,40,Color("100e19dc"))
            _text("ПОЛЁТ   %d м    ·    %s"%[roundi(g.feet-g.scout._bed()),hint],576,608,18,CYAN,true,FACE,0.,466.)
        return
    _hands()
    _fighting()
    _gauges()
    if g.mode!="play":return
    _compass()
    _instinct()
    _reward_note()
    if g.place_time>.04 and not g.combat.boss:
        var k:=minf(1.,minf(g.place_time*1.58,(4.22-g.place_time)*2.2))
        var y:=77.-9.*(1.-k)
        _ribbon(576,y,621,112,k*.52)
        _text(g.place_label,576,y-28,16,Color(HONEY,k),true,FACE,4,531)
        _text(g.place_name,576,y+9,46,Color(PALE,k),true,BOOK,5,569)
        _line(475,y+40,677,y+40,Color(BRASS,k),1.)
        _diamond(576,y+40,4,Color(GOLD,k))
    if g.echoes.near_bridge() and not g.prompt:
        _ribbon(576,490,487,53)
        var hint:="Вызовите порыв  ·  ветер внизу" if g.pad.enabled else "R   Вызвать ветер на мосту"
        if g.combat.wave_cd>0.:hint="Следующий порыв через %d с"%ceili(g.combat.wave_cd)
        elif g.mana<31.:hint="Для порыва нужно 31 ед. света"
        _text(hint,576,490,19,HONEY,true)
    if g.prompt:
        var label:String=g.houses.prompt_text(g.prompt)
        var w:=prompt_box().size.x
        _ribbon(576,488,w+74,66,.91)
        _rect(576.-w*.5+23,472,34,32,Color("342233"))
        draw_rect(Rect2(576.-w*.5+23,472,34,32),Color("d79e5b"),false,1.6)
        if g.pad.enabled:g.pad.emblem(self,"act",Vector2(576.-w*.5+40,488),HONEY,.63)
        else:_text("E",576.-w*.5+40,488,22,HONEY,true,FACE,2)
        _text(label,576.-w*.5+73,488,22,PAPER,false,FACE,2,w-80)
    if g.tip_timer>.05 and not g.life.hand:
        var tip:String=g.TIPS[clampi(int((16.7-g.tip_timer)/5.56),0,2)]
        if g.pointer_free and g.tip_timer>11.1:tip="WASD   идти      ·      Стрелки или зажатое колесо мыши   обзор"
        if g.pad.enabled:tip=g.pad.HINTS[clampi(int((16.7-g.tip_timer)/5.56),0,2)]
        if g.land.frontier and g.tip_timer<5.56:
            tip='Лодка и рейсы — у ближнего конца моста. Ищите парус на карте.'
        _ribbon(576,600,_width(tip,18)+152.,50,.79)
        _text(tip,576,599,18,PAPER,true,FACE,4,497 if g.pad.enabled else 731)

func _instinct():
    var alert:float=g.watch.glimpse
    var seek:bool=g.watch.wary
    for enemy in g.combat.units:
        if enemy.alive and enemy.area==g.land.zone and enemy.p.distance_to(g.pos)<17.9:
            if not enemy.angry:alert=maxf(alert,enemy.notice)
            if enemy.seek>0.:seek=true
    if alert>.04 or seek or g.watch.hunting:
        var hot:bool=g.watch.hunting or alert>.87
        var c:=BLOOD if hot else GOLD
        var y:=166. if g.place_time>.01 or g.combat.boss else (116. if g.has_mark else 69.)
        _ribbon(576,y,318.,59.,.76)
        var title:="П О Г О Н Я" if g.watch.hunting else ("ВАС ЗАМЕТИЛИ" if alert>.27 else "ПРИСЛУШИВАЮТСЯ")
        _text(title,576,y-4,16,c,true,FACE,3)
        _bar(488.,y+10,176,5,maxf(.03,alert),TAUPE,c)
    if g.low or g.watch.heat>0 or g.life.hand or g.life.wet_time>0. or g.life.oil_time>0. or alert>.02:
        var x:=157. if g.pad.enabled else 54.
        var y:=111. if g.pad.enabled else 129.
        _ribbon(x+67,y,237.,54.,.73)
        var light:float=g.life.exposure
        var c:=HONEY if light>.61 else (CYAN if light<.32 else PAPER)
        var k:=1.+floorf(light*8.)
        for side in [-1,1]:
            _line(x-17,y,x-6,y+k*side,c,2.)
            _line(x-6,y+k*side,x+6,y+k*side,c,2.)
            _line(x+6,y+k*side,x+17,y,c,2.)
        _diamond(x,y,k*.68,c)
        for j in range(7):
            var size:=4.+minf(j,6-j)*4.
            _rect(x+28+j*5.,y-size*.5,3,size,GOLD if g.life.noise>.105+j*.13 else TAUPE)
        var state:="КРАДУСЬ" if g.low else ("СВЕТ" if g.lamp else "ШАГ")
        if g.life.wet_time>.0:state="ВОДА"
        if g.life.oil_time>.0:state="МАСЛО";c=BLOOD
        if g.swimming:state="ПЛЫВУ";c=CYAN
        if g.watch.heat>0:state="РОЗЫСК %d с"%ceili(g.watch.expires);c=BLOOD
        _text(state,x+76,y,15,c,false,FACE,3)
    if g.life.hand:
        var cargo:String={"water":"Вода","oil":"Масло","cedar":"Ящик"}[g.life.hand.k]
        if g.lamp:cargo+="  +  огонь"
        var x:=576. if g.pad.enabled else 220.
        var y:=601. if g.pad.enabled else 592.
        _ribbon(x,y,360.,47.,.86)
        if not g.pad.enabled:cargo+="   ·   G  положить    T  бросить"
        _text(cargo,x,y,16,HONEY,true,FACE,3,350)
    if g.low and g.life.hand.is_empty() and not g.pad.enabled and not g.tip_timer>0.:
        _ribbon(576,602,375.,44.,.73)
        _text("T  бросить камешек    ·    B  встать",576,602,17,PAPER,true,FACE,2)

func _ways():
    _big("Уловки путника" if g.land.frontier else "Уловки Вейры",576,96,47)
    _rule(365,136,422)
    var rows:=[
        ["low","Ctrl  /  B","Красться","В темноте закройте фонарь. Глаз показывает освещённость, штрихи рядом — шум."],
        ["throw","T","Отвлечь","Пустая рука бросает камешек. Звук заставит стража отвернуться. Со спины можно снять отмычки."],
        ["carry","G","Переносить","Смотрите на предмет. Возьмите или поставьте его. Ящик удержит чашу весов."],
        ["jump","Пробел","Прыжок и плавание","Пробел или V — прыгнуть на ящик или через изгородь. В глубокой воде — гребок."],
        ["act","E","Действовать","Посмотрите на пламя, чтобы погасить его. Вновь зажечь сухой фитиль поможет фонарь."],
        ["throw","T","Разбить кувшин","Масло горит от искры. Вода гасит огонь и поднимает пар. В пару вас не видят."]]
    if g.land.frontier:
        rows[1][3]="Бросьте камешек пустой рукой. Стражник обернётся на стук. Со спины можно обчистить карман."
        rows[2][3]="Поставьте или поднимите кувшин. Жители продают воду и масло. Кувшин из рук можно убрать в сумку."
        rows[4][3]="Поговорите с жителями. Ищите входы в залы и огни преданий. В дневнике можно узнать направление."
    for i in range(rows.size()):
        var row:Array=rows[i]
        var x:=110.+470.*(i%2)
        var y:=172.+104.*(i/2)
        if g.pad.enabled:g.pad.emblem(self,row[0],Vector2(x+46,y+3),GOLD,.72)
        else:_text(row[1],x+46,y,19,GOLD,true,FACE,0,97.)
        _text(row[2],x+111,y,21,CYAN)
        _prose(row[3],x+14,y+33,425.,17,PAPER,false,1.17)
    _rule(156,478,840,TAUPE)
    _text("Посох и огонь ранят жителей. Один настой заживляет рану. Погибшие не вернутся.",576,498,17,HONEY,true,FACE,1,871)
    _text("Карта  ·  Костёр за 3 искры     —     место отдыха и возвращения" if g.land.frontier else "Дневник  ·  Поручения     —     путь в архив и разговор с королём без боя",576,522,17,MUTED,true)
    _button("how","Управление",365,568,242,42,2,20)
    _button("back","Назад",781,568,242,42,2,20)

func _pause():
    draw_rect(ALL,Color("0405108e"))
    _frame(Rect2(326,57,500,534))
    draw_texture_rect(CREST,Rect2(537,76,78,73),false)
    _big(g.book.headline if g.land.frontier else "Привал",576,181,46,HONEY,true,435.)
    _rule(402,216,348)
    _button("resume","Вернуться в путь",576,257,315,47,0,24)
    var safe:bool=g.combat.danger<=0. and not g.watch.hunting and g.landed and not g.life.thrown
    if g.scout.flying:_button("debug","Полёт · Debug menu",576,304,322,46)
    else:_button("save" if safe else "","Сохранить" if safe else "Сохранение недоступно",576,304,315,46)
    _button("map","Карта",483,350,177,46)
    _button("journal","Дневник",669,350,177,46)
    _button("bag","Сумка и навыки" if g.pad.enabled else "Сумка и навыки   ·   I",576,396,335,46)
    _button("help","Управление",576,442,315,46)
    _button("settings","Настройки",576,488,315,46)
    if g.land.frontier and not g.scout.flying:
        _button("w:list","Миры",477,532,166,43,2,20)
        _button("title","Главное меню",671,532,187,43,2,19)
    else:_button("title","Главное меню",576,534,315,46)
    _text("Сейчас    %02d:%02d     ·     Скитание    %d мин"%[int(g.land.time_of_day),int(g.land.time_of_day*60.)%60,int(g.elapsed/60.)],574,568,15,MUTED,true)

func _confirm():
    draw_rect(ALL,Color("050411a9"))
    _frame(Rect2(285,142,582,361))
    _big("Новый путь",576,210,50)
    _rule(390,250,372)
    _prose("Новый путь заменит текущее сохранение.\nНачать заново?",576,289,484,22,PAPER,true)
    _button("back","Остаться",576,384,318,46)
    _button("reset","Начать заново",576,438,318,46)

func _settings():
    draw_rect(ALL,Color("040510a3"))
    _frame(Rect2(219,39,714,570))
    _big("Настройки",576,96,50)
    _rule(319,132,514)
    var knobs:=[
        ["sens","Чувствительность",(g.sensitivity-.0009)/.0051,str(roundi(g.sensitivity/.0026*100.))+" %"],
        ["fov","Угол обзора",(g.field_of_view-51.)/33.,str(roundi(g.field_of_view))+"°"],
        ["bob","Качание при ходьбе",g.head_motion,str(roundi(g.head_motion*100.))+" %"],
        ["gain","Общий звук",g.sound.gain,str(roundi(g.sound.gain*100.))+" %"],
        ["effects","Звуки и окружение",g.sound.fx_level,str(roundi(g.sound.fx_level*100.))+" %"],
        ["music","Музыка",g.sound.music_level,str(roundi(g.sound.music_level*100.))+" %"]]
    for j in range(knobs.size()):
        var row:Array=knobs[j]
        var y:=163.+j*47.
        _text(row[1],267,y,22,PAPER)
        _button("set:"+row[0]+":-1","−",542,y,57,43,2,22)
        _bar(583,y-4,154,9,clampf(row[2],.001,1.),Color("94663d"),HONEY)
        _text(row[3],793,y,19,GOLD,true,FACE,0,79)
        _button("set:"+row[0]+":1","+",865,y,57,43,2,24)
    _rule(285,433,582)
    _button("storymode","Урон: мягкий" if g.gentle else "Урон: обычный",417,476,270,44,2,19)
    _button("pixels","Режим: быстрый" if g.swift else ("Пиксель: крупный" if g.coarse else "Пиксель: мелкий"),735,476,285,44,2,19)
    if not g.pointer_free:_button("full","Полный экран · F11",373,552,204,48,2,17)
    var x:=421. if g.pointer_free else 600.
    var w:=278. if g.pointer_free else 224.
    _button("debug","Debug menu" if g.pad.enabled else "Debug menu · F3",x,552,w,48,2,20)
    _diamond(x-w*.5+10.,552,3.,CYAN)
    _button("back","Готово",735 if g.pointer_free else 811,552,228 if g.pointer_free else 172,46,0,22)

func _help():
    draw_rect(ALL,Color("03031299"))
    _frame(Rect2(73,41,1006,566))
    if tricks:
        _ways()
        return
    _big("Управление",576,98,51)
    _rule(361,137,430)
    var controls:=[[["WASD","Идти"],["Мышь","Осмотреться"],["Shift","Бежать"],["E","Действие и разговор"],["F","Поднять фонарь"],["M   /   J","Карта и дневник"],["Пробел / V","Прыжок или гребок в воде"],["Esc   /   P","Привал, назад"]],[["ЛКМ  /  Z","Выпустить свет посоха"],["ПКМ  /  X","Держать оберег"],["Alt  /  1","Рывок в сторону движения"],["R","Порыв: оглушить врагов"],["Q","Выпить настой"],["C","Убрать метку / найти путь"],["F5","Быстрое сохранение"],["I  /  Tab","Сумка, одежда и навыки"]]]
    if g.pointer_free:controls[0][1]=["Колесо","Зажать и двигать для обзора"]
    if g.pad.enabled:
        controls=[[["Слева","Ведите пальцем, чтобы идти"],["Дальше","За кольцом начинается бег"],["Справа","Ведите пальцем для обзора"],["act","Действие или разговор"],["lamp","Поднять или убрать фонарь"],["map","Открыть карту"],["book","Заглянуть в дневник"],["menu","Привал и сохранение"]],[["cast","Удерживать: посох и прицел"],["block","Удерживать: оберег"],["dodge","Рывок в сторону движения"],["gust","Порыв: оглушить врагов"],["drink","Выпить настой"],["photo","Скрыть руки и интерфейс"],["jump","Прыжок или гребок в воде"],["bag","Сумка, одежда и навыки"]]]
    for col in range(controls.size()):
        for i in range(controls[col].size()):
            var row=controls[col][i]
            var x:=120+col*477
            var y:=174+i*38
            if g.pad.enabled and g.pad.BUTTONS.has(row[0]):g.pad.emblem(self,row[0],Vector2(x+59,y),GOLD,.72)
            else:_text(row[0],x+59,y,19,GOLD,true,FACE,0,124)
            _text(row[1],x+141,y,19,PAPER,false,FACE,0,306)
    _line(573,164,573,459,Color("584638"))
    _line(167,475,985,475,TAUPE)
    var latch:="Коснитесь названия двери" if g.pad.enabled else "Нажмите E у двери"
    _text(latch+" и шагните в проём. Это можно сделать и во время погони.",576,503,18,CYAN,true,FACE,0,885)
    var note:="Вне боя у святынь можно пополнить флягу, усилить посох и открыть переходы."
    if g.sail.rowing:note="Стик: грести и поворачивать. Ладонь: причалить." if g.pad.enabled else "W / S — грести. A / D — руль. Shift — быстрее. E — выйти из лодки."
    elif g.land.frontier:note="Карта   ·   Костёр — привал за 3 искры. Для смены мира нажмите Привал → Миры." if g.pad.enabled else "K — привал за 3 искры.   C — путь к началу.   Esc → Миры — сменить мир."
    _text(note,576,530,18,MUTED,true)
    _button("tricks","Уловки путника" if g.land.frontier else "Уловки Вейры",364,565,237,43,2,20)
    _button("back","Назад",782,565,237,43,2,20)

func _pin_position(v:Vector2) -> Vector2:return MAP.position+MAP.size*(v/(2.*g.land.HALF)+Vector2.ONE*.5)
func _map():
    if g.land.frontier:g.atlas.desk.draw_map(self);return
    draw_rect(ALL,Color("05041399"))
    _frame(Rect2(31,27,1090,594))
    draw_texture_rect(CHART,MAP,false)
    draw_rect(MAP.grow(2),BRASS,false,1.6)
    var map_labels={"dawn":["Златолесье",-9.,-18.],"mill":["Мельница",-9.,19.],"lake":["Синяя чаша",-76.,-11.],"ruin":["Обитель",3.,-22.],"crypt":["Склеп",9.,-23.],"home":["Поместье",-5.,-12.],"king":["Иглы Затмения",4.,-23.],"spire":["Маяк",10.,-22.],"road":["Мост ангелов",5.,19.],"grove":["Судный сад",6.,23.],"blue":["Провал",-23.,8.],
        "harbor":["Порт Соли",-2.,-17.],"ruins":["Тихий хор",-17.,-17.],"stars":["Палата звёзд",0.,-21.],
        "scarlet":["Роща обетов",0.,-16.],"kilns":["Литейная",9.,-22.],"steam":["Ключи",0.,16.],
        "fair":["Торг",-2.,16.],"glass":["Сады",1.,14.]}
    var here:Vector2=g.pos if g.land.zone==0 else g.entity_by_id[g.ENTRIES[g.land.zone]].xy
    var u:=859.
    _big("Земли Вейры",u,85,50)
    _text("МЕСТНОЕ ВРЕМЯ     %02d:%02d"%[int(g.land.time_of_day),int(g.land.time_of_day*60.)%60],u,128,17,BRASS,true)
    _rule(668,156,383)
    _text("Текущая цель",u,186,20,GOLD,true)
    _prose(g.story.objective(),u,212,422.,20,PALE,true,1.15)
    if g.scout.warp:_button("warp_off","Перенос включён  ·  выключить",u,273,360,40,2,18)
    elif g.has_mark:
        _button("remove","Снять метку",u,273,286,40,2,17)
    else:_text("Парус — причал. Нажмите на карту, чтобы отметить путь.",u,273,18,MUTED,true,FACE,0,450.)
    _rule(668,307,383)
    _text("Святилища",u,328,22,CYAN,true)
    var resting:=0
    for j in range(8):
        var k:String=["start","east","west","ring","thorns","keep","saltfire","firelight"][j]
        var e:Dictionary=g.entity_by_id[k]
        var open:bool=g.flags.has("rest_"+k)
        var avail:bool=open and not g.scout.flying and g.land.zone==0 and g.combat.danger<=.0 and not g.watch.hunting
        if g.scout.warp and (open or g.scout.reveal):avail=true
        if open or g.scout.reveal:
            resting+=1
            var q:=_pin_position(e.xy)
            _diamond(q.x,q.y,7,COAL)
            _star(q.x,q.y,5.3,CYAN if open else GOLD)
        _button("fast:"+k if avail and not g.sail.rowing else "",e.name if open or g.scout.reveal else "Не зажжено",u-114+228*(j%2),360+(j/2)*42,215,37,2,17)
    if g.sail.rowing:_text("Сначала сойдите на берег",u,523,18,CYAN,true)
    elif g.scout.warp:_text("Для переноса нажмите на точку карты",u,523,18,CYAN,true)
    elif g.scout.flying:_text("Для перехода включите перенос или приземлитесь",u,523,17,MUTED,true,FACE,0,445)
    elif g.scout.reveal:_text("Золотые святилища пока не зажжены",u,523,17,MUTED,true)
    elif g.land.zone>0 or g.combat.danger>0. or g.watch.hunting:_text("Переход возможен в долине вне боя",u,523,17,MUTED,true)
    else:_text("Выберите зажжённое святилище для перехода",u,523,17,MUTED,true,FACE,0,445)
    _button("journal","Дневник  ·  J",u-115,566,189,44,0,19)
    _button("resume","Закрыть  ·  M",u+112,566,189,44,0,19)
    if g.scout.reveal or g.flags.has("chain"):
        for wick in g.land.signals:
            var pos:=_pin_position(wick.xy)
            var seen:=_hot(Rect2(pos-Vector2(8,8),Vector2(16,16)),"track:"+wick.id)
            _diamond(pos.x,pos.y,6.,COAL)
            _diamond(pos.x,pos.y,4.8,HONEY if wick.lit else PAPER,wick.lit)
            if seen:_diamond(pos.x,pos.y,9.,HONEY,false)
    for mark in g.land.data.pins:
        if mark.id=="blue" and not g.scout.reveal and not (g.flags.has("seen_blue") or g.flags.has("met_savva") or g.flags.has("ship")):continue
        var found:bool=g.scout.reveal or g.flags.has("seen_"+mark.id)
        var rec:Array=map_labels[mark.id]
        var pt:=_pin_position(Vector2(mark.x,mark.z))
        var x:float=round(pt.x+rec[1])
        var y:float=round(pt.y+rec[2])
        var w:=_width(rec[0],16)+13
        var box:=Rect2(x-w*.5,y-10,w,20)
        var act:=_hot(box.expand(pt).grow(3.),"track:"+mark.id)
        var fixed:bool=g.has_mark and g.tracking==mark.id
        if act or fixed:draw_rect(box.grow(1.),Color("6d2928"))
        else:draw_rect(box,Color("291d20d0") if found else Color("3a211998"))
        _text(rec[0],x,y,16,HONEY if found or act else PAPER,true,FACE,2)
        _diamond(pt.x,pt.y,6.1,Color("3b161a"))
        _diamond(pt.x,pt.y,4.4,HONEY if found else Color("ad6442"))
        if act:draw_arc(pt,10.8,0.,TAU,24,HONEY,1.5)
    for port in g.sail.piers:
        var pt:=_pin_position(port.at)
        var active:=_hot(Rect2(pt-Vector2(14,13),Vector2(28,26)),'s:port:'+port.id) if not g.land.zone else false
        draw_circle(pt,12.,BRASS if active else Color('0c1527'))
        g.sail.Print.flag(self,pt,.478)
    if g.sail.loan and not g.sail.rowing:
        var pt:=_pin_position(g.sail.waterline())
        draw_circle(pt,5.,COAL);_diamond(pt.x,pt.y,3.,CYAN)
    if g.has_mark:
        var p:=_pin_position(g.waypoint)
        _diamond(p.x,p.y,11.,PALE,false)
        _star(p.x,p.y,7.,GOLD)
    var hero:=_pin_position(here)
    var facing:Vector2=g.forward()
    var right:=facing.orthogonal()
    for w in [15.,11.]:
        draw_colored_polygon(PackedVector2Array([hero+facing*w,hero-facing*w*.79+right*w*.79,hero-facing*w*.46,hero-facing*w*.79-right*w*.79]),COAL if w>12. else Color("7efdf2"))
    _text("С",90,70,19,COAL,true)
    _rect(81,561,180,31,Color('0c1527e0'))
    g.sail.Print.flag(self,Vector2(101,577),.471)
    _text("Причал и рейсы",122,577,16,CYAN)

func _journal():
    if g.land.frontier:g.atlas.desk.journal(self);return
    draw_rect(ALL,Color("05041399"))
    _frame(Rect2(57,37,1038,574))
    _big("Дневник",193,96,48)
    _text("Искры   %d     ·     Посох   %d / 4     ·     Голоса   %d / 3"%[g.ash,g.power,g.story.voices()],765,94,21,GOLD,true,FACE,0,560.)
    _rule(105,135,942)
    var tabs:=[["journal_pages","Задачи",0],["v:contracts","Поручения",2],["threads","Истории",3],["journal_notes","Записи",1],["map","Карта  ·  M",-1],["resume","Закрыть  ·  J",-1]]
    for i in range(6):
        var entry:Array=tabs[i]
        _button(entry[0],entry[1],169.+i*163.,566,155.,44,2 if g.journal_tab==entry[2] else 0,19)
    if g.journal_tab!=1:
        var tasks:Array=g.story.tasks() if g.journal_tab==0 else (g.echoes.threads() if g.journal_tab==3 else g.pact.contracts())
        var idx:=0
        for a in tasks:
            var x:float=95+(idx%2)*493
            var y:float=157+(idx/2)*121
            var rect:=Rect2(x,y,470,115)
            var over:=_hot(rect,"track:"+a[2])
            draw_rect(rect,Color("47312676") if over else Color("29263573"))
            if over:draw_rect(rect,BRASS,false,1.3)
            _diamond(x+20,y+23,6.85,CYAN if a[3] else GOLD,a[3])
            _text(a[0],x+39,y+21,21,CYAN if a[3] else GOLD)
            _prose(a[1],x+17,y+49,435.,17,MUTED if a[3] else PAPER,false,1.16)
            idx+=1
        if tasks.size()<5:
            _rule(152,423,848,TAUPE)
            var chests:=0
            var fallen:=0
            for k in g.entities:
                if k.k=="chest" and g.flags.has(k.id):chests+=1
            for a in g.combat.units:
                if g.flags.has(a.id):fallen+=1
            for entry in [["cache",241,"Ларцы",str(chests)+" / "+str(g.houses.chests.size())],["voice",550,"Упокоено",str(fallen)],["vial",859,"Здоровье",str(ceili(g.hp))+" / "+str(int(g.max_hp()))]]:
                _stamp(entry[0],entry[1]-64,497,38)
                _text(entry[2],entry[1]-17,463,18,MUTED)
                _text(entry[3],entry[1]-17,488,21,PAPER)
        _text("Нажмите на главу, чтобы отметить место на карте",576,533,15,MUTED,true)
    else:
        var entries:Array=g.story.archives()
        var count:=maxi(1,ceili(entries.size()/10.))
        var page:int=clampi(g.note_page,0,count-1)
        for n in range(10):
            var ix:=n+page*10
            if ix>=entries.size():break
            var key:String=entries[ix]
            var x:=353.+449.*(n%2)
            var y:=186.+59.*(n/2)
            _button("read:"+key,g.story.record_title(key),x,y,403,49,2,20)
            _stamp("page",x-171,y+12,24.)
        if count>1:
            _button("prev_page","Назад",389,495,182,42,2,18)
            _text("%d  /  %d"%[page+1,count],576,495,21,GOLD,true)
            _button("next_page","Дальше",763,495,182,42,2,18)
        if not entries:
            _stamp("page",576,320,68.)
            _prose("Здесь появятся письма, надписи и находки из домов.\nБумага над столом отливает золотом.",576,375,622.,22,MUTED,true)

func _dialogue():
    var story=g.story
    var portrait:String=story.portrait
    draw_rect(ALL,Color("08071166"))
    if portrait=="citizen" and g.pact.speaker:
        var a:Dictionary=g.pact.speaker
        var rise:=50. if story.actions.size()>=5 else (28. if story.actions.size()==4 else .0)
        _frame(Rect2(65,187-rise,1022,427+rise))
        _glow(211,423,367,Color(.92,.63,.26,.107))
        _likeness(a.get("model",a.id),232.-rise*.56)
        _line(335,225,335,584,TAUPE)
        _big(story.heading,374,239-rise,43,HONEY,false,650.)
        _prose(story.body,375,291-rise,661.,20,PAPER,false,1.23)
        var n:int=story.actions.size()
        for i in range(n):
            var row:Array=story.actions[i]
            _button(row[0],row[1],697,573-(n-1-i)*45,556,42,0,20)
    elif portrait in ["roadkeeper","miller","widow"]:
        var rise:=96. if story.actions.size()>=5 else (56. if story.actions.size()==4 else .0)
        _frame(Rect2(65,225-rise,1022,384+rise))
        _glow(211,418,388,Color(.92,.63,.26,.08))
        _likeness(portrait,242.-rise*.56)
        _line(336,265,336,577,TAUPE)
        _big(story.heading,374,276-rise,46,HONEY,false,590.)
        _prose(story.body,375,330-rise,661.,20,PAPER,false,1.213)
        var n:int=story.actions.size()
        for i in range(n):
            var row:Array=story.actions[i]
            _button(row[0],row[1],695,575-(n-1-i)*43,527,41,0,20)
    elif portrait=="note":
        _frame(Rect2(211,96,730,463))
        _stamp("page",576,174,48.)
        _big(story.heading,576,211,43,HONEY,true,635.)
        _rule(323,249,506)
        _prose(story.body,576,296,616.,21,PAPER,true,1.35)
        _button(story.actions[0][0],story.actions[0][1],576,507,337,46)
    elif g.land.frontier:
        var n:int=story.actions.size()
        var high:bool=n>3
        var top:=216. if high else 249.
        var first:=543.-(n-1)*47.
        var label:=21 if not high else 20
        while label>16 and _wrap(story.body,685.,label).size()*label*1.24>first-top-12.:label-=1
        _frame(Rect2(172,48,808,553))
        _stamp("angel" if portrait=="shrine" else ("page" if portrait=="relic" else "daybreak"),576,129 if high else 143,60 if high else 71)
        _big(story.heading,576,161 if high else 183,45,HONEY,true,704.)
        _rule(291,191 if high else 218,570)
        _prose(story.body,576,top,685.,label,PAPER,true,1.22)
        for i in range(n):
            var row:Array=story.actions[i]
            _button(row[0],row[1],576,first+i*47,557,45,0,21)
    else:
        var rise:=59. if story.actions.size()>=5 else .0
        _frame(Rect2(203,66-rise*.6,746,521+rise*.6))
        if portrait=="shrine":_stamp("angel",576,165,82)
        elif portrait=="relic":_stamp("page",576,159,57)
        else:_stamp("daybreak",576,162-rise,65)
        _big(story.heading,576,202-rise,48,HONEY,true,665.)
        _rule(333,243-rise,486)
        _prose(story.body,576,277-rise,646.,19 if story.actions.size()>=4 else 21,PAPER,true,1.22)
        var n:int=story.actions.size()
        for i in range(n):
            var row:Array=story.actions[i]
            _button(row[0],row[1],576,541-(n-1-i)*47,507,45,0,21)

func _fall():
    draw_rect(ALL,Color("0d0617d9"))
    draw_texture_rect(CREST,Rect2(518,88,116,109),false,Color("b04043"))
    _big("Свет погас",576,267,85,Color("eda483"))
    _rule(302,331,548)
    if g.land.frontier:_prose("Предания и вещи останутся с вами.\nВозвращайтесь к последнему привалу.",576,389,682.,22,PAPER,true)
    else:_prose("Собранные голоса и искры останутся с вами.\nВернитесь к свету последнего святилища.",576,389,682.,22,PAPER,true)
    _button("respawn","Вернуться к свету",576,494,374,56,1,28)

func _ending():
    draw_rect(ALL,Color("0a0815ed"))
    var dawn:bool=not g.flags.has("oath")
    draw_texture_rect(CREST,Rect2(513,55,126,118),false,CYAN if not dawn else PALE)
    _text("ПЕПЕЛЬНЫЙ ВЕТЕР     ·     ЭПИЛОГ",576,198,18,GOLD,true)
    _big("Имена на воде" if g.flags.has("rollcall") else ("Первое утро" if dawn else "Хранитель ночи"),576,269,74)
    _rule(281,323,590)
    var prose:="Над рекой вспыхивает полоска золота. На мосту остаётся только Рада. Ветер уносит с подоконника Мирены тонкую веточку ивы. Впервые за много лет завтра будет другим."
    if not dawn:prose="Створки снова смыкаются. В окна снова заглядывают те, кого здесь когда-то любили. Плата за эту встречу — ещё одна ночь. И ещё одна. К утру серебряная корона уже не кажется тяжёлой."
    if g.flags.has("accord"):prose+=" Король больше не зовёт на бой. Он поёт вместе с вами."
    if g.flags.has("testified"):prose+=" С западных причалов отвечают те, чьи имена прочла Энна."
    elif g.flags.has("sold"):prose+=" Только в порту по-прежнему молчат о пропавших."
    if g.flags.has("breakfast"):prose+=" Гонец сидит за материнским столом."
    elif g.flags.has("night_tea"):prose+=" У окна пекарни остывают три чашки чая."
    if g.names.stones:prose=g.names.epilogue()
    _prose(prose,576,352,824.,19,PAPER,true,1.21)
    _button("after","Остаться в долине",576,537,405,54,1,27)
    _button("title","Главное меню",576,594,349,44,0,19)

# All miniatures come from a shared 48 px atlas.
const SATCHEL=preload("res://art/satchel.png")
func _icon(id:int,x:float,y:float,side:float,tint:=Color.WHITE):
    var src:=Rect2((id%6)*48,(id/6)*48,48,48)
    draw_texture_rect_region(SATCHEL,Rect2(roundf(x-side*.5),roundf(y-side*.5),side,side),src,tint)

func _satchel():
    var bag=g.bag
    var level:int=bag.level()
    var points:int=bag.points()
    draw_rect(ALL,Color("040510c7"))
    _frame(Rect2(49,25,1054,598))
    _glow(119,93,245,Color(.71,.35,.18,.12))
    _icon(28,104,78,62.)
    _big("Дорожная сумка",148,77,42,HONEY,false,273.)
    var amount:float=1.
    var label:="Опыт   %d"%bag.xp
    if level<bag.LEVELS.size():
        var from_xp:int=bag.LEVELS[level-1]
        var span:int=bag.LEVELS[level]-from_xp
        amount=float(bag.xp-from_xp)/span
        label="Опыт   %d / %d"%[bag.xp-from_xp,span]
    _text("Ур. %d"%level,455,64,20,HONEY)
    _text(label,605,65,16,PAPER,true)
    _bar(456,87,220,9,amount,Color("b36f34"),GOLD)
    _icon(24,733,66,28.)
    _text("%d / %d"%[ceili(g.hp),g.max_hp()],754,66,16,PAPER)
    _icon(25,733,93,24.)
    _text("%d / %d"%[int(g.mana),g.max_mana()],754,93,16,CYAN)
    _icon(29,869,77,40.)
    _text(str(g.ash),893,77,21,GOLD)
    _button("back","Назад",1013,78,115,47,2,19)
    _rule(85,119,982)
    for j in range(3):
        var x:=243.+j*333.
        var tab:String=["Снаряжение","Припасы","Навыки"][j]
        if j==2 and points:tab+="   +%d"%points
        _button("bag:page:"+str(j),tab,x,153,305.,49.,0,23)
        if bag.page==j:
            _line(x-121,178,x+121,178,CYAN,2.)
            _diamond(x,178,6.,CYAN)
            _diamond(x,178,3.,COAL)
    if bag.page==2:_talents()
    else:_stacks()
    _rule(85,539,982,TAUPE)
    var hand:Dictionary=g.life.hand
    var hint:String=bag.message
    if hint=="" and bag.page==2:hint="Получайте опыт за открытия, поручения и победы. Мирно отпущенные духи тоже дают опыт."
    if hint=="" and bag.page==1:hint="Запасы можно найти в ларцах. Цветы собирайте на лугах."
    if hint=="" and bag.page==0:
        hint="Сила искры  %d     ·     Защита  %d%%     ·     Шум шага  %d%%     ·     Ходьба  %d%%"%[bag.attack(),roundi(bag.mitigation()*100.),roundi(bag.footfall()*100.),roundi(bag.pace()*100.)]
    if hand and hand.k in ["water","oil"]:
        _text(hint,421,577,17,CYAN if bag.message else MUTED,true,FACE,0,669.)
        _button("bag:stash","Убрать кувшин в сумку",936,577,266,47,2,17)
    else:_text(hint,576,577,18,CYAN if bag.message else MUTED,true,FACE,0,964.)

func _stacks():
    var bag=g.bag
    var gear:bool=bag.page==0
    for row in range(3):
        var y:=251.+row*110.
        var name_slot:String=bag.SLOT[row] if gear else ["Припасы","В дорогу","Особое"][row]
        _text(name_slot,89,y-12,20,HONEY,false,FACE,0,135.)
        var sub:String=["Здоровье и свет","Путь и уловки","По сюжету"][row]
        if g.land.frontier and row==2:sub="Открытия"
        if gear:sub=bag.ITEMS[bag.slots[row]][0] if bag.slots[row]>=0 else "Пусто"
        _text(sub,89,y+15,15,CYAN if gear else MUTED,false,FACE,0,131.)
        if row<2:_line(89,y+54,212,y+54,Color("463244"))
        for col in range(4):
            var id:int=row*4+col+12*bag.page
            var x:=277.+col*104.
            var rect:=Rect2(x-46.,y-46.,92,92)
            var hover_now:=_hot(rect,"bag:look:"+str(id))
            var chosen:bool=id==bag.item
            var equipped:bool=gear and bag.worn(id)
            var n:int=bag.quantity(id)
            var rim:Color=GOLD if hover_now or chosen else (Color("589188") if equipped else Color("594438"))
            draw_rect(rect,Color("352128") if chosen else (Color("132126") if equipped else Color("100e19")))
            draw_rect(rect,rim,false,2. if chosen or hover_now else 1.)
            draw_rect(rect.grow(-5.),Color(rim,.32),false,1.)
            if n>0:_glow(x,y,112,Color(rim,.138))
            if chosen:
                for end in [-46.,46.]:_diamond(x+end,y,5.,HONEY)
            _icon(id,x,y,72,Color.WHITE if n>0 else Color(.51,.49,.62,.66))
            if equipped:
                _diamond(x-34,y-33,9.,COAL)
                _diamond(x-34,y-33,6.,CYAN)
                _diamond(x-34,y-33,3.,Color("215564"))
            if n<1 and gear:_icon(27,x+28,y+27,32.)
            if not gear and (id<=20 or n>0):
                var text:=str(n)+(" / %d"%g.capacity() if id==12 else "")
                _text(text,x+(15 if id==12 else 29),y+30,18,HONEY if n>0 else MUTED,true,FACE,5)
    _line(657,206,657,513,TAUPE)
    var id:int=bag.item
    var have:bool=bag.quantity(id)>0
    var worn:bool=gear and bag.worn(id)
    var info:Array=bag.ROAD_ITEMS[id-20] if id>=20 and g.land.frontier else bag.ITEMS[id]
    var cx:=866.
    _glow(cx,248,253,Color(.34,.75,.71,.15) if have else Color(.64,.32,.25,.18))
    _icon(id,cx,247,96.)
    _big(info[0],cx,318,35,HONEY,true,378.)
    var yy:=_prose(bag.details(),cx,359.,370.,18,PAPER,true,1.17)
    if gear and not have:
        _prose("Исследуйте ларцы и предания разных земель." if g.land.frontier else "Где найти: "+info[2],cx,maxf(446.,yy+13.),354.,16,MUTED,true,1.18)
    elif gear:
        var old:int=bag.slots[id/4]
        var note:String="Сейчас надето" if worn else ("Сменит: "+bag.ITEMS[old][0] if old>=0 else "Место свободно")
        _text(note,cx,445,17,CYAN,true,FACE,0,363.)
        _button("bag:use","Снять" if worn else "Надеть",cx,492,292,50,2,22)
    elif g.land.frontier and id>=20:
        _button("journal" if id==22 else "map","Читать дневник" if id==22 else "Открыть атлас",cx,490,301,48,2,20)
    elif id>=20:_text("При себе" if have else "Нет в сумке",cx,472,20,CYAN if have else MUTED,true)
    elif have:_button("bag:use",info[2],cx,489,310,52,2,21)
    else:_text("Запас иссяк",cx,474,20,MUTED,true)

func _talents():
    var bag=g.bag
    var left:int=bag.points()
    _text("Свободные очки навыков: %d"%left,576,211,20,CYAN if left else MUTED,true)
    for i in range(3):
        var x:=243.+i*333.
        var rank:int=bag.ranks[i]
        var color:Color=[BLOOD,CYAN,Color("aed881")][i]
        _glow(x,277,211,Color(color,.193))
        _icon(24+i,x,275,86.)
        _big(bag.RANKS[i],x,337,36,PALE)
        for j in range(4):
            var px:=x+(j-1.5)*38.
            _diamond(px,377,11,BRASS,false)
            _diamond(px,377,7,color if j<rank else COAL)
            if j<rank:_star(px,377,5,PALE)
        _prose(bag.ATTR[i],x,408,298.,17,PAPER,true,1.16)
        var label:="Развить   ·   1 очко" if rank<4 else "Постигнуто"
        var command_id:="bag:skill:"+str(i) if rank<4 and left>0 else ""
        _button(command_id,label,x,491,254.,48.,2,19)
        if i<2:_line(x+166,247,x+166,507,TAUPE)

func _reward_note():
    if g.bag.banner_time<=0.:return
    # Keep the reward clear of long place names and the touch shortcuts.
    var label:String=g.bag.banner
    var w:=clampf(_width(label,17)+86.,179.,391.)
    var x:=1131.-w*.5
    var y:=118. if g.pad.enabled else 103.
    if g.place_time>.04:y=163.
    _ribbon(x,y,w,53,.8)
    _text(label,x,y,17,HONEY,true,FACE,3,w-48.)

func _draw():
    if not g or not g.initialized:return
    hits.clear()
    t=floorf(g.real_time*8.)*.125
    if g.mode=="debug":g.lab.draw(self);return
    if g.mode=='tickets':g.sail.Print.book(g.sail,self);return
    if g.mode=='crossing':g.sail.Print.at_sea(g.sail,self);return
    if g.started and g.mode not in ["epilogue","fallen","talk"]:_game()
    else:draw_texture_rect(SHADOW,ALL,false)
    match g.mode:
        "title":_title()
        "worlds","genesis","shelve","depart","passage":g.book.draw(self)
        "pause":_pause()
        "help":_help()
        "settings":_settings()
        "confirm":_confirm()
        "map":_map()
        "journal":_journal()
        "bag":_satchel()
        "talk":_dialogue()
        "fallen":_fall()
        "epilogue":_ending()
    if g.toast_time>0. and g.mode in ["play","title","map"] and not g.photo:
        var y:=548. if g.mode=="play" else 605.
        _ribbon(576,y,minf(857.,_width(g.toast_text,20)+153),52,.88)
        _text(g.toast_text,576,y,20,HONEY,true,FACE,3,489 if g.pad.enabled else 778.)
    if g.pad.enabled and g.mode=="play" and not g.photo:g.pad.paint(self)
    if g.fade>0. and g.mode=="play":draw_rect(ALL,Color(.023,.014,.058,minf(g.fade*1.63,1.)))
