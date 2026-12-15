extends RefCounted
## The crown of a veteran, the roots of an old coppice, and its younger
## fringe are three different populations. Keep the field, clearing and
## visible line of a pass open. No camera or load order enters the survey.
const Chart=preload("res://code/strata.gd")
const CHANCE:=[.817,.521,.612,.531,.353,.418,.469,.684,.547,.899]
var spacing:={}
var oak:=Vector2.INF
var reach:=.0

# Keep the founders of a grove on the same side of the meadow. At the
# toe of the trail, open two sightlines: between the houses towards the
# far bank, and from the bridge deck to the hanging stream.
static func clearing(w,c:Vector2i,p:Vector2,r:float) -> bool:
    if absi(c.x)>1 or c.y< -2 or c.y>0:return false
    var z:=c.y*96.+p.y
    var x:=c.x*96.+p.x
    var crossing:float=w.chart.bridge_x()
    if z<2. and z> -167.:
        var lane:=crossing*smoothstep(17.,96.,-z)*(1.-smoothstep(96.,183.,-z))
        if absf(x-lane)<5.76+r:return true
    if absf(z+96.)<7.73+r and absf(x-crossing)<76.:return true
    return false

func _remember(p:Vector2,r:float):
    var cell:=Vector2i(floori(p.x*.25),floori(p.y*.25))
    var row:Array=spacing.get_or_add(cell,[])
    row.append(Vector3(p.x,p.y,r))

func _crowded(p:Vector2,r:float) -> bool:
    if p.distance_squared_to(oak)<reach*reach:return true
    var cell:=Vector2i(floori(p.x*.25),floori(p.y*.25))
    for j in range(cell.y-1,cell.y+2):
        for i in range(cell.x-1,cell.x+2):
            var key:=Vector2i(i,j)
            if not spacing.has(key):continue
            for stem:Vector3 in spacing[key]:
                var d:=1.462+r+stem.z
                if p.distance_squared_to(Vector2(stem.x,stem.y))<d*d:return true
    return false

static func _legal(w,lot:Dictionary,p:Vector2,n:int,r:float) -> bool:
    var field:Dictionary=lot.field
    if field.ink[n].x>.065 or field.paving[n].a>.071 or field.balk[n]:return false
    var s:Dictionary=lot.site
    var a:Vector2=p-s.p
    if s.pad>.0 and maxf(absf(a.x),absf(a.y))<s.pad+1.84+r:return false
    if s.kind==5 and a.y>9. and a.x> -19. and a.x<1.:return false
    if s.kind==7 and absf(a.y)<7.61+r and absf(a.x)<31.32+r:return false
    if clearing(w,s.cell,p,r+1.21):return false
    if w._reserved(lot,p,1.89+r):return false
    return not w._on_track(field,p,r+.777)

func _stem(w,lot:Dictionary,p:Vector2,h:float,id:int,scale:float,lift:float,turn:float,colour:int,age:float):
    var shade:=Color(colour/16.,age,.0,1.)
    var basis:=Basis(Vector3.UP,turn).scaled(Vector3(scale,lift,scale))
    var tr:=Transform3D(basis,Vector3(p.x,h-.162,p.y))
    var radius:float=w.BOLE[id]*scale
    lot.grove.append([w.FOREST[id],tr,shade,scale])
    lot.walls.append(Vector4(p.x,p.y,radius,.0))
    _remember(p,radius)
    w._dapple(lot.field,p,scale*(.613 if id in [2,3,9,14] else (1.43 if id==13 else 1.017)))

