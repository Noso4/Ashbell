extends RefCounted
## The three worn slots, consumable stacks and spent skill points live here.
## The register, tools, map and flasks stay in their original quest systems:
## selling a book cannot leave another copy in the inventory.
var g
const LEVELS=[0,35,83,146,226,325,445,588,756,951,1175,1430,1718]
const SLOT=["Подвеска","Плащ","Сапоги"]
const RANKS=["Стойкость","Сияние","Поступь"]
const ATTR=[
    "За каждую ступень: +10 к здоровью и ещё 3 здоровья от настоя.",
    "За каждую ступень: +12 к запасу света и +1,5 света в секунду.",
    "За каждую ступень: шаги тише на 10%, рывок готов на 0,06 с раньше."]
# title, effect, where to find it. The numeric index is also the atlas cell.
const ITEMS=[
    ["Капля света","Восстанавливает ещё 2 единицы света в секунду.","Старая подвеска с дороги."],
    ["Алый осколок","Каждая искра посоха наносит на 4 больше урона.","Осколок из оправы фонаря."],
    ["Лунная линза","Оберег расходует вдвое меньше света. Отражение легче поймать: окно дольше на 0,1 с.","Верните Мирене память или найдите шкатулку в усадьбе."],
    ["Крыло стрижа","Порыв сильнее на 10. Между взмахами проходит всего 3 секунды.","Пройдите тропой Зверя или настройте камертон неба."],
    ["Дорожный плащ","Удерживает тепло. Настой восстанавливает ещё 4 здоровья.","Подкладка пахнет чабрецом."],
    ["Вороний шёлк","Снижает заметность на 28%. Не приглушает шаги.","Помогите Раде, осмотрите дом ткачихи или ларец к западу от деревни."],
    ["Серая риза","Смягчает урон на 18%. Тяжёлая ткань замедляет ходьбу и бег на 7%.","Найдите костяной ларец или голос камня в склепе."],
    ["Плащ лоцмана","Пока вы мокрые, уменьшает урон на 36%. Помогает и вода из кувшина.","Помогите Энне или Савве. Ещё один плащ есть на озёрных мостках."],
    ["Медные пряжки","На рывок уходит 13 единиц света вместо 16.","Любимые сапоги дорожных гонцов."],
    ["Бархатный след","Шаги звучат на 42% тише. Этот эффект сочетается с навыком «Поступь».","Осмотрите сундук постоялого двора или возьмите инструменты Гарта."],
    ["Красные крылья","Повышают скорость ходьбы и бега на 14%.","Доставьте письмо Рыжего, примите услугу дозора или загляните в ларец севернее склепа."],
    ["Камышовые боты","Плывёте на 40% быстрее. На суше прыжок выше.","Войдите в глубокую воду и поплывите."],
    ["Настой","Восстанавливает здоровье. Пополните флягу у святыни или купите настой.","Выпить"],
    ["Хлеб с тмином","Вернёт 28 здоровья. Можно есть только вне боя и погони.","Поесть"],
    ["Синяя соль","Растворите щепоть в ладони, чтобы вернуть 56 единиц света.","Растворить"],
    ["Звездоцвет","Из двух цветков можно приготовить настой. Лишние цветки попадают в сумку, когда фляга полна.","Сварить настой  ·  2 шт."],
    ["Дымный орех","На пять секунд поднимает облако пара. Оно мешает противникам и дозору видеть сквозь него.","Раздавить"],
    ["Кувшин масла","Выньте из сумки, чтобы поставить или бросить. Масло вспыхнет от искры.","Взять в руки"],
    ["Кувшин воды","Выньте из сумки, чтобы разбить у огня, духа или камертона.","Взять в руки"],
    ["Путевая стрелка","Покажет ближайший нетронутый ларец в долине. Стрелка рассыплется, когда укажет путь.","Отметить ларец"],
    ["Наборы отмычек","",""],
    ["Грамота","Печать писаря. В Палате мер можно войти в архив через решётку или по галерее.",""],
    ["Книга долгов","Верните её в архив, отдайте Энне на пристани или предложите сборщику за двенадцать искр.",""],
    ["Карта Энно","На сгибе проступает мельница. Савва, отец Энно, ждёт вестей к западу от деревни.",""]]
