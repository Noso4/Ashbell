extends RefCounted
## Quest state is a set of durable facts. The three voices may be found in any order.
var g
var heading:=""
var body:=""
var portrait:=""
var actions:=[]
var last_altar:=""
var last_source:=""
const VOICES=["wind", "memory", "stone"]
const VERSES=[3,1,2]
const LABELS={"wind":"Ветер", "memory":"Память", "stone":"Камень"}
const NOTES={
    "last_loaf":["Письмо в муке","«Аня, ты по привычке ставишь мне чашку на край стола. Передвинь её на ладонь вправо. У нашего мальчика, как и у меня, левая рука главная. Поцелуй его за меня. Твой Гриша»."],
    "old_clasp":["Смена на мосту","Два коротких удара по перилам, затем один долгий. Так отец Рады отзывался из тумана. На ободке пряжки — три маленькие вмятины."],
    "tune":["Плита обители", "Три следа остались за озером.\nПервым вышел Зверь, и трава примялась.\nЕго догнал Ветер, и трава поднялась.\nПоследним пришёл Лёд и запомнил каждый стебель.\n\nПроведи свет по их пути."],
    "candle":["Смятый лист", "Помнишь, как мы прятали в гробницах свечи? Из девяти горит только одна. Под ней всё ещё ходит цепь. От входа держись левой стены и иди на огонь.\n\nСмотритель склепа, последний обход"],
    "ship":["Последний рейс", "Под северной стеной озера, в чёрном зеве пещеры, я видел свет. Положил отцовскую карту на камень и двинулся к нему. Услышу ли я ещё скрип мельничного колеса?\n\nЭнно, сын Саввы"],
    "memorial":["У надгробия", "Здесь не растут деревья. Мирена просила посадить одно — с ветками до самой земли, как у реки. Имя ребёнка кто-то стёр с камня. Осталась лишь первая буква: И."],
    "ash":["Печать огня", "Мы разжигали этот огонь затемно, чтобы мёртвые видели берег. Когда король закрыл окно рассвета, покойники начали приходить в наши дома. Теперь держим огонь, чтобы они знали дорогу назад."],
    "gateway":["У каменных врат", "Голос ветра — в поющей обители на западе. Голос памяти — у хозяйки дома за багровой оградой. Голос камня — в глубине склепа. Врата собора открыты. Но без всех трёх окно рассвета не откроется."],
    "chainhint":["Письмо привратника", "За решёткой лежит осколок с голосом камня. Лебёдку я перенёс в западный рукав. Если идёшь от входа, поверни налево на первом перекрёстке, минуй два саркофага. Ищи медную рукоять на крайней опоре."],
    "diary":["Из дневника Мирены", "Маленькая Ива родилась во время весеннего разлива. Король назвал её в честь дерева под окном. Теперь на этом месте стоит часовня. Я всё ещё помню шелест, но уже не слышу её смеха.\n\nЧернила расплылись от слёз."],
    "mirror":["Письмо в рамке", "Мирена, я отдал окну вчерашний день, чтобы завтрашний никогда не наступил. Пожалуйста, не заговаривай с нашей дочерью, если услышишь её за дверью. Там больше нет живых.\n\nТвой король"],
    "azure":["Промокшая карта", "Синие линии дрожат на бумаге. На обороте — старая мельница и две фигурки на крыльце. Под рисунком выведено: «Отец, я дошёл до света. Мне здесь не страшно».\n\nСтоит отнести карту Савве на мельницу."]
}

func prepare(game):g=game

func voices() -> int:
    var n:=0
    for key in VOICES:
        if g.flags.has(key):n+=1
    return n

