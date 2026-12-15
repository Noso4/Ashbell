extends RefCounted
## The name on the ledger belongs to a territory, not to a biome. A ridge
## village and its lowland mill share a roof tradition and crop rotation.
const HOUSES:=["","Заимка","Двор жнецов","Овечья ферма","Деревня","Руины поместья","Разбитый неф","Кладбище","Погост"]
const SIZE:=[.0,8.,12.,13.,19.,11.,12.,10.,13.]
const TITLE:=["Вольные земли","Марка","Баронство","Край","Удел","Предел","Графство","Долина"]
const FURROW:=[1.,.832,.64,.911,.39,.724,.971,.0]
var _land:={}
var _plans:={}

func canton(book,q:Vector2i) -> Dictionary:
    if _land.has(q):return _land[q]
    var hub:=Vector2i(floori(q.x/3.),floori(q.y/3.))
    var local:=Vector2(q-hub*3)
    var best:=INF;var code:=0
    for y in range(-1,2):
        for x in range(-1,2):
            var k:int=book.salt(hub.x+x,hub.y+y,6811)
            var p:=Vector2(x*3,y*3)+Vector2((k>>7)&63,(k>>15)&63)*.037
            var d:=local.distance_squared_to(p)
            if d<best:best=d;code=k
    var name:String=TITLE[(code>>3)&7]+" "+book.STEM[(code>>11)&31]+book.END[(code>>24)&31]
    var row:={"name":name,"school":(code>>18)%7,"pitch":.83+(code%63)*.006,"bearing":float(code&511)*PI/512.,"crop":(code>>17)%5}
    if _land.size()>294:_land.clear()
    _land[q]=row
    return row

# Only extra holdings, never another roll on the quest-site table. A
# negative story kind remains negative: no chapter or dungeon is displaced.
static func holding(book,c:Vector2i) -> int:
    if book.kind(c)>=0 or c==Vector2i.UP:return 0
    var a:int=book.roll(c,7284)
    if absi(c.x)<=1 and c.y>=-2 and c.y<=1:
        var other:int=-book.relief.source(book).x
        if c==Vector2i(other,0):return 2+(a>>7)%3
        if c==Vector2i(-other,-2):return 5+(a>>9)%4
        return 0
    if a%100>29 or book.roll(c,9191)%15==2:return 0
    for d in book.CARDINAL:
        if book.roll(c+d,7284)%100<a%100:return 0
    if book.relief.candidate(book,c):return 0
    var y:float=book.nearby(c,Vector2.ZERO)
    if y<1.32 or y>24.:return 0
    var roll:int=(a>>10)%13
    if y>16.:return [1,5,6][roll%3]
    return [1,1,1,2,2,3,3,4,4,5,6,7,8][roll]

static func headland(book,s:Dictionary,shift:Vector2) -> Array:
    # A curved service path meets a real road if it is near, otherwise
    # the worn lane dwindles into a meadow just beyond the last gate.
    var c:Vector2i=s.cell
    var p:Vector2=s.p
    var to:Vector2=book.roads.nearest(book,c,p,74.)
    if to==Vector2.INF:to=p+Vector2.from_angle(book.noise(c.x,c.y,5281)*TAU)*(s.pad+16.4)
    var v:=p.direction_to(to)
    var h:float=(book.noise(c.x,c.y,2126)-.5)*minf(p.distance_to(to)*.32,15.)
    return [shift,p,p.lerp(to,.39)+v.orthogonal()*h,to]

