extends RefCounted
## Survey notebook. Cartography is sampled from the collision triangles,
## never from the static chart of Veyra. Only walked land and visited rooms
## are drawn in ink. Unknown story landscapes have bearings, not GPS pins.
const Chart=preload("res://code/strata.gd")
const Builder=preload("res://code/architect.gd")
const SKY:=[Color("476355"),Color("98683d"),Color("9caaba"),Color("3b6a66"),Color("ad6441"),Color("6c4658"),Color("b79a45"),Color("b77581"),Color("85a8ab"),Color("366358")]
const VIEW:=Rect2(71,83,480,480)
const CARD:=Vector2(311,323)
var g
var paper:ImageTexture
var sheet:=0
var fires:=false
var sites:=[]
var camps:=[]
var tablet:=""

func clear():
    paper=null;sheet=0;fires=false;sites.clear();camps.clear();tablet=""

# Paint from the nearest remembered footsteps, not from the edge of a
# streaming square. All scratch space is bounded by the atlas page. This
# also works on the negative side and far from the original settlement.
static func _dab(veil:PackedFloat32Array,p:Vector2):
    var xy:=p*.5+Vector2(80.,80.)
    var col:=roundi(xy.x);var row:=roundi(xy.y)
    for y in range(maxi(0,row-19),mini(row+20,160)):
        var q:float=(y-xy.y)*(y-xy.y)
        var start:=160*y
        for x in range(maxi(0,col-19),mini(col+20,160)):
            var d:float=q+(x-xy.x)*(x-xy.x)
            if d<veil[start+x]:veil[start+x]=d

func _footprints() -> PackedFloat32Array:
    var veil:=PackedFloat32Array();veil.resize(25600);veil.fill(441.)
    var a=g.atlas;var w=g.land
    for lot in w.chunks.values():
        var id:String=lot.site.id
        if not a.walked.has(id):continue
        var shift:=Chart.vector(lot.site.cell,w.origin)
        var ink=a.walked[id]
        # In an earlier survey only the fact of a visit was recorded.
        if not ink is Array or a.opened.has(id):_dab(veil,shift+lot.pin.p)
        if not ink is Array:continue
        for j in 64:
            if int(ink[j>>4])&(1<<(j&15)):
                _dab(veil,shift+Vector2((j%8)*12-42,(j/8)*12-42))
    _dab(veil,g.pos)
    return veil

func open():
    if g.land.zone:return
    var w=g.land
    var a=g.atlas
    sites.clear();camps.clear();sheet=0
    for id in a.opened:
        var site:Dictionary=w.chart.guide(w.chart.site(Chart.parse(id)))
        var off:=Chart.vector(site.cell,w.origin)+Vector2(site.p)
        sites.append([id,site.title,off.distance_to(g.pos),off,site.kind,site.hold,site.get("label","")])
    sites.sort_custom(func(x,y):return x[2]<y[2])
    for id in a.places:
        var row:Array=a.places[id]
        var off:=Chart.vector(Chart.parse(row[0]),w.origin)+Vector2(row[1],row[2])
        camps.append([id,row[3],off.distance_to(g.pos),off])
    camps.reverse()
    var veil:=_footprints()
    var tex:=Image.create_empty(160,160,false,Image.FORMAT_RGB8)
    for y in range(160):
        for x in range(160):
            var local:=Vector2(x-80,y-80)*2.
            var off:=Chart.offset(local)
            var lot:Dictionary=w.chunks[w.origin+off]
            var q:=local-Vector2(off)*96.
            var h:=Chart.sample(lot.field,q)
            var mix:=Chart.tone(lot.field,q)
            var k:=(roundi(q.y*.5)+24)*49+roundi(q.x*.5)+24
            var eco:Vector3=lot.field.eco[k]
            var hue:Vector2=lot.field.hue[k]
            var warm:=smoothstep(.021,.533,hue.x)
            var col:=Color("9099b0").lerp(Color("b46746"),warm)
            col=col.lerp(Color("496753").lerp(Color("bb914b"),warm),clampf(hue.y,.0,1.))
            col=col.lerp(SKY[lot.site.bio],.71*(1.-smoothstep(21.,48.,maxf(absf(q.x),absf(q.y)))))
            var canopy:=smoothstep(.36,.675,eco.x)*smoothstep(.666,.884,1.-mix.x)
            var slope:=clampf(.32*(h-Chart.sample(lot.field,q+Vector2(-1.,-.9))),-.37,.46)
            col=col.lerp(Color("233e38"),.75*canopy)*(.87+slope)
            var grain:float=lot.field.paving[k].a
            if grain>.12:col=Color("81633b").lerp(Color("e7ae4c"),grain)*(.96+slope)
            elif lot.field.balk[k]:col=Color("343d25")
            if h>22.:col=col.lerp(Color("e5d2b5"),minf(.85,.018*(h-22.)))
            if posmod(roundi(h*1.78),7)==0:col*=.784
            if mix.x>.24:col=col.lerp(Color("f4c885"),smoothstep(.24,.68,mix.x))
            if h<.16:col=Color("4a8587") if h>-.32 else (Color("284c62") if h> -2. else Color("142c45"))
            # A road crossing the river sits above the bed, not below it.
            if lot.has("decks"):
                for planks in lot.decks:
                    if absf(q.x-planks[0])<=planks[2] and absf(q.y-planks[1])<=planks[3]:
                        col=Color("ffe2a0") if y%3 else Color("cb995f")
            var fade:=smoothstep(8.36,18.61,sqrt(veil[y*160+x])+(eco.z-.5)*4.)
            col=col.lerp(Color("191625"),.93*fade)
            tex.set_pixel(x,y,col)
    paper=ImageTexture.create_from_image(tex)