func objective() -> String:
    if g.has_mark:
        if g.tracking.begins_with("last/"):return "Личные вещи · "+g.names.short_name(g.tracking.get_slice("/",1))
        if g.tracking.begins_with("signal_"):return "Разожгите жаровню под медным ромбом"
        if g.tracking.begins_with("person/"):return "Встреча: "+g.watch.people[g.tracking.get_slice("/",1)].name
        if g.tracking.begins_with("place/"):return g.entity_by_id[g.tracking.get_slice("/",1)].name
        if g.tracking=="road" and g.flags.has("vow") and not g.flags.has("old_clasp"):return "Призвать ветер на Мосту святынь"
        if g.tracking=="harbor":return "Палата мер на севере портовой площади"
    if g.flags.has("rollcall"):return "Имена отданы реке"
    if g.flags.has("freed"):return "Долина услышала рассвет"
    if g.flags.has("oath"):return "Вы храните вечную ночь"
    if voices()==3 and g.flags.has("lord"):return "Решите судьбу долины у окна рассвета"
    if voices()>=3:return "Войдите в замок Иглы Затмения"
    if g.names.gone("widow") and not g.flags.has("memory"):
        return "Верните имя на камень у могил" if g.flags.has("diary") and g.flags.has("mirror") else "В поместье остались дневник и письмо"
    if not g.names.gone("roadkeeper") and not g.flags.has("met_rada") and voices()==0:return "Найдите Раду на дороге в Златолесье"
    return "Верните голоса долине: %d из 3"%voices()

func tasks() -> Array:
    var log=[]
    if g.has_ending():
        log.append(["За рассветным стеклом","Дороги остались открыты. Ищите записи, реликвии и незажжённые святилища.","dawn",true])
    elif g.names.gone("roadkeeper"):
        log.append(["Три насечки","Вещи смотрительницы остались на дороге в Златолесье. Найдите три голоса по её дощечке.","last/roadkeeper",g.names.known("roadkeeper")])
    elif not g.flags.has("met_rada"):
        log.append(["Смотрительница","На дороге в Златолесье стоит женщина в красном капюшоне. Она знает, почему не наступает завтра.","dawn",false])
    if voices()==3:
        var text:="Поднимитесь к Оленьему королю. Можно сразиться с ним или настроить три камертона в поручениях."
        if g.flags.has("harmony"):text="Когда король обратится к вам, ответьте созвучием. Посох можно не поднимать."
        if g.flags.has("lord"):text="Поднимитесь к окну рассвета и решите судьбу долины."
        if g.has_ending():text="Вы оставили долине рассвет." if g.flags.has("freed") else "Вы дали клятву хранить ночь."
        if g.flags.has("rollcall"):text="Вместо короны вы приняли книгу имён."
        log.append(["Пепельный ветер",text,"king",g.has_ending()])
    for key in ["wind","stone","memory"]:
        var hint:=""
        var place:=""
        if key=="wind":
            place="ruin"
            hint="В Поющей обители прочтите надпись у входа. За ней три знака. Зажгите их в порядке, о котором говорит плита."
            if g.flags.has("tune"):hint="Коснитесь знаков по порядку: Зверь, Ветер, Лёд. Нужный голос появится под витражом у дальней стены."
            if g.flags.has("sung"):hint="У дальней стены обители, под цветным витражом, ждёт голос ветра."
        if key=="stone":
            place="crypt"
            hint="За кладбищем к востоку от деревни спуститесь в склеп. Лебёдка слева от основного прохода."
            if g.flags.has("winch"):hint="Решётка поднята. Возьмите голос камня с алтаря в дальней части склепа."
        if key=="memory":
            place="home"
            hint="В поместье на северо-востоке отыщите Мирену. Вспомните вместе, как звали её дочь."
            if g.flags.has("met_mirena"):hint="Поищите открытый дневник на столе в западной библиотеке и вернитесь к Мирене."
            if g.flags.has("diary"):hint="Скажите Мирене имя её дочери. Оно есть в дневнике — маленькая Ива."
        if g.flags.has(key):hint="Голос звучит в осколке вашего посоха."
        if key=="memory" and g.names.gone("widow"):
            var entry:Array=g.names.memory_task()
            hint=entry[0];place=entry[1]
        log.append(["Голос: "+LABELS[key].to_lower(),hint,place,g.flags.has(key)])
    if g.names.gone("miller"):
        var line:="Найдите в пещере на северном берегу Синей чаши карту сына Саввы."
        if g.flags.has("azure"):line="У причала Синей чаши прочтите «Последний рейс». Верните карту воде."
        var done:bool=g.flags.has("savva_done") or g.flags.has("drift")
        if done:line="На карте стоит крестик над последним домом."
        log.append(["Бумажная лодка",line,"place/ship" if g.flags.has("azure") else "blue",done])
    elif g.flags.has("met_savva") or g.flags.has("ship") or g.flags.has("azure"):
        var got:bool=g.flags.has("azure")
        log.append(["Лодочник", "Верните карту Савве на старой мельнице." if got else "Поищите в пещере на северном берегу Синей чаши карту сына Саввы.","mill" if got else "blue",g.flags.has("savva_done")])
    return log

