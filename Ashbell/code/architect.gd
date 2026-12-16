extends RefCounted
## Describe the settlement independently from the order the game streams
## it. All output is local: a lot may move under the floating origin without
## changing its plan, its citizens' identities or its already opened chests.
const Quays=preload('res://code/quays.gd')
const Byways=preload("res://code/byways.gd")
const Crypt=preload("res://code/catacombs.gd")
const Housing=preload("res://code/tenements.gd")
const Yard=preload("res://code/doorstep.gd")
const Wrights=preload("res://code/wrights.gd")
const Chart=preload("res://code/strata.gd")
const WOMEN:=["Лея","Руна","Эрса","Айлин","Эльва","Ясна","Севера","Лада","Сибилла","Веста","Нива","Оса","Сольвейг","Тала","Злата","Марена"]
const MEN:=["Олле","Берт","Ворон","Яр","Хольт","Осип","Дарен","Шафран","Мирт","Левко","Стах","Горис","Арден","Юст","Рябой","Назар"]
const GIRLS:=["enna","dove","host_baker","host_tea","cherry","kus","host_pell","mint","lute","toma","widow","roadkeeper","leaf","soroka","veil"]
const BOYS:=["brin","theo","roan","ashore","host_pilot","iona","snail","miller","kar","scribe","tollman","goldsmith","lecturer"]
const GUARDS:=["watch","vela","ram","duty","fil","keeper","garnet","dusk"]
const PLACES:={0:"Таверна «Сорочий двор»",1:"Глубокие казематы",2:"Склеп хора",3:"Зеркальный зал",4:"Затопленные штольни",5:"Склад лоцманов",6:"Костяные сады",10:"Пещера созвездий"}
const OCT:=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
var r:=RandomNumberGenerator.new()
var detail:RandomNumberGenerator
var s:Dictionary
var plan:Dictionary
var centre:Vector2
var base:float
var inside:bool
var code:String
var dress:=0
var freight:=[]
var chart
var leases:=[]
var lease:Dictionary={}
var module:=1.

func _init(geography,plot:Dictionary,room:bool=false,door:Dictionary={}):
    chart=geography;lease=door
    s=plot;inside=room
    centre=Vector2.ZERO if room else s.p
    base=0. if room else s.h
    var flat:String=door.get("room","")
    var number:=int(flat) if flat else 0
    code=("d" if room else "s")+s.uid+(":"+flat if flat else "")+"~"
    r=chart.random(s.source,(706 if room else 507)+number*803)
    dress=s.style
    # Dressing a facade must not shuffle residents, rewards or passages.
    detail=chart.random(s.source,(1491 if room else 1490)+number*942)
    plan={"axes":{},"houses":[],"site":s,"parts":{},"items":[],"lamps":[],"people":[],"foes":[],"walls":[],"tops":{},"wicks":[],"spins":[],"area":1 if room else 0,"id":code,"stands":[],"rooms":[],"title":PLACES.get(s.kind,s.title),"links":{},"wings":[],"exits":[],"entrance":Vector2.ZERO,"depth":0,"landing":Vector2.ZERO}

func dice(n:int) -> int:return r.randi()%n
func one(options:Array):return options[dice(options.size())]
func at(x:float,z:float,h:float=.0) -> Vector3:return Vector3(centre.x+x,base+h,centre.y+z)
func add(key:String,x:float,z:float,y:float=.0,scale:=1.,turn:=.0,aspect:=Vector3.ONE):
    if not plan.parts.has(key):plan.parts[key]=[]
    # Compact lots narrow the frame but keep the headroom and door size.
    var shape:=Basis(Vector3.UP,turn)*Basis.from_scale(aspect*scale)
    var tr:=Transform3D(shape.scaled(Vector3(module,1.,module)),at(x*module,z*module,y))
    plan.parts[key].append(tr)

func wall(x:float,z:float,dx:float,dz:float=.0):
    plan.walls.append(Vector4(x+centre.x,z+centre.y,dx,dz))

# Broad phase: unchanged bucket format. Narrow phase: the actual front
# and half-extents, including the porch and its diagonal returns.
func turned(x:float,z:float,w:float,d:float,n:Vector2,high:=INF):
    var hw:=absf(n.y)*w+absf(n.x)*d
    var hd:=absf(n.x)*w+absf(n.y)*d
    wall(x,z,hw,hd)
    var key:Vector4=plan.walls.back()
    if absf(n.x*n.y)>.00001:plan.axes[key]=Vector4(n.x,n.y,w,d)
    if is_finite(high):plan.tops[key]=base+high

func rail(x:float,z:float,dx:float,dz:float,high:float):
    wall(x,z,dx,dz)
    plan.tops[plan.walls.back()]=base+high

func wick(x:float,z:float,y:float,scale:float,turn:float,radius:float,flame:=false):
    var id:="wick"+code+str(plan.wicks.size())
    var pt:=at(x,z,y)
    plan.wicks.append({"id":id,"book":code,"zone":plan.area,"spot":pt,"size":scale,"turn":turn,"radius":radius,"flame":flame})

func box(tile:int,x:float,z:float,y:float,w:float,h:float,d:float,solid:=false):
    add("ashlar"+str(tile),x,z,y,1.,0.,Vector3(w,h,d))
    if solid:wall(x,z,w*.5,d*.5)

func light(x:float,z:float,y:float,radius:float):
    var p:=at(x,z,y)
    plan.lamps.append(Vector4(p.x,p.y,p.z,radius))

func post(x:float,z:float,turn:=.0,dy:=.0):
    var d:=Vector2(sin(turn),cos(turn))*.646
    add("torchpost",x,z,dy,1.,turn)
    wick(x+d.x,z+d.y,dy+2.23,.64,turn,8.33)
    wall(x,z,.154)