func click(p:Vector2) -> bool:
    if not VIEW.has_point(p):return false
    if g.land.zone:return true
    g.atlas.mark((p-CARD)/1.5,"Метка")
    return true

func action(cmd:String):
    var k:=cmd.get_slice(":",1)
    match k:
        "prev","next":sheet=posmod(sheet+(1 if k=="next" else -1),_pages());g.ui.reset_focus()
        "tents","sites":fires=k=="tents";sheet=0;g.ui.reset_focus()
        "guide":g.menu("journal")

func _pages() -> int:return maxi(1,ceili(float(camps.size() if fires else sites.size())/5.))

func _pin(u,pt:Vector2,c:Color):
    if not VIEW.grow(-9).has_point(pt):return
    u._diamond(pt.x,pt.y,9.,u.COAL);u._diamond(pt.x,pt.y,6.8,c)
    u._star(pt.x,pt.y,4.,u.COAL)

func _arrow(u,p:Vector2):
    var f:Vector2=g.forward()
    var n:=Vector2(-f.y,f.x)
    u.draw_circle(p,10.,Color("190f1edd"))
    u.draw_colored_polygon(PackedVector2Array([p+f*13.,p+n*7.-f*6.,p-f*2.,p-n*7.-f*6.]),u.PALE)
    u.draw_circle(p,3.8,u.BLOOD)

