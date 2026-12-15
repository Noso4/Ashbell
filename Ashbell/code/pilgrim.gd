extends RefCounted
## Seven independent local accounts. The exile's choice follows the third
## different account, wherever it was heard. It opens no doors and does not
## end play. A repeated location is another way to hear the same story.
const Orders=preload("res://code/orders.gd")
const Chart=preload("res://code/strata.gd")
const LORE:={
    1:["Ночной приговор","В казематах цитадели ищите зал золотого сокола.","В камне остались следы перьев. Здесь судили птицу за то, что она принесла в клюве утро. Судья спрятал первое перо под языком. Теперь вместо слов у него изо рта вылетают птенцы.","На посохе проступила резьба. Сила посоха +1."],
    2:["Пустая партия","В аббатстве прислушайтесь к алтарю между арками.","У певчих есть песня на семь голосов. Седьмой голос всегда оставляли путнику. В ночь исчезновения зари хор впервые спел один. С тех пор на пустой скамье по утрам лежит тёплая тень.","Теперь во фляге на один настой больше."],
    3:["Оптика слёз","Ищите янтарное дерево под обсерваторией. В коре блестит линза.","Вместо звёзд линза отражает тысячи окон. За каждым кто-то кладёт ладонь на стекло. Звездочёт записал: «Мы ищем свет наверху. А он прячется в домах у тех, кто боится открыть ставни».","В сумке появилась лунная линза."],
    4:["Жила рассвета","Спуститесь в копи. Ищите свет в самом дальнем зале.","На глубине ста саженей в руде нашли первую полоску дня. Её начали продавать по часам. На рассвете богачи видели солнце дважды, а в домах горняков дети уже забыли цвет травы.","Руда возвращает телу тепло. Здоровье +12."],
    5:["Груз без веса","Ищите пристань с двумя настилами. Дойдите до конца восточного.","В накладной значится ящик солнечной пыли. Затонувший паром так и не подняли. Теперь на рассвете из глубины выплывают золотые буквы. Это имена пассажиров, которым не хватило денег на обратный путь.","Лоцманы подарили камышовые боты для прыжков и плавания."],
    6:["Имена под снегом","Поищите в глубине некрополя того, кто ещё помнит рассвет.","На изнанке надгробия читается договор: павшие уступают живым остаток своих дней. Последняя строка выскоблена. Судя по следу резца, там было условие, когда дни надо вернуть.","Вы научились отпускать духов после обливания водой."],
    10:["Небо наизнанку","Ищите Пещеру созвездий в разломе между синими камнями.","У камней семь теней, но одна звезда. Их тени тянутся к разным городам. Прижавшись ухом к земле, вы слышите, как там дети зовут одно и то же солнце семью разными именами.","Звезда оставила вам плащ лоцмана."]}
const DIRECTION:=["к северу","к северо-востоку","к востоку","к юго-востоку","к югу","к юго-западу","к западу","к северо-западу"]
const WORDS:=["Только бочки с пустотой не рассыхаются. Каждую зиму я отвожу их на пристань, а весной нахожу на том же месте.","Из глубины доносится стук. Вслушиваюсь и понимаю, что там стучит моё сердце. Только оно спешит на сутки.","Вчера на дне колодца горела звезда. Из полного ведра пахло дымом родного дома.","Когда дорога раздваивается, я оставляю один сапог на другом пути. Иначе мне кажется, что иду сразу в обе стороны.","Мать говорила: у всякой башни есть тень, а у каждой тени есть город. Лучше туда не смотреть после заката.","Три года меняю соль на старые письма. Среди них есть одно с моим почерком. Всё жду, когда хватит духу его прочесть.","Мне снится зал без окон. Кто-то ходит от двери к двери и зажигает свечи. Каждый раз, как я просыпаюсь, свечей на одну меньше."]
const BYE:=["resume","Пойти дальше"]
var g
var focus:Dictionary={}
var rumour:=0
var location:Dictionary={}
func reset():
    focus={};location={};rumour=0

func ended() -> bool:return g.flags.has("morning_star") or g.flags.has("pale_moon")
func count() -> int:return g.atlas.chapters.size()
func _say(title:String,body:String,options:Array,portrait:=""):
    g.story.say(title,body,options,portrait)