func item(k:String,title:String,x:float,z:float,model:String="",scale:=1.,y:=.0,turn:=.0,tag:="") -> Dictionary:
    var pt:=at(x,z,y)
    var suffix:String=tag if not tag.is_empty() else str(plan.items.size())
    var e:={"id":k+code+suffix,"name":title,"k":k,"spot":pt,"model":model,"size":scale,"turn":turn,"zone":plan.area,"site":s,"book":code}
    plan.items.append(e)
    return e

func person(x:float,z:float,u:float,v:float,post_name:String,guard:=false,portrait:=""):
    var female:=dice(2)==0
    var skin:String=portrait
    if skin.is_empty():skin=one(GUARDS) if guard else one(GIRLS if female else BOYS)
    var really_female:=skin in GIRLS or skin in ["vela","dusk"]
    var first:String=one(WOMEN if really_female else MEN)
    var path:=[centre+Vector2(x,z),centre+Vector2(u,v)]
    var start:Vector2=path[0];var end:Vector2=path[1]
    var route:=[start,start.lerp(end,.41),end]
    var late:=[end,start] if guard else [start,start.lerp(end,.32)]
    var id:="folk"+code+str(plan.people.size())
    plan.people.append({"id":id,"model":skin,"name":first+", "+post_name,"trade":post_name,"site":s,"job":"guard" if guard else "pilot","style":3 if guard else (2 if really_female else 1),"height":detail.randf_range(.967,1.043),"zone":plan.area,"route":route,"late":late,"book":code,"verse":dice(7)})

func hostile(x:float,z:float,k:String=""):
    var id:="foe"+code+str(plan.foes.size())
    plan.foes.append({"id":id,"k":k if k else ("moth" if dice(2) else "revenant"),"p":centre+Vector2(x,z),"book":code,"seed":r.randf()*21.})

func torch(x:float,z:float,cold:=false,reach:=10.26):
    box(2,x,z,-.13,.55,1.15,.55)
    rail(x,z,.292,.292,1.14)
    box(14,x,z,.972,.72,.158,.72)
    if cold:
        add("quartz",x,z,1.11,1.18)
        light(x,z,1.54,-9.9)
    else:wick(x,z,1.54,.88,0.,reach,true)

func doors(x:float,z:float):
    add("gateway",x,z)
    wall(x,z,1.746,.174)
    for j in [-1,1]:wall(x+1.57*j,z+.167,.203,.287)
    if s.kind in [0,5]:leases.back().common=true
    var target:String=PLACES[s.kind]
    var e:=item("entry","Войти · "+target,x,z+.196)
    e.target=target;e.out=Vector2.DOWN;e.gate=0
    if s.shafts:
        e.bank=s.cell;e.name="Спуск · "+target
        # The guild counter is placed against the finished, rotated wall.
    e.landing=Vector2(x,z+2.32)+centre
    plan.entrance=Vector2(x,z+.196)+centre
    for side in [-1,1]:
        add("lantern",x+side*1.55,z+.519,1.89,.788)
        light(x+side*1.55,z+.768,2.21,6.1)

# Keep freight separate until the plan is complete: adding a pallet cannot
# renumber a resident, a chest or a threshold in a saved world.
func pack(x:float,z:float,scale:=1.,turn:=.0,model:="cask",y:=.0):
    var parcel:=model=="parcel"
    var e:=item("crate","Разбить ящик" if parcel else "Разбить бочку",x,z,model,scale,y,turn if not parcel else .0,"load/"+str(freight.size()))
    e.width=scale;e.stack=false
    freight.append(plan.items.pop_back())

func finish() -> Dictionary:
    if not inside:
        Housing.entrances(self)
        if s.hold or s.kind in [0,9,11,12,15,16]:Yard.new(self).dress()
        Byways.bearing(self)
        Crypt.surface(self)
        Byways.outskirts(self)
        chart.ward.raise_ward(self)
        if s.shafts:Crypt.lodges(self)
        if s.cell==Vector2i.UP or s.kind==5:Quays.build(self,Quays.named(chart,s.cell))
    plan.items.append_array(freight)
    return plan

func chest(x:float,z:float,angle:=.0):
    var e:=item("chest","Открыть ларец",x,z,"case",1.,.0,angle)
    rail(x,z,.615,.399,.62)
    e.loot=int(one([2,3,5,6,7,9,10,11]))

func home(x:float,z:float,turn:float,levels:int=1):
    # The existing inn and gateway share a chartered wall. Other lots
    # may splay from either side of their old green into the new ward.
    if s.hold>0 and s.hold<5 or (s.kind==0 and absf(turn)>.5):
        turn+=(.074+.133*chart.noise(s.cell.x,s.cell.y,3102+leases.size()))*(1. if leases.size()%2 else -1.)
    var color:=dice(3)
    var gallery:bool=levels==2 and (s.bio in [2,5] or detail.randi()%5==0)
    var width:=Wrights.timber(self,x,z,turn,levels,color,gallery)
    var d:=Vector2(sin(turn),cos(turn))
    turned(x,z,width,3.084,d)
    var side:=Vector2(d.y,-d.x)
    leases.append({"p":Vector2(x,z),"out":d,"tower":false,"radius":3.48 if gallery else 3.296,"rise":levels})
    var a:=Vector2(x,z)+3.32*d-1.15*side
    add("lantern",a.x,a.y,1.76,.669,turn)
    light(a.x,a.y,2.08,6.52)
    # Chimneys, herb garlands and planters vary independently of story rolls.
    if detail.randi()%5!=0:
        var b:=Vector2(x,z)+(3.49 if gallery else 3.28)*d+2.04*side
        add("trellis",b.x,b.y,3.03+color*.581,detail.randf_range(.61,1.19),turn)
        if detail.randi()%3==0:
            b+=d*.51
            add("coppervine",b.x,b.y,.0,.96,turn)
            rail(b.x,b.y,.31,.0,.89)
    if levels==2 and detail.randi()%2:
        var b:=Vector2(x,z)+(3.61 if gallery else 3.32)*d-2.12*side
        add("standard"+str(dress%3),b.x,b.y,2.64,.58,turn)
    for j in range(dice(3)+1):
        var b:=Vector2(x,z)+3.7*d+side*(3.215-.875*j)
        pack(b.x,b.y,r.randf_range(.76,.96),r.randf(),"parcel" if j==1 else "cask")

