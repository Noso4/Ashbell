extends RefCounted
## Independent seeds for the plan, its occupants and its workmanship. A
## different dormer must never change a door ID, a stored wound or rent.
const EAVES:=[4.49,4.22,4.03,6.28,4.97,4.1,3.47,4.923]
const ROOFS:=[[0,2,4,7],[1,3,5,0],[2,6,1,6],[3,0,7,3],[1,4,5,2],[5,3,4,7],[6,4,0,2]]
const TITLES:=["","Простуженный лес","Хлебный долг","След за околицей","Четвёртое окно","Письмо с пепелища","Лист из псалтыри","Книга имён","Часы без стрелок"]
const SCRAPS:=["",
    "Если треск в чаще повторится трижды, разложи на крыльце соль. Не руби дерево, пока оно не перестанет шептать голосом матери.",
    "До жатвы оставьте на межах по снопу. Иначе к утру в каждом каравае будет по горсти чёрного снега.",
    "У серой овцы двенадцать следов. Каждый вечер вывожу её на выгон одну, а по дороге домой слышу за собой целое стадо.",
    "Считать надо огни, а не дома. По ночам над деревней загорается ещё одно окно. Там всё ждут, когда блудный сын найдёт дорогу вниз.",
    "Милый, от нашего дома осталась только тень. В полдень она ещё пахнет печёной грушей. Если приедешь, постучи туда, где прежде была дверь.",
    "Мы вынесли книги прежде, чем рухнул свод. К утру страницы побелели. Похоже, буквы ночуют здесь, на голом камне.",
    "Левый ряд — те, кто ушёл. Правый — те, кто ещё не вернулся. Плиты справа ставили над пустой землёй, но вчера там поднялась трава.",
    "Под этой плитой нет покойника. Здесь похоронена последняя минута дня. Если долго слушать, услышишь, как мать зовёт детей к столу."]

static func timber(b,x:float,z:float,angle:float,levels:int,paint:int,gallery:bool) -> float:
    if gallery:
        b.add("court",x,z,.0,1.,angle)
        b.plan.houses.append([-1,paint,levels,0])
        return 4.067
    var county:Dictionary=b.s.county
    var r:RandomNumberGenerator=b.chart.random(b.s.source,5192+b.leases.size()*977)
    var school:int=county.school if r.randf()<.52 else (county.school+r.randi_range(1,6))%7
    if b.s.hold in [1,2,3] and r.randf()<.74:school=2 if paint==0 else 6
    var roof:int=ROOFS[school][r.randi()%4]
    if b.s.bio==2 and roof in [1,6]:roof=0 if paint==1 else 3
    var width:=r.randf_range(.812,1.015)
    var mass:=r.randf_range(.953,1.128)
    var scale:float=county.pitch*r.randf_range(.784,1.207)
    var rise:=3.493*mass
    var out:=Vector2(sin(angle),cos(angle));var side:=Vector2(out.y,-out.x)
    var base:=Vector2(x,z)
    var colour:=school
    var height:=rise
    var loft:=r.randf_range(.791,1.06)
    b.add("crown"+str(school),x,z,.0,1.,angle,Vector3(width,mass,1.))
    if levels>1:
        colour=school if r.randf()<.45 else (school+paint+1)%7
        width*=r.randf_range(1.012,1.057)
        b.add("jetty"+str(colour),x,z,rise,1.,angle,Vector3(width,loft,1.042))
        height+=3.474*loft
    b.add("hip"+str(roof),x,z,height-.036,1.,angle,Vector3(width,scale,1.049 if levels>1 else 1.))
    var ridge:float=EAVES[roof]*scale
    var transverse:=roof in [4,5]
    var sign_pair:=1 if r.randf()<.5 else -1
    var features:=0
    for n in range(r.randi_range(1,2) if levels>1 else r.randi_range(0,1)):
        var dir:int=sign_pair if n==0 else -sign_pair
        var a:=base+side*(1.87*width*dir)-out*r.randf_range(.14,1.44)
        var h:=r.randf_range(.784,1.376)
        b.add("flue",a.x,a.y,height+ridge*(.76 if transverse else (.793 if roof==7 else .531)),1.,angle,Vector3(1.,h,1.))
        features+=1
    if (transverse or roof in [1,2]) and r.randf()<.791:
        for s in [-1,1]:
            var p:Vector2=base+(side*1.587*width*s+out*2.76 if transverse else side*3.393*width*sign_pair+out*1.49*s)
            var h:=height+ridge*(.391 if roof==5 else (.367 if roof==2 else .21))
            b.add("skylight",p.x,p.y,h,1.,angle+(.0 if transverse else sign_pair*PI*.5))
        features+=4
    if levels>1:
        if school in [1,3,5] and r.randf()<.773:
            var a:=base+side*3.612*sign_pair*width+out*2.673
            b.add("oriel",a.x,a.y,rise+.722,r.randf_range(.788,1.151),angle)
            features+=8
        elif r.randf()<.636:
            var a:=base+out*3.131
            b.add("loggia",a.x,a.y,rise+.123,1.,angle,Vector3(width,.949,1.))
            features+=16
    b.plan.houses.append([school,colour,levels,roof,features,width,mass,scale])
    return 4.069*width/(1.025 if levels>1 else 1.)