func say(title:String,text:String,buttons:Array,who:String=""):
    heading=title
    body=text
    actions=buttons
    portrait=who
    g.menu("talk")

func archives()->Array:
    var ids:=[]
    for id in NOTES:
        if g.flags.has(id):ids.append(id)
    for e in g.entities:
        if e.k=="memento" and g.flags.has(e.id):ids.append(e.id)
    for owner in g.names.recorded():
        if g.names.known(owner):ids.append("last/"+owner)
    return ids

func record_title(id:String)->String:
    if id.begins_with("last/"):return "Память · "+g.names.short_name(id.get_slice("/",1))
    if NOTES.has(id):return NOTES[id][0]
    return g.entity_by_id[id].name

func read(id:String,from_journal:bool=false):
    if id.begins_with("last/") and from_journal:
        g.names.recall(id.get_slice("/",1));return
    if not NOTES.has(id):
        if from_journal and g.entity_by_id.has(id) and g.flags.has(id):
            var entry:Dictionary=g.entity_by_id[id]
            if entry.k=="memento":
                g.sound.play("leaf",.34)
                say(entry.name,entry.text,[["journal_notes","К записям"]],"note")
        return
    if not from_journal:
        g.flags[id]=true
        g.dirty=true
        g.sound.play("leaf",.6)
        if g.names.page(id):return
    var entry=NOTES[id]
    var line:String=entry[1]
    if id=="azure" and g.names.gone("miller"):line=line.replace("Стоит отнести карту Савве на мельницу.","Пора к записке на причале Синей чаши.")
    if id=="gateway" and g.names.gone("widow"):line=line.replace("у хозяйки дома за багровой оградой","в дневнике и письме из усадьбы")
    say(entry[0],line,[["journal_notes","К записям"]] if from_journal else [["resume","Свернуть запись"]],"note")

