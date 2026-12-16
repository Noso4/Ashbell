extends RefCounted
## Conversations deliberately read world state, never a prescribed order of
## visits. Any path into the registry works, even before speaking to Enna.
var g
var speaker:Dictionary={}
const BYE=["resume","Уйти"]
const TONES=["tide","heat","sky"]

func prepare(owner):g=owner

func _say(title:String,line:String,choices:Array):
    g.story.say(title,line,choices,"citizen" if speaker else "scales")

func _one(title:String,line:String):
    speaker={}
    _say(title,line,[["resume","Ясно"]])

func _flag(key:String):
    g.flags[key]=true
    g.dirty=true

func harmony() -> int:
    var n:=0
    for key in TONES:
        if g.flags.has(key):n+=1
    return n

func fires() -> int:
    var n:=0
    for e in g.land.signals:
        if e.lit:n+=1
    return n

func favour() -> bool:
    return not g.flags.has("favour") and fires()>=3

func signal_lit(e:Dictionary):
    var n:=fires()
    if not g.flags.has("first/"+e.id):
        _flag("first/"+e.id)
        g.ash+=1
        g.sound.play("wind"+str(1+(n-1)%3),.45,1.14)
    _flag("chain")
    if n==3 and favour():
        g.landmark("Огни дозора","ТРИ ОГНЯ   ·   ДОЗОР У ВАС В ДОЛГУ")
        g.toast("Попросите у стражи грамоту или прощение." if g.names.living_guard() else "Ищите печать у сигнальной цепи в Палате мер.",3.9)
    else:g.toast("На трактах горит огней: %d из %d"%[n,g.land.signals.size()],2.67)

func marker(id:String) -> bool:
    # Only the outside world has a compass. In a room, pick the exterior
    # objective relative to the doorway rather than the room's local origin.
    var result:Dictionary={}
    var label:=""
    var origin:Vector2=g.pos if g.land.zone==0 else g.entity_by_id[g.ENTRIES[g.land.zone]].xy
    if id=="fires" or id=="watch":
        var choices:Array=g.land.signals if id=="fires" else g.watch.people.values()
        var closest:=1e6
        for a in choices:
            if id=="fires" and a.lit or id=="watch" and (not a.guard or a.zone!=0 or not a.alive):continue
            var spot:Vector2=a.xy if id=="fires" else a.p
            var distance:=spot.distance_to(origin)
            if distance<closest:
                closest=distance
                result=a
        if not result and id=="fires":
            g.toast("Все двенадцать огней уже горят.",2.8)
            return true
        if not result and id=="watch":id="place/scales"
        elif result and id=="watch":id="person/"+result.id
        elif result:
            id=result.id
            _flag("chain")
    if id.begins_with("person/") or id.begins_with("place/"):
        var key:String=id.get_slice("/",1)
        if g.names.gone(key):id="last/"+key
    if id.begins_with("last/"):
        result=g.names.stones.get(id.get_slice("/",1),{})
        if not result:return false
        g.waypoint=result.xy if result.zone==0 else g.entity_by_id[g.ENTRIES[result.zone]].xy
        label=g.names.inscription(result)
    elif id.begins_with("place/"):
        result=g.entity_by_id.get(id.get_slice("/",1),{})
        if not result or result.zone!=0:return false
        g.waypoint=result.xy
        label=result.name
    elif id.begins_with("person/"):
        result=g.watch.people.get(id.get_slice("/",1),{})
        if not result:return false
        g.waypoint=result.p if result.zone==0 else g.entity_by_id[g.ENTRIES[result.zone]].xy
        label=result.name
    elif id.begins_with("signal_"):
        g.waypoint=g.land.wick_index[id].xy
        label="Огонь дозора"
    else:return false
    g.tracking=id
    g.has_mark=true
    g.toast("Отмечено: "+label,2.74)
    return true