func _below(u):
    var a=g.atlas;var hall:Dictionary=g.land.hall
    var long:bool=not hall.links.is_empty()
    var shade:=Color("1c1827")
    u.draw_rect(VIEW,shade)
    var bounds:Array=hall.rooms[0]
    var centre:=Vector2(bounds[0]+bounds[2],bounds[1]+bounds[3])*.5
    var scale:=424./maxf(bounds[2]-bounds[0],bounds[3]-bounds[1])
    var anchor:=CARD-centre*scale
    var path:=Color("997448")
    if long:
        for c:Vector2i in hall.links:
            if not a.halls.get(a.under,{}).has(Chart.address(c)):continue
            var at:=anchor+Vector2(c)*scale*12.
            for j in range(4):
                if hall.links[c]&(1<<j):
                    var step:=Vector2(Chart.CARDINAL[j])
                    u.draw_line(at,at+step*6.4*scale,path,2.67*scale)
                    u.draw_circle(at+step*5.96*scale,3.,u.HONEY)
            u.draw_rect(Rect2(at-Vector2.ONE*scale*4.46,Vector2.ONE*scale*8.92),path)
            u.draw_rect(Rect2(at-Vector2.ONE*scale*3.8,Vector2.ONE*scale*7.6),u.GOLD,false,1.)
            if c==hall.goal:_pin(u,at,u.CYAN)
    else:
        u.draw_rect(VIEW.grow(-28),path)
        for o:Vector4 in hall.walls:
            var pt:=anchor+Vector2(o.x,o.y)*scale
            var radius:=Vector2(o.z,o.w if o.w>0. else o.z)*scale
            u.draw_rect(Rect2(pt-radius,radius*2.),shade)
    for door in hall.exits:
        if long and door.gate and not a.halls.get(a.under,{}).has(Chart.address(door.cell)):continue
        var p:=Vector2(door.spot.x,door.spot.z)+Vector2(door.out)*.54
        _pin(u,anchor+p*scale,u.GOLD if door.gate==0 else u.HONEY)
    _arrow(u,anchor+Vector2(g.pos)*scale)
    u._big(hall.title,837,139,41,u.HONEY,true,441.)
    u._text(hall.site.title,837,194,20,u.MUTED,true)
    u._rule(676,228,322)
    if long:
        u._text("Исследовано залов: %d / %d"%[a.halls.get(a.under,{}).size(),hall.links.size()],837,271,22,u.CYAN,true)
        u._prose("Карта заполняется по пути. Точки — арки, золотые ромбы — выходы (%d). Они ведут в разные места наверху. От главной лестницы до памяти — %d залов."%[hall.exits.size(),hall.depth],837,326,379.,20,u.PAPER,true)
    else:
        var words:="Тёмные силуэты — мебель, золотой ромб — выход. Спросите о заре у посетителей или передохните у огня."
        if hall.has("trade"):
            words="Золотой ромб — выход. Прочтите записку на столе. У хозяев бывают заказы: принесите им припасы в обмен на искры."
        u._prose(words,837,284,384.,21,u.PAPER,true)
    u._button("journal","Дневник",837,483,290,48,2,21)
    u._button("resume","В путь",837,548,290,49,1,23)

func draw_map(u):
    var a=g.atlas
    u.draw_rect(u.ALL,Color("050714ce"));u._frame(Rect2(39,36,1074,574))
    if g.land.zone:_below(u);return
    var w=g.land
    if paper:u.draw_texture_rect(paper,VIEW,false)
    u.draw_rect(VIEW,u.BRASS,false,2.)
    u._text(g.book.headline+"   ·   "+g.land.Fronts.describe(g.land.weather),312,61,19,u.HONEY,true,u.FACE,0.,475.)
    for d in range(4):
        var p:=CARD+Vector2(Chart.CARDINAL[d])*219.
        u.draw_circle(p,14,Color("1c1328b0"))
        u._text(["С","В","Ю","З"][d],p.x,p.y,16,u.HONEY,true,u.FACE,2.)
    for row in sites:
        var at:Vector2=CARD+row[3]*1.5
        if not VIEW.grow(-12.).has_point(at):continue
        _pin(u,at,u.CYAN if row[6] else u.GOLD)
        if u._hot(Rect2(at-Vector2.ONE*16.,Vector2.ONE*32.),"m:track:"+row[0]):u._diamond(at.x,at.y,12.,u.HONEY,false)
        u._text(row[6] if row[6] else (Chart.TYPES[row[4]] if row[4]>=0 else w.chart.shire.HOUSES[row[5]]),clampf(at.x,126.,491.),at.y-18.,15,u.PALE,true,u.FACE,3.,117.)
    for e in g.entities:
        if e.k!="entry" or not a.opened.has(e.site.id):continue
        var at:Vector2=CARD+e.xy*1.5
        if not VIEW.grow(-9.).has_point(at):continue
        if e.get("gate",0)>0:_pin(u,at,u.HONEY)
        elif e.has("room"):u.draw_rect(Rect2(at-Vector2.ONE*2.18,Vector2.ONE*4.36),u.PALE)
    for row in camps:_pin(u,CARD+row[3]*1.5,u.CYAN)
    if g.has_mark:_pin(u,CARD+g.waypoint*1.5,u.BLOOD)
    _arrow(u,CARD+g.pos*1.5)
    u._text("Нажмите на карту, чтобы проложить путь",311,584,15,u.MUTED,true)
    u._big("Атлас дорог",835,91,43,u.HONEY)
    var region:Dictionary=w.chart.site(w.origin+Chart.offset(g.pos))
    u._text(region.county.name+"   ·   "+Chart.BIOMES[region.bio],835,124,16,u.GOLD,true,u.FACE,0.,441.)
    u._text("Зерно: "+g.book.word+"   ·   Квадрат "+Chart.address(g.land.origin),835,145,15,u.MUTED,true,u.FACE,0.,447.)
    u._button("m:sites","Места · %d"%sites.size(),711,182,220,45,2,19)
    u._button("m:tents","Привалы · %d"%camps.size(),953,182,223,45,2,19)
    var rows:Array=camps if fires else sites
    u._text("ПЕРЕЙТИ К ОГНЮ" if fires else "ОТМЕТИТЬ МЕСТО",833,228,15,u.GOLD,true)
    for j in range(5):
        var ix:=sheet*5+j
        if ix>=rows.size():break
        var row:Array=rows[ix]
        var label:String=row[1]+"   ·   %d м"%roundi(row[2])
        u._button(("m:fast:" if fires else "m:track:")+row[0],label,835,265+41*j,449,39,0,18)
    if not rows:u._prose("Отдохните у святыни или разведите свой костёр в пути. Между открытыми привалами можно перемещаться вне боя.",832,328,421.,19,u.MUTED,true)
    if _pages()>1:
        u._button("m:prev","Назад",680,468,134,37,2,16)
        u._text("%d / %d"%[sheet+1,_pages()],835,468,16,u.HONEY,true)
        u._button("m:next","Далее",985,468,134,37,2,16)
    u._button("m:remove" if g.has_mark else "m:home","Убрать метку" if g.has_mark else "К началу пути",713,512,218,42,2,18)
    u._button("m:camp","Костёр · 3 искры",953,512,224,42,2,18)
    u._button("resume","Вернуться в путь",835,566,341,50,1,21)