func tent(x:float,z:float,turn:float):
    var d:=Vector2(sin(turn),cos(turn))
    var side:=Vector2(d.y,-d.x)
    add("awning"+str(dress%2),x,z,.0,1.,turn)
    var a:=Vector2(x,z)+d*.85
    add("trestle",a.x,a.y,.0,1.,turn)
    add("harvest" if x<.0 else "breadboard",a.x,a.y,1.002,1.,turn)
    var eave:=Vector2(x,z)+d*1.79-.91*side
    add("trellis",eave.x,eave.y,2.587,.471,turn)
    turned(a.x,a.y,1.82,.449,d,1.13)
    for i in [-1,1]:
        var p:Vector2=Vector2(x,z)+i*side*2.19+d*1.41
        wall(p.x,p.y,.09)
        add("lantern",p.x,p.y+d.y*.126,1.64,.566)
    light(a.x,a.y,1.99,8.1)
    for j in range(3):
        var b:=Vector2(x,z)-d*.92+side*(j-1)*1.55
        pack(b.x,b.y,.853,.0,"parcel" if j==1 else "vat")
    var b:=Vector2(x,z)+d*2.09-side*1.44
    var c:=b+side*3.1
    var display:String=["leaf","mint","cherry"][dress%3] if x<0 else ["roan","goldsmith","host_baker"][dress%3]
    person(b.x,b.y,c.x,c.y,"меняла",false,display)

func keep(x:float,z:float,height:float,width:float,tip:=true):
    var ratio:=Vector3(width,height/12.,width)
    add("donjon",x,z,.0,1.,0.,ratio)
    wall(x,z,width*3.073)
    leases.append({"p":Vector2(x,z),"tower":true,"radius":3.074*width+.045,"rise":2 if height>15. else 1})
    if tip:
        var spire:=r.randf_range(.96,1.36)*width
        var roof:="spire"
        if s.kind in [0,1,2,6]:
            if dress==1 or (s.bio==1 and dress==4):roof="cupola"
            elif dress==3 or (s.bio==2 and dress!=0):roof="diadem"
        var collar:float={"cupola":9.,"diadem":7.16,"spire":12.1}[roof]
        add(roof,x,z,height,1.,.0,Vector3(width,spire,width))
        if dice(4)>0:add("pennon",x,z,height+collar*spire,1.12*width,.21)
    else:
        add("merlon",x,z,height,width)
        add("pennon",x,z,height+.64,width*1.38,.24)

func altar(x:float,z:float):
    wall(x,z,.542)
    var seal:String=["heron","hart","script","saint","script","hart","heron"][posmod(s.source.x*37+s.source.y*67+dress,7)]
    item("haven","Отдохнуть у святыни",x,z,seal,3.08)
    light(x,z+.64,1.58,-7.8)

func settlement():
    var spawn:bool=s.cell==Vector2i.ZERO
    # A clear north/south spine with an inn, stalls and staggered houses.
    var sign:=1 if dice(2) else -1
    # The starting sightline is always walkable. Other towns branch into a
    # covered yard, a clock court or an open cattle market on the far side.
    var court:=dress if spawn else detail.randi()%4
    var reverse:int=-1 if s.bio in [1,2,5] else 1
    var wide:=dress in [0,3]
    for side in [-1,1]:
        for j in [-1,0,1]:
            if side==sign and j==0:continue
            if not spawn and dice(6)==0 and j!=1:continue
            if j==-1 and side==-sign and court==1:
                keep(-sign*12.72,-11.61,19.1+detail.randf_range(0.,9.),1.11,true)
                add("tracery",-sign*12.72,-8.33,11.89,.71)
            elif j==-1 and court==2:
                home(side*11.12,-13.35,.0,2)
                add("arcade",side*11.21,-7.41,.0,.776)
                for dx in [-1,1]:wall(side*11.21+dx*2.29,-7.41,.491)
            elif j==1 and s.bio==5 and side==sign:
                keep(side*13.38,11.71,16.57,1.18)
                add("standard2",side*13.38,15.07,2.62,1.23)
            else:
                var pos:float=side*(r.randf_range(11.88,14.25)+(1.95 if wide else .0))
                var rise:=1+dice(2)
                home(pos,j*10.91+r.randf_range(-1.05,1.05),-side*PI*.5,2 if s.bio==2 else rise)
        tent(side*(8.04 if wide else 6.74),side*6.44*reverse,-side*PI*.5)
        for j in [-1,1]:post(3.72*side,15.96*j,-side*1.57)
    # Walk into the two-storey common room, not just up to a facade.
    home(12.73*sign,-.46,0.,2)
    doors(12.73*sign,3.02)
    add("signet",10.32*sign,3.77,3.07,1.21)
    add("trellis",15.01*sign,2.987,3.46,1.31)
    if dress in [1,4]:
        add("festoons",.0,1.24)
        for side in [-1,1]:wall(5.1*side,1.24,.081)
    if s.bio==2:
        for side in [-1,1]:
            add("antler",side*7.51,-15.78,-.16,.71)
            wall(side*7.51,-15.78,1.43)
    elif dress in [0,3]:
        for side in [-1,1]:
            add("pillar",side*6.32,-14.74,.0,1.,.0,Vector3(1.65,1.28,1.65))
            wall(side*6.32,-14.74,.935)
            add("heron" if dress==0 else "falcon",side*6.32,-14.74,7.29,4.81 if dress==0 else 1.02)
    for turn in [-1,1]:
        var xx:float=(6.62 if wide else 5.32)*turn
        add("coppervine",xx,turn*3.36*reverse,.0,1.09)
        rail(xx,3.36*turn*reverse,.35,.0,.67)
    add("wagon",-6.68*reverse,15.04,.0,.82,-.126)
    rail(-6.68*reverse,15.04,.715,.77,1.21)
    if s.bio in [0,1]:
        for side in [-1,1]:
            # Put the arch across from each stall, never through its awning.
            var z:float=-side*reverse*6.6
            add("trellis",side*5.92,z+.14,7.91,1.67)
            add("arcade",side*5.92,z,.0,.951,PI*.5)
            for n in [-1,1]:wall(side*5.92,z+n*2.81,.755,.51)
    altar(-4.32*reverse,9.68 if wide else 12.58)
    chest(6.52*reverse,13.6,.14)
    person(1.22,11.11,1.86,5.91,"летописец",false,("host_tea" if dress%2==0 else "lecturer") if spawn else "")
    person(-2.36,-12.1,-2.46,4.33,"дозор",true)
    if dice(2)>0:person(5.19,-4.61,6.18,-12.63,"гонец")
    if court==3:
        for j in [-1,1]:
            add("wagon",j*8.4,-10.,.0,1.,PI)
            rail(j*8.4,-10.,.879,.89,1.53)
    if not spawn or dress==2:
        add("arcade",.0,-16.9,.0,1.)
        for side in [-1,1]:wall(2.97*side,-16.9,.56,1.08)

