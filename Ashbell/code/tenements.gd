extends RefCounted
## Only a compact lease lives on the street. Derive the plan from the lot and
## lease when the door is used, not when any of the 49 surfaces is streamed.
const FACES:=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]
const SHOPS:=["Дом травницы","Переплётная","Ткацкая","Пекарня","Лавка красок","Дом картографа","Склад пряностей","Постоялый двор","Мельница","Сторожка","Голубятня","Лазарет","Кабинет звездочёта"]
const TRADE:=["травница","переплётчик","ткачиха","пекарь","красильщица","картограф","кладовщик","хозяйка","мельник","смотритель","голубятник","лекарь","звездочёт"]
const FACE:=["leaf","scribe","kus","host_baker","mint","lecturer","tollman","soroka","miller","watch","theo","dove","ram"]
const LETTER:=[
    "На северной стороне холма срежь два звездоцвета. Землёй присыпь срезы. Если останется хоть один корешок, весной они опять зажгутся.",
    "Снимал сегодня старый корешок. Под кожей вместо картона — сложенная вчетверо карта. Над каждым домом выведено имя человека, которому он снится.",
    "Синяя нить — вода. Золотая — путь. Почему-то на всех моих коврах одна тропинка упирается в море, хотя я его ни разу не видела.",
    "Не запирай на ночь нижний ящик. Иногда к утру там появляется горсть тёплой муки. Иногда — след босой детской ноги.",
    "Медную зелень держи подальше от молока. Последний раз пришлось вылить три крынки, а у нашего кота до сих пор зелёные усы.",
    "Посмотри на карту снизу вверх. Путей за горой гораздо больше, чем мы думали. Рядом с каждым спуском стоят два фонаря.",
    "Отдали шесть мешков корицы в обмен на полчаса света. Теперь купец уверяет, что имел в виду лунный.",
    "Отложи чистую простыню для гостя из-за разлома. Он платит вперёд, но никогда не остаётся до утра.",
    "На третий день без ветра жернова повернулись сами. В мешке под ними оказалось целое лето — пыль, васильки и чьи-то сандалии.",
    "Пришёл твой сменщик. Спит наверху в плаще, сапоги поставил у самой двери. Похоже, он проделал весь путь пешком.",
    "Белый вернулся с письмом. На обороте дата — через три зимы. Почерк мой. Прошу не отпускать Белого.",
    "Пациент стал узнавать собственную тень. До этого он уверял, что это его старший брат.",
    "Ночью небо отразилось в луже без единого облака. Только звёзд в этой воде оказалось на семь больше."
]

# No hidden doorway behind a tower abutment, another building or a pallet.
static func clear_at(b,p:Vector2,r:float) -> bool:
    for o:Vector4 in b.plan.walls:
        var delta:=p-Vector2(o.x,o.y)
        if b.plan.axes.has(o):
            var hull:Vector4=b.plan.axes[o]
            var n:=Vector2(hull.x,hull.y)
            var v:=Vector2(absf(delta.cross(n))-hull.z,absf(delta.dot(n))-hull.w)
            if v.max(Vector2.ZERO).length_squared()<r*r:return false
            continue
        var v:=delta.abs()
        if o.w==.0:
            if v.length_squared()<(r+o.z)*(r+o.z):return false
        elif v.x<r+o.z and v.y<r+o.w:return false
    for e in b.freight:
        if p.distance_squared_to(Vector2(e.spot.x,e.spot.z))<pow(.52*e.width+r,2):return false
    return true

static func yaw(out:Vector2) -> float:return atan2(out.x,out.y)