func dialogue(id:String):
    if g.names.gone(id):return
    last_source=id
    if id=="roadkeeper":
        var first:bool=not g.flags.has("met_rada")
        g.flags.met_rada=true
        g.dirty=true
        var text:="По утрам на мост приходит мой отец. Борода в инее, башмаки сухие. А мы ведь похоронили его прошлой зимой. Пока король держит ставни закрытыми, мёртвым отсюда не уйти."
        if not first:text="Слышишь, как поёт трава? Даже крошечная искра помнит свой голос. Отнеси искры к святыне — и посох станет сильнее."
        if g.has_ending():
            text="Этим утром мост был пуст. Спасибо, странник." if not g.flags.has("oath") else "Сегодня я сидела рядом с отцом на мосту. Мы смотрели, как над водой идёт снег из пепла."
        var promise:="Кого ты ждёшь на мосту?"
        if g.flags.has("vow"):promise="Напомни, как позвать отца."
        if g.flags.has("old_clasp"):promise="На мосту мне ответили."
        if g.flags.has("kept_vow"):promise="Как теперь твой отец?"
        if g.flags.has("relieved") and not first:text="Утром на мосту было так тихо, что я слышала, как с другого берега лает собака."
        say("Рада",text,[["rada_path","Как открыть окно рассвета?"],["e:rada",promise],["rada_light","Как узнать святилище?"],["resume","Попрощаться"]],id)
        if first:
            g.flags.gift=true
            g.ash+=2
            g.toast("Дар Рады: две искры",3.5)
    if id=="miller":
        g.flags.met_savva=true
        g.dirty=true
        if g.flags.has("savva_done"):
            say("Савва","Даже у самой глубокой пещеры бывает выход. Теперь я дорисую западный берег.",[["savva_map","Что будет на новой карте?"],["resume","Счастливого пути"]],id)
        elif g.flags.has("azure"):
            say("Савва","Его почерк! Видишь этот крестик у мельницы? Так Энно помечал дом. Благодарю, путник. Возьми мой старый ремень для настоев.",[["give_chart","Отдать карту"],["savva_words","Хочешь, прочту, что там написано?"]],id)
        else:
            say("Савва","Мой сын Энно плавал через Синюю чашу к пещере на северном берегу. Его лодку прибило к причалу. Если найдёшь там карту с мельницей, принеси её мне.",[["track:blue","Отметить пещеру на карте"],["savva_river","Почему лодка вернулась без него?"],["resume","Поищу её"]],id)
    if id=="widow":
        g.flags.met_mirena=true
        g.dirty=true
        if g.flags.has("memory"):
            say("Мирена","Ива... Если увидишь моего мужа в зале короля, не пугайся рогов. Это его корона пустила корни.",[["resume","Поклониться"]],id)
        elif not g.flags.has("diary"):
            say("Мирена","Он отдал мне целую вечность. Только с каждым годом я всё хуже помню, ради кого. В западной библиотеке, слева от входа, лежит мой дневник. Прочти его за меня.",[["resume","Найти дневник"]],id)
        else:
            say("Мирена","Мы часто сидели здесь втроём. Я всё ещё помню цвет её волос. Скажи, как мы звали нашу дочь?",[["wrong","Лада"],["name_iva","Ива"],["wrong2","Марен"],["resume","Мне нужно подумать"]],id)

        if g.flags.has("recalled"):
            body="Вот здесь я сидела, а здесь — Ива. Рукав он после этого велел зашить золотой нитью. Смеялся: мол, молоко я уже пролил, теперь очередь мёда."
        elif g.flags.has("shared_memory"):
            body="Оставлю окно открытым. Вдруг с улицы донесётся детский смех, и я узнаю её голос."
        elif g.flags.has("answered"):
            g.flags.recalled=true
            body="Сам вытер? Лучшим рукавом? Да, это он. Я всё боялась, что, когда верну память себе, у него ничего не останется. Спасибо, что спросил."
        elif g.flags.has("royal_letter") and g.echoes.king_silent():
            body="В замке так тихо. Слышно, как шуршат листья ивы в саду. Он не ответил, да?"
            actions=[["share_memory","Нет. Но я помню ваш рассказ."],["resume","Вернусь позже."]]
        elif g.flags.has("mirror"):
            actions.insert(actions.size()-1,["royal_letter","Что король отдал окну?"])
        elif actions.size()<4:actions.insert(actions.size()-1,["frame","Как узнать, что случилось с королём?"])

func collect(key:String):
    if g.flags.has(key):return
    g.flags[key]=true
    g.ash+=3
    g.sound.play("awakening",.78)
    g.landmark("Голос: "+LABELS[key].to_lower(),"ТРИ ГОЛОСА     %d / 3"%voices())
    if voices()==3:
        g.tracking="king"
        g.waypoint=Vector2(23,-82)
        g.has_mark=true
    elif g.tracking=={"wind":"ruin","memory":"home","stone":"crypt"}[key]:
        g.tracking=""
        g.has_mark=false
    g.sync_entities()
    g.dirty=true