# One old pollard above the first reach, then a genuinely rare event.
# A broad crown wants room on a bright knoll or above an open pasture;
# the tall spire favours a rocky spur. Neither belongs in a house or a field.
func _standard(w,lot:Dictionary):
    var s:Dictionary=lot.site
    var c:Vector2i=s.cell
    var first:=c==Vector2i.UP
    if not first:
        if c.distance_squared_to(Vector2i.UP)<=2:return
        var lot_no:int=w.chart.roll(c,121181)%997
        if lot_no>193:return
        for d in Chart.CARDINAL:
            if w.chart.roll(c+d,121181)%997<lot_no:return
    var field:Dictionary=lot.field
    var rng:RandomNumberGenerator=w.chart.random(c,12914)
    var fir:bool=s.bio in [2,9] or (not first and rng.randf()<.239)
    var id:=14 if fir else 13
    var size:=rng.randf_range(2.273,3.182)
    var r:float=w.BOLE[id]*size
    var top:=-INF;var ground:=.0
    var profile:int=(w.chart.key>>16)&3
    var hand:float=-w.chart.relief.source(w.chart).x if first else 1.
    for k in range(132 if first else 57):
        var point:=Vector2(rng.randf_range(-36.,36.),rng.randf_range(-36.,36.))
        if first:
            point=Vector2((hand if k%5 else -hand)*rng.randf_range(16.,37.),rng.randf_range(17.,40.))
        var ix:=roundi((point.y+48.)*.5)*49+roundi((point.x+48.)*.5)
        var h:=Chart.sample(field,point)
        if h<1.11 or h>38.31 or Chart.incline(field,ix)>.479:continue
        if s.pad>.0:
            var gap:Vector2=(point-Vector2(s.p)).abs()
            if maxf(gap.x,gap.y)<s.pad+11.58:continue
        if not _legal(w,lot,point,ix,r+1.82):continue
        var works:=false
        for obstacle:Vector4 in lot.walls:
            var gap:=Vector2(obstacle.x,obstacle.y).distance_squared_to(point)
            var width:=maxf(obstacle.z,obstacle.w)+r+3.38
            if gap<width*width:works=true;break
        if works:continue
        var prominence:=.0
        for d in Chart.CARDINAL:prominence+=clampf(h-Chart.sample(field,point+Vector2(d)*9.41),-5.,5.)
        var score:float=prominence*.427+minf(21.,h)*.249+(1.-field.eco[ix].x)*4.291
        if first:
            match profile:
                0:score-=absf(point.y-17.)*.51+point.x*hand*.094
                1:score+=hand*point.x*.149-.37*absf(point.y-32.)
                2:score+=hand*point.x*.31-absf(point.y-39.)*.239
                3:score+=hand*point.x*.08-absf(point.y-25.)*.17
        if score>top:oak=point;ground=h;top=score
    if top== -INF:return
    reach=size*(2.16 if fir else 4.17)
    var pigment:=4 if fir else (8 if rng.randf()>.43 else 0)
    if s.bio in [1,4,5]:pigment=2 if rng.randf()<.47 else 3
    if s.bio==2:pigment=13
    _stem(w,lot,oak,ground,id,size,size*rng.randf_range(.947,1.113),rng.randf()*TAU,pigment,.87)

# Silhouette the two shoulders above the spray with small, ragged firs.
# These are real trunks, checked against the cut and its reserved channel.
func _lip(w,lot:Dictionary):
    var t:Dictionary=lot.field
    for cut in t.shapes:
        var f:Dictionary=cut.f
        if f.kind!=w.chart.relief.FALL or f.cell!=lot.site.cell:continue
        var r:RandomNumberGenerator=w.chart.random(f.cell,66231)
        for hand in [-1,1]:
            var planted:=0
            var count:=r.randi_range(4,8)
            for n in range(67):
                var along:=r.randf_range(-15.,-3.71)
                var p:Vector2=w.chart.relief.axis(f,hand*r.randf_range(6.36,18.13),along)
                if maxf(absf(p.x),absf(p.y))>46.:continue
                var ix:=roundi((p.y+48.)*.5)*49+roundi((p.x+48.)*.5)
                var h:=Chart.sample(t,p)
                if h<.891*f.top or Chart.incline(t,ix)>1.04:continue
                var size:=r.randf_range(.361,.82)
                var radius:=size*.335
                if _crowded(p,radius) or not _legal(w,lot,p,ix,radius):continue
                _stem(w,lot,p,h,2+r.randi()%2,size,size*r.randf_range(1.01,1.51),r.randf()*TAU,1 if n%2 else 4,r.randf())
                planted+=1
                if planted==count:break