func _fate():
    if count()<3 or ended():return
    _say("Кому отдать зарю?","Семь городов делили одно утро. Отдать его живым и рассеять туман некрополей? Или оставить луне её мёртвых и принять их силу? Это решение нельзя изменить, но путь не кончится.",[["m:fate:day","Отдать зарю живым"],["m:fate:night","Оставить её мёртвым"],["resume","Отложить решение до следующей встречи"]])

func _record(plot:Dictionary):
    var k:int=plot.kind
    var id:=str(k)
    var fresh:bool=not g.atlas.chapters.has(id)
    var bonus:String=LORE[k][3]
    if k==1 and g.power>=4:bonus="Ваш посох уже полон света. Искры +6."
    var actions:=[BYE]
    if fresh:
        g.atlas.chapters[id]=plot.id
        g.flags["heard/"+id]=true;g.ash+=3;g.dirty=true
        match k:
            1:
                if g.power<4:g.power+=1
                else:g.ash+=6
            2:g.vials=g.capacity()
            3,5,10:
                var gear:int={3:2,5:11,10:7}[k]
                if not g.bag.found.has(gear):g.bag.found.append(gear)
            4:g.relics+=1;g.hp=g.max_hp()
            6:g.flags.overtone=true;g.flags.tide=true;g.bag.add(18,2)
        g.sound.play("wind2",.71,.82)
        g.bag.settle();g.save_game()
    if count()>=3 and not ended():actions.push_front(["m:choose","Решить судьбу зари"])
    actions.push_front(["journal","Развернуть дневник   ·   %d / 7"%count()])
    var text:String=LORE[k][2]
    if fresh:text+="\n\n"+bonus
    _say(LORE[k][0],text,actions,"relic")

# Guild testimony identifies the exit towns, not the hidden roads and
# encounters between them. That part of the map is still drawn on foot.
func _register(e:Dictionary):
    var chart=g.land.chart
    var s:Dictionary=chart.site(e.bank)
    var seen:Dictionary=g.flags
    seen['register/'+s.id]=true;g.dirty=true
    var roll:=PackedStringArray()
    for j in range(s.shafts.size()+1):
        if j==e.gate:continue
        var town:Dictionary=chart.passage(s,j)
        var distance:=roundi(Chart.vector(town.cell,e.site.cell).length())
        var text:=('%d м'%distance if distance<1000 else ('%.1f км'%(distance/1000.)).replace('.',','))
        roll.append(town.name+'  ·  '+text)
    var body:='За соседней дверью — спуск. Внизу ищи парные фонари: они горят у лестниц в другие края. Имена выходов отмечены на плане.'
    body+='\n\n'+'     /     '.join(roll)
    var opts:=[BYE]
    if e.has('inn'):opts.push_front(['m:lodging','Показать таверну гильдии'])
    _say('Гильдия авантюристов',body,opts,'relic')

func read(e:Dictionary):
    focus=e
    match e.k:
        "guild":_register(e)
        "note":
            if e.has("letter"):
                g.flags[e.id]=true;g.dirty=true
                _say(e.subject,e.letter,[BYE],"note");return
            _say("Метки землемера","Один светильник над головой отмечает перекрёсток. Два у стены — подъём на поверхность. Боковые лестницы выходят в другие города за много вёрст отсюда. Память отзывается в самом дальнем зале, если считать от главного входа.\n\nПоднимите фонарь. На карте видны открытые проходы.",[["map","Заглянуть в карту"],BYE],"relic")
        "relic":
            var a:Dictionary=g.names.cast[e.who]
            if not g.names.known(a.id):
                g.flags["named/"+a.id]=true;g.dirty=true
                e.node.mesh=g.land.shape("tribute");g.sound.play("wind1",.42,.68)
            _say("Память · "+g.names.short_name(a.id),"Среди личных вещей лежит клочок бумаги.\n\n«"+WORDS[a.verse]+"»",[BYE],"relic")
        "verse":
            g.flags[e.id]=true;g.dirty=true
            _record(e.site)
        "camp","haven":
            var cost:int=g.upgrade_cost()
            var options:=[["m:rest:0","Передохнуть и пополнить флягу"],["m:rest:1","Спать до рассвета"],["m:rest:2","Ждать сумерек"],BYE]
            if g.power<4:options.insert(3,["m:up","Усилить посох   ·   %d искр"%cost])
            var text:="Огонь запоминает тех, кто остановился рядом. После отдыха это станет местом возвращения. Между открытыми привалами можно ходить по карте."
            if g.land.zone:text="Внутри можно выспаться и набрать настой. Место возвращения остаётся снаружи."
            _say("У огня",text+"\n\nУ вас искр: %d"%g.ash,options,"shrine")