func citadel():
    # The gate towers, side courts, skyline and apsidal forest of turrets
    # are independently dimensioned, not rotations of one castle model.
    var size:=r.randf_range(8.21,11.04)
    var spires:=2+dice(2)
    var high:=r.randf_range(27.8,44.6)
    if dress==1:
        # Two great pendants with an open sky bridge instead of one spine.
        for dx in [-1,1]:keep(5.1*dx,-12.11,high,1.24,true)
        box(3,.0,-11.73,high*.693,8.53,3.23,3.92)
        add("tracery",.0,-9.38,high*.693+1.54,1.13)
    elif dress==3:
        keep(.0,-10.1,high,1.98,true)
        add("falcon",.0,-5.76,high+.8,2.16)
        for a in [-1,1]:keep(a*14.8,-7.8,high*.76,1.04,true)
    else:
        keep(.0,-10.1,high,1.51,true)
        if dress==4:add("lancets",.0,-5.66,high*.77,2.28)
    box(3,0,-4.7,-1.32,13.9,20.,7.9,true)
    for y in [.26,4.94,15.07,18.36]:box(14,0,-4.7,y,14.6,.47,8.47)
    add("tracery",0,-.54,10.7,1.39)
    add("spire",.0,-4.81,18.57,1.,.0,Vector3(2.13,1.11,1.23))
    doors(0,-.49)
    for a in [-1,1]:
        for j in range(spires):
            var x:float=a*(size+(3.54 if j==1 else .0))
            var z:float=-5.16-j*6.44
            var w:=r.randf_range(.56,.94)
            keep(x,z,high*(.42+.124*j+.12*r.randf()),w,dice(4)>0)
        keep(5.58*a,16.44,13.+dice(8),.89,dress%2==0)
        keep(a*18.19,15.9,15.+dice(7),.83,true)
        add("rampart",12.12*a,16.11,.0,1.)
        wall(12.12*a,16.11,4.79,.83)
        for j in range(3):
            add("rampart",a*18.78,9.26-j*9.5,.0,1.,PI*.5)
            wall(a*18.78,9.26-j*9.5,.764,4.84)
        add("window",4.91*a,-.57,5.19,.89)
        add("pillar",6.77*a,-.27,.0,1.,0.,Vector3(1.39,3.23,1.39))
        wall(6.77*a,-.27,.733)
        wall(2.97*a,16.5,.546,.995)
        post(2.49*a,12.38)
        torch(3.7*a,2.14)
        add("obelisk",2.63*a,19.14,.0,1.21)
        wall(2.63*a,19.14,.79)
        home(a*12.86,5.04,-a*PI*.5)
        add("standard"+str(dress%3),5.58*a,19.29,4.1,1.426)
        add("standard"+str(dress%3),4.96*a,-.06,9.47,1.056)
        add("trellis",a*11.41,17.14,7.03,1.94)
        if dress in [1,3]:
            add("arcade",a*11.74,16.4,8.23,1.,.0,Vector3(2.06,.97,1.2))
    # A closed rear curtain, tied into both flanks. Its two projections
    # cover the junction with the existing walls even on a diagonal view.
    for a in [-1,1]:
        add("rampart",18.78*a,-16.76,.0,1.,PI*.5,Vector3(.546,1.,1.))
        wall(18.78*a,-16.76,.766,2.61)
        add("donjon",18.78*a,-19.13,.0,1.,.0,Vector3(.743,1.083,.743))
        add("merlon",18.78*a,-19.13,12.99,.743)
        wall(18.78*a,-19.13,2.301)
        add("standard"+str(dress%3),18.78*a,-21.398,5.228,.88,PI)
    for i in 4:
        var x:float=(i-1.5)*9.48
        add("rampart",x,-19.13,.0,1.,PI)
        wall(x,-19.13,4.796,.793)
    add("arcade",0,16.5)
    if dress in [0,2,4]:
        add("falcon" if dress==4 else "lancets",.0,16.46,8.63,1.08)
    else:
        add("arcade",.0,16.63,8.21,1.,.0,Vector3(1.7,.984,1.17))
        add("tracery",0,17.49,12.1,1.137)
    person(1.97,9.69,2.12,3.78,"кастелян",true)
    person(-5.36,6.3,-8.06,10.04,"переписчик")
    chest(-8.61,2.74)

