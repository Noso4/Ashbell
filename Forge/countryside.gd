extends SceneTree
## A door is first laid out by the architect. Then the slopes, trees,
## scree and freight are added. Survey the *final* site, at player height.
const Chart=preload('res://code/strata.gd')
const World=preload('res://code/marches.gd')
const House=preload('res://code/architect.gd')
const Flats=preload('res://code/tenements.gd')
const Air=preload('res://code/fronts.gd')
const SEEDS:=['Равенна','Иней','клен','Пролив']
var checks:=0
var errors:=0
var gates:=0
var occupied:=0
var stones:=0
var weathers:={}
var trades:={}
var alongside:={}
var regions:={}
var passes:={}
var world
func expect(ok:bool,why:String):
    checks+=1
    if ok:return
    if errors<11:print('FAIL ',why)
    errors+=1

func _init():
    world=World.new()
    for word in SEEDS:
        var chart:=Chart.new(word)
        world.chart=chart
        for j in range(-4,5):
            for i in range(-4,4):
                var region:=Vector2i(i,j)
                var cell:=chart.anchor(region)
                plot(chart,cell)
                climate(chart,cell)
                if j%2==0:plot(chart,cell+Vector2i.RIGHT)
        # Rare camps now occupy the wilds. Survey them even in a tiny seed.
        var sparse:=0
        var wild:=0
        var hamlets:=0
        for j in range(-18,18):
            for i in range(-18,18):
                var s:=chart.site(Vector2i(i,j))
                if s.kind>=0:hamlets+=1;continue
                wild+=1
                if not s.coves:continue
                sparse+=1
                if not alongside.has(s.coves[0].scene):plot(chart,s.cell)
        expect(wild>1100 and hamlets>100 and sparse<97 and sparse>7,'settlements are sparse '+word)
        climate(chart,Vector2i(-72132125,72406167))
        climate(chart,Vector2i(77212711,-95458855))
        var centre:=chart.site(Vector2i.ZERO)
        var road:=House.new(chart,centre);road.build()
        var free:=true
        for k in range(102):
            if not Flats.clear_at(road,Vector2(.0,18.38-.387*k),.31):free=false
        expect(free,'starting street '+word)
        fair(chart)
    expect(passes.size()==3 and alongside.size()==8 and regions.size()==10,'roads, byways and climates')
    expect(trades.size()==Flats.SHOPS.size() and occupied>380 and gates>800,'all occupations')
    expect(['Ясно','Снег','Дождь','Ливень','Метель','Пыльная буря'].all(func(title):return weathers.has(title)),'fronts '+str(weathers))
    expect(stones>1000,'full-size stones on hillsides')
    print('Rock clusters: ',stones,' types ',passes,' byways ',alongside)
    print('Uplands: ',gates,' clear entries, ',occupied,' leases, ',trades.size(),' trades, ',weathers.size(),' weather descriptions')
    world.camera.free();world.tripod.free();world.free()
    print('COUNTRYSIDE: ',checks-errors,' / ',checks,'  errors: ',errors)
    quit(1 if errors else 0)

func plot(chart,c:Vector2i):
    var s:Dictionary=chart.site(c)
    var lot:=House.new(chart,s)
    var a:=lot.build()
    a.field=chart.terrain(s);a.grove=[]
    world._spurs(a,a.field);world._woods(a)
    var clear:=true;var housed:=true;var flat:=true
    var n:=0;var marker:String=s.title+' '+s.id
    for side in s.coves:alongside[side.scene]=true
    for item in a.items:
        if item.k!='entry':continue
        var y:=Chart.sample(a.field,item.landing)
        if absf(y-item.spot.y)>.24 or y<.5:flat=false
        if not Flats.clear_at(lot,item.landing,.31):clear=false
        gates+=1
        if item.has('room'):
            n+=1;occupied+=1
            var house:=House.new(chart,s,true,item)
            var inner:=house.build()
            if not inner.people or inner.title!=item.target or not Flats.clear_at(house,inner.landing,.31):housed=false
            trades[inner.trade]=true
    expect(housed and n==a.addresses and a.wings.is_empty(),'dwellings '+marker)
    expect(clear and flat,'terrain and obstacles '+marker)
    var terraced:=true
    for row in a.grove:
        if row[0] not in ['rock0','rock1']:continue
        stones+=1
        var tr:Transform3D=row[1]
        var matching:=false
        for obs:Vector4 in a.tops:
            if obs.x!=tr.origin.x or obs.y!=tr.origin.z:continue
            if obs.z>.54*row[3] and absf(a.tops[obs]-tr.origin.y-.95*row[3])<.0001:matching=true;break
        if not matching:terraced=false;break
    expect(terraced,'full-size boulders have finite tops '+marker)

func climate(chart,c:Vector2i):
    regions[chart.biome(c)]=true
    var q:=Chart.region(c)
    var tracks:Array=chart.roads.leaving(chart,q)
    var passable:=q==Vector2i.ZERO or not tracks.is_empty()
    if not tracks:passes[0]=true
    for route in tracks:
        passes[route.grade]=true
        var end:Vector2=chart.site(route.origin).p
        for edge in route.segments:
            if end!=edge[0] or end.distance_to(edge[1])>11.:passable=false
            end=edge[1]
        if not chart.site(route.origin+Chart.offset(end)).p.is_equal_approx(end-Vector2(Chart.offset(end))*96.):passable=false
    var stable:=true
    for j in range(4):
        var d:Vector2i=Chart.CARDINAL[j]
        for t in [14.25,91.75,160.5,281.5,353.75]:
            var p:=Vector2(d)*52.+Vector2(5.,-3.)
            var a:=Air.sample(chart,c,p,t,16.62)
            var b:=Air.sample(chart,c+d,p-Vector2(d)*96.,t,16.62)
            if (a-b).length()>.00001 or a!=Air.sample(chart,c,p,t,16.62):stable=false
            if a.x+a.y+a.z>1.00001 or a.w<0. or a.w>1.:stable=false
            weathers[Air.describe(a)]=true
    expect(passable and stable,'seam '+str(c))

func fair(chart):
    var rain:=0;var wet:=0;var samples:=0;var start:=0;var peak:=0
    for i in range(63):
        var p:=Vector2i(i*11%21-10,i-31)
        var shower:=0
        for j in range(901):
            var air:=Air.weather(chart,p,10.8,float(j))
            samples+=1
            var fall:=air.x+air.y+air.z
            if j<69 and fall>.001:start+=1
            if fall>.001:wet+=1
            if air.x>.1:
                rain+=1;shower+=1;peak=maxi(peak,shower)
            else:shower=0
            if j%7==0:weathers[Air.describe(air)]=true
    print('Dry opening violations: ',start,' rainy % ',rain*100./samples,' any precipitation % ',wet*100./samples,' longest rain: ',peak,' s')
    expect(start==0 and wet<samples*.21 and rain<samples*.132 and rain>0 and peak<=71,'short fronts and dry spells')
