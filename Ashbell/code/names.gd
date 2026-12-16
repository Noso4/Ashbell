extends RefCounted
## There is only one record per person: a death cannot be undone by a change
## of area, a new work shift or the player's return to a shrine. The watch
## owns the living patrol; this book keeps the wounds and the places of loss.
var g
var cast:Dictionary={}
var stones:Dictionary={}
var last:Dictionary={}
var show_for:=0.
const WAYFARERS=["roadkeeper","miller","widow"]
const LEAVE=["resume","Отойти"]
const TRACES={
    "roadkeeper":"Под красным капюшоном — дощечка караульного. Три насечки: обитель, склеп, усадьба. На обороте просьба позвать отца порывом с середины Моста ангелов.",
    "miller":"Замерла рука, которая чертила здешние берега. На плане Синей чаши не хватает одного листа. Его унесли в пещеру на северном берегу.",
    "widow":"На тёмном стекле отпечаток маленькой ладони. В западной библиотеке остался дневник Мирены, в восточной — письмо короля. Вместе они укажут, чьё имя стёрли на кладбище.",
    "enna":"В подкладке карты зашит список погибших моряков. Его можно огласить без лоцмана: отнести книгу долгов к сигнальной цепи в Палате мер.",
    "brin":"У связки долговых бирок нет хозяина. Продавать книгу теперь некому, кроме оставшихся писарей.",
    "snail":"На обороте накладной Улит перечислил тех, кто дважды разгружал один корабль. Эта бумага заменит его показание.",
    "kus":"Чернила в дорожной склянке ещё не высохли. Подлинник расписки заменит устное показание писаря.",
    "vela":"В журнале две смены подписаны одной рукой. Дозорная хранила доказательство, что платила за мёртвого напарника.",
    "dove":"Три зарубки по краю хлебной лопаты. Сколько раз уже повторялось это утро?",
    "ava":"На краю певческой книги расплылся нотный знак. Вода из источника разбудит камертон Тихого хора.",
    "theo":"На медном крючке висит чистое полотенце. На этом крючке когда-то висело твоё имя.",
    "cherry":"В горсти земли — две вишнёвые косточки. Если утро вернётся, здесь будет сад.",
    "lime":"Весы на этот раз сошлись. На одной чаше липовый цвет, на другой — крошечное кольцо.",
    "ram":"В обходной книге пустая строка. Следующая смена начнётся без Барана.",
    "kar":"От фартука литейщика пахнет дымом. На бирке: «Масло на камень. Потом свет». В литейной остался пресс.",
    "fil":"Медный свисток забит воском. У сторожа был свой способ пережить тихую ночь.",
    "iona":"В последнем расчёте Ионы противовес равен обычному ящику. Восточный диск способен удержать ноту без звездочёта.",
    "lute":"Под крышкой кружки спрятана записка: «Кто вернётся последним, погасит огонь».",
    "roan":"В сумке гонца — конверт с отпечатком обожжённого пальца. На нём мука из пекарни. Адресат — Аня, мать Рыжего.",
    "watch":"Фрол вышивал на подкладке плаща звёзды. Одной не хватает.",
    "mint":"Мята перевязывала букеты синей ниткой. Конец нитки остался в траве.",
    "ashore":"Сеть заштопана на совесть. Завтра никто не выйдет ставить её до рассвета.",
    "toma":"На дне мешка лежит деревянная птичка. На её клюве белая пыль.",
    "keeper":"Под пряжкой — отмычки. Они откроют и засовы домов, и решётку Палаты мер.",
    "duty":"На конце фитиля капля чёрного масла. Последний обход Осы окончен.",
    "scribe":"Лист оборван на полуслове. Даже в последней ведомости Орс оставил место для чужой подписи.",
    "host_baker":"Печь ещё держит тепло. У окна пустует чашка с отколотой ручкой.",
    "host_haven":"Паломник собирал песок с разных берегов в одну склянку. Теперь его не разделить.",
    "host_pilot":"Под ногтем на рукавице — воск лоцманской печати. Копия реестра осталась на столе.",
    "host_tea":"В остывшей заварке плавает лепесток. Лёля говорила, что это к гостям.",
    "host_pell":"Последняя прядь шерсти окрашена только наполовину. Другая половина белая, как первый снег."
}