func patrol_entry() -> Array:
    var tag:="Огни дозора   ·   %d / 3"%mini(fires(),3)
    var target:="watch" if favour() else "fires"
    var text:="Зажгите любые три жаровни под двойным ромбом. Дозор выдаст грамоту или простит один штраф."
    if g.flags.has("favour"):
        target="watch"
        text="Услуга за услугу. Дозор вернул долг. Сейчас на дорогах горит огней: %d из %d."%[fires(),g.land.signals.size()]
    elif favour():text="Пока горят три сигнала, любой стражник выдаст грамоту в Палату мер или спишет штраф. Выбирайте."
    if g.watch.heat>0:
        tag="Розыск: %d с   ·   штраф %d"%[ceili(g.watch.expires),g.watch.fee()]
        text="Свидетель: %s. Переждите розыск. " % g.watch.last_crime.get_slice(",",0)
        text+=("Попросите прощения у дозора за три огня." if favour() else ("Уплатите штраф или верните книгу." if g.flags.has("favour") else "Платите, верните книгу или зажгите три жаровни на трактах."))
    if not g.names.living_guard():
        target="place/scales" if favour() or g.flags.has("favour") else "fires"
        text="Дозорных больше нет. Зажгите три огня. У сигнальной цепи в Палате мер осталась печать."
        if g.flags.has("favour"):text="Долг возвращён. На трактах больше нет дозорных."
    return [tag,text,target,g.flags.has("favour") and g.watch.heat==0]

func _trade(a:Dictionary):
    if g.watch.alarm>0.:
        _say(a.name,"Убирайся. Пока кричит стража, я не подниму ставни.",[BYE]);return
    var price:=market()
    var till:int=g.ash
    var intro:String={
        "lute":"Кувшин у крыльца твой, только не лей масло на сапоги. Оно тянется за тобой до первой искры.",
        "dove":"По утрам Энна смотрит на море. После заката ищи её здесь, под навесами.",
        "theo":"Вода в Ключах помнит тепло вулкана. Брось кувшин в огонь — и скройся в пару.",
        "cherry":"От пруда к тракту ведут мокрые следы. Лучше бы дозор их не видел.",
        "lime":"Купец принёс мне горсть копоти с Севера. Говорит, в Палате звёзд даже медь умеет петь.",
        "toma":"Хочешь тишины — иди по траве. На досках каждый шаг слышно за два дома.",
        "host_baker":"По ночам я ставлю чашку для покойного мужа. Каждое утро она пуста.",
        "host_haven":"Паломники подожгли старые жаровни. Говорят, три огня стоят целой грамоты.",
        "host_pilot":"Прочти копию у меня на столе. Писарь больше не посмеет брать с тебя за печать.",
        "host_tea":"Самая дорогая вода у нас бесплатна. Возьми, пока она помнит море.",
        "host_pell":"Вчера синие нитки у меня скупили стражники. Сказали, в знак траура."}.get(a.id,"У меня остались настои и немного масла.")
    if a.id=="dove" and g.names.gone("enna"):intro="Я всё кладу в корзину один лишний хлеб для Энны. Так и ношу его весь день."
    if g.flags.has("testified"):intro="Ты вернул нам имена. Бери по себестоимости."
    elif g.flags.has("sold"):intro="Теперь сборщик требует вдвое больше. Ты знаешь почему."
    elif g.watch.heat>0:intro="У тебя на плаще знак дозора. Риск стоит денег."
    _say(a.name,intro+"   Искры: %d."%till,[["v:heal","Настой   ·   %d"%price],["v:oil","Кувшин масла   ·   %d"%price],["v:water","Кувшин воды   ·   бесплатно"],BYE])

func market() -> int:return 1 if g.flags.has("testified") and g.watch.heat==0 else (4 if g.flags.has("sold") or g.watch.heat>0 else 2)

func talk(a:Dictionary):
    if not a.alive:return
    if g.land.frontier:g.atlas.trail.talk(a);return
    speaker=a
    _flag("met/"+a.id)
    if g.echoes.letter(a):return
    _greet(a)
    g.echoes.topic(a)

