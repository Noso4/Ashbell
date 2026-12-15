extends RefCounted
## The rendering window is measured in 96 m cells. A village is no longer
## a cell. The separate cadastral address preserves the inhabitants and
## their receipts as the landscape grows around them. Everything outside
## a footprint is a sample of one continuous valley or upland.
const SIZE:=96
const HALF:=48
const STEP:=2
const SIDE:=49
const CARDINAL:=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const TYPES:=["Слобода","Цитадель","Аббатство","Обсерватория","Копи","Пристань","Некрополь","Виадук","Перевал","Мельницы","Звёздный разлом","Пасека","Ночной торг","Купальни","Башни дозора","Зимний сад","Хутор","Старая застава"]
const BIOMES:=["ЧЕРНОЛЕСЬЕ","МЕДНЫЕ ХОЛМЫ","СНЕЖНЫЕ ЗУБЦЫ","СОЛЯНЫЕ БОЛОТА","ОХРИСТЫЙ РАЗЛОМ","ЛИЛОВАЯ ПУСТОШЬ","МЕДОВЫЕ ЛУГА","СЛИВОВЫЕ САДЫ","МЕЛОВЫЕ БЕРЕГА","ПИХТОВОРЬЕ"]
const CLIMATE:=[Vector2(.03,.95),Vector2(.693,.86),Vector2(.012,.044),Vector2(.316,.436),Vector2(.974,.047),Vector2(.506,.024),Vector2(.41,.956),Vector2(.845,.519),Vector2(.078,.411),Vector2(.027,.693)]
# One canopy species and one dye per catchment, from the field hedge
# to the garden and the cliff edge. The mature oak/fir uses its own mesh.
const STOCK:=[0,9,2,11,12,1,1,10,9,3]
const DYE:=[1,2,13,1,9,15,0,10,11,4]
const GIRTH:=[.562,.284,.335,.492,.487,.562,.562,.415,.284,.335]
const DISTRICT:=[0,1,2,3,4,5,6,7,8,9,10,0,7,8,10,8]
const STEM:=["Вер","Соль","Элль","Остер","Фьор","Тир","Норд","Серп","Керн","Зир","Шан","Айн","Каль","Цир","Аль","Риз","Грим","Яр","Мор","Вель","Даг","Ним","Скар","Тень","Орм","Ир","Бран","Дор","Клин","Иль","Лан","Дар"]
const END:=["хольм","гард","вик","вальд","рейн","дор","мир","бург","ен","гар","вейн","а","гор","шаль","ендаль","вин","фель","бор","марк","хейм","скол","бург","мар","ис","таль","ель","стон","тор","фир","вей","мор","рос"]
var key:int
const WILD:=-1
const NORTH:=Vector2i(0,-2)
var shire:=preload("res://code/shire.gd").new()
var relief:=preload("res://code/highlands.gd").new()
var roads:=preload("res://code/lanes.gd").new()
var ward:=preload("res://code/borough.gd").new()
var _places:={}
var _anchors:={}
var _samples:={}
var _biomes:={}
var _district_bio:Dictionary={}
# Multiple occurrences of a landscape can cluster. Only seven story sites
# and one town are reserved. The other eight draws fit the local climate.
const LAND_USE:=[
    [0,15,11,11,16,9,14,17,8,7], [12,16,11,9,7,17,13,14,6,10],
    [9,13,8,14,14,17,3,0,7,16], [13,15,15,12,11,16,4,5,8,9],
    [7,14,8,12,17,4,12,13,16,10], [17,17,8,8,10,14,3,6,7,13],
    [11,0,12,16,9,16,11,15,9,2], [15,11,0,9,16,15,13,12,7,8],
    [13,14,17,16,5,7,12,0,2,8], [17,8,9,14,16,11,0,2,15,16]]

func skyline() -> int:return [1,9,2,3,1,10,6,4][(key>>9)%8]

func _init(word:String):
    key=word.sha256_text().left(8).hex_to_int()

# All arithmetic fits signed 64 bits (including negative coordinates). Map
# bits twice before taking small residues to avoid aligned rows of districts.
func salt(x:int,z:int,k:int=0) -> int:
    var a:=((x&0xffffffff)*374761393+(z&0xffffffff)*668265263+key+k*31337)&0xffffffff
    a=((a^(a>>13))*1274126177)&0xffffffff
    a=((a^(a>>16))*1103515245)&0xffffffff
    return a^(a>>15)