func abbey():
    var length:=2+dice(2)
    var roof:=r.randf_range(9.2,14.2)
    box(3,0,-7.89,-2.,12.,roof+3.,8.29,true)
    box(8,0,-7.89,roof+.94,12.89,.8,8.96)
    add("tracery",0,-3.395,roof*.69,1.07)
    doors(0,-3.53)
    for side in [-1,1]:
        keep(side*6.18,-6.62,roof*1.23,.779)
        for i in range(length):
            var z:=1.17+5.92*i
            add("arcade",side*6.18,z,.0,.982,PI*.5)
            wall(side*6.18,z-2.94,.835,.51)
            wall(side*6.18,z+2.94,.835,.51)
            if i<2:
                add("window",side*9.61,z,.0,1.,-side*PI*.5)
                wall(side*9.61,z,.32,1.71)
            if i%2==0:torch(side*5.1,z,true)
        add("standard2",side*3.95,-3.29,2.84,.91)
        box(3,2.32*side,1.37,-.21,.883,1.287,.81)
        box(14,2.32*side,1.37,1.077,.971,.127,.94)
        rail(2.32*side,1.37,.45,.41,1.213)
        add("votive",2.32*side,1.37,1.204,.91)
        for q in range(length):add("trellis",4.96*side,1.3+q*5.92,6.521,1.74,PI*.5)
    altar(-10.68,-1.71)
    add("lancets",0,-7.49,roof+1.57,1.07)
    person(-2.41,5.31,1.51,6.77,"хранительница хора",false,"veil")
    item("verse","Прочесть слова певчих",0,1.05,"voice",1.76)
    light(.0,1.14,1.11,-6.4)
    chest(12.77,1.71)

func starhouse():
    var radius:=r.randf_range(7.81,9.72)
    var spread:=r.randf_range(.89,1.18)
    add("amberwood",.0,.0,.0,spread)
    wall(.0,.0,1.584*spread)
    light(0,.0,4.61,-12.1)
    for j in range(12):
        if j%6==0:continue
        var a:=j*PI/6.
        var p:=Vector2(signf(sin(a))*radius, (j%6-3)*3.25)
        if dice(5)==0:add("rune",p.x,p.y,.0,.98,a)
        else:
            var h:=r.randf_range(.74,1.96)
            add("pillar",p.x,p.y,.0,1.,a,Vector3(1.28,h,1.28))
            add("quartz",p.x,p.y,5.92*h,2.17,a)
        wall(p.x,p.y,.724)
    box(30,.0,-10.31,-1.64,8.41,7.47,3.71,true)
    add("lancets",.0,-10.31,5.91,1.48)
    doors(.0,-8.32)
    for a in [-1,1]:
        add("obelisk",a*3.51,-8.71,.0,2.243)
        wall(a*3.51,-8.71,1.873)
        add("standard1",a*3.51,-7.1,3.34)
    person(-2.52,3.31,-.5,6.31,"звездочёт",false,"lecturer")
    chest(1.23,-5.19)

func pithead():
    var grave:bool=s.kind==6
    var rift:bool=s.kind==10
    box(30 if not grave else 3,.0,-6.37,-3.44,11.42,9.,6.12,true)
    for i in range(11):
        var x:=r.randf_range(-5.41,5.41)
        var y:=r.randf_range(.5,1.3)
        var z:float=-6.62+r.randf_range(-1.73,1.42)
        var spin:=r.randf()*6.
        if grave:add("obelisk",x,z,5.16,y,spin)
        elif not rift:add("quartz",x,z,5.16,1.66*y,spin)
    doors(.0,-3.14)
    if grave:
        add("hart",.0,-4.33,5.58,8.31)
        for a in [-1,1]:
            add("trellis",3.97*a,-3.,4.89,1.263)
            keep(a*6.71,-5.21,8.6+detail.randf_range(0.,6.4),.61)
            add("standard0",a*6.71,-3.24,1.28)
        add("falcon",0.,-8.09,4.87,2.57)
    elif rift:
        add("lancets",.0,-6.31,5.62,1.96)
        for a in [-1,1]:
            add("pillar",4.11*a,-4.32,.0,1.,.0,Vector3(2.93,2.19,2.93))
            add("quartz",4.11*a,-4.32,12.96,3.32)
            add("standard1",4.11*a,-2.24,4.11)
        add("arcade",.0,-2.96)
    else:
        add("pitframe",.0,-2.48)
        add("haul",.0,-.99)
        for a in [-1,1]:
            wall(2.78*a,-2.48,.231,1.01)
            add("wagon",3.11*a,3.21,.0,1.231,.18*a)
            rail(3.11*a,3.21,1.,1.07,1.86)
            box(23,.768*a,4.66,.014,.087,.092,13.78)
        for i in range(16):box(26,0.,-1.41+i*.79,.002,2.17,.057,.173)
    for a in [-1,1]:
        if grave:
            for j in range(3):
                for k in range(5):
                    var x:float=a*(3.88+j*3.44+r.randf_range(-.5,.46))
                    var z:=k*4.41-5.75
                    if j==0 and k==0:continue
                    add("stone"+str(dice(3)),x,z,.0,r.randf_range(.86,1.72),r.randf_range(-.58,.56))
                    wall(x,z,.413)
                    dice(4) # retain the old order of the stones
        else:
            for j in range(6):
                var x:float=a*(6.12+sin(j*2.3)*2.13)
                var z:=j*3.49-8.1
                var q:=r.randf_range(.73,2.42) if rift else r.randf_range(1.12,3.31)
                var turn:=r.randf()
                if rift:
                    x=a*(9.68+j*-.713+sin(j*2.73)*1.36)
                    z=-9.13+3.86*j+cos(2.72*j)*1.31
                    add("rune",x,z,-.49,q,(turn-.44)*a)
                elif j%2:
                    add("quartz",x,z,-.19,q*.827,turn)
                else:
                    add("obelisk",x,z,-.83,q*.452,turn)
                wall(x,z,.53*q if rift else .84)
        torch(2.34*a,6.26,not grave)
    chest(-2.69,-1.71)
    hostile(-1.23,4.67,"moth" if rift else "revenant")
    if dice(2):hostile(1.31,7.39)