func _greet(a:Dictionary):
    var name_tag:String=a.name
    match a.job:
        "witness":
            if g.flags.has("testified"):_say(name_tag,"Своими глазами видела, как сборщик рвал расписки. Забрали печати, но имён им уже не отнять.",[BYE])
            elif g.flags.has("sold"):_say(name_tag,"Моё имя снова появилось в списках. На этот раз рядом с ним стоит твоё.",[BYE])
            elif g.flags.has("ledger"):
                _say(name_tag,"В этой книге — люди, которых продали дважды. Отдашь её? Утром весь порт прочтёт имена. За это мне больше не дадут вести корабли.",[["v:public","Прочесть имена с пристани"],["resume","Сначала я подумаю"]])
            else:
                _flag("promise")
                _say(name_tag,"По бумагам моего брата нет в живых. Но за него всё ещё берут пошлину. Достань книгу долгов из Палаты мер, на севере площади.",[["v:routes","Как войти?"],["track:harbor","Отметить порт"],BYE])
        "clerk","trader":
            if g.names.gone("enna") and g.flags.has("ledger"):
                _say(name_tag,"После смерти лоцмана эту книгу всё равно никто не прочтёт. Продашь?",[["v:sell","Продать книгу   ·   12 искр"],BYE]);return
            if g.names.gone("enna") and g.flags.has("testified"):
                _say(name_tag,"Сколько мы ни срываем листы с дверей, назавтра их снова прибивают. Всё кончено.",[BYE]);return
            if g.flags.has("ledger"):
                _say(name_tag,"Энна хочет показать всему порту нашу бухгалтерию. Она не понимает, как трудно кормить дозор. За молчание плачу двенадцать искр.",[["v:sell","Продать книгу   ·   12 искр"],["resume","Мне нужно подумать"]]);return
            if g.flags.has("testified"):_say(name_tag,"Энна грозит судом. Лавки сбросили цены. Наши дела кончены.",[BYE]);return
            if g.flags.has("sold"):_say(name_tag,"Долги снова в моих руках. Если на рынке выросли цены, то у меня есть на то причины.",[BYE]);return
            if g.flags.has("mandate"):_say(name_tag,"Покажи грамоту у центральной решётки. На галерею тоже можешь подниматься.",[BYE]);return
            if g.flags.has("story_pilot"):
                _say(name_tag,"У тебя есть копия из лоцманской? Придётся открыть архив для сверки. Держи официальную грамоту.",[["v:writ","Принять грамоту"],BYE])
            else:_say(name_tag,"Сверять книгу долгов можно только с заверенной копией из лоцманской. Впрочем, печать тоже кое-что весит. Искры: %d."%g.ash,[["v:buy","Заплатить за грамоту   ·   6 искр"],["v:routes","Расспросить об архиве"],BYE])
        "guard","warden":
            var notice:="В архив можно только с грамотой писаря. Если наденешь капюшон за моей спиной, это не сделает тебя невидимкой."
            if g.flags.has("testified"):notice="Сборщик больше не платит за охрану Палаты. Проходи."
            elif g.flags.has("mandate"):notice="Вижу печать. Покажи её у центральной решётки."
            elif g.flags.has("sold"):notice="Велено вдвое чаще проверять торговые ряды. Это касается и тебя."
            var answers:=[["v:code","Если меня заметят?"],["v:fires","О чём говорят огни?"],BYE]
            if favour() and not g.flags.has("mandate"):
                notice="Вижу огни на трактах. Могу выдать тебе грамоту в архив. Или сбереги мою услугу на случай погони."
                answers.push_front(["v:favour","Получить грамоту за три огня"])
            _say(name_tag,notice,answers)
        "worker":
            var rumour:String={"mint":"Брось камешек за спину стражнику. Не стой под лампой, когда он оглянется.","ashore":"Савва всё ищет сына. Если пойдёшь к пещере, глянь, нет ли там его лодки.","snail":"Стоило бросить ящик на старую чашу в Палате, как над головой зазвенели цепи."}.get(a.id,"")
            if a.id=="ashore" and g.names.gone("miller"):rumour="У мельницы тихо. А от пещеры по-прежнему плывёт лодка с одной трубой на парусе."
            _say(name_tag,rumour,[["v:work","Что слышно о порте?"] ,BYE])
        "sage","singer","smith":
            var text:="Сколько весит небесная нота? Встань на латунный диск. Пока он внизу, заставь камертон в центре круга ответить. Нужен груз."
            if a.job=="singer":text="Наш хор не поёт без воды. У колонн есть источник. Разбей полный кувшин там, где начинается дорожка к статуе."
            if a.job=="smith":text="Бронзе нужен жар. Вылей на камертон масло, а искру возьми у своего фонаря. Потушить пламя можно водой или порывом ветра."
            _say(name_tag,text,[["v:chords","Как звучат три камертона?"],["v:oil" if a.job=="smith" else "v:water","Масло   ·   %d"%market() if a.job=="smith" else "Попросить воду"],BYE])
        _:_trade(a)