func light_mark(a:Dictionary):
    var tone:=int(a.tone)
    g.sound.play("wind"+str(tone),.9)
    g.impulse=.074
    g.combat.burst(a.spot+Vector3.UP*2.25,false,8)
    if g.flags.has("sung"):return
    if tone==VERSES[g.melody]:
        g.melody+=1
        g.toast(a.name+"   ·   %d / 3"%g.melody)
        if g.melody==3:
            g.flags.sung=true
            g.melody=0
            g.sync_entities()
            g.dirty=true
            g.landmark("Следы ожили","ИЩИТЕ СВЕТ ПОД ВИТРАЖОМ")
    else:
        g.melody=1 if tone==3 else 0
        g.toast("Следы исчезли. Первым был Зверь.",3.3)
    g.sync_entities()

func altar(id:String):
    last_altar=id
    var key="rest_"+id
    var fresh:bool=not g.flags.has(key)
    g.flags[key]=true
    g.checkpoint=id
    g.hp=g.max_hp()
    g.mana=g.max_mana()
    g.vials=maxi(g.vials,g.capacity())
    if fresh:g.sound.play("awakening",.56)
    g.save_game()
    var cost:int=g.upgrade_cost()
    var buttons=[["morning","Дождаться утра"],["evening","Дождаться ночи"]]
    if g.power<4:buttons.append(["upgrade","Усилить посох   ·   %d искр"%cost])
    buttons.append(["resume","Вернуться в путь"])
    var desc:="Здоровье и фляга восстановлены. Место запомнено. Сюда можно вернуться с карты.\n\nИскры: %d    ·    Посох: %d / 4"%[g.ash,g.power]
    say(g.entity_by_id[id].name,desc,buttons,"shrine")

func choose_ending():
    say("Окно рассвета","На медной раме следы тысячи ладоней. За стеклом ждёт рассвет. Можно позволить ему прийти и отпустить мёртвых. А можно остаться вместо короля и хранить для них эту ночь.",[["end_free","Распахнуть створки"],["end_keep","Принять корону"],["resume","Отойти от затмения"]],"final")

    if g.names.stones:
        body="Бронза помнит каждое имя. Корона сохранит эту ночь, рассвет отпустит мёртвых."
        if g.names.complete():
            body+=" Можно отдать имена реке и стать летописцем вместо короля."
            actions.insert(0,["end_names","Прочесть имена и отдать их реке"])
        else:body+=" Осмотрите все оставленные вещи, чтобы открыть третий исход. Дневник → Истории."
    if g.flags.has("accord") and g.flags.has("ask_king") and not g.names.gone("widow"):
        actions.insert(0,["king_memory","Кто вытер молоко со стола?"])