func roll(c:Vector2i,k:int) -> int:return salt(c.x,c.y,k)
func noise(x:int,z:int,k:int) -> float:return float(salt(x,z,k)&65535)/65535.
func random(c:Vector2i,k:int) -> RandomNumberGenerator:
    var r:=RandomNumberGenerator.new()
    r.seed=roll(c,k)
    return r

static func address(c:Vector2i) -> String:return str(c.x)+"."+str(c.y)
static func parse(code:String) -> Vector2i:return Vector2i(int(code.get_slice(".",0)),int(code.get_slice(".",1).get_slice(":",0)))
static func offset(p:Vector2) -> Vector2i:return Vector2i(floori((p.x+HALF)/SIZE),floori((p.y+HALF)/SIZE))
static func vector(a:Vector2i,b:Vector2i) -> Vector2:return Vector2(a-b)*SIZE

# Permute a sparse set of guaranteed story sites without imposing a fixed
# count of forts, villages, outlying farms or ruins on any region.
func inscription(c:Vector2i,six:=false) -> int:
    var district:=Vector2i(c.x>>2,c.y>>2)
    var a:=roll(district,13)
    var b:=(c.x&3)+(c.y&3)*4
    var placement:=_layout(a,b)
    if district==Vector2i.ZERO:
        if b==0:return 0
        if placement==0:placement=_layout(a,0)
    elif district==Vector2i.UP:
        var north:=1 if six else skyline()
        if b==12:return north
        if placement==north:placement=_layout(a,12)
    if six:return DISTRICT[placement]
    if placement<=6 or placement==10:return placement
    var region:Array=LAND_USE[_province(c)]
    return region[roll(c,17)%region.size()]

func _layout(a:int,b:int) -> int:
    # A four-bit Feistel permutation, three differently keyed rounds.
    var lo:=b&3
    var hi:=b>>2
    for i in range(3):
        var x:=hi^((a>>(lo*2+8*i))&3)
        hi=lo;lo=x
    return hi*4+lo

# Jittered watershed centres, not rectangular 2 by 2 climate stamps.
# Work in local offsets even for the highest valid address. Keep this cache
# bounded independently of how far the player has roamed.
func _province(c:Vector2i) -> int:
    if c==Vector2i.ZERO:return key%BIOMES.size()
    if _district_bio.has(c):return _district_bio[c]
    var best:=INF
    var found:=0
    var local:=Vector2(c.x&1,c.y&1)
    var at:=Vector2i(c.x>>1,c.y>>1)
    for iz in range(-1,2):
        for ix in range(-1,2):
            var code:=salt(at.x+ix,at.y+iz,19)
            var hub:=Vector2(2*ix+.5+(float(code&127)-63.)*.017,2*iz+.5+(float((code>>7)&127)-63.)*.017)
            var gap:=hub.distance_squared_to(local)*(.71+float((code>>14)&63)*.0128)
            if gap<best:best=gap;found=(code>>20)%BIOMES.size()
    if _district_bio.size()>640:_district_bio.clear()
    _district_bio[c]=found
    return found

# Integer-addressed, continuous low-frequency fields in eight-metre units.
func field(x:int,z:int,scale:int,k:int) -> float:
    var i:=floori(float(x)/scale);var j:=floori(float(z)/scale)
    var u:=smoothstep(.0,float(scale),float(posmod(x,scale)))
    var v:=smoothstep(.0,float(scale),float(posmod(z,scale)))
    var a:=lerpf(noise(i,j,k),noise(i+1,j,k),u)
    var b:=lerpf(noise(i,j+1,k),noise(i+1,j+1,k),u)
    return lerpf(a,b,v)

# Nine streaming cells per district on average. Correlated jitter keeps
# neighbours at least two cells apart without aligned rows. Integer inverse
# works on the negative side and near the survey's large-coordinate limits.
static func region(c:Vector2i) -> Vector2i:
    return Vector2i(floori((c.x+1.)/3.),floori((c.y+1.)/3.))

func _shift(q:Vector2i) -> Vector2i:
    if q==Vector2i.ZERO:return Vector2i.ZERO
    if q==Vector2i.UP:return Vector2i.DOWN
    var n:=roll(q,4167)
    return Vector2i(n%3-1,(n>>11)%3-1)

