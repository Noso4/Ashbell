extends RefCounted
## An address names the centre of a 96 m survey square. Never convert the
## absolute address to a float. The two sides of a border use the same corner
## knots, road elevation and pass, even millions of squares from the origin.
const SIZE:=96
const HALF:=48
const STEP:=2
const SIDE:=49
const CARDINAL:=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const TYPES:=["Слобода","Цитадель","Аббатство","Обсерватория","Копи","Пристань","Некрополь","Виадук","Перевал","Мельницы","Звёздный разлом","Пасека","Ночной торг","Купальни","Башни дозора","Зимний сад","Хутор","Старая застава"]
const BIOMES:=["ЧЕРНОЛЕСЬЕ","МЕДНЫЕ ХОЛМЫ","СНЕЖНЫЕ ЗУБЦЫ","СОЛЯНЫЕ БОЛОТА","ОХРИСТЫЙ РАЗЛОМ","ЛИЛОВАЯ ПУСТОШЬ","МЕДОВЫЕ ЛУГА","СЛИВОВЫЕ САДЫ","МЕЛОВЫЕ БЕРЕГА","ПИХТОВОРЬЕ"]
const CLIMATE:=[Vector2(.03,.95),Vector2(.693,.86),Vector2(.012,.044),Vector2(.316,.436),Vector2(.974,.047),Vector2(.506,.024),Vector2(.41,.956),Vector2(.845,.519),Vector2(.078,.411),Vector2(.027,.693)]
const DISTRICT:=[0,1,2,3,4,5,6,7,8,9,10,0,7,8,10,8]
const STEM:=["Вер","Соль","Элль","Остер","Фьор","Тир","Норд","Серп","Керн","Зир","Шан","Айн","Каль","Цир","Аль","Риз","Грим","Яр","Мор","Вель","Даг","Ним","Скар","Тень","Орм","Ир","Бран","Дор","Клин","Иль","Лан","Дар"]
const END:=["хольм","гард","вик","вальд","рейн","дор","мир","бург","ен","гар","вейн","а","гор","шаль","ендаль","вин","фель","бор","марк","хейм","скол","бург","мар","ис","таль","ель","стон","тор","фир","вей","мор","рос"]
var key:int
var heritage:=false
var _district_bio:Dictionary={}
# Multiple occurrences of a landscape can cluster. Only seven story sites
# and one town are reserved. The other eight draws fit the local climate.
const LAND_USE:=[
    [0,15,11,11,16,9,14,17,8,7], [12,16,11,9,7,17,13,14,6,10],
    [9,13,8,14,14,17,3,0,7,16], [13,15,15,12,11,16,4,5,8,9],
    [7,14,8,12,17,4,12,13,16,10], [17,17,8,8,10,14,3,6,7,13],
    [11,0,12,16,9,16,11,15,9,2], [15,11,0,9,16,15,13,12,7,8],
    [13,14,17,16,5,7,12,0,2,8], [17,8,9,14,16,11,0,2,15,16]]

func skyline() -> int:return 1 if heritage else [1,9,2,3,1,10,6,4][(key>>9)%8]

func _init(word:String,old:=false):
    heritage=old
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
func kind(c:Vector2i) -> int:
    var district:=Vector2i(c.x>>2,c.y>>2)
    var a:=roll(district,13)
    var b:=(c.x&3)+(c.y&3)*4
    var placement:=_layout(a,b)
    if district==Vector2i.ZERO:
        if b==0:return 0
        if placement==0:placement=_layout(a,0)
    elif district==Vector2i.UP:
        var north:=skyline()
        if b==12:return north
        if placement==north:placement=_layout(a,12)
    if heritage:return DISTRICT[placement]
    if placement<=6 or placement==10:return placement
    var region:Array=LAND_USE[biome(c)]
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
func biome(c:Vector2i) -> int:
    if heritage:
        var sector:=Vector2i((c.x+int(key&1))>>1,(c.y+int((key>>1)&1))>>1)
        return key%6 if c==Vector2i.ZERO else roll(sector,19)%6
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

func trail(c:Vector2i,i:int) -> int:
    if heritage:return 2
    var edge:Vector2i=c+(CARDINAL[i] if i in [1,2] else Vector2i.ZERO)
    if edge==Vector2i.ZERO:return 2
    var n:=roll(edge,1851+i%2)%12
    # A saddle or deer track may have no paving. Keep a dry crossing.
    return 2 if n<5 else (1 if n<9 else 0)