func prepare(game):
    g=game
    for id in WAYFARERS:cast[id]=g.entity_by_id[id]
    for a in g.watch.people.values():cast[a.id]=a
    assert(cast.size()==TRACES.size())
    restore({})

func gone(id:String) -> bool:return g.flags.has("lost/"+id)
func known(id:String) -> bool:return g.flags.has("named/"+id)
func written() -> int:
    var n:=0
    for id in stones:
        if known(id):n+=1
    return n
func complete() -> bool:return not stones.is_empty() and written()==stones.size()
func short_name(id:String) -> String:return cast[id].name.get_slice(",",0)
func recorded() -> Array:
    # Keep the same order on either side of a JSON round trip.
    return cast.keys().filter(func(key):return stones.has(key))

func living_guard() -> bool:
    for a in g.watch.people.values():
        if a.guard and a.zone==0 and not gone(a.id):return true
    return false

func state() -> Dictionary:
    var result:={}
    for a in cast.values():
        if a.hp>=a.max_hp:continue
        var p:Vector3=stones[a.id].spot if gone(a.id) else a.node.position
        result[a.id]=[a.hp,p.x,p.y,p.z]
    return result

func restore(data:Dictionary):
    last={}
    show_for=.0
    for e in stones.values():
        e.node.visible=false
        e.node.queue_free()
    stones.clear()
    for a in cast.values():
        var info:Array=data.get(a.id,[])
        enlist(a,info)

func enlist(a:Dictionary,info:Array=[]):
    cast[a.id]=a
    if a.k=="npc":a.high=a.size
    a.max_hp=94. if a.get("guard",false) else (73. if a.k=="npc" else 58.)
    a.ache=.0
    a.hp=clampf(info[0],1.,a.max_hp) if info.size()==4 else a.max_hp
    a.alive=not gone(a.id)
    if a.k=="person":a.live=a.alive
    if not a.alive:
        var p:Vector3=a.node.position
        if info.size()==4:p=Vector3(info[1],info[2],info[3])
        _leave(a,p)

func _leave(a:Dictionary,where:Vector3):
    a.hp=.0;a.alive=false
    a.node.visible=false
    if a.k=="person":
        a.live=false
        a.shadow.visible=false
        a.sees=false
        a.chase=.0
        a.seek=.0
        a.suspicion=.0
        g.watch.local.erase(a)
        if is_same(g.pact.speaker,a):g.pact.speaker={}
    else:
        a.active=false;a.visible=false
        a.grounding.visible=false
    var key:String=a.id
    var model:String="tribute" if known(key) else "token"
    var node=g.land.model(model,where,1.,a.zone)
    node.rotation.y=sin(where.x+where.z)*.51
    # The same journal, lantern, badge or flower the living figure carried.
    # Child of the slate: lighting the candle cannot replace it, and a new
    # journey removes both meshes together, even in an unloaded room.
    var keepsake:=MeshInstance3D.new()
    var mark:Dictionary=g.land.carvings["mark_"+a.get("model",key)]
    keepsake.mesh=mark.mesh
    keepsake.material_override=g.land.material(mark.kind,0,Vector4.ZERO,a.zone!=0)
    keepsake.position=Vector3(-.11,.155,.092)
    keepsake.scale=Vector3.ONE*.8
    keepsake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    keepsake.visibility_range_end=node.visibility_range_end
    node.add_child(keepsake)
    stones[key]={"id":"last/"+key,"k":"relic","who":key,"live":true,"zone":a.zone,"spot":where,"node":node,"xy":Vector2(where.x,where.z)}
    if g.tracking in ["person/"+key,"place/"+key] or (key=="roadkeeper" and g.tracking=="dawn" and not g.flags.has("met_rada")):
        g.tracking="last/"+key
        g.waypoint=Vector2(where.x,where.z) if a.zone==0 else g.entity_by_id[g.ENTRIES[a.zone]].xy

# A person must actually be in the path of a spell. Never snap to someone
# alongside an enemy. Also suppress enemy aim assistance through a bystander.
func in_front(eye:Vector3,ray:Vector3,limit:float) -> bool:
    for a in cast.values():
        if a.zone!=g.land.zone or not a.alive or not a.node.visible:continue
        var v:Vector3=a.node.position-eye
        var along:float=(v.x*ray.x+v.z*ray.z)/maxf(.001,ray.x*ray.x+ray.z*ray.z)
        if along<.0 or along>limit:continue
        var q:Vector3=ray*along-v
        if q.x*q.x+q.z*q.z<(.194 if a.k=="npc" else .139) and q.y>.015 and q.y<a.high+.036:return true
    return false

