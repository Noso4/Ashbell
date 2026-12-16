extends RefCounted
## One self-contained record per world, two alternating generations. The file
## name is a numeric slot, never a title or seed. Listing the directory is the
## catalogue: a torn index cannot hide intact worlds. Never touch ashbell_1.
const ROOT="user://marches/"
const FORMAT=1
const Renewal=preload("res://code/renewal.gd")
const Chart=preload("res://code/strata.gd")
const Builder=preload("res://code/architect.gd")
const ROWS=4
const LATIN=["1234567890-","QWERTYUIOP","ASDFGHJKL","ZXCVBNM_./"]
const LETTERS=["1234567890","ЙЦУКЕНГШЩЗХЪ","ФЫВАПРОЛДЖЭ","ЯЧСМИТЬБЮЁ"]
var g
var rows:=[]
var page:=0
var current:=-1
var draft:=["",""]
var field:=-1
var lower:=false
var latin:=false
var preview:Dictionary={}
var preview_seed:=""
var suggested:=""
var untouched:=true
var warning:=""
var serial:=0
var side:=0
var headline:=""
var word:=""
var selected:={}
var source:="title"
var staged:=true
var no_disk:=false
var ram:Dictionary={}

func prepare(game):
    g=game
    staged=not g.testing
    no_disk=g.testing and OS.get_environment("ASHBELL_SAVE_QA")!="1"

func _name(id:int,k:int) -> String:return ROOT+str(id)+"."+str(k)+".world"

func _read(id:int,k:int) -> Dictionary:
    var path:=_name(id,k)
    if no_disk:return ram.get(path,{}).duplicate(true)
    if not FileAccess.file_exists(path):return {}
    var text:=FileAccess.get_file_as_string(path)
    if text.length()<66:return {}
    var body:=text.substr(65)
    if body.sha256_text()!=text.left(64):return {}
    var json:=JSON.new()
    if json.parse(body)!=OK or not json.data is Dictionary:return {}
    var a:Dictionary=json.data
    if a.get("version",0)!=FORMAT or a.get("id",-1)!=id or a.get("side",-1)!=k:return {}
    if not a.has_all(["title","word","revision","address","here","flags","opened","hero"]):return {}
    if not a.here is Array or a.here.size()!=4 or not a.flags is Dictionary or not a.hero is Dictionary:return {}
    return a

func latest(id:int) -> Dictionary:
    var a:=_read(id,0);var b:=_read(id,1)
    return a if a.get("revision",-1)>=b.get("revision",-1) else b

func _ids() -> Array:
    var paths:=PackedStringArray()
    if no_disk:
        for name:String in ram:paths.append(name.get_file())
    elif DirAccess.dir_exists_absolute(ROOT):paths=DirAccess.get_files_at(ROOT)
    var result:=[]
    for path in paths:
        if not path.ends_with(".world"):continue
        var id:=path.get_slice(".",0)
        if id.is_valid_int() and not result.has(int(id)):result.append(int(id))
    return result

func scan():
    rows.clear()
    warning=""
    for id:int in _ids():
        var data:=latest(id)
        if not data:
            warning="Не удалось прочесть мир №%d. Его файлы оставлены на месте."%id
            continue
        var chart:=Chart.new(data.word)
        var layer:String=data.get("under","")
        var c:=Chart.parse(layer if layer else data.address)
        var survey:=int(data.get("survey",6))
        var location:Dictionary=chart.site(c) if survey>=Renewal.VERSION else Renewal.new(chart,survey).location(c)
        if not layer and data.opened.has(location.id):location=chart.guide(location)
        var label:String=data.get("room_title",Builder.PLACES.get(location.kind,location.title)) if layer else location.title
        if survey<Renewal.VERSION:label+="   ·   новая карта"
        rows.append({"id":id,"title":data.title,"word":data.word,"time":data.hero.get("elapsed",.0),"count":data.opened.size(),"place":label,"bio":location.bio,"stamp":data.get("stamp",0)})
    rows.sort_custom(func(a,b):return a.stamp>b.stamp if a.stamp!=b.stamp else a.id>b.id)
    page=clampi(page,0,pages()-1)