func anchor(q:Vector2i) -> Vector2i:
    if _anchors.has(q):return _anchors[q]
    var offset:=_shift(q)
    if q!=Vector2i.UP:
        for i in [0,1]:
            if offset[i]==0:continue
            var near:=q;near[i]+=offset[i]
            if _shift(near)[i]==-offset[i]:offset[i]=0
    var cell:=q*3+offset
    if _anchors.size()>864:_anchors.clear()
    _anchors[q]=cell
    return cell

func kind(c:Vector2i) -> int:
    var q:=region(c)
    return inscription(q) if anchor(q)==c else WILD

func biome(c:Vector2i) -> int:
    if _biomes.has(c):return _biomes[c]
    var home:=region(c)
    var best:=INF
    var chosen:=home
    for z in range(-1,2):
        for x in range(-1,2):
            var q:=home+Vector2i(x,z)
            var d:=Vector2(anchor(q)-c)
            var value:=d.length_squared()*(.88+noise(q.x,q.y,240)*.264)
            if value<best:best=value;chosen=q
    if _biomes.size()>881:_biomes.clear()
    var answer:=_province(chosen)
    _biomes[c]=answer
    return answer

func bridge_x() -> float:return (1. if key%2 else -1.)*(10.+(key>>5)%8)

# Weathered uplands, then drainage. Whole catchments share their beds,
# including the flooded ends of the side valleys. Height knots are 8 m
# apart; ledges, talus, inlets and the graded roadbed come afterwards.
func _height(x:int,z:int) -> float:
    var mass:=field(x,z,32,1463)
    var ridge:=field(x,z,13,1877)
    var knoll:=field(x,z,6,1971)
    var lip:=field(x,z,3,435)
    var high:=smoothstep(.438,.883,mass)
    var fold:=1.-absf(2.*ridge+.41*(knoll-.5)-1.)
    var crest:=smoothstep(.221,1.04,fold)
    var crag:=smoothstep(.47,.726,knoll+.43*(lip-.5))
    var h:=5.07+10.39*(mass-.46)+8.82*(ridge-.49)+4.94*(knoll-.5)+1.446*(lip-.5)
    h+=high*(5.83+crest*(7.6+12.43*crag)+6.01*lip)
    # Distance to a wandering contour. Two different bank profiles turn
    # the same stream from reed flats into a bottleneck in the highlands.
    var river:=absf(field(x,z,20,109)+.102*(knoll-.5)+.026*(lip-.5)-.5)
    var loch:=smoothstep(.495,.83,field(x,z,31,711))
    var span:=.018+.023*knoll+.091*loch*loch
    var shore:=river-span
    var bottom:=-2.82+1.842*lip-1.931*loch
    var bluff:=smoothstep(.32,.955,high+.421*(knoll-.31))
    var beach:=smoothstep(-.047,.124,shore)
    var cut:=smoothstep(-.01,.063+.039*lip,shore)
    var plain:=minf(h,4.31+53.4*shore+2.29*knoll)
    var bank:=lerpf(lerpf(bottom,plain,beach),lerpf(bottom,h,cut),bluff)
    h=minf(h,bank+.62*(lip-.5)*(1.-beach))
    if absi(x)<26 and absi(z+12)<41:
        # The towpath starts on one open bench above a considerable river.
        # Behind the north bank a broken crown frames the destination.
        var u:=float(x*8);var v:=float(z*8+96)
        var basin:=1.-smoothstep(68.,204.,Vector2(u,v*.637).length())
        var bend:=(u-bridge_x())*.035
        var meander:=sin(bend)*12.22+6.69*sin(bend*.48)
        var reach:=absf(v+meander)
        var lake:=smoothstep(16.,86.,absf(u-bridge_x()))
        var flat:=-2.73+minf(maxf(.0,reach-6.*lake)*.237,11.64)
        flat+=smoothstep(8.,54.,reach)*((ridge-.41)*5.56+4.45*(knoll-.44)+1.27*(lip-.5))
        flat+=smoothstep(37.,99.,absf(u))*smoothstep(18.,57.,reach)*(5.1+12.5*knoll+9.*lip)
        if v<0.:
            flat+=smoothstep(28.,83.,reach)*(6.44+4.5*knoll)
            flat+=smoothstep(107.,166.,reach)*(13.7+29.*crag+17.*ridge)
        h=lerpf(h,flat,basin)
    return maxf(-5.63,h)