func site(c:Vector2i) -> Dictionary:
    var n:=kind(c)
    var b:=biome(c)
    var r:=roll(c,38)
    var name:String=STEM[(r>>4)&31]+END[(r>>13)&31]
    var reach:float=[19.,22.,16.,13.,13.,16.,17.,8.,6.,16.,12.,14.,16.,13.,16.,15.,12.,10.][n]
    var h:=1.71+float(r%124)*.073
    if b==2:h+=6.7
    if b==3:h*=.48
    if b==8:h*=.54
    if b==9:h+=4.1
    if n==1:h+=10.31
    if n==5:h=1.16
    if n==8:h+=8.63
    if n==7:h+=4.
    var p:=Vector2((r>>11)%15-7,(r>>18)%13-6)
    if not heritage and n not in [1,5,7]:
        var drift:=roll(c,979)
        var reach_max:=int(27.-reach)
        p=Vector2((drift>>1)%(reach_max*2+1)-reach_max,(drift>>12)%(reach_max*2+1)-reach_max)
        if n in [2,3,4,6,10]:p=p.clamp(Vector2(-8,-8),Vector2(8,8))
    if c==Vector2i.ZERO:
        h=5.87;p=Vector2.ZERO
    elif c==Vector2i.UP:h=15.3+r%8
    # Independent breakouts beyond the main settlement. Each carries an
    # altitude and a dry approach shared by the terrain and the stonemason.
    var shafts:=[]
    if n in [1,2,3,4,6,10]:
        var stairs:=random(c,4471)
        var corner:int=stairs.randi()%4
        for j in range(2+stairs.randi()%3):
            var q:Vector2=[Vector2(-1,-1),Vector2(1,1),Vector2(-1,1),Vector2(1,-1)][(corner+j)%4]
            var v:=Vector2(stairs.randf_range(26.72,35.42),stairs.randf_range(28.72,36.42))*q
            if n==1:v.x=34.2*q.x
            if c==Vector2i.UP and q.y>0.:v.y=34.6
            var dir:=Vector2(-q.x,.0) if stairs.randi()%2 else Vector2(.0,-q.y)
            shafts.append({"gate":j+1,"p":v,"dir":dir,"h":maxf(2.3,h*.51+stairs.randf_range(-4.27,6.93))})
    # Smaller settlements sit on shelves off the road, independent of the
    # primary address. No stamps straddle a seam or a stair landing.
    var coves:=[]
    if not heritage and n!=5:
        var companion:=random(c,41495)
        var wanted:int=(1 if shafts else 2)+companion.randi()%2
        if companion.randi()%8==0:wanted=0
        for tries in range(14):
            if coves.size()>=wanted:break
            var v:=Vector2(companion.randf_range(-37.,37.),companion.randf_range(-37.,37.))
            var gap:Vector2=abs(v-p)
            if maxf(gap.x,gap.y)<reach+10. or c.x==0 and c.y in [-1,0] and absf(v.x)<12.:continue
            if gap.x<7. or gap.y<7. or n==7 and gap.y<13.1:continue
            var empty:=true
            for point in shafts+coves:
                if v.distance_squared_to(point.p)<262.:empty=false;break
            if empty:coves.append({"p":v,"h":maxf(1.71,.5*h+companion.randf_range(-2.1,5.9)),"scene":int(companion.randi()%8)})
    var soil:=roll(c,2457)
    var layout:=soil%5
    if n==0 and not heritage and (soil>>20)%6<2:layout=5+(soil>>20)%6
    return {"heritage":heritage,"shafts":shafts,"coves":coves,"layout":layout,"turn":int((soil>>11)%4),"cell":c,"id":address(c),"name":name,"title":TYPES[n]+" «"+name+"»","kind":n,"bio":b,"pad":reach,"p":p,"h":h,"style":roll(c,44)%5}

func _pass(c:Vector2i,i:int) -> Vector2:
    var edge:=c
    if i==2:edge.y+=1
    if i==1:edge.x+=1
    var digit:=roll(edge,71+i%2)
    var bend:float=digit%29-14 if heritage else digit%41-20
    var h:=1.6+(digit>>9)%11
    if i%2==0 and edge.x==0 and edge.y==0:return Vector2(.0,6.1)
    return Vector2(bend,h)