func contact(point:Vector3,power:float) -> bool:
    for a in cast.values():
        if a.zone!=g.land.zone or not a.alive or not a.node.visible:continue
        var v:Vector3=point-a.node.position
        if v.y<.015 or v.y>a.high+.036 or v.x*v.x+v.z*v.z>(.194 if a.k=="npc" else .139):continue
        hurt(a,power)
        return true
    return false

func fire(point:Vector3):
    for a in cast.values():
        if a.zone!=g.land.zone or not a.alive or not a.node.visible:continue
        if a.node.position.distance_squared_to(point)>1.26:continue
        if not g.land.trace(point+Vector3.UP*.6,a.node.position+Vector3.UP*.65,.48):continue
        hurt(a,4.,true)

func hurt(a:Dictionary,amount:float,burning:=false):
    if not a.alive or a.zone!=g.land.zone or amount<=.0 or not a.node.visible:return
    var p:Vector3=a.node.position
    var at:=Vector2(p.x,p.z)
    var fresh:bool=a.hp==a.max_hp
    a.hp=maxf(.0,a.hp-amount)
    a.ache=.21
    g.combat.hit_flash=.136
    g.combat.danger=maxf(g.combat.danger,1.16)
    g.dirty=true
    if a.hp>.0:
        last=a;show_for=2.84
        if fresh or (not burning and g.watch.alarm<=.0):g.watch.crime(at,1)
        if not burning or fresh:
            g.sound.at("ward",p,.48,.94)
            g.watch.hear(at,18.4)
        if a.k=="person" and not a.guard:
            a.pause=.0;a.seek=3.41;a.flee=true
            a.memory=at+g.pos.direction_to(at)*5.26
            a.waypoints.clear()
        if fresh:g.toast("Под ударом: "+short_name(a.id)+"   ·   Гибель необратима",2.31)
        return
    g.flags["lost/"+a.id]=true
    _leave(a,p)
    last={};show_for=.0
    # Remove the victim from the witness list before looking for a report.
    g.watch.crime(at,4)
    g.watch.hear(at,21.)
    g.combat.burst(p+Vector3.UP*.66,false,9)
    g.sound.play("wind1",.61,.53)
    g.sync_entities()
    g.toast("Больше нет: "+short_name(a.id)+"   ·   Осмотрите оставленные вещи",3.6)

func tick(dt:float):
    show_for=maxf(.0,show_for-dt)
    if show_for<=0. or (last and last.zone!=g.land.zone):last={}
    for a in cast.values():
        if a.ache>0.:a.ache=maxf(.0,a.ache-dt)

func offer(prior:Dictionary) -> Dictionary:
    var result:=prior
    var best:=.57 if prior else 1.85
    for e in stones.values():
        if e.zone!=g.land.zone or e.xy.distance_squared_to(g.pos)>8.1:continue
        var score:float=g.life._reach(e.spot+Vector3.UP*.32,2.97,.44,.62)
        # If two people fell on the same path take the unread name first.
        if not known(e.who):score-=.11
        if score<best:
            result=e
            best=score
    return result

func inscription(e:Dictionary) -> String:
    return ("Память · " if known(e.who) else "Личные вещи · ")+short_name(e.who)

func _say(title:String,text:String,choices:Array):
    g.story.say(title,text,choices,"relic")

func greeting(a:Dictionary) -> String:
    if a.hp>=a.max_hp:return a.name
    var label:="Помочь" if g.vials>0 else "Ранение"
    return "%s · %s · %d/%d"%[label,short_name(a.id),ceili(a.hp),a.max_hp]

func aid(a:Dictionary) -> bool:
    if a.hp>=a.max_hp or not a.alive:return false
    var choices:=[["n:speak/"+a.id,"Поговорить"],LEAVE]
    var line:="Рана ещё открыта. В вашей фляге не осталось настоев."
    if g.vials>0:
        line="Рана ещё открыта. Можете отдать один настой. Это не отменит розыска."
        choices.push_front(["n:mend/"+a.id,"Перевязать рану   ·   Настой −1"])
    if a.k=="person":g.pact.speaker=a
    g.story.say(short_name(a.id),line,choices,"citizen" if a.k=="person" else a.id)
    return true