func _next_kind(index:int) -> int:
    var keys:=LORE.keys()
    for j in range(keys.size()):
        var k:int=keys[posmod(j+index,keys.size())]
        if not g.atlas.chapters.has(str(k)):return k
    return keys[index%keys.size()]

func talk(a:Dictionary):
    g.pact.speaker=a;g.flags["met/"+a.id]=true;g.dirty=true
    rumour=_next_kind(a.verse)
    var intro:String=Orders.LOCAL.get(a.trade,WORDS[a.verse])
    if a.trade=="летописец" and a.site.cell==Vector2i.ZERO:
        intro="Когда-то здесь продавали лишние часы дня. Теперь утро приходит пустым. Найди следы зари в любых трёх разных местах. На севере лежит %s. У моста есть причал. Билеты на палубе, а лодка свободна."%g.land.chart.site(Chart.NORTH).title
    elif a.trade=="летописец":intro="Говорят, у каждого города есть своё утро. Если найти три разных предания, можно решить судьбу зари. Я знаю одно из них."
    elif a.get("host",false):intro="Мне платят искрами. Прячу их в печи. До утра хватает. Стол свободен, путник. А вот сосед по лавке, кажется, умер ещё прошлой весной."
    elif a.trade=="меняла":intro="Я покупаю рассказы, а расплачиваюсь тем, что нахожу на дороге. Сейчас у меня есть настои, вода и синяя соль."
    elif a.guard:intro="Мы следим за дорогой. Не обижай здешних, и тебе не придётся бежать от дозора. Если тебя ищут, покажись с деньгами или дождись конца розыска."
    if ended():intro="После твоего решения над городом сменился свет. "+WORDS[a.verse]
    var options:=[["m:clue:"+str(rumour),"Что слышно о пропавшей заре?"],["m:wares","Обменять искры"],BYE]
    if a.has("work"):
        if g.flags.has(Orders.receipt(a)):intro=Orders.JOBS[a.work][2]
        else:
            intro=Orders.JOBS[a.work][1]
            options.insert(1,["m:order","Узнать о заказе   ·   %s"%g.bag.ITEMS[Orders.JOBS[a.work][0]][0]])
    if count()>=3 and not ended():options.push_front(["m:choose","Кому отдать зарю?"])
    _say(a.name,intro,options,"citizen")

# Residents and the notes describe an actual site in this particular world.
# Name and approximate compass bearing, not a pin through an unexplored map.
func clue(k:int) -> String:
    var at:Vector2i=g.land.origin
    var here:Vector2=g.atlas.outside if g.land.zone else g.pos
    if g.land.zone:at=Chart.parse(g.atlas.under);here=Vector2.ZERO
    var best:=INF
    var vector:=Vector2.ZERO
    location={}
    var region:=Chart.region(at)
    for j in range(-5,6):
        for i in range(-5,6):
            var c:Vector2i=g.land.chart.anchor(region+Vector2i(i,j))
            if g.land.chart.kind(c)!=k:continue
            var s:Dictionary=g.land.chart.site(c)
            var route:Vector2=Chart.vector(c,at)+s.p-here
            if route.length_squared()<best:
                best=route.length_squared();vector=route;location=s
    if not location:return LORE[k][1]
    var compass:String=DIRECTION[posmod(roundi(Vector2.UP.angle_to(vector)*4./PI),8)]
    var far:="недалеко" if best<334.*334. else ("за двумя хребтами" if best<810.*810. else "в нескольких переходах")
    var lead:String=location.title+" — "+far+" "+compass+"."
    if best<30.*30.:lead=location.title+" — совсем рядом."
    return lead+"\n\n"+LORE[k][1]