func _level(c:Vector2i,x:int,z:int) -> float:
    var coord:=c+Vector2i(floori(float(x)/12.),floori(float(z)/12.))
    var n:=posmod(z,12)*12+posmod(x,12)
    if not _samples.has(coord):
        if _samples.size()>168:_samples.clear()
        _samples[coord]={}
    var buffer:Dictionary=_samples[coord]
    if not buffer.has(n):buffer[n]=_height(c.x*12+x,c.y*12+z)
    return buffer[n]

func nearby(c:Vector2i,p:Vector2) -> float:
    return _level(c,roundi(p.x*.125),roundi(p.y*.125))

# Each depth follows its own line through the infinite address space.
# Consecutive eligible districts on that line are joined by a two-way
# stair. Inverse search runs in the opposite direction, without depending
# on which map pages have been streamed, visited or saved. Stride >= 3
# town addresses along one axis guarantees separation even with jitter.
const PASS:=[Vector2i.ZERO,Vector2i(3,1),Vector2i(-1,3),Vector2i(-3,-1),Vector2i(1,-3)]
func passage(s:Dictionary,gate:int,down:=false) -> Dictionary:
    if gate==0:return s
    var q:Vector2i=s.source
    var hop:Vector2i=-PASS[gate] if down else PASS[gate]
    while true:
        q+=hop
        if inscription(q) not in [1,2,3,4,6,10]:continue
        if gate>2:
            var layout:=random(q,4471)
            layout.randi() # orientation precedes the number of landings
            if 2+layout.randi()%3<gate:continue
        return site(anchor(q))
    return s

func site(c:Vector2i) -> Dictionary:
    if _places.has(c):return _places[c]
    var n:=kind(c)
    var b:=biome(c)
    var hold:=shire.holding(self,c) if n<0 else 0
    var q:=region(c) if n>=0 else c
    var r:=roll(q,38)
    var name:String=STEM[(r>>4)&31]+END[(r>>13)&31]
    var reach:float=[19.,22.,16.,13.,13.,16.,17.,8.,6.,16.,12.,14.,16.,13.,16.,15.,12.,10.][n] if n>=0 else .0
    var p:=Vector2((r>>11)%15-7,(r>>18)%13-6) if n>=0 else Vector2.ZERO
    if n>=0 and n not in [1,5,7]:
        var drift:=roll(q,979)
        var reach_max:=int(27.-reach)
        p=Vector2((drift>>1)%(reach_max*2+1)-reach_max,(drift>>12)%(reach_max*2+1)-reach_max)
        if n in [2,3,4,6,10]:p=p.clamp(Vector2(-8,-8),Vector2(8,8))
    if hold:
        var drift:=roll(c,8618)
        p=Vector2((drift>>7)%23-11,(drift>>13)%21-10)
        reach=shire.SIZE[hold]
        var deed:=roll(c,9647)
        name=STEM[deed%32]+END[(deed>>13)%32]
    if c==Vector2i.ZERO:p=Vector2.ZERO
    if c==NORTH:p.x*=.53
    var h:=nearby(c,p)
    if n>=0 or hold:h=maxf(1.21,h)
    if hold:
        var bench:=roads.shoulder(self,c,p,reach)
        p=Vector2(bench.x,bench.z);h=bench.y
    if n==5:h=1.16
    if c==Vector2i.ZERO:h=5.87
    var shafts:=[]
    if n in [1,2,3,4,6,10]:
        var stairs:=random(q,4471)
        var corner:int=stairs.randi()%4
        for j in range(2+stairs.randi()%3):
            var sign_pair:Vector2=[Vector2(-1,-1),Vector2(1,1),Vector2(-1,1),Vector2(1,-1)][(corner+j)%4]
            var v:=Vector2(stairs.randf_range(26.72,35.42),stairs.randf_range(28.72,36.42))*sign_pair
            if n==1:v.x=34.2*sign_pair.x
            if c==NORTH and sign_pair.y>0.:v.y=34.6
            var dir:=Vector2(-sign_pair.x,.0) if stairs.randi()%2 else Vector2(.0,-sign_pair.y)
            # The guild's landing and the converging roads share a bench.
            # The climb itself starts through the arch, not on its sill.
            var top:=h
            stairs.randf()
            shafts.append({"gate":j+1,"p":v,"dir":dir,"h":top})
    var coves:=[]
    # Travellers' vignettes are a rare discovery out in the country, not two
    # more hamlets stapled to the four corners of every occupied square.
    if n==WILD and not hold and c!=Vector2i.UP and roll(c,9191)%15==2:
        var companion:=random(c,41495)
        var pt:=Vector2(companion.randf_range(-21.,21.),companion.randf_range(-21.,21.))
        if nearby(c,pt)>1.6:
            var bench:=roads.shoulder(self,c,pt,5.98)
            coves.append({"p":Vector2(bench.x,bench.z),"h":bench.y,"scene":int(companion.randi()%8)})
    var soil:=roll(q,2457)
    var layout:=soil%5
    if n==0 and (soil>>20)%6<2:layout=5+(soil>>20)%6
    var uid:=address(q) if n>=0 else "w"+address(c)
    var title:String=TYPES[n]+" «"+name+"»" if n>=0 else BIOMES[b].capitalize()
    if hold:title=shire.HOUSES[hold]+" «"+name+"»"
    var rank:=ward.tier(self,c,n,hold)
    if rank==ward.CAPITAL:title="Город-крепость «"+name+"»"
    if rank==ward.BOROUGH:title=("Порт" if n==5 else ("Провинция" if n==0 else TYPES[n]))+" «"+name+"»"
    var s:={"tier":rank,"hold":hold,"county":shire.canton(self,region(c)),"source":q,"uid":uid,"central":q in [Vector2i.ZERO,Vector2i.UP] and n>=0,"shafts":shafts,"coves":coves,"layout":layout,"turn":int((soil>>11)%4),"cell":c,"id":address(c),"name":name,"title":title,"kind":n,"bio":b,"pad":reach,"p":p,"h":h,"style":roll(q,44)%5}
    if _places.size()>576:_places.clear()
    _places[c]=s
    return s