func recall(id:String):
    if not known(id) or not stones.has(id):return
    _say("Память · "+short_name(id),TRACES[id],[["journal_notes","К записям"],["track:last/"+id,"Отметить место"]])

func inspect(e:Dictionary):
    var id:String=e.who
    if not stones.has(id) or not is_same(e,stones[id]) or e.zone!=g.land.zone:return
    var line:String=TRACES[id]
    var options:=[LEAVE]
    if not known(id):
        g.flags["named/"+id]=true
        e.node.mesh=g.land.carvings.tribute.mesh
        g.dirty=true
        g.sound.play("leaf",.53,.75)
        if id in g.echoes.CLERKS and not g.flags.has("witness/"+id):g.flags["copy/"+id]=true
        if id=="keeper":g.flags.kit_watch=true
        if id in ["ava","iona","kar"]:g.flags.overtone=true
    match id:
        "roadkeeper":
            if g.flags.has("kept_vow"):line="В журнале последней смены рядом стоят две подписи. Больше никто не ждёт на мосту."
            elif g.flags.has("old_clasp"):
                line="На месте смотрительницы осталась только застёжка от плаща. Сюда подходит пряжка её отца."
                options.push_front(["n:clasp","Застегнуть красный плащ"])
            else:
                g.flags.vow=true
                options.push_front(["track:road","Отметить Мост ангелов"])
        "miller":
            if g.flags.has("savva_done") or g.flags.has("drift"):line="Кто-то поставил на плане маленький крестик. Здесь когда-то был дом."
            elif g.flags.has("azure"):
                line="У пристани Синей чаши лежит записка Энно. Отнесите туда промокшую карту. Пускай на этот раз она сама найдёт дорогу."
                options.push_front(["track:place/ship","Отметить пристань"])
            else:options.push_front(["track:blue","Отметить пещеру"])
        "widow":
            if g.flags.has("memory"):line="От стекла пахнет ивовой корой. Голос памяти остался с вами. Мирена больше не услышит ответа."
            elif g.flags.has("diary") and g.flags.has("mirror"):options.push_front(["track:place/memorial","Отметить стёртое имя"])
        "roan":
            if not g.flags.has("letter_delivered"):
                g.flags.letter=true
                options.push_front(["track:place/baker","Отнести письмо в пекарню"])
            else:line="В сумке остался один мятый конверт. Он пуст."
        "host_baker":
            if g.flags.has("letter") and not g.flags.has("letter_delivered"):options.push_front(["n:mail","Оставить конверт у печи"])
        "enna":
            if g.flags.has("testified") or g.flags.has("sold"):line="Море давно смыло чернила. С этой страницы уже ничего не прочесть."
            else:options.push_front(["track:place/scales","Отметить Палату мер"])
    g.bag.settle()
    _say(short_name(id)+"  ·  "+str(written())+" / "+str(stones.size()),line,options)

func page(id:String) -> bool:
    if id=="memorial" and gone("widow") and not g.flags.has("memory"):
        if not (g.flags.has("diary") and g.flags.has("mirror")):
            _say("Стёртая буква","Кто-то хотел забыть это имя. Прочтите оба свидетельства в поместье Мирены: её дневник слева и письмо короля справа.",[["track:home","Отметить поместье"],LEAVE])
        else:
            _say("Стёртая буква","В прорези камня стоит вода. На ней отражаются плакучие ветви, хотя рядом нет ни одного дерева. Вырежьте имя дочери Мирены и короля.",[["n:miss","Марен"],["n:iva","Ива"],["n:miss","Лада"],LEAVE])
        return true
    if id=="ship" and gone("miller") and g.flags.has("azure") and not g.flags.has("savva_done") and not g.flags.has("drift"):
        _say("Бумажная лодка","В записке Энно просит показать отцу карту. У мельницы больше никто не ждёт. На пристани под доской зажат ремень от фляги с одним целым гнездом.",[["n:chart","Сложить карту лодкой и спустить на воду"],LEAVE]);return true
    return false

func gust():
    _say("За старшего","«А ты не Рада. Я ведь её шаги за версту знаю. Кто у перил?» На воде рядом с вашим отражением дрожит красное пятно.",[["n:relieve","Она с тобой. Можете оба идти."],["n:post","Смены не будет. Я заступаю навсегда."],LEAVE])