func harbour():
    home(-9.71,-7.,.0,2)
    add("signet",-7.33,-2.67,2.94,1.19)
    add("festoons",.0,8.01,.0,.849)
    for q in [-1,1]:wall(q*4.33,8.01,.071)
    doors(-9.71,-3.46)
    home(9.79,-8.44,.0)
    tent(6.97,3.84,PI)
    for j in range(2):
        var reach:=r.randf_range(11.1,17.16)
        if j:
            # The chest rests on the shoreward planking, outside the
            # full-width boarding aisle and clear of the last bollard.
            base+=.12;chest(-14.203,14.35);base-=.12
            continue
        var x:float=-5.15
        var z:=13.21+reach*.5
        # The collision surface is exactly the top of the jetty planks.
        box(25,x,z,-.42,3.46,.54,reach)
        plan.get_or_add("decks",[]).append([x+centre.x,z+centre.y,1.73,reach*.5,base+.12,0.])
        for i in range(3):
            for side in [-1,1]:
                var zz:=13.55+i*(reach-.64)*.5
                box(24,x+side*1.475,zz,-5.93,.29,6.75,.29,true)
                if i%2==0:add("lantern",x+side*1.475,zz,.82,.52)
        light(x,z,1.3,9.26)
        item("verse","Вслушаться в прилив",x,13.21+reach-.861,"voice",1.47,.13)
    person(-5.31,6.39,-5.26,11.7,"лоцман",false,"host_pilot")
    for j in range(11):
        pack(10.41+1.04*(j%4),9.21+1.079*(j/4),r.randf_range(.82,1.),.0,"cask" if j%3 else "parcel")
    altar(5.13,10.21)

func crossing():
    for i in range(-4,5):
        var x:=i*6.13
        var h:=r.randf_range(.81,1.12)
        if i!=0 and dice(6)==0:continue
        add("arcade",x,.0,.0,1.,.0,Vector3(1.01,h,1.22))
        for side in [-1,1]:
            wall(x+side*2.94,.0,.576,1.04)
            box(3,x+side*2.94,0,-16.,1.01,16.,1.61)
        if i%2==0:torch(x-1.33,2.31)
    box(3,0.,.0,8.43,49.72,1.69,2.43)
    box(14,0.,.0,9.89,49.84,.58,2.77)
    for x in range(-3,4):
        add("arcade",x*6.13,.0,10.47,1.,.0,Vector3(1.04,.61,.81))
        if x%2:add("standard"+str(dress%3),x*6.13,1.42,5.41,.72)
    for side in [-1,1]:keep(side*24.9,.0,18.+dice(17),.754)
    chest(-2.51,-4.7)
    person(1.3,5.71,1.31,-3.88,"мостовщик")

func mill():
    for j in range(2+dice(2)):
        var x:float=[-9.31,8.43,-7.24][j]
        var z:float=[-6.41,1.9,9.94][j]
        var h:=r.randf_range(7.,13.62)
        keep(x,z,h,.633,true)
        plan.spins.append(at(x,z+2.31,h*.631))
        for n in range(3):pack(x+2.-n,z+2.73,.91,.0,"parcel" if n==0 else "cask")
    altar(.0,-5.41)
    add("wagon",-2.73,9.41,.0,1.,.71)
    rail(-2.73,9.41,1.01,1.13,1.62)
    add("trestle",6.8,11.95,.0,1.)
    add("breadboard",6.8,11.95,1.0)
    rail(6.8,11.95,1.93,.48,1.1)
    chest(4.71,10.71)
    person(1.72,5.71,2.62,-9.73,"мельник",false,"miller")

func build() -> Dictionary:
    if inside:
        if lease.get("room",""):Housing.furnish(self,lease)
        elif s.kind in [0,5]:tavern()
        else:crypt()
        return finish()
    if s.kind<0:
        if s.cell==Vector2i.UP:Byways.towpath(self)
        elif s.hold:Wrights.croft(self)
        return finish()
    match int(s.kind):
        0:
            if s.layout>4:Byways.greens(self)
            elif s.layout in [1,3,4]:Byways.street(self)
            else:settlement()
        1:citadel()
        2:abbey()
        3:starhouse()
        4,6,10:pithead()
        5:harbour()
        7:crossing()
        8:
            if s.bio==2:
                add("antler",-5.22,-3.74,-.183,.74)
                wall(-5.22,-3.74,1.56)
            elif dress in [1,4]:
                add("wagon",4.341,1.72,.0,1.,-.17)
                rail(4.341,1.72,.831,.94,1.63)
                person(2.36,.81,1.88,3.51,"караванщик",false,"tollman")
            elif s.bio in [4,5]:
                add("falcon",3.94,-3.51,.0,1.11)
                wall(3.94,-3.51,.84)
            if dress%2:altar(.0,.0)
            else:
                add("rune",-3.6,.0,.0,1.21)
                light(-3.6,.0,2.,-7.32)
                wall(-3.6,.0,.513)
                hostile(1.51,-4.03,"moth")
                chest(-2.16,.67)
        9:mill()
        11,12,13,14,15,16,17:Byways.hamlet(self)
    if s.kind!=8:
        item("herb","Собрать звездоцвет",2.83,s.pad-1.,"balsam",.83)
        if dice(2):item("herb","Собрать звездоцвет",-2.63,-s.pad+1.,"balsam",.91)
    return finish()

func exit_door(z:float,stairs:=false):
    var y:=Crypt.HEIGHT if stairs else .0
    add("gateway",0,z,y,1.,PI)
    wall(.0,z,1.77,.17)
    var e:=item("escape","Вернуться на улицу" if s.kind in [0,5] or lease.get("room","") else "Подняться на поверхность",0,z-.196,"",1.,y)
    e.gate=0;e.cell=Vector2i.ZERO;e.out=Vector2.UP
    if lease:e.room=lease.room;e.trade=lease.trade
    plan.exits.append(e)
    if stairs:Crypt.flight(self,e)
    plan.landing=Vector2(.0,z-2.33)
    for sign in [-1,1]:
        add("lantern",sign*1.59,z-.46,y+1.79,.78)
        light(sign*1.59,z-.81,y+2.11,4.31)