const FINDS={"kept_vow":5,"memory":2,"noble_box":2,"wind":3,"sky":3,"chest0":5,"stash_weaver":5,
    "stone":6,"crypt_box":6,"testified":7,"savva_done":7,"chest3":7,"stash_inn":9,
    "kit_watch":9,"letter_delivered":10,"favour":10,"chest6":10,"crossed_water":11}
const PRIZES={"drift":24,"recalled":24,"shared_memory":12,"royal_letter":19,"together":20,"met_rada":12,"met_savva":10,"met_mirena":12,"crossed_water":12,"heat":32,
    "tide":32,"sky":32,"wind":48,"stone":48,"memory":48,"savva_done":46,"lord":83,
    "sold":45,"testified":55,"favour":25,"letter_delivered":36,"kept_vow":30,"sung":18}
const TOOLS=["kit_inn","kit_mill","kit_watch"]
var slots:=[0,4,8]
var found:=[0,1,4,8]
var ranks:=[0,0,0]
var stores:=[2,1,0,1,0,1,1] # counts of ids 13..19
var xp:=0
var awarded:Dictionary={}
var observed:=-1
var page:=0
var item:=0
var message:=""
var banner:=""
var banner_time:=.0
var old_mode:="play"

func prepare(game):g=game

func state() -> Dictionary:
    return {"xp":xp,"skills":ranks,"slots":slots,"found":found,"stores":stores,"awarded":awarded}

func restore(data:Dictionary):
    page=0;item=0;message="";banner="";banner_time=0.;old_mode="play"
    xp=clampi(int(data.get("xp",0)),0,LEVELS[-1])
    awarded=data.get("awarded",{}).duplicate()
    found=[0,1,4,8]
    for key in data.get("found",[]):
        var i:=int(key)
        if i>=0 and i<12 and not found.has(i):found.append(i)
    slots=[0,4,8]
    ranks=[0,0,0]
    var saved_slots:Array=data.get("slots",[])
    var saved_skills:Array=data.get("skills",[])
    for i in range(3):
        if i<saved_slots.size():
            var id:=int(saved_slots[i])
            if id==-1 or (found.has(id) and id/4==i):slots[i]=id
        if i<saved_skills.size():ranks[i]=clampi(int(saved_skills[i]),0,mini(4,points()))
    stores=[2,1,0,1,0,1,1]
    var saved:Array=data.get("stores",[])
    for i in range(mini(stores.size(),saved.size())):stores[i]=clampi(int(saved[i]),0,999)
    observed=-1
    # Existing 3.0 saves get credit for their actual discoveries, exactly once.
    settle(true)

func level() -> int:
    var n:=1
    while n<LEVELS.size() and xp>=LEVELS[n]:n+=1
    return n
func points() -> int:return level()-1-ranks[0]-ranks[1]-ranks[2]
func worn(id:int) -> bool:return slots[id/4]==id
func attack() -> float:return 22.+g.power*5.+(4. if worn(1) else 0.)
func medicine() -> float:return 58.+ranks[0]*3.+(4. if worn(4) else 0.)
func recovery() -> float:return ranks[1]*1.5+(2. if worn(0) else 0.)
func wave_delay() -> float:return 3. if worn(3) else 4.2
func dash_delay() -> float:return .92-.06*ranks[2]
func pace() -> float:return (1.14 if worn(10) else 1.)*(.93 if worn(6) else 1.)
func footfall() -> float:return (1.-.10*ranks[2])*(.58 if worn(9) else 1.)
func mitigation() -> float:
    if worn(7) and g.life.wet_time>0.:return .36
    return .18 if worn(6) else .0