func action(cmd:String):
    var k:=cmd.get_slice(":",1)
    var option:=cmd.get_slice(":",2)
    var a=g.atlas
    if g.mode=="talk" and not g.story.actions.any(func(row):return row[0]==cmd):return
    match k:
        "lodging":
            if g.mode=='talk' and focus.has('inn') and focus.get('k')=='guild':
                a.mark(Chart.vector(focus.site.cell,g.land.origin)+focus.inn,'Таверна гильдии')
        "clue":
            var ix:=int(option)
            if not LORE.has(ix):return
            var choices:=[["journal","Посмотреть все записи"],BYE]
            var text:=clue(ix)
            if location and a.opened.has(location.id) and not g.land.zone:choices.push_front(["m:pin","Показать путь к знакомому месту"])
            _say(LORE[ix][0],text,choices,"relic")
        "reread":
            if a.chapters.has(option):_record(g.land.chart.site(Chart.parse(a.chapters[option])))
        "pin":
            if location and a.opened.has(location.id):a.mark(Chart.vector(location.cell,g.land.origin)+location.p,location.title)
        "choose":_fate()
        "fate":
            if ended() or count()<3 or g.mode!="talk":return
            var dawn:=option=="day"
            g.flags["morning_star" if dawn else "pale_moon"]=true
            g.land.time_of_day=6.41 if dawn else 21.27
            g.land.bright_sky=dawn;g.land.ebon_sky=not dawn
            if dawn:g.relics+=2;g.hp=g.max_hp()
            else:g.power=4;g.ash+=12
            g.dirty=true;g.sound.play("wind3",.78,.81)
            var text:="Окна на востоке запотели. Кто-то провёл пальцем по стеклу и впервые увидел день целиком. Туман отступает от некрополей. Ваш запас здоровья вырос на 24."
            if not dawn:text="Мёртвые встают к окнам, чтобы ещё раз увидеть свои дома. За холмами поднимается чёрное солнце. Посох хранит всю их силу. Искры +12."
            _say("Утро на всех" if dawn else "Луна для забытых",text+"\n\nПуть продолжается. В других землях ещё остались истории.",[BYE],"relic")
            g.save_game()
        "order","supply":Orders.show(self,k=="supply")
        "wares":
            var fee:=1 if g.flags.has("morning_star") else 2
            var basket:=[["m:buy:12","Настой   ·   %d"%fee]]
            for item in Orders.goods(g.pact.speaker):basket.append(["m:buy:"+str(item),g.bag.ITEMS[item][0]+"   ·   1"])
            basket.append(BYE)
            _say("В дорогу","У вас искр: %d. Покупки остаются в сумке этого мира."%g.ash,basket,"citizen")
        "buy":
            if g.mode!="talk":return
            var item:=int(option)
            if item!=12 and not item in Orders.goods(g.pact.speaker):return
            if item>=13 and g.bag.quantity(item)>=999:g.toast("Сумка полна");return
            var cost:=2 if item==12 and not g.flags.has("morning_star") else 1
            g.menu("play")
            if g.ash<cost:g.toast("Не хватает искр");return
            if item==12 and g.vials>=g.capacity():g.toast("Фляга полна");return
            if item==12:g.vials+=1
            else:g.bag.add(item)
            g.ash-=cost;g.dirty=true;g.toast(g.bag.ITEMS[item][0]+"  +1")
        "rest","up":
            if not focus or g.mode!="talk" or focus.k not in ["camp","haven"]:return
            if k=="up":
                if g.ash<g.upgrade_cost() or g.power>=4:g.menu("play");g.toast("Не хватает искр");return
                g.ash-=g.upgrade_cost();g.power+=1;g.toast("Сила посоха   +1")
            else:
                g.hp=g.max_hp();g.mana=g.max_mana();g.vials=g.capacity()
                if option!="0":g.land.time_of_day=6.52 if option=="1" else 19.64
                g.watch.schedule();a.bind(focus)
                g.toast("Привал запомнен" if g.land.zone==0 else "Вы отдохнули")
            g.sound.play("heal",.48);g.dirty=true;g.menu("play");g.save_game()
        "camp":a.make_camp()
        "fast":
            if g.scout.warp and g.mode=="map" and a.places.has(option):
                var row:Array=a.places[option]
                g.scout.travel(Chart.vector(Chart.parse(row[0]),g.land.origin)+Vector2(row[1],row[2]))
            else:a.travel(option)
        "track":
            if a.opened.has(option) or (g.scout.reveal and g.mode=="map"):
                var s:Dictionary=g.land.chart.guide(g.land.chart.site(Chart.parse(option)))
                var point:Vector2=Chart.vector(s.cell,g.land.origin)+s.p
                if g.scout.warp and g.mode=="map":g.scout.travel(point)
                else:a.mark(point,s.title)
        "home":
            var p:Vector2=Chart.vector(Vector2i.ZERO,g.land.origin)+a.START
            if g.scout.warp and g.mode=="map":g.scout.travel(p)
            else:a.mark(p,"Начало дороги")
        "remove":a.clear_marker();g.menu("play")
        _:a.desk.action(cmd)