func pages() -> int:return maxi(1,ceili(float(rows.size())/ROWS))

func write(data:Dictionary) -> bool:
    if current<0:return false
    var k:=1-side
    var path:=_name(current,k)
    data.merge({"version":FORMAT,"revision":serial+1,"stamp":Time.get_unix_time_from_system(),"side":k,"id":current,"title":headline,"word":word},true)
    if no_disk:ram[path]=data.duplicate(true)
    else:
        if DirAccess.make_dir_recursive_absolute(ROOT)!=OK:return false
        var text:=JSON.stringify(data,"",false,true)
        var file:=FileAccess.open(path,FileAccess.WRITE)
        if not file:return false
        file.store_string(text.sha256_text()+"\n"+text)
        file.flush()
        var ok:=file.get_error()==OK
        file.close()
        if not ok or int(_read(current,k).get("revision",-2))!=serial+1:return false
    serial+=1;side=k
    return true

func _preview():
    var rune:String=draft[1].strip_edges()
    if rune==preview_seed and preview:return
    preview_seed=rune
    preview={} if rune.is_empty() else Chart.new(rune).site(Vector2i.ZERO)
    if preview and draft[0]==suggested:
        suggested="Край "+preview.name
        draft[0]=suggested

func _shuffle():
    draft[1]=str(randi()%90000000+10000000)
    _preview()
    field=-1;untouched=true

func open(id:int):
    var data:=latest(id)
    if not data:
        warning="Сохранение повреждено. Выберите другой мир."
        return
    if g.started:g.menu("title")
    current=id;headline=data.title;word=data.word;serial=int(data.revision);side=int(data.side)
    g.atlas.start(data)

func create(title:String,seed_text:String):
    if g.started:g.menu("title")
    var ids:=_ids()
    current=1 if ids.is_empty() else int(ids.max())+1
    headline=title.strip_edges().left(24)
    word=seed_text.strip_edges().left(32)
    if headline.is_empty():headline="Скитание №%d"%current
    if word.is_empty():word=str(randi())
    serial=0;side=0
    g.atlas.start({})

func _archive(id:int):
    for k in range(2):
        var file:=_name(id,k)
        if no_disk:ram.erase(file)
        elif FileAccess.file_exists(file):
            var dest:=file+"."+str(Time.get_ticks_usec())+".old"
            if DirAccess.rename_absolute(file,dest)!=OK:
                warning="Не удалось переместить мир в архив."
                return
    selected={}

func enter():
    if g.started and not g.save_game():
        g.toast("Не удалось записать мир. Выйдите из боя или проверьте место для записи.",3.2)
        g.menu("play")
        return
    source="pause" if g.started else "title"
    scan();page=0
    g.menu("worlds")

func _input_char(value:String):
    if untouched:draft[field]="";untouched=false
    draft[field]=(draft[field]+value).left(24 if field==0 else 32)

func typed(event:InputEventKey) -> bool:
    if field<0:return false
    var key:=event.keycode if event.keycode else event.physical_keycode
    match key:
        KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER:action("w:done")
        KEY_TAB:action("w:field:"+str(1-field))
        KEY_BACKSPACE,KEY_DELETE:
            draft[field]="" if untouched else draft[field].left(-1)
            untouched=false
        _:
            if event.unicode>=32 and not event.ctrl_pressed and not event.alt_pressed:
                _input_char(String.chr(event.unicode))
    return true