func at_ridge(c:Vector2i,knot:Vector4) -> bool:
    return c.y+int(knot.y>0.)==-1 and c.x+int(knot.x>0.) in [0,1]

# Coarse thermal and relief fields, sampled every 8 metres. Off-centre
# massifs grow out of the four shared corners. Small spurs and hidden pools
# appear between them, rather than an infinite series of forest platforms.
func _knots(s:Dictionary) -> PackedVector3Array:
    var c:Vector2i=s.cell
    var mountain:=PackedVector4Array()
    var tint:=PackedVector2Array()
    for j in range(2):
        for i in range(2):
            var at:=c+Vector2i(i,j)
            var code:=roll(at,118)
            var h:=float((code>>21)%19)-3.
            var radius:=float((code>>6)%13)+24.
            if code%9<3:h=-9.-(code>>16)%6
            elif code%9>=5:h=21.+(code>>12)%58
            if at.y==-1 and at.x in [0,1]:h=66.+(code>>7)%32
            if at.y==0 and at.x in [0,1]:h=6.+code%22
            var x:=float((code>>8)%19)-9.
            var z:=float((code>>14)%19)-9.
            mountain.append(Vector4((i-.5)*SIZE+x,(j-.5)*SIZE+z,h,radius))
            var ink:=Vector2.ZERO
            for n in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.UP,Vector2i(-1,-1)]:
                ink+=CLIMATE[biome(at+n)]*.25
            tint.append(ink)
    var out:=PackedVector3Array();out.resize(169)
    for j in range(13):
        for i in range(13):
            var x:=c.x*12+i
            var z:=c.y*12+j
            var p:=Vector2(i-6,j-6)*8.
            var shade:=tint[0].lerp(tint[1],i/12.).lerp(tint[2].lerp(tint[3],i/12.),j/12.)
            var plaza:=clampf((HALF-maxf(absf(p.x),absf(p.y)))/14.,0.,1.)
            shade=shade.lerp(CLIMATE[s.bio],plaza)
            var rough:=noise(x,z,67)-.5
            var r:=noise(x,z,121)
            var ground:=2.8+5.14*rough+2.12*r
            if not heritage:
                # Valleys follow long contours, not the corners of the streaming
                # squares. Two octaves of ridges and a wandering channel cut
                # across borders at arbitrary bearings so basins can merge.
                var broad:=field(x,z,17,1817)
                var cut:=absf(field(x,z,9,97)-.5)
                var ridge:=1.-smoothstep(.03,.363,absf(field(x,z,6,313)-.5))
                var fold:=field(x,z,4,913)
                var shelf:=smoothstep(.24,.781,broad)
                ground+=lerpf(-6.91,10.18,broad)+4.06*fold
                ground+=ridge*(2.3+29.33*shelf)*(.31+.816*fold)
                if s.bio in [3,8]:ground-=(6.42+fold*3.41)*plaza
                if s.bio==9:ground+=plaza*(5.41+ridge*6.08)
                var flood:=1.-smoothstep(.032,.11+fold*.031,cut)
                ground=lerpf(ground,-4.31+.91*rough,flood)
                shade+=Vector2(fold-.5,broad-.5)*.118
            if s.bio==2:ground+=11.*plaza
            if s.bio==3 or s.kind==5:ground-=7.5*plaza
            if s.kind==4:ground+=10.*plaza*r
            for knot in mountain:
                var spread:=p.distance_to(Vector2(knot.x,knot.y))/knot.w
                if spread>=1.:continue
                var lift:=pow(1.-spread,1.18)*(.83+.37*r+rough*.386)
                var sentinel:bool=at_ridge(c,knot)
                ground+=knot.z*lift*(1. if heritage or sentinel else .263)
            out[j*13+i]=Vector3(ground,shade.x,shade.y)
    return out