func challenge(a:Dictionary):
    speaker=a
    var options:=[["v:pay","Уплатить штраф   ·   %d"%g.watch.fee()]]
    if g.flags.has("ledger"):options.append(["v:return","Вернуть книгу, снять обвинения"])
    if favour():options.push_front(["v:absolve","Списать штраф за три огня"])
    options.append(["v:run","Ускользнуть"])
    _say(a.name,"Тебя ищут. Свидетель: %s. За проступки расплачиваются искрами. У тебя их %d."%[g.watch.last_crime.get_slice(",",0),g.ash],options)

func hint(e:Dictionary):
    match e.k:
        "lock":
            if g.names.gone("keeper"):
                _one("Отмычки","В вещах ключника остались отмычки, а печать можно получить у сигнальной цепи за три огня, если на трактах не осталось дозорных. Есть ещё два прохода: через весовую и дровяное крыло.");return
            _one("Латунный замок","Писарь выдаёт грамоту за копию из лоцманской или за деньги. Подойдут и любые отмычки: у Гарта, в трактире, на мельнице. Весовая и дровяное крыло ведут в тот же архив.")
        "lift","pad":_one("Противовес","Нужен постоянный вес на звёздном диске. Вы, прохожий или ящик — весам всё равно. Возьмите груз и поставьте на диск. Открытый затвор можно зафиксировать рукой.")
        "brace":_one("Смоляная нить","Нижняя петля держит всю связку. Разлейте масло у её основания. Поднимите фонарь и коснитесь пятна или направьте в него искру посоха. Берегите соседние ящики.")

func book():
    _flag("promise")
    if g.names.gone("enna"):
        _one("Вместо лоцмана","Энны больше нет. Прибейте страницы книги у сигнальной цепи в западной части Палаты мер и поднимите сигнальный огонь.");return
    _one("Дважды проданные","В книге есть имя брата Энны. Вчера с него взяли пошлину за переход через мост. Завтра те же деньги спишут за его похороны. Показать жителям или продать сборщику? Решайте в порту.")

func tune(e:Dictionary,automatic:=false):
    if g.flags.has(e.value):
        if not automatic:g.toast("Голос уже вплетён в созвучие",1.69)
        return
    if not automatic and not (e.value=="sky" and e.powered):
        _one(e.name,{"tide":"На основании — следы воды. Возьмите кувшин у колонн и разбейте его здесь.","sky":"Диск с латунной звездой передаёт вес на струну. Оставьте на нём ящик и вернитесь к камертону.","heat":"Под слоем старого масла есть паз для огня. Принесите кувшин масла и поднимите фонарь."}[e.value]);return
    _flag(e.value)
    _flag("overtone")
    g.ash+=2
    g.sound.play("wind"+str(TONES.find(e.value)+1),.69,1.11)
    g.landmark(e.name,"СОЗВУЧИЕ    %d / 3      ·      ИСКРЫ +2"%harmony())
    g.toast({"tide":"Духов можно отпускать, окатив водой.","sky":"Подкрадитесь со спины и отпустите духа.","heat":"Отпускайте духов у горящих жаровен."}[e.value],4.)
    if harmony()==3:
        _flag("harmony")
        g.toast("В тронном зале можно ответить королю без боя.",5.1)