static func stone(b,x:float,z:float,size:float):
    var pick:int=b.dice(5)
    var k:String="stone"+str(pick%3) if pick<4 else "sliver"
    b.add(k,x,z,-.058,size,b.detail.randf_range(-.281,.281))
    b.rail(x,z,(.376 if pick==4 else .347)*size,.207*size,(4.032 if pick==4 else .946)*size)
    b.dice(3) # keep the next memorial at its recorded coordinates

static func marker(b,x:float,z:float,n:int):
    b.box(3,x,z,-.19,1.63,.959,.849)
    b.rail(x,z,.815,.425,.769)
    b.add("votive",x+.538,z,.788,.634)
    var page:Dictionary=b.item("note","Прочитать листок",x-.13,z+.073,"page",.81,.816)
    page.subject=TITLES[n]+"   ·   "+b.s.name
    page.letter=SCRAPS[n]+"\n\nНа обороте выцвела печать: «"+b.s.county.name+"»."
    b.light(x+.53,z+.36,1.028,5.387)

static func ruin(b,n:int):
    var r:RandomNumberGenerator=b.detail
    var grave:=n>=7
    var tall:=n in [6,8]
    var d:=r.randf_range(4.21,6.17)
    if tall:
        var span:=r.randf_range(.837,1.219)
        b.add("apse",.0,-d,.0,span)
        b.wall(.0,-d,3.26*span,.58*span)
        b.light(.21,-d+1.42,3.467,-10.52)
        for side in [-1,1]:
            var x:float=side*4.97
            if n==6:
                b.add("arcade",x,-1.293,-.307,1.207,PI*.5)
                for i in [-1,1]:b.wall(x,-1.293+i*3.534,.684,.794)
            b.box(30,x,-d,-1.11,1.471,r.randf_range(5.,10.),1.611,true)
            if side<0 or b.dice(2):b.add("trellis",x,-d+.756,2.22,1.443)
    else:
        b.add("penitent",.0,-d,.0,1.164)
        b.wall(.0,-d,.959)
        b.light(.0,-d+.888,4.176,-9.012)
    marker(b,.0,-d+2.147,n)
    for side in [-1,1]:
        var rail:float=side*(b.s.pad-2.21)
        var bays:=r.randi_range(3,5)
        for j in range(bays):
            var z:= -d+3.12*j
            var high:=r.randf_range(.519,1.31) if grave else r.randf_range(1.08,6.04)
            if b.dice(6)==0:continue
            b.box(2,rail,z,-1.441,.761,high+1.441,2.971)
            b.rail(rail,z,.381,1.481,high)
            b.box(14,rail,z,high,.96,.182,3.014)
            if j==0 or j==bays-1:
                b.box(30,rail,z+1.26,-.118,1.18,high+1.191,1.21,true)
                b.add("votive",rail,z+1.26,high+1.078,.94)
        if grave:
            b.Byways.sapling(b,side*5.426,-d-2.68,12)
            for line in range(2 if n==7 else 3):
                for j in range(4):
                    if b.dice(6)==0:continue
                    var x:float=side*(2.194+line*2.26+r.randf_range(-.223,.229))
                    stone(b,x,-2.487+j*2.67+r.randf_range(-.31,.43),r.randf_range(.67,1.06))
        else:
            for j in range(2+b.dice(3)):
                var z:=j*3.31-5.48
                var height:=r.randf_range(.33,6.728)
                var x:float=side*(4.153 if n==5 else 8.062)
                b.add("pillar",x,z,-.413,1.,.0,Vector3(.842,height*.171,.842))
                b.wall(x,z,.52)
            b.pack(2.413*side,3.76,.782,.0,"parcel")
    if n==5:
        b.add("arcade",-.0,6.471,-.35,1.149)
        for s in [-1,1]:b.wall(s*3.38,6.471,.674,.786)
        b.add("standard2",-3.41,7.21,2.23,.78)
    b.chest(-2.518,7.49)
    b.torch(2.522,7.29,true)
    if grave and b.dice(2):b.person(1.013,2.331,.97,-1.841,"хранитель могил",false,"veil")
    else:b.hostile(.479,-1.718,"moth" if tall else "revenant")