func _reward(key:String) -> int:
    if PRIZES.has(key):return PRIZES[key]
    if key.begins_with("heard/"):return 38
    if key.begins_with("witness/") or key.begins_with("commission/"):return 9
    if key.begins_with("foe"):return 15
    if key.begins_with("first/signal_"):return 12
    if key.begins_with("rest_"):return 14
    if key.begins_with("seen_"):return 10
    if key.begins_with("met/"):return 5
    if key.begins_with("entered_"):return 6
    if g.entity_by_id.has(key):
        match g.entity_by_id[key].k:
            "tool":return 10
            "page","inscription","memento":return 6
            "chest":return 12
    return 0

func settle(quiet:=false):
    var prev:=level()
    var old:=xp
    var new_item:=""
    var loot:=""
    for key:String in g.flags:
        if awarded.has(key):continue
        var grant:=_reward(key)
        if FINDS.has(key) and not found.has(FINDS[key]):
            found.append(FINDS[key])
            new_item=ITEMS[FINDS[key]][0]
        if grant==0 and not FINDS.has(key):continue
        awarded[key]=true
        xp=mini(LEVELS[-1],xp+grant)
        if g.entity_by_id.has(key) and g.entity_by_id[key].k=="chest":
            # A deterministic item roll so loading before opening a chest
            # does not change its contents. Relics and sparks are separate.
            var id:=13+posmod(key.hash(),7)
            add(id,2 if id==15 else 1)
            loot=ITEMS[id][0]
    observed=g.flags.size()
    if quiet or (xp==old and new_item.is_empty() and loot.is_empty()):return
    g.dirty=true
    banner=new_item if new_item!="" else loot
    if level()>prev:
        g.sound.play("wind2",.41,1.11)
        banner=(banner+"  ·  " if banner else "")+"Уровень %d  ·  +%d очк."%[level(),level()-prev]
    elif xp>old:banner+=("  ·  " if banner else "")+"Опыт +%d"%(xp-old)
    banner_time=3.65 if new_item!="" or level()>prev else 1.92

func add(id:int,n:=1):
    if id>=13 and id<20:stores[id-13]=clampi(stores[id-13]+n,0,999)

func quantity(id:int) -> int:
    if id<12:return int(found.has(id))
    if id==12:return g.vials
    if id<=19:return stores[id-13]
    if g.land.frontier and id>=20:
        return [g.atlas.tents.size(),g.atlas.places.size(),g.atlas.chapters.size(),g.atlas.opened.size()][id-20]
    if id==20:return TOOLS.filter(func(k):return g.flags.has(k)).size()
    if id==21:return int(g.flags.has("mandate"))
    if id==22:return int(g.flags.has("ledger"))
    return int(g.flags.has("azure") and not (g.flags.has("savva_done") or g.flags.has("drift")))

const ROAD_ITEMS=[["Костры","Под открытым небом потратьте три искры на костёр. Клавиша K или кнопка на карте."],["Привалы","Отдыхайте у святынь или своих костров. Вне боя можно перейти к любому открытому привалу через атлас."],["Предания","Семь разных историй о пропавшей заре. Смотрите дневник: в нём можно выбрать направление."],["Атлас дорог","Места появляются в атласе, когда вы к ним подходите. Нажмите на название, чтобы проложить путь."]]
func details() -> String:
    if g.land.frontier and item>=20:return ROAD_ITEMS[item-20][1]
    if g.land.frontier and item==19:return "Отметит на карте ближайший нетронутый ларец в окрестностях. Работает только под открытым небом."
    if g.land.frontier and item==18:return "Кувшин можно поставить или бросить. Вода гасит огонь. Духи боятся прилива."
    if item==12:return "Вернёт %d здоровья. Флягу можно пополнить у святыни или купить настой у торговца."%int(medicine())
    if item==20:return "Любой набор бесшумно открывает засовы и центральную решётку архива. Не расходуется. Ищите на стойке в трактире или на мельнице."
    if item==22 and g.names.gone("enna"):return "У сигнальной цепи в Палате мер прибейте листы к дверям. Придётся говорить за Энну."
    if item==22 and g.names.gone("brin"):return "Передайте книгу Энне на пристани. Выйти с ней к воде можно даже с показаниями на бумаге."
    if item==23 and g.names.gone("miller"):return "У причала Синей чаши отыщите «Последний рейс». Оттуда карта сама найдёт путь домой."
    return ITEMS[item][1]