# Address the parent stools before the children. Their overhang is part of
# the seed, even if it reaches in from another lot. A rejected tree never
# advances another stool or changes the other side of a loaded boundary.
func plant(w,lot:Dictionary):
    var s:Dictionary=lot.site
    var c:Vector2i=s.cell
    var bio:int=s.bio
    var field:Dictionary=lot.field
    for row in lot.grove:
        if row[0]=="bramble":continue
        var foot:Vector3=row[1].origin
        _remember(Vector2(foot.x,foot.z),row[3]*.47)
    _standard(w,lot)
    _lip(w,lot)
    var cluster:=RandomNumberGenerator.new()
    var dice:RandomNumberGenerator=w.chart.random(c,15827)
    for j in range(-2,3):
        for i in range(-2,3):
            cluster.seed=w.chart.salt(c.x*3+i,c.y*3+j,14847)
            var centre:=Vector2(i*32.+cluster.randf_range(-14.7,14.7),j*32.+cluster.randf_range(-14.7,14.7))
            var chance:=cluster.randf()
            if chance>.944:continue
            var length:=cluster.randf_range(10.4,21.37)
            var width:=cluster.randf_range(5.1,11.67)
            var direction:=Vector2.from_angle(cluster.randf()*PI)
            var side:=direction.orthogonal()
            var bend:=cluster.randf_range(-.73,.73)*width
            var family:int=w.WOODS[bio][cluster.randi()%9]
            var tint:int=w.PIGMENTS[bio][cluster.randi()%8]
            var mass:=cluster.randf_range(.739,1.272)
            var count:=cluster.randi_range(23,49)
            for n in range(count):
                var u:=cluster.randf_range(-1.,1.)
                var v:=cluster.randf_range(-1.,1.)
                var p:=centre+direction*u*length+side*(width*v*(1.-.517*u*u)+bend*sin(3.75*u))
                if maxf(absf(p.x),absf(p.y))>47.13:continue
                var ix:=roundi((p.y+48.)*.5)*49+roundi((p.x+48.)*.5)
                var soil:Vector3=field.eco[ix]
                var h:=Chart.sample(field,p)
                if h<.126 or h>45.:continue
                var bank:=1.-smoothstep(.53,3.,h)
                var slope:=Chart.incline(field,ix)
                if slope>.77:continue
                # Water, a sheltered shoulder, pasture boundaries and a
                # cool valley floor each give a grove a better foothold.
                var favour:=.572*(soil.x-.53)+.253*bank+.076*smoothstep(.14,.48,slope)
                if chance>CHANCE[bio]+favour:continue
                var age:=dice.randf()
                if h>33. and age>1.-smoothstep(32.,49.,h):continue
                var edge:=maxf(absf(u),absf(v))
                var size:=mass*lerpf(.638,1.273,age)*(1.-.497*smoothstep(.672,1.,edge))
                var id:int=family if dice.randf()<.782 else w.WOODS[bio][dice.randi()%9]
                var pigment:int=tint if dice.randf()<.669 else w.PIGMENTS[bio][dice.randi()%8]
                if bank>.38 and bio!=2:
                    id=11 if soil.y<.64 and age>.35 else 9
                    pigment=1 if soil.z>.49 else 8
                elif id==11 and h>7.:id=1
                if h>18. and age+smoothstep(19.,38.,h)>.951:
                    id=2 if age<.57 else 3
                    size*=1.171-.462*smoothstep(29.,46.,h)
                if id==10:
                    size=minf(size,.976)
                    if soil.y>.591:pigment=10 if bio in [7,5] else (12 if bio==2 else 8)
                if id==9 and pigment not in [2,11,13,14]:pigment=11 if bio!=2 else 13
                if id in [2,3,12]:pigment=13 if bio==2 and age<.64 else (1 if soil.z>.45 else 4)
                if id in [0,1] and bio in [6,7,8,0]:pigment=0 if soil.z>.391 else 1
                var r:float=w.BOLE[id]*size
                if _crowded(p,r) or not _legal(w,lot,p,ix,r):continue
                _stem(w,lot,p,h,id,size,size*dice.randf_range(.871,1.268),dice.randf()*TAU,pigment,dice.randf())
