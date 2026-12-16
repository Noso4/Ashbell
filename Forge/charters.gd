extends SceneTree
## Exercise the surveyed streets and quays in a variety of countries, not
## just ones selected for screenshots. No Scene, renderer or user:// needed.
const Chart=preload('res://code/strata.gd')
const Builder=preload('res://code/architect.gd')
const Housing=preload('res://code/tenements.gd')
const Quay=preload('res://code/quays.gd')
const KEYS:=['Равенна','Пролив','99','Поле','Туман','Тень','Мельник','Река','Ярь','Иней','Пламенная','Липа']
var earned:=0
var missed:=0
var towns:=[0,0,0,0]
var least:=[0,999,999,999]
var roofs:=0
var kitchens:=0
var stairs:=0
var passages:=0
var minimum:=INF
var average:=.0
var furthest:=.0
var docks:=0
var worst:=.0
var headroom:=.0
var word:=''
func see(ok:bool,s:String):
    if ok:earned+=1;return
    missed+=1
    if missed<19:print('FAIL ',word,' ',s)

func quay(c,cell:Vector2i):
    docks+=1
    var s:Dictionary=c.site(cell)
    var b:=Builder.new(c,s);var l:=b.build();var p:=Quay.named(c,cell)
    var t:Dictionary=c.terrain(s)
    see(l.port==p and l.fittings.get('packet',[]).size()==1 and p.f*p.hand!=0.,'berths '+s.id)
    var afloat:=true
    for j in range(-4,22):
        var q:Vector2=p.skiff+Vector2.DOWN*p.f*j*.5
        if Chart.sample(t,q)>-.27 or not Housing.clear_at(b,q,.71):afloat=false
    see(afloat,'wet channel '+s.id)
    var mouth:Vector2=p.at-Vector2.DOWN*p.span*p.f
    var grade:float=absf(Chart.sample(t,mouth-Vector2.DOWN*p.f*.021)-p.y)
    worst=maxf(worst,grade)
    see(grade<.169 and Housing.clear_at(b,p.arrival,.33),'plank level '+s.id+' '+str(grade))
    var approach:=true
    for j in range(87):
        if not Housing.clear_at(b,mouth.lerp(p.at,j/86.),.331):approach=false
    if cell==Vector2i.UP:
        var v:=Vector2(c.bridge_x(),16.64)
        var last:=Chart.sample(t,v)
        for j in 101:
            var pt:Vector2=v+Vector2.RIGHT*p.hand*(j*.186)
            var y:=Chart.sample(t,pt)
            if not Housing.clear_at(b,pt,.33) or y<.27 or absf(last-y)>.28:approach=false
            last=y
    see(approach,'public aisle '+s.id)

func court(c,s:Dictionary):
    var plan:=Builder.new(c,s).build()
    var n:int=s.tier
    towns[n]+=1;roofs+=plan.houses.size();kitchens+=plan.gardens
    least[n]=mini(least[n],plan.houses.size())
    var ward:Dictionary=c.ward.survey(c,s)
    var bearings:={};var offices:={};var inns:={}
    for q in plan.plots:bearings[roundi(q.front.angle()*5.)]=true
    see(bearings.size()>=3 and ward.lanes.size()>=plan.plots.size(),'fronts and roads '+s.id)
    see(plan.houses.size()>=[0,5,20,36][n] and not plan.wings.size(),'houses '+s.title+' '+s.id+' '+str(plan.houses.size()))
    if n==1:see(plan.gardens>0,'vegetable beds '+s.id)
    if n==3:see(plan.fair==6 and plan.parts.rampart.size()>=10,'castle market '+s.id)
    if not s.shafts:return
    for e in plan.items:
        if e.k=='guild':offices[e.gate]=e
        if e.get('guild',-1)>=0:inns[e.guild]=e
    for e in plan.items:
        if e.k!='entry' or e.has('room'):continue
        stairs+=1
        var p:Dictionary=offices.get(e.gate,{})
        var room:Dictionary=inns.get(e.gate,{})
        var gap:=Vector2(p.spot.x,p.spot.z).distance_to(e.landing) if p else INF
        headroom=maxf(headroom,gap)
        see(gap<3.72 and p.has('inn') and room and p.inn==room.landing and room.trade==7 and p.bank==e.bank,'registry '+e.id)
        if not e.gate:continue
        passages+=1
        var other:Dictionary=c.site(e.bank)
        var distance:float=other.cell.distance_to(s.cell)*96.
        minimum=minf(minimum,distance);furthest=maxf(furthest,distance);average+=distance
        see(distance>670. and other.shafts.size()>=e.gate and s==c.passage(other,e.gate),'two-way address '+e.id)

func _init():
    for k in KEYS:
        word=k
        var c:=Chart.new(k)
        quay(c,Vector2i.UP)
        for iy in range(-5,6):
            for ix in range(-5,6):
                var tile:=Vector2i(ix,iy)
                var site:=c.site(c.anchor(tile))
                court(c,site)
                if site.kind==5:quay(c,site.cell)
                var small:=c.site(tile)
                if small.hold:court(c,small)
    see(towns[3]>10 and towns[1]>2*towns[2] and towns[2]>towns[3]*2,'density curve')
    see(docks>84 and passages>1100,'coverage')
    print('Counts by size ',towns,' smallest ',least,' roofs ',roofs,' kitchen plots ',kitchens)
    print('Piers ',docks,' max difference ',worst,' m. Guild counters ',stairs,' furthest ',headroom,' m.')
    print('Distant gates ',passages,' min ',minimum,' mean ',average/maxi(1,passages),' max ',furthest,' m.')
    print('CHARTERS: ',earned,' / ',earned+missed,'  errors: ',missed)
    quit(1 if missed else 0)