# Each field is an oriented long strip, with a bowed furrow and independent
# headlands. Tilt belongs to a tenant, not a rendering cell. Adjacent parcels
# alternate ripe grain, green grain, stubble, rest and a low living boundary.
func holding_fields(book,c:Vector2i) -> Array:
    if _plans.has(c):return _plans[c]
    var plots:=[]
    var site:Dictionary=book.site(c)
    var extra:int=site.hold
    var pioneer:=c==Vector2i.ZERO
    var profile:int=(book.key>>16)&3
    var crops:bool=extra in [1,2,3,4] or site.kind in [0,9,11,15,16]
    var mild:bool=site.bio in [0,1,6,7,8,9]
    if crops or (mild and site.kind in [2,5,12,17]):
        var r:RandomNumberGenerator=book.random(c,8612)
        var angle:float=site.county.bearing+r.randf_range(-.474,.474)
        if pioneer:angle=PI*.5+r.randf_range(-.418,.418)
        var axis:=Vector2.from_angle(angle)
        var count:=r.randi_range(2,4) if crops else 1
        if pioneer:count=4
        for k in range(count):
            var bearing:=axis.rotated(k*PI*.5+r.randf_range(-.19,.19))
            if pioneer:
                # Behind the last orchard the valley opens towards the
                # bridge, with a long view down the ears on either side.
                bearing=Vector2((1. if k%2 else -1.)*(.57 if k<2 else 1.),-.87 if k<2 else .17).normalized()
            var side:=axis.rotated(r.randf_range(-.22,.22))
            var centre:Vector2=site.p+bearing*(site.pad+r.randf_range(16.,29.))
            var depth:=r.randf_range(18.,36.)
            if pioneer and k<2:
                centre=Vector2((1. if k%2 else -1.)*r.randf_range(21.,29.),-43.)
                depth=r.randf_range(22.,30.)
                if profile==0:
                    side=side.rotated(.61 if k else -.46)
                    depth*=.73
                    centre.x*=1.37
                if profile==2:
                    side=side.rotated(-1.126)
                    centre.y+=7.63 if k else -2.774
                if profile==3:
                    centre.x*=1.62 if k else .817
                    depth*=1.17 if k else .789
            var span:=r.randf_range(7.6,14.2)
            var n:=r.randi_range(3,5)
            var seed:int=(r.randi()+site.county.crop)%8
            var runs:=[]
            for j in range(n):
                var grade:float=FURROW[(j+seed)%8]
                if pioneer and k<2:grade=FURROW[(j+seed)%6]
                if pioneer and profile!=1 and (seed+j)%5==0:grade=.0
                runs.append(Vector3(depth*r.randf_range(.68,1.03),depth*r.randf_range(.59,1.08),grade))
            plots.append({"centre":centre,"side":side.orthogonal(),"ahead":side,"width":span,"extent":span*n*.5,"bow":r.randf_range(-4.4,4.4),"rows":runs,"limit":depth*1.09,"home":site.p,"gap":site.pad+1.42})
    if _plans.size()>196:_plans.clear()
    _plans[c]=plots
    return plots

func parcels(book,c:Vector2i) -> Array:
    var fields:=[]
    for y in range(-1,2):
        for x in range(-1,2):
            var cell:=c+Vector2i(x,y)
            if book.kind(cell)<0 and not holding(book,cell):continue
            var shift:Vector2=book.vector(c,cell)
            for f in holding_fields(book,cell):
                var d:Vector2=(f.centre-shift).abs()-Vector2(48.,48.)
                if maxf(d.x,d.y)<60.:fields.append([f,shift])
    return fields

static func wheat(plots:Array,p:Vector2,eco:Vector3,r:float) -> Vector3:
    for field in plots:
        var f:Dictionary=field[0]
        var here:Vector2=p+field[1]
        var q:Vector2=here-f.centre
        var z:=q.dot(f.ahead)
        if absf(z)>f.limit:continue
        var x:float=q.dot(f.side)+f.bow*(1.-z*z*.0013)+(eco.y-.5)*3.04+f.extent
        if x<.0 or x>=2.*f.extent:continue
        var row:Vector3=f.rows[mini(f.rows.size()-1,floori(x/f.width))]
        var d:Vector2=(here-f.home).abs()
        if maxf(d.x,d.y)<f.gap:continue
        var gap:=minf(row.x+z,row.y-z)+.727*r+(eco.z-.5)*2.63
        if gap<.0:continue
        var seam:=absf(fposmod(x+f.width*.5,f.width)-f.width*.5)
        if seam<.93 or gap<1.23:return Vector3(-1.,.0,.0) if eco.z+r*.21>.292 else Vector3.ZERO
        return Vector3(row.z,x/72.,clampf(.5+z/80.,.0,1.))
    return Vector3.ZERO