func action(cmd:String):
    var k:=cmd.get_slice(":",1)
    var option:=cmd.get_slice(":",2)
    match k:
        "list":enter()
        "prev","next":page=posmod(page+(-1 if k=="prev" else 1),pages());g.ui.reset_focus()
        "new":
            draft=["",""];suggested="";preview={};lower=false;latin=false
            _shuffle();g.menu("genesis")
        "shuffle":_shuffle();g.ui.reset_focus()
        "create":create(draft[0],draft[1])
        "open":open(int(option))
        "field":
            _preview();field=int(option);untouched=true;lower=false
            g.ui.reset_focus();g.ui.selected=field
        "latin":latin=not latin;g.ui.reset_focus();g.ui.selected=field
        "case":lower=not lower;g.ui.reset_focus();g.ui.selected=field
        "char":
            if field>=0:_input_char(option)
        "space":
            if field>=0:_input_char(" ")
        "erase":
            if field>=0:
                draft[field]="" if untouched else draft[field].left(-1)
                untouched=false
        "done":field=-1;_preview();g.ui.reset_focus()
        "hide":
            for row in rows:
                if row.id==int(option):selected=row;g.menu("shelve");return
        "archive":
            if not selected or g.mode!="shelve" or (g.started and current==selected.id):return
            warning="";_archive(selected.id)
            var trouble:=warning
            scan();g.menu("worlds")
            if trouble:warning=trouble

# The diamonds represent real finished terrain strips, not a timer.
func _passage(u):
    var built:int=g.atlas.strip
    u.draw_rect(u.ALL,Color("0c0914ca"))
    u._frame(Rect2(224,107,704,434))
    u._text("П Е С О Ч Н И Ц А",576,163,16,u.GOLD,true)
    u._big(headline,576,219,49,u.HONEY,true,607.)
    u._rule(315,263,522)
    for row in range(5):
        for col in range(5):
            var ink:Color=u.CYAN if row<built else (u.HONEY if row==built else u.TAUPE)
            var x:=576.+(col-row)*21.
            var y:=342.+(col+row-4)*11.
            u._diamond(x,y,8.2,ink,row<built)
    var line:="Готовим дорогу…" if built<0 else "Наносим на карту горы и города…"
    if built==5:line="Открываем ворота…"
    if built==6:line="Зажигаем огни…"
    u._text(line,576,439,21,u.PAPER,true)
    u._text("Зерно: "+word,576,487,17,u.MUTED,true,u.FACE,0.,578.)

func draw(u):
    if g.mode=="passage":_passage(u);return
    u.draw_rect(u.ALL,Color("090914ba"))
    if g.mode=="depart":
        u._frame(Rect2(242,124,668,396))
        u._big("Выйти без сохранения?",576,188,42)
        u._rule(316,228,520)
        u._prose("Прямо сейчас записать мир нельзя. Если выйти, останется только последняя удачная запись. Можно вернуться в игру и сохранить путь позже.",576,268,527,21,u.PAPER,true)
        u._button("back","Остаться",413,445,241,52,2,22)
        u._button("return_title","Выйти без записи",722,445,277,52,2,21)
        return
    if g.mode=="shelve":
        u._frame(Rect2(242,131,668,381))
        u._big("Убрать из списка?",576,195,43)
        u._rule(316,233,520)
        u._prose("Мир «%s» больше не появится в меню. Файлы останутся в архиве на этом устройстве. Другие миры и кампания не изменятся."%selected.title,576,270,534,20,u.PAPER,true)
        u._button("back","Оставить",417,436,254,51,2,22)
        u._button("w:archive","В архив",727,436,254,51,2,22)
        return
    u._frame(Rect2(110,34,932,580))
    if g.mode=="genesis":_editor(u);return
    u._big("Песочница",576,91,53,u.HONEY)
    if OS.has_feature("web") and not OS.is_userfs_persistent():
        u._text("Хранилище браузера недоступно. Миры останутся только до закрытия вкладки.",576,139,16,u.GOLD,true)
    else:u._text("МИРЫ     ·     СОХРАНЕНИЯ НА ЭТОМ УСТРОЙСТВЕ",576,139,16,u.MUTED,true)
    u._rule(199,163,754)
    var first:=page*ROWS
    if not rows:
        u._stamp("angel",576,277,96.)
        u._prose("За Вейрой тянутся бескрайние земли. Дайте имя первому миру или оставьте случайное зерно.",576,344,564,24,u.PAPER,true,1.36)
        u._text("У каждого мира своя история. Сохранение Вейры останется на месте.",576,452,17,u.CYAN,true)
    for i in range(mini(ROWS,rows.size()-first)):
        var row:Dictionary=rows[i+first]
        var y:=214.+78.*i
        var active:bool=g.started and current==row.id and g.land.frontier
        var rect:=Rect2(163,y-34,738,69)
        var hot:bool=u._hot(rect,"resume" if active else "w:open:"+str(row.id))
        u.draw_rect(rect,Color("45222b") if hot else Color("171422"))
        u.draw_rect(rect,u.GOLD if hot else u.TAUPE,false,1.)
        var tint:Color=[Color("82bc87"),Color("e5a75b"),Color("a4d4ee"),Color("42bcb2"),Color("d8805f"),Color("b791dd"),Color("eada83"),Color("ffafc9"),Color("b1eced"),Color("86babc")][row.bio]
        u._diamond(202,y,21.,tint,false);u._star(202,y,10.,tint)
        u._text(row.title,243,y-12,27,u.HONEY,false,u.BOOK,0,352)
        u._text("Зерно: "+row.word,605,y-12,16,u.MUTED,false,u.FACE,0.,268.)
        var where:String=row.place
        u._text(("Здесь сейчас   ·   " if active else "")+where+"   ·   Мест: %d   ·   %d мин"%[row.count,int(row.time/60.)],243,y+15,16,u.PAPER,false,u.FACE,0,630.)
        if not active:u._button("w:hide:"+str(row.id),"Архив",943,y,78,47,2,16)
    if pages()>1:
        u._button("w:prev","Назад",262,505,137,36,2,18)
        u._text("%d   /   %d"%[page+1,pages()],576,505,20,u.GOLD,true)
        u._button("w:next","Далее",886,505,137,36,2,18)
    if warning:u._text(warning,576,592,15,u.BLOOD,true,u.FACE,0.,756.)
    u._button("w:new","Создать мир",397,556,361,54,1,26)
    u._button("back","Вернуться",766,556,301,54,2,22)