static func entrances(b):
    var index:=0
    for lease in b.leases:
        if lease.get("common",false):continue
        var i:=index;index+=1
        var tavern:bool=not lease.tower
        var choices:Array=[]
        var best:=-1
        var anchor:Vector2=lease.p
        var rank:int=b.chart.roll(b.s.source,5021+i)
        var trade:=int(((rank>>6)+i*3)%8)
        if lease.tower:
            trade=8 if b.s.kind==9 or lease.get("mill",false) else 9+(rank>>7)%4
            var id:=roundi(yaw((-anchor).normalized())*2./PI)
            if b.s.kind==9:id=1 if anchor.x<0. else 3
            for k in [0,1,-1,2]:choices.append(FACES[posmod(k+id,4)])
        else:choices=[lease.out,-lease.out]
        var spot:=Vector2.ZERO
        var front:=Vector2.ZERO
        var distance:=1.57
        # Seek the long approach first, then the opposite gable. A tower
        # may be fused into a curtain wall. Its stair opens on the free side.
        for gap in [1.57,1.14,.86]:
            for axis:Vector2 in choices:
                var p:Vector2=anchor+axis*lease.radius
                if not clear_at(b,b.centre+p+axis*gap,.373):continue
                if not clear_at(b,b.centre+p+axis*.69,.297):continue
                var safe:=true
                for door in b.plan.items:
                    if door.k!="entry":continue
                    var diff:Vector2=door.landing-b.centre-p
                    if absf(diff.dot(axis))<.521 and absf(diff.dot(Vector2(axis.y,-axis.x)))<1.39:safe=false;break
                if not safe:continue
                front=axis;spot=p;distance=gap;best=0;break
            if best>=0:break
        if best<0:
            # A wing totally enclosed in an adjoining structure must not
            # grow a door in solid stone. Use a shared stair inside that hall.
            b.plan.wings.append({"room":str(i+1),"trade":trade,"grade":lease.rise})
            continue
        var scale:=.931 if tavern else .846
        var pos:Vector2=spot+front*.182
        var e:Dictionary=b.item("entry","Войти · "+SHOPS[trade],pos.x,pos.y,"",1.,.0,.0,"room/"+str(i+1))
        e.target=SHOPS[trade];e.trade=trade;e.grade=lease.rise;e.room=str(i+1)
        e.out=front;e.landing=b.centre+spot+front*distance
        b.add("porch",spot.x,spot.y,.0,scale,yaw(front))
        b.turned(spot.x,spot.y,scale,.167,front)
        var lamp:=spot+front*.481+Vector2(front.y,-front.x)*.984
        b.add("lantern",lamp.x,lamp.y,2.013,.537,yaw(front))
        b.light(lamp.x,lamp.y,2.21,5.14)
    b.plan.addresses=index