func tavern():
    var d:=7.+dice(3)
    var w:=7.63+dice(3)
    plan.rooms=[[-w,-d,w,d]]
    box(25,.0,.0,-.32,w*2.,.32,d*2.)
    box(6,.0,.0,5.81,w*2.,.4,d*2.)
    for a in [-1,1]:
        box(4,.0,d*a,.0,w*2.+.21,6.,.32)
        box(13,w*a,.0,.0,.32,6.,d*2.)
        for j in [-1,0,1]:
            add("window",a*(w-.32),j*4.,1.1,.531,-a*PI*.5)
            box(26,a*(w-.42),j*4.-1.4,.0,.37,5.83,.33)
    for j in range(-3,4):box(26,.0,j*2.18,5.26,2*w,.56,.42)
    exit_door(d-.25)
    for i in range(3):
        var x:float=(i-1)*3.99
        add("trestle" if i==1 else "counter",x,-d+3.91)
        rail(x,-d+3.91,1.96,.424,1.13)
        if i!=1:add("votive",x+1.59,-d+3.75,1.,.62)
        else:
            for j in [0,1,2]:
                add("wine" if j!=2 else "water",-.749-j*.36,-d+4.13-.15*(j%2),1.,.73+.19*j,.47*j)
            add("votive",.821,-d+3.99,1.,.68)
            add("votive",1.26,-d+3.79,1.,.429)
            add("cordials",1.49,-d+4.14,1.,.61)
            light(.816,-d+4.11,1.59,3.63)
        light(x+1.54,-d+3.73,1.82,4.17)
        if i==1:
            add("taproom",x,-d+1.13)
            add("standard"+str(dress%3),.0,-d+.44,2.215,.523)
            rail(x,-d+.627,1.637,.452,.761)
            for side in [-1,1]:wall(x+side*.812,-d+1.13,.107,.195)
        else:
            add("bookcase",x,-d+.627)
            wall(x,-d+.627,1.13,.326)
        for sign in [-1,1]:
            add("trellis",x+sign*.884,-d+1.39,detail.randf_range(3.17,4.11),detail.randf_range(.72,1.3))
        add("cordials",x,-d+1.15,2.32)
        box(26,x,-d+1.03,2.236,3.8,.11,.68)
        for k in [-1,1]:
            if i!=1:pack(x+1.51*k,-d+.721,.9)
            else:pack(x+.807*k,-d+.741,1.,.0,"tun",.766)
        add("lantern",x,-d+3.61,3.21,.91)
        add("rope",x,-d+3.61,4.11,1.,.0,Vector3(1.,1.61,1.))
    for side in [-1,1]:
        add("counter",4.53*side,2.71,.0,.89,side*PI*.5)
        rail(4.53*side,2.71,.41,1.77,1.03)
        for j in range(2):
            pack(6.44*side,2.07+j*1.39,.76,.0,"vat" if j==0 else "parcel")
        # The two sconces beside the sill already light this wall.
        torch(side*3.73,d-1.41,false,5.61)
        light(side*3.46,2.8,2.71,5.17)
        add("coppervine",(w-1.43)*side,-d+1.03,.0,1.6)
        add("standard"+str(dress%3),side*(w-.453),1.73,1.42,.563,-side*PI*.5)
        add("trellis",side*(w-.531),-1.51,3.62,.88,-side*PI*.5)
        light(3.73*side,-d+1.64,2.71,-5.31)
        add("cordials",4.47*side,3.01,.91,.87,side*PI*.5)
    person(-.13,-d+2.91,.21,-d+2.83,"хозяйка таверны",false,"soroka" if s.kind==0 or dress%2 else "enna")
    plan.people.back().host=true;plan.people.back().height=1.064
    person(2.79,2.54,2.98,-d+6.32,"меняла")
    person(-2.68,4.62,-2.19,.44,"рудокоп")
    item("haven","Передохнуть у огня",-3.71,d-2.19,"",1.)
    if s.kind==5:chest(w-1.53,-.47)
    var style:=detail.randi()%4
    add("kilim"+str(dress%3),.0,d*.49,.0,1.18)
    for j in [-1,1]:
        var t:float=j*(w-1.56)
        if style==0 or (style==1 and j>0):
            add("cot"+str(dress%3),t,d-2.45,.0,.831,PI)
            rail(t,d-2.45,.578,1.05,.61)
        elif style==2:
            add("loom",t,d-1.16,.0,.939,PI);wall(t,d-1.16,.863,.322)
        else:
            add("bench",t,d-1.49,.0,1.,PI);rail(t,d-1.49,.96,.31,.56)
    if style in [1,2]:
        for j in [-1,1]:
            add("pillar",j*2.71,.0,.0,1.,.0,Vector3(.817,.984,.817))
            wall(j*2.71,.0,.363)
    else:add("festoons",.0,d-2.77,1.81,.841)