func journal(u):
    var a=g.atlas;var trail=a.trail
    u.draw_rect(u.ALL,Color("040616c4"));u._frame(Rect2(60,44,1032,560))
    u._big("Похищенная заря",576,106,53,u.HONEY)
    u._text("ПРЕДАНИЯ   %d / 7     ·     МЕСТА   %d     ·     ИСКРЫ   %d"%[trail.count(),a.opened.size(),g.ash],576,154,17,u.MUTED,true)
    u._rule(143,187,867)
    var text:="Заря пропала. Соберите три разных предания из семи. Спуститесь в залы под замком или найдите певчих в аббатстве. Врата открыты."
    if trail.count()>=3:text="Вы знаете, что случилось с солнцем. Выберите, кому отдать утро. Даже после выбора можно искать другие предания."
    if trail.ended():text="Мёртвые увидели свои дома в лунном свете. Путь продолжается." if g.flags.has("pale_moon") else "Заря вернулась. В землях живых стало светлее. Путь продолжается."
    u._prose(text,315,236,377.,21,u.PAPER,true,1.34)
    u._text("КАК ИСКАТЬ",315,403,16,u.HONEY,true)
    u._prose("Нажмите на запись справа, чтобы узнать направление. Отдыхайте у огня. Отмечайте места на карте.",315,433,382.,18,u.MUTED,true,1.24)
    u._line(539,214,539,520,u.TAUPE)
    var i:=0
    for k:int in trail.LORE:
        var got:bool=a.chapters.has(str(k))
        var label:String=Chart.TYPES[k]+"  ·  "+trail.LORE[k][0]
        u._diamond(578,230+43*i,6.,u.CYAN if got else u.TAUPE,got)
        u._button(("m:reread:" if got else "m:clue:")+str(k),label,809,230+43*i,431,42,0,18)
        i+=1
    u._button("map","Атлас дорог",260,553,286,47,2,20)
    if trail.count()>=3 and not trail.ended():u._button("m:choose","Судьба зари",576,553,268,47,2,20)
    else:u._button("bag","Сумка и навыки",576,553,268,47,2,20)
    u._button("resume","В путь",887,553,271,47,2,20)