# A pin may be on a summit or by the lip of a cascade. This second query
# runs only after the roads are known. It must not call back into site()
# while an itinerary is still choosing its two town gates.
func guide(s:Dictionary) -> Dictionary:
    if s.kind>=0 or s.hold:return s
    var f:Dictionary=relief.get_form(self,s.cell)
    if not f:return s
    var hill:bool=f.kind==relief.TOR
    var place:=s.duplicate()
    place.p=f.p if hill else relief.axis(f,.0,10.53)
    place.feature=f.kind
    place.label="Вершина" if hill else "Водопад"
    place.title=place.label+" «"+s.name+"»"
    return place

# The same local ecology drives the undergrowth, the canopy, its cast shade
# and the ground underneath. Edge values come from identical integer knots.
func _knots(s:Dictionary) -> Array:
    var c:Vector2i=s.cell
    var soil:=PackedVector3Array();soil.resize(169)
    var ecology:=PackedVector3Array();ecology.resize(169)
    var tint:=PackedVector2Array()
    var sharp:=PackedFloat32Array();sharp.resize(169)
    for j in range(-1,2):
        for i in range(-1,2):tint.append(CLIMATE[biome(c+Vector2i(i,j))])
    for j in range(13):
        var t:=smoothstep(3.1,8.9,float(j+(6 if j<6 else -6)))
        for i in range(13):
            var x:=c.x*12+i-6;var z:=c.y*12+j-6
            var u:=smoothstep(3.1,8.9,float(i+(6 if i<6 else -6)))
            var a:=(3 if j>=6 else 0)+(1 if i>=6 else 0)
            var climate:=tint[a].lerp(tint[a+1],u).lerp(tint[a+3].lerp(tint[a+4],u),t)
            var y:=_level(c,i-6,j-6)
            sharp[j*13+i]=smoothstep(2.6,9.5,maxf(absf(y-_level(c,i-5,j-6)),absf(y-_level(c,i-6,j-5))))
            var f:=field(x,z,4,2008)
            var b:=field(x,z,10,2973)
            var rain:=field(x,z,3,1235)
            var d:=noise(x,z,1592)
            y=relief.shoulder(self,x,z,y,f,b,rain)
            var crown:=clampf(.43*f+.411*b+.168*d,.0,1.)
            var shade:=climate+Vector2(f-.5,b-.5)*.096
            soil[j*13+i]=Vector3(y,shade.x,shade.y)
            ecology[j*13+i]=Vector3(crown,rain,f)
    return [soil,ecology,sharp]