func peace():
    if not g.flags.has("harmony") or g.flags.has("lord") or g.land.zone!=3:return
    _flag("accord")
    _flag("lord")
    g.combat.reset()
    g.sync_entities()
    g.sound.play("awakening",.67)
    _one("Четвёртый голос","Король опускает голову. «Не оборви я последнюю ноту, вся долина давно стала бы пеплом. Теперь её есть кому подхватить». Между свечами засияло окно рассвета.")

func _finish(text:String):
    g.menu("play")
    g.dirty=true
    g.toast(text,2.87)
    g.sound.play("leaf",.36,1.04)

func action(cmd:String):
    match cmd:
        "fires":
            _flag("chain")
            if not g.names.living_guard():
                _one("Последняя смена","Когда зажгутся три огня, в Палате мер можно будет воспользоваться печатью дозора. Ищите цепь слева от входа.");return
            _say("Огни дозора","Под медными ромбами стоят холодные жаровни. Нужен огонь фонаря, искра посоха или горящее масло. Пока горят любые три, стража у вас в долгу. Только один раз.",[["track:fires","Ближайший тёмный огонь"],BYE])
        "favour","absolve":
            if not favour() or not speaker.get("guard",false):return
            if cmd=="favour":
                _flag("mandate")
                _finish("Дозор выдал грамоту Палаты мер")
            else:
                g.watch.clear_record()
                _finish("За огни на трактах вам простили штраф")
            _flag("favour")
        "work":
            _flag("promise")
            if g.names.gone("enna"):
                _one("Без лоцмана","За Энну придётся говорить тебе. Возьми книгу и дёрни цепь в Палате мер.");return
            _say("Голос с пристани","Ищите лоцмана Энну у западной кромки рынка в Порту Соли. После заката она оставляет причал и уходит к торговым рядам.",[["track:harbor","Отметить на карте"],BYE])
        "routes":_say("Двери Палаты мер","С площади виден главный вход, на восточной стене есть трап. Внутри найдёшь весы, ключника и старый засов. Писарь выдаёт разрешение за шесть искр или за копию из лоцманской.",[["track:harbor","Отметить порт"],BYE])
        "code":_one("Дозор","Свидетели зовут стражу, но для этого им надо увидеть тебя. Прячься в тени, пригнись и погаси фонарь. Отвлеки стражу камешком. Когда выйдет время розыска, штраф сгорит.")
        "writ","buy":
            if g.flags.has("mandate"):return
            if cmd=="writ" and not g.flags.has("story_pilot"):return
            if cmd=="buy":
                if g.ash<6:_finish("Не хватает искр");return
                g.ash-=6
            _flag("mandate")
            _finish("Грамота Палаты мер получена")
        "sell","public":
            if not g.flags.has("ledger") or (cmd=="public" and g.names.gone("enna")):return
            g.flags.erase("ledger")
            if cmd=="public":
                _flag("testified")
                g.watch.clear_record()
                g.ash+=5
                g.life.unlatch(g.life.cargo.portcullis)
                _finish("Имена оглашены. Лавки снизили цены. Искры +5")
            else:
                _flag("sold")
                g.ash+=12
                _finish("Книга продана. Пошлины выросли. Искры +12")
            # Exchanging ledger for sold/testified may leave the flag count
            # unchanged. Deliver the reward now, before the next autosave.
            g.bag.settle()
        "chords":
            _flag("overtone")
            _say("Не поднимать посох","Собери голоса ветра, камня и памяти. Затем настрой камертоны в Тихом хоре, Литейной и Палате звёзд. Услышав созвучие, Олений король согласится говорить.",[["v:contracts","Показать путь"],BYE])
        "contracts":g.journal_tab=2;g.menu("journal")
        "water","oil","heal":
            var fee:=0 if cmd=="water" else market()
            if g.ash<fee:_finish("Не хватает искр");return
            if cmd=="heal":
                if g.vials>=g.capacity():_finish("Фляга полна");return
                g.vials+=1
            elif not g.life.supply(cmd):g.menu("play");return
            g.ash-=fee
            _finish({"water":"В руках кувшин воды","oil":"В руках масло","heal":"Настой получен"}[cmd])
        "pay":
            if g.ash<g.watch.fee():
                g.watch.escape()
                _finish("Мало искр. Скройтесь и переждите розыск.")
                return
            g.ash-=g.watch.fee()
            g.watch.clear_record()
            _finish("Дозор отозван")
        "return":
            if not g.flags.has("ledger"):return
            g.flags.erase("ledger")
            g.flags.erase("gone/register")
            var item:Dictionary=g.life.cargo.register
            item.spent=false
            g.life._show(item,true)
            g.watch.clear_record()
            _finish("Книга возвращена в архив. Розыск снят.")
        "run":
            g.watch.escape()
            _finish("Скройтесь за стеной или в пару")