func stash():
    var held:Dictionary=g.life.hand
    if not held or held.k not in ["water","oil"]:return
    var id:=17 if held.k=="oil" else 18
    if quantity(id)>=999:message="Больше не поместится";return
    g.life.consume(held)
    add(id)
    page=1;item=id
    _confirm("Кувшин убран в сумку")

func _confirm(text:String):
    message=text
    g.sound.play("leaf",.42)
    g.dirty=true

func train(index:int):
    if index<0 or index>=3 or ranks[index]>=4 or points()<=0:return
    ranks[index]+=1
    if index==0:g.hp=minf(g.max_hp(),g.hp+10.)
    if index==1:g.mana=minf(g.max_mana(),g.mana+12.)
    _confirm(RANKS[index]+"  ·  ступень "+str(ranks[index]))
    g.sound.play("wind1",.41,.94)

func use():
    if g.land.frontier and item>=20:g.menu("journal" if item==22 else "map");return
    if item<0 or item>=20 or quantity(item)<=0:return
    if item<12:
        var remove:=worn(item)
        slots[item/4]=-1 if remove else item
        _confirm(("Снято: " if remove else "Надето: ")+ITEMS[item][0])
        return
    match item:
        12:
            if g.hp>=g.max_hp():message="Здоровье уже полное";return
            if g.combat.medicine_cd>0.:message="Дайте настою подействовать";return
            g.combat.drink()
            g.dirty=true
            g.menu("play")
            return
        13:
            if g.combat.danger>0. or g.watch.hunting:message="Во время погони не до еды";return
            if g.hp>=g.max_hp():message="Здоровье уже полное";return
            g.hp=minf(g.max_hp(),g.hp+28.)
        14:
            if g.mana>=g.max_mana():message="Свет уже восполнен";return
            g.mana=minf(g.max_mana(),g.mana+56.)
        15:
            if quantity(15)<2:message="Нужно два цветка";return
            if g.vials>=g.capacity():message="Фляга полна";return
            g.vials+=1
            add(15,-1)
        16:
            var base:=Vector3(g.pos.x,g.feet,g.pos.y)
            g.life._pool("mist",base,5.)
            g.sound.play("dash",.32,.67)
        17,18:
            if g.life.hand:message="Сначала освободите руки";return
            if not g.life.supply("oil" if item==17 else "water"):
                message="Один такой кувшин уже рядом";return
        19:
            if g.land.zone!=0:message="Стрелка работает под открытым небом";return
            var best:=1.0e8
            var place:=Vector2.ZERO
            for e in g.entities:
                if e.k!="chest" or e.zone!=0 or g.flags.has(e.id):continue
                var distance:float=g.pos.distance_squared_to(e.xy)
                if distance<best:best=distance;place=e.xy
            if best>=1.0e8:message="Поблизости не осталось ларцов";return
            g.waypoint=place;g.tracking="custom";g.has_mark=true
            g.toast("Ларец отмечен на карте")
    add(item,-1)
    _confirm("Использовано: "+ITEMS[item][0])
    if item>=16:g.menu("play")

func action(cmd:String):
    if g.mode!="bag":return
    if g.scout.flying and cmd.get_slice(":",0) in ["use","stash","skill"]:
        # No supplies in the air (which would also block landing with a full hand).
        message="Приземлитесь, чтобы пользоваться вещами и навыками."
        g.ui.queue_redraw();return
    message=""
    var n:=int(cmd.get_slice(":",1))
    match cmd.get_slice(":",0):
        "page":
            if n<0 or n>2:return
            page=n;item=12 if page==1 else 0
            g.ui.reset_focus();g.ui.selected=1+page
        "look":
            if page==2 or n<page*12 or n>=12+page*12:return
            item=n
        "use":
            if page!=2:use()
        "stash":stash()
        "skill":
            if page==2:train(n)
    g.ui.queue_redraw()