# Let a terrace meet the existing slope. Enforce a grade envelope on *both*
# sides of a cell boundary instead of punching a vertical wall into the hill.
func _earthworks(s:Dictionary) -> Array:
    var terraces:=[]
    for z in range(-2,3):
        for x in range(-2,3):
            var c:Vector2i=s.cell+Vector2i(x,z)
            if c!=s.cell and kind(c)<0 and roll(c,9191)%15!=2 and not shire.holding(self,c):continue
            var town:=site(c)
            var shift:=vector(c,s.cell)
            if town.kind>=0 or town.hold:
                var span:float=town.pad+.44
                if town.kind==1:span=24.1
                if town.kind==5:span=16.4
                var point:Vector2=town.p+shift
                var extent:=126. if town.kind==5 else (30. if town.hold else 51.)
                if maxf(absf(point.x),absf(point.y))<=48.+span+extent:
                    terraces.append([point,Vector2(span,span),town.h,extent])
                if town.tier>=2 and c.distance_squared_to(s.cell)<=2:
                    var width:=34.61 if town.tier==3 else 29.36
                    var pt:=shift+Vector2(.0,-12.) if town.kind==5 else shift
                    terraces.append([pt,Vector2(width,21.9 if town.kind==5 else width),town.h,29.8])
                if town.kind==7 and c.distance_squared_to(s.cell)<=2:terraces.append([point,Vector2(30.6,6.24),town.h,39.])
            for door in town.shafts+town.coves:
                var p:Vector2=door.p+shift
                if absf(p.x)>94. or absf(p.y)>94.:continue
                terraces.append([p,Vector2(5.99,5.99),door.h,36.])
    terraces.sort_custom(func(a,b):return a[3]>b[3])
    return terraces