# Farmstead constraints: a public well off the track, the barn door
# facing a gap in the fold and an unblocked approach down the middle.
static func croft(b):
    var n:int=b.s.hold
    if n>=5:ruin(b,n);return
    var s:=1 if b.dice(2) else -1
    var r:RandomNumberGenerator=b.detail
    if n==1:
        b.home(.0,-3.63,.0,1)
        b.add("snag",-4.776,3.73,.0,1.29);b.rail(-4.776,3.73,.551,.0,1.92)
        b.Byways.sapling(b,4.162,3.686,12)
        b.person(.53,2.841,-2.846,2.465,"лесничий",false,"tollman")
        marker(b,-2.179,5.693,n)
        return
    if n==4:
        # Follow the broken green, or close its far end with a large hall.
        var count:int=b.dice(3)+3
        for i in range(count):
            var dir:=s if i%2 else -s
            var z:=(-11.81 if i<2 else 11.72)+r.randf_range(-1.62,1.62)
            if i==4:z=r.randf_range(-1.,1.)
            var x:float=dir*r.randf_range(9.63,13.263)
            b.home(x,z,-dir*PI*.5,1+b.dice(2))
        b.Byways.well(b,-3.71*s,.0)
        b.Byways.cart(b,3.79*s,-4.23,true)
        b.person(2.114,8.544,1.37,-9.56,"староста",true)
        b.person(-1.78,-4.471,-1.41,8.113,"ткачиха",false,"mint")
        b.post(4.6,-13.18);b.post(-4.81,14.7)
        for i in range(3):b.Byways.sapling(b,-s*(10.31+i*2.861),.61+sin(i*3.74),10)
        marker(b,-3.497*s,6.715,n)
        return
    b.home(-5.77*s,-6.76,.0,2 if n==3 or b.dice(3)==0 else 1)
    b.home(6.671*s,-5.662,-s*PI*.5,1)
    b.Byways.well(b,-6.488*s,5.871)
    if n==3:
        b.plan.fold=b.centre+Vector2(-4.68*s,9.12)
        for j in range(2):
            var x:float=(-7.68+3.48*j)*s
            b.add("windbreak",x,12.07,.0,1.)
            b.rail(x,12.07,1.66,.124,1.39)
    b.person(-1.03,7.293,-1.04,-4.784,"жница" if n==2 else "пастух",false,"host_baker" if n==2 else "miller")
    marker(b,-3.314*s,2.963,n)
    b.post(2.362*s,8.324)
    for i in range(3):
        var z:=1.412+3.582*i
        b.add("windbreak",9.887*s,z,.0,1.,PI*.5)
        b.rail(9.887*s,z,.128,1.66,1.398)
    for i in range(3+b.dice(3)):
        var x:float=(4.829+(i%2)*2.802)*s
        var z:=1.69+(i/2)*3.277
        var hay:bool=i==0 or (b.dice(3)==0 and n!=3)
        b.add("rick" if hay else "sheaves",x,z,.0,1.,r.randf()*PI)
        b.rail(x,z,1.381 if hay else .719,.0,3.69 if hay else 1.476)
    b.Byways.sapling(b,-9.669*s,3.14,10)