# A random spanning tree guarantees access. Extra edges make loops. The
# most distant chamber is found *after* adding those edges, not guessed by
# geometric distance. Walls and minimap read the same undirected graph.
func crypt():
    var w:=5+dice(3)
    var d:=5+dice(3)
    var first:=Vector2i(w/2,d-1)
    var doors_idx:=Crypt.carve(self,w,d,first)
    var queue:=[first]
    var distance:Dictionary={first:0}
    var end:=first
    while not queue.is_empty():
        var c:Vector2i=queue.pop_front()
        if distance[c]>distance[end]:end=c
        for j in range(4):
            if not (doors_idx[c]&(1<<j)):continue
            var next:Vector2i=c+Chart.CARDINAL[j]
            if distance.has(next):continue
            distance[next]=distance[c]+1;queue.append(next)
    var stairs:=Crypt.stairs(self,doors_idx,distance,first,end)
    plan.depth=distance[end];plan.goal=end-first
    plan.rooms=[[-12*first.x-6,-12*first.y-6,12*(w-first.x)-6,6]]
    exit_door(5.67,true)
    var hue:int=[30,3,29,2,30,3,13,3,3,3,29][s.kind]
    var high:=6.75+dice(4)
    for c:Vector2i in doors_idx:
        var cell:=c-first
        plan.links[cell]=doors_idx[c]
        var x:=cell.x*12.;var z:=cell.y*12.
        box(hue,x,z,-.29,12.,.29,12.)
        box(3,x,z,high,12.,.3,12.)
        for j in range(4):
            var n:Vector2=OCT[j]
            var side:=Vector2(n.y,-n.x)
            var p:=Vector2(x,z)+n*6.
            if j>1 and doors_idx.has(c+Chart.CARDINAL[j]):continue
            var open:bool=(doors_idx[c]&(1<<j))!=0
            if not open:
                box(hue,p.x,p.y,.0,12.21 if j%2==0 else .44,high,.44 if j%2==0 else 12.21,true)
                if j==2 and c==first:continue
                if stairs.has(c) and stairs[c][0]==j:continue
                if dice(4)==0 and s.kind in [1,2,3]:
                    var q:=p-n*.64
                    add("bookcase",q.x,q.y,.0,.96,PI-j*PI*.5)
                    wall(q.x,q.y,1.09 if j%2==0 else .42,.42 if j%2==0 else 1.09)
                elif dice(4)==0:
                    var q:=p-n*.337
                    add("window",q.x,q.y,1.,.67,PI-j*PI*.5)
            else:
                add("arcade",p.x,p.y,.0,1.,j*PI*.5,Vector3(.91,.786,.61))
                box(3,p.x,p.y,5.87,6. if j%2==0 else .77,high-5.87,.77 if j%2==0 else 6.)
                for t in [-1,1]:
                    var q:Vector2=p+side*(4.37*t)
                    box(hue,q.x,q.y,.0,3.43 if j%2==0 else .72,high,.72 if j%2==0 else 3.43,true)
                    var m:Vector2=p+side*(2.69*t)
                    wall(m.x,m.y,.51,.497)
        for a in [-1,1]:
            for b in [-1,1]:
                var u:float=x+a*4.29;var v:float=z+b*4.29
                if s.kind in [4,10] and dice(3):add("quartz",u,v,-.31,r.randf_range(2.24,4.1),r.randf()*TAU)
                else:add("pillar",u,v,.0,1.,0.,Vector3(1.,high/5.9,1.))
                wall(u,v,.61)
        var cold:bool=(s.kind in [3,4,10])!=(dice(5)==0)
        torch(x+3.74,z-2.66,cold)
        if stairs.has(c):
            add("kilim1",x,z,.0,1.18)
        elif c==end:
            item("verse","Услышать память места",x,z-1.77,"voice",2.74)
            # A different heart for each kind of underground site.
            var relic:String={1:"falcon",2:"saint",3:"amberwood",4:"haul",6:"script",10:"lancets"}[int(s.kind)]
            var size:float={1:1.12,2:5.63,3:1.04,4:1.34,6:4.91,10:1.07}[int(s.kind)]
            add(relic,x,z-4.83,-5.48 if s.kind==4 else .0,size)
            if s.kind==6:add("falcon",x,z-5.37,.0,1.08)
            for j in [-1,1]:
                box(3,x+1.71*j,z-3.46,-.24,.827,1.09,.851)
                rail(x+1.71*j,z-3.46,.42,.431,.89)
                add("votive",x+1.71*j,z-3.46,.85,.791)
                if s.kind!=4:add("standard"+str(dress%3),x+j*3.49,z-3.79,1.52,.769)
                else:add("wagon",x+j*3.29,z-3.97,.0,.576,.29*j)
            light(x,z-2.77,3.11,-12.21)
            chest(x-2.23,z-1.33)
            hostile(x+1.41,z+1.81,"lord" if s.kind==1 else "revenant")
        elif c==first:
            item("note","Записка на камне",x-2.31,z+1.63,"page",.86,.99)
            box(2,x-2.31,z+1.63,.0,1.26,1.,1.06)
            rail(x-2.31,z+1.63,.63,.53,1.01)
            light(x,z+.41,3.72,9.26)
        else:
            if dice(3)==0:hostile(x+.97,z-1.71)
            if dice(4)==0 or (doors_idx[c] in [1,2,4,8]):chest(x-2.76,z-.91)
            elif dice(3)==0:item("herb","Звездоцвет",x-2.,z+.8,"balsam",.92)
            else:
                if s.kind==4:add("wagon",x-2.35,z-2.12,.0,.81)
                elif s.kind==10:add("rune",x-2.35,z-2.12,.0,.97)
                else:add("sarcophagus",x-2.35,z-2.12)
                wall(x-2.35,z-2.12,.694,1.32)
        if s.kind==4:
            for j in [-1,1]:
                # Shore the ceiling without putting a support in the
                # centre line of any east/west passage.
                for sign in [-1,1]:
                    box(26,x+3.04*j,z+3.94*sign,.0,.37,high,.49)
                    wall(x+3.04*j,z+3.94*sign,.184,.241)
                box(25,x,z+3.94*j,high-.55,11.63,.53,.572)
        if s.kind in [1,2] and detail.randi()%3:
            var j:=detail.randi()%4
            var dir:Vector2=OCT[j]
            if not (doors_idx[c]&(1<<j)) and not (c==first and j==2):
                for sign in [-1,1]:
                    var at_wall:Vector2=Vector2(x,z)+dir*5.53+Vector2(dir.y,-dir.x)*sign*2.48
                    add("standard"+str(dress%3),at_wall.x,at_wall.y,1.25,.778,-j*PI*.5)
        if s.kind==4:
            for j in [-1,1]:box(23,x+j*.757,z,.007,.11,.044,12.)
            for i in range(8):box(26,x,z-5.35+i*1.5,.004,2.,.036,.18)
        elif s.kind==6:
            for j in [-1,1]:
                add("trellis",x-4.03,z+3.92*j,4.46,1.28)
        elif s.kind==10 and c!=end:add("lancets",x,z,high-2.33,.341)

        if c!=end and c!=first and not stairs.has(c):Crypt.dress(self,cell,doors_idx[c],high)
    for c in stairs:Crypt.door(self,c-first,stairs[c][0],stairs[c][1])
