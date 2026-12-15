extends RefCounted
## An address names the centre of a 96 m survey square. Never convert the
## absolute address to a float. The two sides of a border use the same corner
## knots, road elevation and pass, even millions of squares from the origin.
const SIZE:=96
const HALF:=48
const STEP:=2
const SIDE:=49
const CARDINAL:=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const TYPES:=["Слобода","Цитадель","Аббатство","Обсерватория","Копи","Пристань","Некрополь","Виадук","Перевал","Мельницы","Звёздный разлом"]
const BIOMES:=["ЧЕРНОЛЕСЬЕ","МЕДНЫЕ ХОЛМЫ","СНЕЖНЫЕ ЗУБЦЫ","СОЛЯНЫЕ БОЛОТА","ОХРИСТЫЙ РАЗЛОМ","ЛИЛОВАЯ ПУСТОШЬ"]
const CLIMATE:=[Vector2(.03,.95),Vector2(.693,.86),Vector2(.012,.044),Vector2(.316,.436),Vector2(.974,.047),Vector2(.506,.024)]
const DISTRICT:=[0,1,2,3,4,5,6,7,8,9,10,0,7,8,10,8]
const STEM:=["Вер","Соль","Элль","Остер","Фьор","Тир","Норд","Серп","Керн","Зир","Шан","Айн","Каль","Цир","Аль","Риз","Грим","Яр","Мор","Вель","Даг","Ним","Скар","Тень","Орм","Ир","Бран","Дор","Клин","Иль","Лан","Дар"]
const END:=["хольм","гард","вик","вальд","рейн","дор","мир","бург","ен","гар","вейн","а","гор","шаль","ендаль","вин","фель","бор","марк","хейм","скол","бург","мар","ис","таль","ель","стон","тор","фир","вей","мор","рос"]
var key:int
var heritage:=false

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

# One of every story landscape in each complete 4 x 4 district. Shuffle
# without replacement. No dependence on load order or global random state.
func kind(c:Vector2i) -> int:
    var district:=Vector2i(c.x>>2,c.y>>2)
    var a:=roll(district,13)
    var b:=(c.x&3)+(c.y&3)*4
    var placement:=_layout(a,b)
    # Swap, don't overwrite. Even the two districts sharing the opening
    # vista retain their seven distinct accounts for *every* possible seed.
    if district==Vector2i.ZERO:
        if b==0:return 0
        if placement==0:return DISTRICT[_layout(a,0)]
    elif district==Vector2i.UP:
        if b==12:return 1
        if placement==1:return DISTRICT[_layout(a,12)]
    return DISTRICT[placement]

func _layout(a:int,b:int) -> int:
    # A four-bit Feistel permutation, three differently keyed rounds.
    var lo:=b&3
    var hi:=b>>2
    for i in range(3):
        var x:=hi^((a>>(lo*2+8*i))&3)
        hi=lo;lo=x
    return hi*4+lo

func biome(c:Vector2i) -> int:
    var sector:=Vector2i((c.x+int(key&1))>>1,(c.y+int((key>>1)&1))>>1)
    var k:=roll(sector,19)%6
    if c==Vector2i.ZERO:return key%6
    return k

func site(c:Vector2i) -> Dictionary:
    var n:=kind(c)
    var b:=biome(c)
    var r:=roll(c,38)
    var name:String=STEM[(r>>4)&31]+END[(r>>13)&31]
    var reach:float=[19.,22.,16.,13.,13.,16.,17.,8.,6.,16.,12.][n]
    var h:=1.71+float(r%124)*.073
    if b==2:h+=6.7
    if b==3:h*=.48
    if n==1:h+=10.31
    if n==5:h=1.16
    if n==8:h+=8.63
    if n==7:h+=4.
    var p:=Vector2((r>>11)%15-7,(r>>18)%13-6)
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
    return {"heritage":heritage,"shafts":shafts,"cell":c,"id":address(c),"name":name,"title":TYPES[n]+" «"+name+"»","kind":n,"bio":b,"pad":reach,"p":p,"h":h,"style":roll(c,44)%5}

func _pass(c:Vector2i,i:int) -> Vector2:
    var edge:=c
    if i==2:edge.y+=1
    if i==1:edge.x+=1
    var digit:=roll(edge,71+i%2)
    var bend:float=digit%29-14
    var h:=1.6+(digit>>9)%11
    if i%2==0 and edge.x==0 and edge.y==0:return Vector2(.0,6.1)
    return Vector2(bend,h)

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
            if s.bio==2:ground+=11.*plaza
            if s.bio==3 or s.kind==5:ground-=7.5*plaza
            if s.kind==4:ground+=10.*plaza*r
            for knot in mountain:
                var spread:=p.distance_to(Vector2(knot.x,knot.y))/knot.w
                if spread>=1.:continue
                var lift:=pow(1.-spread,1.18)*(.83+.37*r+rough*.386)
                ground+=knot.z*lift
            out[j*13+i]=Vector3(ground,shade.x,shade.y)
    return out

# Near and distant squares share identical knots. The denser grid has a
# 2 m step, and is the single source for walking, props and the painted ground.
func terrain(s:Dictionary,step:int=STEP) -> Dictionary:
    var lattice:=_knots(s)
    var c:Vector2i=s.cell
    var gates:=[_pass(c,0),_pass(c,1),_pass(c,2),_pass(c,3)]
    var wave:=[roll(c,81)%13-6,roll(c,82)%19-9,roll(c,83)%15-7,roll(c,84)%17-8]
    if c==Vector2i.ZERO:wave[0]=0;wave[2]=0
    if c==Vector2i.UP:wave[2]=0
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
            var lane:=1.-smoothstep(1.78,4.29,cross)
            var dist:=maxf(absf(dx),absf(dz))
            var apron:=1.-smoothstep(pad,pad+9.,dist)
            var to_edge:=HALF-signf(dz if north else dx)*(spot.y if north else spot.x)
            var progress:=clampf((dist-pad)/(to_edge-pad),.0,1.)
            # Roads reach the exact same dry altitude from either side. The
            # fade on the unused axis prevents an ambiguous corner seam.
            var mix_in:=1.-smoothstep(31.,41.,absf(x if north else z))
            lane*=mix_in
            var causeway:=(1.-smoothstep(2.72,12.72,cross))*mix_in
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
            if absf(x)>15. and absf(z)>15.:
                for shaft in s.shafts:
                    var reach:=Vector2(x,z).distance_squared_to(shaft.p)
                    if reach>116.:continue
                    var mix_inn:=1.-smoothstep(5.83,10.41,sqrt(reach))
                    height=lerpf(height,shaft.h,mix_inn)
                    lane=maxf(lane,mix_inn*.395)
            verts[n]=Vector3(x,height,z)
            # Openness, footpaths, cold and drought are independent properties.
            var road:=maxf(lane,(.37 if ruins else .71)*(1.-smoothstep(pad*.57,pad*.98,dist)))
            var margin:=clampf((HALF-maxf(absf(x),absf(z)))/4.,.0,1.)
            var light:=.827+.12*r+clampf((lattice[k].x-lattice[k+1].x)*.025,-.28,.22)*margin
            paint[n]=Vector2(road,light)
            colour[n]=Vector2(v.y,v.z)
            if urban:
                var core:=1.-smoothstep(pad*.53,pad+.33,dist)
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