func raise_signal() -> bool:
    var choices:=[LEAVE]
    var heading:="Последняя смена"
    var line:="Три огня на трактах. В латунной коробке дозора лежит последняя печать."
    if not living_guard() and g.pact.favour():
        if not g.flags.has("mandate"):choices.push_front(["n:writ","Снять грамоту со стены"])
        choices.push_front(["n:amnesty","Списать штрафы в книге дозора"])
    if gone("enna") and g.flags.has("ledger"):
        heading="Вместо лоцмана"
        line="Цепь поднимает сигнальный огонь над улицей. Если прибить листы долговой книги к створкам Палаты, убирать их придётся при всём порте."
        choices.push_front(["n:posters","Прибить листы и дёрнуть цепь"])
    if choices.size()==1:return false
    _say(heading,line,choices)
    return true

func action(id:String):
    if g.mode!="talk" or not g.story.actions.any(func(row):return row[0]=="n:"+id):return
    g.dirty=true
    if id.begins_with("mend/") or id.begins_with("speak/"):
        var a:Dictionary=cast[id.get_slice("/",1)]
        if not a.alive or a.zone!=g.land.zone:return
        if id.begins_with("mend/"):
            if g.vials<1 or a.hp>=a.max_hp:return
            g.vials-=1;a.hp=a.max_hp;a.ache=.0
            g.sound.play("heal",.54,.78)
            g.toast("Рана затянулась  ·  "+short_name(a.id))
            g.menu("play")
        elif a.k=="npc":g.story.dialogue(a.id)
        else:g.pact.talk(a)
        return
    match id:
        "miss":_say("Чужое имя","Камень не принимает резца. Вспомните дерево под окном из дневника Мирены.",[LEAVE])
        "iva":
            g.flags.carved=true
            g.story.collect("memory")
            _say("Ива","Вода выбегает по свежим буквам. Голос памяти звучит не в доме, а в земле. Теперь имя девочки сможет прочесть любой, кто сюда придёт.",[LEAVE])
        "relieve","post":
            g.flags.old_clasp=true
            if id=="relieve":g.flags.relieved=true
            _say("Пустой пост","Два стука за рекой. Третий отвечает у вас за спиной. На перилах осталась пряжка. Верните её к плащу Рады.",[["track:last/roadkeeper","Найти красный плащ"],LEAVE])
        "clasp":
            g.flags.kept_vow=true;g.flags.empty_post=true
            _say("Смена сдана","Ветер расправляет рукава. Смотрительнице больше не придётся ждать. На этот раз пряжка остаётся на плаще.",[LEAVE])
        "chart":
            g.flags.drift=true;g.vials=g.capacity()
            _say("Последний рейс","На бумажной лодке зажигается крошечное окно. Лодка медленно поворачивает к мельнице. Старый ремень вмещает ещё один настой.",[LEAVE])
        "mail":
            g.flags.letter_delivered=true;g.flags.last_loaf=true;g.flags.empty_seat=true
            _say("Пустое место","Вы открываете конверт. Пока читаете вслух, в печи потрескивает последняя головня. На краю чашки оседает мука.",[LEAVE])
        "amnesty":
            if not g.pact.favour():return
            g.flags.favour=true
            g.watch.clear_record()
            _say("Последняя смена","Вы ставите печать в книге штрафов и оставляете её следующему караулу. Если он когда-нибудь придёт.",[LEAVE])
        "writ":
            if not g.pact.favour():return
            g.flags.mandate=true;g.flags.favour=true
            _say("Последняя смена","Печать ещё действительна. Покажите её у центральной решётки.",[LEAVE])
        "posters":
            if not g.flags.has("ledger"):return
            g.flags.printed=true
            g.flags.erase("ledger")
            g.flags.testified=true
            g.watch.clear_record()
            g.life.unlatch(g.life.cargo.portcullis)
            g.sound.play("wind1",.87,.71)
            _say("Открытая книга","Огонь видно даже с пустой пристани. На первой странице больше нет долгов — только имена. Решётку больше не запирают.",[LEAVE])
    g.bag.settle()

func memory_task() -> Array:
    if g.flags.has("memory"):return ["Голос памяти остался с вами. В поместье больше никто не ждёт.","home"]
    if not g.flags.has("diary"):return ["Мирены нет. В поместье прочтите дневник слева от входа и письмо короля справа.","home"]
    if not g.flags.has("mirror"):return ["Нужно второе свидетельство. Прочтите письмо в восточной библиотеке поместья.","home"]
    return ["Впишите имя дочери Мирены на камне у старых могил к востоку от Златолесья.","place/memorial"]

