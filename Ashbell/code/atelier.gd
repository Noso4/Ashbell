extends RefCounted
## Renderer state, not world state. Each press owns a row of integer detents;
## ConfigFile never stores slider positions in pixels or a reference to a save.
const NAMES:=["Темпера","Shadowglass","Гравюра","Аркада"]
const IDS:=["tempera","prism","woodcut","arcade"]
const PAPER=[preload("res://art/inks.png"),preload("res://art/prism.png"),null,preload("res://art/dotpair.png")]
const CAPTION:=["Плотные мазки, цветной полутон и золотой край.",
    "По мотивам: жёсткий свет, индиго и живой огонь.",
    "Штрих на гранях, чёрный контур и цветная печать.",
    "16 бит: цветовые пары и упорядоченный растр."]
const KNOBS:=[
    ["Ступени света","Тепло солнца","Холод теней","Длина мазка","Сцепление пятен","Светлый край","Глубина воздуха"],
    ["Ступени света","Резкость теней","Свет в тенях","Сила огня","Фактура","Сцепление точек","Глубина воздуха"],
    ["Ступени света","Плотность туши","Штриховка","Частота штриха","Толщина линий","Цветные краски","Глубина воздуха"],
    ["Ступени света","Шаг текстур","Контраст планов","Сила дизеринга","Матрица","Цветной контур","Глубина воздуха"]]
const FACTORY:=[[5,11,10,9,14,9,10],[5,17,9,14,15,14,12],[4,10,13,9,10,14,9],[4,11,12,17,2,11,11]]
var style:=0
var values:=FACTORY.duplicate(true)

func low(i:int) -> int:
    if i==0:return 2
    return 1 if style==3 and i==4 else 0

func high(i:int) -> int:
    if i==0:return 10
    return 3 if style==3 and i==4 else 20

func readout(i:int) -> String:
    var n:int=values[style][i]
    if i==0:return str(n)
    if style==3 and i==4:return "%d×%d"%[1<<n,1<<n]
    return "%d %%"%(5*n)

func set_value(i:int,k:int):
    values[style][i]=clampi(k,low(i),high(i))

func restore():values[style]=FACTORY[style].duplicate()

func read(c:ConfigFile):
    for j in IDS.size():
        style=j
        var row=c.get_value("atelier",IDS[j],[])
        if not row is Array or row.size()!=FACTORY[j].size():continue
        for i in row.size():
            if row[i] is int:set_value(i,row[i])
    style=maxi(0,IDS.find(c.get_value("atelier","style",IDS[0])))

func write(c:ConfigFile):
    c.set_value("atelier","style",IDS[style])
    for j in IDS.size():c.set_value("atelier",IDS[j],values[j].duplicate())

func bind(g):
    var row:Array=values[style]
    var dials:=Vector4(row[0],row[1]*.05,row[2]*.05,row[3]*.05)
    var finish:=Vector4(row[4] if style==3 else row[4]*.05,row[5]*.05,row[6]*.05,1. if g.swift else 2.)
    g.land.set_press(style,dials,finish)
    g.folio.set_shader_parameter("press",style)
    g.folio.set_shader_parameter("dials",dials)
    g.folio.set_shader_parameter("finish",finish)
    g.folio.set_shader_parameter("palette",PAPER[style])
    if g.initialized and g.mode!="play":
        g.screen.render_target_update_mode=SubViewport.UPDATE_ONCE
        g.plate.render_target_update_mode=SubViewport.UPDATE_ONCE