# Near and distant squares share identical knots. The denser grid has a
# 2 m step, and is the single source for walking, props and the painted ground.
func terrain(s:Dictionary,step:int=STEP) -> Dictionary:
    var lattice:=_knots(s)
    var c:Vector2i=s.cell
    var gates:=[_pass(c,0),_pass(c,1),_pass(c,2),_pass(c,3)]
    var paths:=[trail(c,0),trail(c,1),trail(c,2),trail(c,3)]
    var wave:=[roll(c,81)%13-6,roll(c,82)%19-9,roll(c,83)%15-7,roll(c,84)%17-8]
    if c==Vector2i.ZERO:wave[0]=0;wave[2]=0
    if c==Vector2i.UP:wave[2]=0
    if not heritage and skyline()!=1:
        if c==Vector2i.ZERO:wave[0]=(key>>10)%11-5
        if c==Vector2i.UP:wave[2]=(key>>19)%15-7
    var annexes:Array=s.shafts+s.coves
    # One optional wandering cut to a satellite shelf. Work in coordinates
    # parallel to the chord: no per-sample search for the nearest spline.
    var ford:bool=not heritage and not annexes.is_empty() and s.kind not in [5,7] and roll(c,903)%4!=0
    var axis:=Vector2.ZERO
    var gap:=1.
    var end:=.0
    var bend:=.0
    if ford:
        var row:Dictionary=annexes[roll(c,121)%annexes.size()]
        axis=row.p-s.p;gap=axis.length();axis/=gap;end=row.h
        bend=(roll(c,180)%11-5)*.669
    var side:=1+SIZE/step
    var verts:=PackedVector3Array();verts.resize(side*side)
    var paint:=PackedVector2Array();paint.resize(side*side)
    var colour:=PackedVector2Array();colour.resize(side*side)
    var spot:Vector2=s.p
    var pad:float=s.pad
    var level:float=s.h
    var ruins:bool=s.kind in [4,6,8,10]
    var saltflat:bool=s.kind==5
    # In a town the road is paved. Keep this mask off the shared edges;
    # it never changes the walking surface, wetness test or map colour.
    var urban:bool=s.kind in [0,1,2,3,5]
    var paving:=PackedColorArray()
    if urban:paving.resize(side*side)
    for j in range(side):
        var z:float=j*step-HALF
        var iz:=mini(11,j*step/8)
        var fz:=float(j*step)/8.-iz
        for i in range(side):
            var n:=j*side+i
            var x:float=i*step-HALF
            var ix:=mini(11,i*step/8)
            var fx:=float(i*step)/8.-ix
            var k:=iz*13+ix
            var v:=lattice[k].lerp(lattice[k+1],fx).lerp(lattice[k+13].lerp(lattice[k+14],fx),fz)
            var r:=noise(c.x*48+i*step/2,c.y*48+j*step/2,92)-.5
            var bed:=v.x+r*(.68+.147*maxf(0.,v.x-9.))
            var dx:=x-spot.x;var dz:=z-spot.y
            var north:=absf(dx)<absf(dz)
            if not heritage and maxf(absf(x),absf(z))>=42.:north=absf(x)<absf(z)
            var edge:=0 if north and dz<0. else (2 if north else (1 if dx>0. else 3))
            var gate:Vector2=gates[edge]
            var start:=spot.x if north else spot.y
            var along:=absf(dz if north else dx)/maxf(1.,HALF-signf(dz if north else dx)*(spot.y if north else spot.x))
            along=clampf(along,.0,1.)
            var sway:float=wave[edge]*sin(PI*along)*sin(PI*along)
            var spine:=lerpf(start,gate.x,along)+sway
            if saltflat and edge==2:
                # The pier lies west of the south road. Walk around its
                # basin first, then meet the shared pass at the exact edge.
                spine=lerpf(spot.x+2.6,spine,smoothstep(26.,48.,z))
            var cross:=absf((x if north else z)-spine)
            var grade:int=paths[edge]
            var lane:=1.-smoothstep(1.78,4.29,cross)
            if grade==0:lane=(1.-smoothstep(.51,2.276,cross))*.18
            if grade==1:lane=(1.-smoothstep(.872,3.27,cross))*.747
            var dist:=maxf(absf(dx),absf(dz))
            var hem:=dist
            if not heritage:
                var edge_weight:=1.-smoothstep(31.,42.,maxf(absf(x),absf(z)))
                hem+=edge_weight*(.147*minf(absf(dx),absf(dz))+sin(.223*x+.427*z+s.style)*2.115-2.83)
            var apron:=1.-smoothstep(pad,pad+9.,hem)
            # The two gatehouses used to touch down on the shoulders of a
            # narrow road: a hillside could bury the far door completely.
            if s.kind==7:
                var arch:=1.-smoothstep(30.43,36.37,absf(dx))
                apron=maxf(apron,(1.-smoothstep(6.11,12.68,absf(dz)))*arch)
            elif s.kind==1:apron=maxf(apron,1.-smoothstep(23.72,29.47,dist))
            var to_edge:=HALF-signf(dz if north else dx)*(spot.y if north else spot.x)
            var progress:=clampf((dist-pad)/(to_edge-pad),.0,1.)
            # Roads reach the exact same dry altitude from either side. The
            # fade on the unused axis prevents an ambiguous corner seam.
            var mix_in:=1.-smoothstep(31.,41.,absf(x if north else z))
            lane*=mix_in
            var causeway:=(1.-smoothstep(2.72,12.72 if heritage else 8.21+grade*2.24,cross))*mix_in
            var top:=lerpf(level,gate.y,progress)
            if saltflat and dist>pad:bed=lerpf(bed,-2.66,smoothstep(pad,pad+6.,dist)*(1.-smoothstep(30.,41.,maxf(absf(x),absf(z)))))
            var height:=lerpf(lerpf(bed,top,causeway),level,apron)
            if saltflat:
                # Cut the berth *after* the ordinary causeway. Otherwise a
                # bend in the road can beach a ferry between the two piers.
                var side_in:=smoothstep(-22.,-15.,dx)*(1.-smoothstep(-3.,.12,dx))
                var outlet:=smoothstep(13.56,18.77,dz)*(1.-smoothstep(29.,37.9,dz))
                var harbour:=side_in*outlet
                height=lerpf(height,-3.01,harbour)
                lane*=1.-harbour
            if ford and dist>pad*.646 and maxf(absf(x),absf(z))<43.:
                var into:=dx*axis.x+dz*axis.y
                var u:float=clampf(into/gap,.0,1.)
                var fork:float=absf(dz*axis.x-dx*axis.y-sin(u*PI*2.)*bend)
                if fork<6.7 and into>0. and into<gap+5.01:
                    var alt:=lerpf(level,end,smoothstep(pad*.643,gap-4.,u*gap))
                    var draw:=smoothstep(pad*.646,pad+.81,dist)*(1.-smoothstep(gap,gap+5.01,into))*(1.-smoothstep(.85,6.7,fork))
                    height=lerpf(height,alt,draw*(1.-causeway)*(1.-apron))
                    lane=maxf(lane,.637*draw*(1.-smoothstep(.49,2.17,fork)))
            if absf(x)<47.9 and absf(z)<47.9:
                for shaft in annexes:
                    var reach:=Vector2(x,z).distance_squared_to(shaft.p)
                    if reach>116.:continue
                    var mix_inn:=1.-smoothstep(5.83,10.41,sqrt(reach))
                    height=lerpf(height,shaft.h,mix_inn)
                    lane=maxf(lane,mix_inn*.395)
            verts[n]=Vector3(x,height,z)
            # Openness, footpaths, cold and drought are independent properties.
            var road:=maxf(lane,(.37 if ruins else .71)*(1.-smoothstep(pad*.57,pad*.98,dist)))
            if s.kind==0 and s.layout==5:road=lane
            var margin:=clampf((HALF-maxf(absf(x),absf(z)))/4.,.0,1.)
            var light:=.827+.12*r+clampf((lattice[k].x-lattice[k+1].x)*.025,-.28,.22)*margin
            paint[n]=Vector2(road,light)
            colour[n]=Vector2(v.y,v.z)
            if urban:
                var core:=1.-smoothstep(pad*.53,pad+.33,hem)
                if s.kind==0 and s.layout==5:core*=smoothstep(.26,.886,lane)*.57
                paving[n]=Color(1.-core,1.,1.)
    return {"v":verts,"paving":paving,"ink":paint,"hue":colour,"side":side,"step":step}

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

static func tone(t:Dictionary,p:Vector2) -> Vector2:
    var x:=clampi(roundi((p.x+HALF)/t.step),0,t.side-1)
    var y:=clampi(roundi((p.y+HALF)/t.step),0,t.side-1)
    return t.ink[y*t.side+x]