func threads(book:Array) -> Array:
    if gone("roan") or gone("host_baker"):
        var done:bool=g.flags.has("letter_delivered")
        var message:="Письмо прочтено. В пекарне одним голосом меньше."
        var where:="place/baker"
        if not done:
            if not g.flags.has("letter"):
                message="Разыщите сумку погибшего гонца." if gone("roan") else "Попросите у Рыжего его последнее письмо для Ани."
                where="last/roan" if gone("roan") else "person/roan"
            else:message="Оставьте последнее письмо у вещей Ани в пекарне." if gone("host_baker") else "Аня ждёт сына. Отнесите ей его письмо в пекарню."
        book[0]=["Пустое место",message,where,done]
    if gone("roadkeeper"):
        var post:="last/roadkeeper"
        var line:="Прочтите дощечку смотрительницы у её красного плаща."
        if g.flags.has("vow"):line="Вызовите ветер на Мосту святынь от имени Рады.";post="road"
        if g.flags.has("old_clasp"):line="Застегните пряжкой плащ погибшей Рады.";post="last/roadkeeper"
        if g.flags.has("kept_vow"):line="На обоих концах моста теперь тихо."
        book[1]=["Пустой пост",line,post,g.flags.has("kept_vow")]
    if gone("enna"):book[2]=port_task()
    elif not book[2][3]:
        for id in g.echoes.CLERKS:
            if gone(id) and g.echoes.witnesses()<2:
                book[2][1]="Показания заменят документы из вещей погибших. Двух свидетельств достаточно."
                if not known(id):book[2][2]="last/"+id
    if gone("widow"):
        var task:=memory_task()
        book[3]=["Стёртая буква",task[0],task[1],g.flags.has("memory")]
    if stones:
        var count:=written()
        var route:="king"
        var text:="У окна рассвета можно прочесть имена вместо клятвы."
        for id in recorded():
            if not known(id):
                route="last/"+id
                text="Осмотрите вещи погибших. Первое незаписанное имя: "+short_name(id)+"."
                break
        if g.has_ending():text="Судьба долины уже решена. Имена можно перечитать в записях."
        book.append(["Имена на воде  ·  %d / %d"%[count,stones.size()],text,route,count==stones.size()])
    return book

func port_task() -> Array:
    var end:bool=g.flags.has("testified") or g.flags.has("sold")
    var line:="Энна погибла. Заберите книгу долгов и огласите имена у сигнальной цепи в Палате мер."
    if g.flags.has("ledger"):line="В Палате мер дёрните сигнальную цепь к западу от входа в архив."
    if end:line="Книга продана. Долги перешли в другие руки." if g.flags.has("sold") else "Долговую книгу больше не скрыть. Имя лоцмана осталось в ней последним."
    return ["Вместо лоцмана",line,"place/scales",end]

func epilogue() -> String:
    var list:=PackedStringArray()
    for id in recorded():
        list.append(short_name(id))
        if list.size()==3:break
    var names:=", ".join(list)+("…" if stones.size()>3 else ".")
    if g.flags.has("rollcall"):
        var after:="Утром у реки зажигают свечи. В домах остаются пустые места."
        if stones.size()==cast.size():after="Наутро вы обходите весь берег с огнём. Некому передать свечу."
        elif g.flags.has("printed"):after="Ветер несёт к воде страницы долговой книги. На них тоже остались имена."
        return names+" На каждое имя вода отвечает кругом. Вы не надеваете корону. Отныне ваш долг — вести книгу тех, кто не вернулся. "+after
    var line:="Первый свет касается пустых порогов. " if g.flags.has("freed") else "Ночь осталась. Вы носите корону и каждую смену повторяете имена. "
    line+=names
    if gone("roadkeeper"):line+=" С моста никто не машет в ответ."
    if gone("widow"):line+=" На камне блестит имя Ивы." if g.flags.has("carved") else " В доме Мирены закрыты ставни."
    if g.flags.has("printed"):line+=" Обрывки книги ещё висят на дверях Палаты."
    if g.flags.has("drift"):line+=" Бумажная лодка дошла до мельницы."
    if g.flags.has("empty_seat"):line+=" У печи лежит письмо."
    return line