func terrain(s:Dictionary,step:int=STEP) -> Dictionary:
    var knots:=_knots(s)
    var lattice:PackedVector3Array=knots[0]
    var forest:PackedVector3Array=knots[1]
    var talus:PackedFloat32Array=knots[2]
    var c:Vector2i=s.cell
    var profile:=PackedVector2Array()
    var tracks:PackedVector4Array=roads.trace(self,s,step,profile)
    var beds:=ward.stamp(s,ward.survey(self,s),tracks,step)
    var shapes:=relief.near(self,c)
    var path:=relief.trails(self,c,shapes,step)
    var side:=1+SIZE/step
    var verts:=PackedVector3Array();verts.resize(side*side)
    var paint:=PackedVector2Array();paint.resize(side*side)
    var colour:=PackedVector2Array();colour.resize(side*side)
    var botany:=PackedVector3Array();botany.resize(side*side)
    var pad:float=s.pad
    var town:bool=s.kind>=0 or s.hold>0
    var plots:=shire.parcels(self,c)
    var balk:=PackedByteArray();balk.resize(side*side)
    var quay:bool=s.kind==5
    var urban:bool=s.kind in [0,1,2,3,5]
    var paving:=PackedColorArray()
    paving.resize(side*side)
    var works:=_earthworks(s)
    var main:bool=c==Vector2i.UP
    for j in range(side):
        var z:float=j*step-HALF
        # At +48 take the next knot directly. Float32 lerp(a,b,1)
        # can differ by a bit from b, enough to split a bowed crop at
        # the shared boundary even when both heights match exactly.
        var iz:=j*step/8
        var south:=13 if iz<12 else 0
        var fz:=float(j*step)/8.-iz
        for i in range(side):
            var n:=j*side+i
            var x:float=i*step-HALF
            var p:=Vector2(x,z)
            var ix:=i*step/8
            var east:=1 if ix<12 else 0
            var fx:=float(i*step)/8.-ix
            var k:=iz*13+ix
            var v:=lattice[k].lerp(lattice[k+east],fx).lerp(lattice[k+south].lerp(lattice[k+south+east],fx),fz)
            var seedbed:=forest[k].lerp(forest[k+east],fx).lerp(forest[k+south].lerp(forest[k+south+east],fx),fz)
            var r:=noise(c.x*48+i*step/2-24,c.y*48+j*step/2-24,92)-.5
            # A broken face follows the strata. Do not add loose noise to
            # a walking surface or corrugate fields and beaches.
            var incline:=lerpf(lerpf(talus[k],talus[k+east],fx),lerpf(talus[k+south],talus[k+south+east],fx),fz)
            var natural:=v.x+r*.096
            natural+=(r*1.43+.29*sin(v.x*1.783))*incline*smoothstep(.0,2.8,v.x)
            var bed:=natural
            for cut:Dictionary in shapes:
                bed=relief.excavate(cut,p,bed,r,seedbed)
            var line:=profile[n]
            if line.y>0.:
                var grade:=line.x/line.y
                var weight:=smoothstep(.0,.794,tracks[n].y)
                # Undertake shallow bank work even beyond visible ruts.
                bed=lerpf(bed,grade,weight)
            if path and path[n].y>.0:
                bed=lerpf(bed,path[n].x,path[n].y)
                if path[n].z>tracks[n].x:tracks[n]=Vector4(path[n].z,maxf(tracks[n].y,path[n].z),path[n].w,.5)
            var lane:=tracks[n].x
            var ford:=tracks[n].y
            # Rounded shoulders. The common height in the centre keeps
            # the actual floor, crate bases, hedges and door hinges level.
            for terrace in works:
                var q:Vector2=abs(p-terrace[0])-terrace[1]
                if maxf(q.x,q.y)>=terrace[3]:continue
                var dist:=q.max(Vector2.ZERO).length()
                if dist>=terrace[3]:continue
                var grade:float=terrace[2]
                var f:=smoothstep(.0,terrace[3],dist)
                bed=lerpf(grade,bed,f)
            # Compact a verge for the wheel tracks. Sand and gravel bars
            # feather out on either side of a dry ford.
            if ford>.0:bed=maxf(bed,minf(ford*2.02-1.39,ford*10.-5.97))
            var dx:float=x-s.p.x;var dz:float=z-s.p.y
            var platform:=beds[n] if not beds.is_empty() else .0
            if platform>.0:bed=lerpf(bed,s.h,platform)
            if quay:
                # Cut a sheltered roadstead for the bowsprit and a reach
                # for the skiff. Its irregular headlands preserve all seam
                # knots, even when the anchorage sits near the district edge.
                var rim:=1.-smoothstep(40.,48.,maxf(absf(x),absf(z)))
                var head:=dx+14.+3.811*sin(dz*.129+.594)
                var mouth:=1.-smoothstep(15.46,23.34,absf(head))
                var harbour:=mouth*rim*smoothstep(14.76,17.73,dz)*(1.-smoothstep(36.31,47.12,dz))
                bed=lerpf(bed,-2.71,harbour);lane*=1.-harbour
            # The northern bridge spans open water; its walkable deck is
            # separate from the river bottom (also while swimming underneath).
            if main:
                var gap:=absf(x-bridge_x())
                var pier:=1.-smoothstep(3.14,10.,gap)
                var inward:=absf(z)
                var bank:=smoothstep(4.2,11.76,inward)
                if inward<22.:bed=lerpf(bed,lerpf(-1.68,.621,bank),pier*(1.-smoothstep(12.,22.,inward)))
                # The first public ferry belongs to the starting province.
                # Keep the bridge legs and the river under them untouched.
                var span_x:float=(x-bridge_x())*-signf(bridge_x())
                var inlet:=smoothstep(5.3,12.14,span_x)*(1.-smoothstep(29.,40.1,span_x))
                if inlet>.0:
                    var shore:=1.-smoothstep(-23.73,-15.11,z+2.2*sin(span_x*.39))
                    var basin:=inlet*(1.-shore)*(1.-smoothstep(10.584,15.8,z))
                    bed=lerpf(bed,-2.47,basin);lane*=1.-basin
                var landing:=smoothstep(1.93,6.5,span_x)*(1.-smoothstep(21.6,27.,span_x))*(1.-smoothstep(4.64,11.39,absf(z-16.69)))
                if landing>.0:
                    bed=lerpf(bed,1.085,landing);lane=maxf(lane,landing*.947)
            verts[n]=Vector3(x,bed,z)
            var distance:=maxf(absf(dx),absf(dz))
            var road:=lane
            var core:=.0
            if town:
                # A broad laid street with broken grassy edges, not a
                # stone rectangle that stops at the edge of every house.
                if s.kind==0 and s.layout!=5:
                    var tongue:=absf(dx+1.071*sin(dz*.471+.617*s.style))
                    var offset:=absf(dz)+2.16*sin(dx*.411+.93*s.layout)
                    var forecourt:=.49*distance+.51*maxf(tongue*3.19,offset)
                    distance=maxf(distance,forecourt+2.163*r)
                if not (s.kind==0 and s.layout==5):road=maxf(lane,(.69 if urban else .36)*(1.-smoothstep(.39*pad,pad*.996,distance)))
                if urban:
                    core=1.-smoothstep(pad*.51,pad+.21,distance)
                    if s.kind==0 and s.layout==5:core*=smoothstep(.26,.886,lane)*.57
            if platform>.0 and s.tier>=2:core=maxf(core,lane*platform*(.981 if s.tier==3 else .816))
            var ears:=.0
            var track:=Vector2(clampf(.5+tracks[n].z/12.,.0,1.),tracks[n].w)
            if plots and platform<.082 and v.y+v.z>.445 and road<.182 and bed>.76 and bed<23.71 and incline<.218 and (not town or distance>pad+1.07):
                var crop:=shire.wheat(plots,p,seedbed,r)
                if crop.x<.0:balk[n]=1
                elif crop.x>.0:
                    # Furrows follow the tenant's bowed strip, not a
                    # world-wide sine wave. The same coordinates are
                    # available on the low-detail far ground.
                    seedbed.x=minf(seedbed.x,.29);ears=crop.x
                    track=Vector2(crop.y,crop.z)
            paving[n]=Color(1.-core,track.x,track.y,ears)
            var light:=.914+.14*r-.243*smoothstep(.448,.736,seedbed.x)+.12*(seedbed.y-.5)
            paint[n]=Vector2(road,light)
            colour[n]=Vector2(v.y,v.z)
            botany[n]=seedbed
    return {"balk":balk,"shapes":shapes,"v":verts,"paving":paving,"ink":paint,"hue":colour,"eco":botany,"side":side,"step":step}