func interact(a:Dictionary):
    if not a:return
    if (g.combat.danger>.02 or g.watch.hunting and a.k=="altar") and a.k in ["portal","return","npc","altar","ending"]:
        g.toast("Сначала уйдите от погони",1.7)
        return
    var id:String=a.id
    match a.k:
        "portal":g.houses.cross(a)
        "return":g.houses.cross(a)
        "tool","grille","crate","rest","memento":g.houses.interact(a)
        "page","inscription":read(id)
        "npc":
            if a.active and not g.names.aid(a):dialogue(id)
        "seal":collect(id)
        "ending":
            if voices()<3:
                say("Незавершённый хор","Окну не хватает голосов. Ищите ветер в обители, камень в склепе и память в усадьбе. Пока слышно: %d из 3."%voices(),[["journal","Свериться с записями"],["resume","Отойти"]],"final")
            else:choose_ending()
        "altar":altar(id)
        "glyph":light_mark(a)
        "gate":g.toast("Решётка на цепи. Лебёдка в западном крыле.",3.4)
        "lever":
            g.flags.winch=true
            g.sync_entities()
            g.sound.play("latch",.65,.61)
            g.sound.play("wind3",.61,.65)
            g.impulse=.18
            g.toast("За стеной поднялась решётка",3.)
            g.dirty=true
        "chest":
            g.sound.play("latch",.504,1.21)
            g.flags[id]=true
            g.ash+=4 if a.reward=="relic" else (1 if a.reward=="home" else 3)
            g.vials=mini(g.capacity(),g.vials+1)
            if a.reward=="relic":
                g.relics+=1
                g.hp=g.max_hp()
                g.landmark("Янтарное сердце","ЗДОРОВЬЕ  +12      ·      ИСКРЫ  +4")
                g.sound.play("awakening",.72)
            else:
                g.sound.play("found",.48)
                g.toast("Ларец открыт   ·   Искра  +1   ·   Настой" if a.reward=="home" else "Ларец открыт   ·   Искры  +3   ·   Настой",2.4)
            g.sync_entities()
            g.dirty=true
        "herb":
            g.flags[id]=true
            if g.vials<g.capacity():
                g.vials+=1
                g.toast("Звездоцвет   ·   Настой  +1")
            else:
                g.bag.add(15)
                g.toast("В сумку  ·  Звездоцвет +1")
            g.sound.play("found",.46)
            g.sync_entities()
            g.dirty=true