func _editor(u):
    u._big("Новый мир",576,86,50,u.HONEY)
    u._rule(213,127,726)
    for i in range(2):
        u._text("Имя мира" if i==0 else "Зерно",218,182+i*69,22,u.MUTED)
        u._button("w:field:"+str(i),draft[i]+("  |" if i==field and int(u.t*3.)%2==0 else ""),658,182+i*69,534,56,2,22)
        if i==field:u._line(400,274-(1-i)*69,911,274-(1-i)*69,u.GOLD,2)
    if field<0:
        u._text("Нажмите на поле, чтобы изменить текст. Регистр букв важен.",576,304,17,u.MUTED,true)
        var glimpse:="Земли откроются при рождении мира"
        if preview:glimpse=preview.title+"     ·     "+Chart.BIOMES[preview.bio].capitalize()
        u._big(glimpse,576,355,34,u.GOLD,true,756.)
        u._prose("Одно зерно — те же горы, города и подземелья. Вещи, решения и судьбы жителей в каждом мире свои.",576,402,704,20,u.PAPER,true,1.34)
        u._button("w:shuffle","Случайное зерно",576,475,351,45,2,20)
        u._button("w:create","Начать скитание",388,552,365,54,1,26)
        u._button("back","К мирам",767,552,294,52,2,23)
    else:
        for i in range(4):
            var row:String=LATIN[i] if latin else LETTERS[i]
            if lower:row=row.to_lower()
            for j in range(row.length()):u._button("w:char:"+row[j],row[j],576+(j-(row.length()-1)*.5)*62,327+i*53,56,48,2,21)
        u._button("w:case",("ABC" if latin else "АБВ") if lower else ("abc" if latin else "абв"),228,551,111,52,2,21)
        u._button("w:latin","РУС" if latin else "ENG",351,551,109,52,2,19)
        u._button("w:space","Пробел",521,551,202,52,2,21)
        u._button("w:erase","Стереть",716,551,158,52,2,21)
        u._button("w:done","Готово",896,551,174,52,2,21)