# Same NW/SE diagonal as the indexed triangles, never bilinear collision.
static func sample(t:Dictionary,p:Vector2) -> float:
    var side:int=t.side
    var u:=clampf((p.x+HALF)/t.step,0.,side-1.0001)
    var v:=clampf((p.y+HALF)/t.step,0.,side-1.0001)
    var k:=int(v)*side+int(u)
    u-=int(u);v-=int(v)
    var pts:PackedVector3Array=t.v
    var h:=pts[k].y
    if u<v:return h+(pts[k+side].y-h)*v+(pts[k+side+1].y-pts[k+side].y)*u
    return h+(pts[k+1].y-h)*u+(pts[k+side+1].y-pts[k+1].y)*v

static func incline(t:Dictionary,n:int) -> float:
    var c:int=t.side
    var i:=clampi(n/c,1,c-2)*c+clampi(n%c,1,c-2)
    var v:PackedVector3Array=t.v
    var dx:=maxf(absf(v[i+1].y-v[i].y),absf(v[i-1].y-v[i].y))
    var dz:=maxf(absf(v[i+c].y-v[i].y),absf(v[i-c].y-v[i].y))
    return maxf(dx,dz)/t.step

# The very same diagonal for sowing as for walking. Using just the
# nearest 2 m vertex can put tall tufts right in a passing wagon's rut.
static func wear(t:Dictionary,p:Vector2) -> float:
    var x:=clampf((p.x+HALF)*.5,.0,47.9999)
    var z:=clampf((p.y+HALF)*.5,.0,47.9999)
    var n:=int(x)+int(z)*49
    var tex:PackedVector2Array=t.ink
    x-=int(x);z-=int(z)
    return tex[n].x*(1.-maxf(x,z))+tex[n+50].x*minf(x,z)+tex[n+(49 if z>x else 1)].x*absf(x-z)

static func tone(t:Dictionary,p:Vector2) -> Vector2:
    var x:=clampi(roundi((p.x+HALF)/t.step),0,t.side-1)
    var y:=clampi(roundi((p.y+HALF)/t.step),0,t.side-1)
    return t.ink[y*t.side+x]