func action(id:String):
    if portrait in g.names.WAYFARERS and g.names.gone(portrait):return
    match id:
        "frame":say("Мирена","Он повесил письмо в восточной комнате. Прямо в рамке, где был наш портрет. Иди направо от входа. Если увидишь на бумаге двоих, значит, он ещё помнит меня.",[["resume","Я посмотрю"]],"widow")
        "royal_letter":
            if not g.flags.has("mirror"):return
            g.flags.royal_letter=true;g.dirty=true
            var answer:=["king_answer","Я спрошу его обо всём."]
            if g.echoes.king_silent():answer=["share_memory","Я не успел спросить. Расскажешь мне?"]
            say("Мирена","Вчерашний день. Мы втроём завтракали у окна, Ива пролила молоко. Он хотел вернуть это утро и запер нас в следующей ночи. Теперь я помню даже трещину на чашке. А он?",[answer,["resume","Я не могу обещать."]],"widow")
        "share_memory":
            if not g.flags.has("royal_letter") or not g.echoes.king_silent() or g.flags.has("answered"):return
            g.flags.shared_memory=true;g.dirty=true
            say("Мирена","Ива опустила палец в лужицу на столе и нарисовала нас троих. А я не дала вытереть стол. Хоть на минуту хотела сохранить рисунок. Теперь ты тоже знаешь, как всё было.",[["resume","Пусть останется у нас двоих."]],"widow")
        "king_answer":
            if not g.flags.has("royal_letter") or g.echoes.king_silent():return
            g.flags.ask_king=true;g.dirty=true
            say("Мирена","Чтобы он ответил, понадобятся три камертона. Я бы спросила, кто тогда вытер со стола молоко. Если скажет, что я, значит, забыл.",[["v:contracts","Где искать камертоны?"],["resume","Я запомню"]],"widow")
        "king_memory":
            if not g.flags.has("accord") or not g.flags.has("ask_king"):return
            g.flags.answered=true;g.dirty=true
            say("Ответ короля","«Я вытер. Собственным рукавом. А Ива попросила простить её за то, что она корова. Мы так смеялись, что Мирена сползла под стол. Неужели я ни разу не рассказал тебе, как они смеялись?»",[["return_window","Вернуться к окну"],["resume","Помолчать"]],"final")
        "return_window":choose_ending()
        "savva_map":say("Савва","У мельницы нарисую крошечное окно. Стоит зажечь в нём свет — и всякий, кто плывёт по озеру, будет знать, куда держать нос. Даже если он давно сбился с пути.",[["resume","Зажги его сегодня."]],"miller")
        "savva_river":say("Савва","В борту было две зарубки. Столько лет Энно сам ходил через озеро. А в то утро появилась третья. Лодка, видать, считает и те годы, в которые он не вернётся.",[["track:blue","Где он высаживался?"],["resume","Я поищу его."]],"miller")
        "savva_words":say("Савва","«Мне здесь не страшно»… Погоди. Когда он боялся, всегда рисовал дом с двумя трубами. Видишь? Труба одна. Значит, это правда.",[["give_chart","Оставить карту Савве"],["resume","Я вернусь позже."]],"miller")
        "rada_path":
            var line:="Верни три голоса посоху. Ветер — у трёх знаков за озером. Камень — в склепе к востоку. Память хранит Мирена в усадьбе за рекой. Дороги есть на твоей карте."
            if g.names.gone("widow"):line=line.replace("Память хранит Мирена в усадьбе за рекой.","Мирены больше нет. Ищи дневник и письмо, потом ступай к могилам.")
            say("Рада",line,[["map","Развернуть карту"],["resume","Я запомню"]],"roadkeeper")
        "rada_light":say("Рада","Статуи разные: ангел, цапля, олень, раскрытая книга. Рядом с каждой теплеет посох. Преклони колено: она восполнит флягу и запомнит твой след. Когда откроешь карту, сможешь вернуться к ней из любого тихого места долины.",[["resume","Благодарю"]],"roadkeeper")
        "give_chart":
            if g.names.gone("miller") or not g.flags.has("azure") or g.flags.has("drift"):return
            if not g.flags.has("savva_done"):
                g.flags.savva_done=true
                g.vials=g.capacity()
                g.ash+=5
                g.dirty=true
            g.menu("play")
            g.sound.play("awakening",.68)
            g.landmark("Подарок Саввы","ЁМКОСТЬ ФЛЯГИ  +2      ·      ИСКРЫ  +5")
        "name_iva":
            if g.names.gone("widow"):return
            collect("memory")
            say("Мирена","Ива. Теперь я слышу, как она бежит по галерее. Забирай мой голос, странник. Когда дойдёшь до окна, не бойся разбудить утро.",[["resume","Принять голос памяти"]],"widow")
        "wrong","wrong2":say("Мирена","Нет... Плакучие ветви гнулись к самой воде. Загляни в мой дневник, пока буквы ещё видны.",[["resume","Простите"]],"widow")
        "upgrade":
            if g.power<4 and g.ash>=g.upgrade_cost():
                g.ash-=g.upgrade_cost()
                g.power+=1
                g.sound.play("awakening",.7)
                altar(last_altar)
                body="Посох стал сильнее.\n\nИскры: %d    ·    Посох: %d / 4"%[g.ash,g.power]
            else:body="Недостаточно искр. Они остаются после духов, в старых ларцах и в обители.\n\nУ вас: %d    ·    Нужно: %d"%[g.ash,g.upgrade_cost()]
        "morning","evening":
            g.land.time_of_day=8.4 if id=="morning" else 22.1
            g.watch.schedule()
            g.landmark("Рассвет" if id=="morning" else "Сумерки",g.entity_by_id[last_altar].name.to_upper())
            g.menu("play")
            g.fade=.79
            g.save_game()
            g.sound.play("travel",.57)
        "end_free","end_keep","end_names":
            if g.has_ending() or g.mode!="talk" or not actions.any(func(row):return row[0]==id):return
            if id=="end_names" and not (g.flags.has("lord") and g.names.complete()):return
            var dawn:=id!="end_keep"
            g.flags["rollcall" if id=="end_names" else ("freed" if dawn else "oath")]=true
            g.land.victory=true
            g.land.time_of_day=7.26 if dawn else 23.
            g.sound.play("wind1" if dawn else "wind3",.93,.84)
            g.sync_entities()
            g.save_game()
            g.menu("epilogue")