func contracts() -> Array:
    var ledger:="Энна у причала просит добыть книгу с севера площади. Вход с улицы или с трапа за восточной башней."
    if g.flags.has("mandate"):ledger="Грамота открывает решётку в центре Палаты мер. Книга лежит на столе у северного витража."
    if g.bag.quantity(20)>0:ledger="Отмычки открывают центральную решётку. Вынесите книгу из архива на рынок."
    if g.flags.has("ledger"):ledger="Книга у вас. Откройте правду Энне у западных причалов или продайте сборщику Брину."
    if g.flags.has("testified"):ledger="Имена оглашены. Порт знает правду, дозор отозван. В лавках дают скидку."
    if g.flags.has("together"):ledger="Вместе с Энной выступили горожане. Она сохранила место, сборы отменены."
    if g.flags.has("sold"):ledger="Книга продана сборщику. Торговцы повысили цены. Энна помнит ваш выбор."
    if g.names.gone("brin") and g.flags.has("ledger"):ledger="Огласите имена с Энной у причала. Сборщик погиб, но уцелевшие писари ещё могут выкупить книгу."
    if g.names.gone("brin") and g.names.gone("kus") and g.names.gone("scribe") and g.flags.has("ledger"):ledger="Больше некому выкупить книгу. Огласите имена с Энной у причала."
    var peaceful:=0
    for a in g.combat.units:
        if g.flags.has("spared/"+a.id):peaceful+=1
    var song:="Настройте три камертона и соберите три голоса. В тронном зале ответьте королю созвучием вместо боя."
    if g.flags.has("accord"):song="Король услышал вас. Теперь его голос вплетён в созвучие. Мирно отпущено духов: %d."%peaceful
    elif g.flags.has("lord"):song="Корона уже пала. Камертоны всё ещё помогают отпускать духов. Мирно отпущено: %d."%peaceful
    return [
        g.names.port_task() if g.names.gone("enna") else ["Дважды проданные",ledger,"person/enna" if g.flags.has("ledger") or not g.flags.has("promise") else "harbor",g.flags.has("testified") or g.flags.has("sold")],
        ["Три камертона  ·  %d / 3"%harmony(),song,"king",g.flags.has("lord")],
        ["Прилив","Окатите духа водой и подойдите, чтобы отпустить его с миром." if g.flags.has("tide") else "Разбейте кувшин воды у камертона Тихого хора. Источник воды — у колонн.","ruins",g.flags.has("tide")],
        ["Жар","Заманите духа к пылающему разливу или жаровне и отпустите его." if g.flags.has("heat") else "В Литейной разлейте масло у камертона под янтарными зубцами. Подожгите его фонарём или посохом.","kilns",g.flags.has("heat")],
        ["Вес неба","Крадитесь. Вы можете отпускать духов со спины, пока они вас не заметили." if g.flags.has("sky") else "В Палате звёзд положите ящик на латунный диск правее камертона. Вернитесь к камертону.","stars",g.flags.has("sky")],
        patrol_entry()]