# A connected plan built from a through hall, front bays and a rear bay.
# The two aisle widths and every gap leave at least two body diameters.
static func furnish(b,lease:Dictionary):
    var job:int=lease.trade
    var tower:=job>=8
    var grade:int=lease.get("grade",1)
    var r:RandomNumberGenerator=b.r
    var w:=r.randf_range(5.41,7.34) if not tower else r.randf_range(4.96,5.96)
    var d:=r.randf_range(5.63,7.88)+.571*grade
    var high:=r.randf_range(4.26,5.33)+(.632 if tower else .0)
    var partition:=r.randf_range(-1.08,1.29)
    var side:=1 if b.dice(2)>0 else -1
    var floor_tile:int=b.one([2,30,3]) if tower else b.one([25,25,6,24])
    var masonry:int=b.one([13,2,3]) if tower else b.one([4,4,13,8])
    var cloth:int=(b.dice(3)+job)%3
    var mood:int=b.dice(4)
    b.plan.title=lease.get("target",SHOPS[job]);b.plan.trade=job
    b.plan.rooms=[[-w,-d,w,d]]
    b.box(floor_tile,0.,0.,-.43,w*2.,.43,d*2.)
    b.box(6,.0,.0,high,w*2.,.246,d*2.)
    for s in [-1,1]:
        b.box(masonry,s*w,0.,0.,.23,high,d*2.)
        b.box(masonry,.0,d*s,0.,w*2.,high,.23)
        for t in [-1,1]:
            var z:float=d*t*.58
            b.add("window",(w-.16)*s,z,1.13,.41,-s*PI*.5)
            b.light((w-.83)*s,z,2.31,(-5.83 if tower and t==1 else 5.59))
            b.box(26,s*(w-.23),z-1.077,.0,.213,high,.236)
            b.box(25,(w-.41)*s,z,1.,.558,.146,1.83)
        b.add("standard"+str(cloth),s*(w-1.53),d*s*-1.+s*.206,1.58,.616,.0 if s==1 else PI)
    for j in range(-3,4):b.box(26,0.,d*j/3.53,high-.296,w*2.,.31,.231)
    if tower:
        # Chamfered rear bays in the round keeps.
        for s in [-1,1]:b.add("pillar",s*(w-.58),-d+.621,.0,1.,0.,Vector3(1.,high/5.83,1.));b.wall(s*(w-.58),-d+.621,.49)
    b.exit_door(d-.27)
    b.add("kilim"+str(cloth),0.,d-2.71,.0,r.randf_range(.859,1.053))
    var gap:=r.randf_range(1.24,1.861)
    var offset:=r.randf_range(-.949,.959)
    if mood!=0:
        for s in [-1,1]:
            var edge:float=offset+s*gap
            var len:float=w-edge*s
            b.box(masonry if mood==1 else 26,edge+s*len*.5,partition,.0,len,high,.26,true)
            b.box(24,edge,partition,-.018,.231,high,.361,true)
        b.box(26,offset,partition,3.04,gap*2.+.182,high-3.04,.372)
        b.add("trellis",offset,partition+.241,3.24,.841)
    else:
        for s in [-1,1]:b.add("pillar",s*(w-1.92),partition,.0,1.,0.,Vector3(.81,high/5.8,.81));b.wall(s*(w-1.92),partition,.441)
    if grade>1 or mood==3:
        # A second partition makes a secluded bedchamber without cutting
        # the return route or exposing the bed to the public room.
        var h:float=d+partition
        for j in [-1,1]:
            var width:float=(h-2.39)*.5
            b.box(26,1.695*side,(partition-d)*.5+j*(1.195+width*.5),.0,.192,high,width,true)
        b.box(26,1.695*side,(partition-d)*.5,3.14,.258,high-3.14,2.48)
    var rear:=Vector2(side*(w-1.427),-d+1.891)
    b.add("cot"+str(cloth),rear.x,rear.y)
    b.rail(rear.x,rear.y,.688,1.21,.714)
    b.add("oven",-side*(w-1.61),-d+.818)
    b.wall(-side*(w-1.61),-d+.818,.99,.61)
    b.wick(-side*(w-1.61),-d+1.226,.947,.814,0.,7.162,true)
    b.add("kilim"+str((cloth+1)%3),-.39*side,(partition-d)*.5,0.,.924)
    if job in [1,5,9,10,12]:
        b.add("bookcase",-.31*side,-d+.62)
        b.wall(-.31*side,-d+.62,1.122,.39)
    elif job in [2,4,7]:
        b.add("loom",-.31*side,-d+.812)
        b.rail(-.31*side,-d+.812,.899,.416,2.45)
    else:
        b.add("trestle",-.31*side,-d+.74,.0,.749)
        b.rail(-.31*side,-d+.74,1.444,.376,.753)
        b.add("spice",-.31*side,-d+.74,.76)
    b.add("lantern",.0,partition-2.36,2.71,.826)
    b.add("rope",.0,partition-2.36,3.43,1.,.0,Vector3(1.,high-3.17,1.))
    b.light(.0,partition-2.36,2.843,-7.76 if job==12 else 7.85)
    var x:float=(w-2.44)*side
    var z:float=(partition+d)*.5
    b.add("trestle",x,z,.0,.894,PI*.5)
    b.rail(x,z,.46,1.697,.91)
    var prop:String=["spice","parchment","cordials","breadboard","spice","parchment","harvest","breadboard","breadboard","tools","parchment","spice","parchment"][job]
    b.add(prop,x,z-.34,.908,.69,PI*.5*side)
    b.add("votive",x,z-1.209,.907,.543,PI*.5)
    var receipt:Dictionary=b.item("note","Читать записку",x,z+.78,"page",.682,.916,side*PI*.5)
    receipt.letter=LETTER[job]
    if lease.get('guild',-1)>=0:
        receipt.letter='Устав гильдии искателей. Наш знак — золотой ромб. Ищи его у лестницы. Главные ступени выходят к хозяевам подземелья, боковые — к дальним дворам. На каждой двери имя земли наверху.'
        receipt.name='Свод гильдии искателей'
    receipt.subject=lease.get("target",SHOPS[job])
    if job==2:b.add("loom",x+side*1.654,z,.0,.852,-side*PI*.5);b.rail(x+side*1.654,z,.384,.774,2.16)
    else:b.add("bench",x+side*1.54,z,.0,1.,-side*PI*.5);b.rail(x+side*1.54,z,.299,.951,.572)
    var left:float=-(w-1.321)*side
    if job==7 or job==11:
        b.add("cot"+str((cloth+2)%3),left,z)
        b.rail(left,z,.69,1.213,.717)
        b.item("haven","Отдохнуть",left+side*.613,z)
    else:
        var n:int=4 if job in [6,8] else 1+b.dice(3)
        for j in range(n):b.pack(left,z+1.41-.958*j,.871,0.,"parcel" if j%2==0 else "vat")
    if b.dice(3)==0:b.chest(side*(w-1.43),partition-1.382)
    elif job in [0,11]:b.item("herb","Взять звездоцвет",-side*(w-2.98),-d+1.71,"balsam",.828)
    b.person(-side*1.22,z-.889,-side*1.22,z+.89,TRADE[job],false,FACE[job])
    b.plan.people.back().work=job
    if b.dice(3)==0:b.person(-.49*side,partition-1.17,-.49*side,-d+2.238,"постоялец")
    b.light(-x,z,2.891,8.84)
    b.wick(x,z+1.371,1.261,.486,0.,6.52,true)
