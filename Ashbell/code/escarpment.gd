extends RefCounted
## Face exposures, loose shores and small ecological successions. Build the
## profile first so that the walker, planting and shadows see the same rock.
const Chart=preload('res://code/strata.gd')
const STONE:=["schist","outcrop","erratic","calcite"]

static func put(a:Dictionary,key:String,p:Vector2,h:float,turn:float,size:Vector3,r:float,top:float):
    var tr:=Transform3D(Basis(Vector3.UP,turn)*Basis.from_scale(size),Vector3(p.x,h,p.y))
    a.parts.get_or_add(key,[]).append(tr)
    var wall:=Vector4(p.x,p.y,r,.0)
    a.walls.append(wall);a.tops[wall]=top
    a.ledges.append(wall)

static func clear(w,a:Dictionary,p:Vector2,r:float) -> bool:
    var s:Dictionary=a.site
    var delta:Vector2=(p-s.p).abs()
    if maxf(absf(p.x),absf(p.y))+r>47.92:return false
    if s.pad>0. and maxf(delta.x,delta.y)<s.pad+1.88+r:return false
    if s.kind==5 and delta.y>10. and delta.x<23.:return false
    if s.kind==7 and delta.x<33.+r and delta.y<8.+r:return false
    if s.cell==Vector2i.UP and absf(p.x-w.chart.bridge_x())<5.+r and absf(p.y)<16.+r:return false
    if w._on_track(a.field,p,r+1.27) or w._reserved(a,p,r+1.24):return false
    return true

static func ribs(w,a:Dictionary):
    var f:Dictionary=a.field
    var site:Dictionary=a.site
    var r:RandomNumberGenerator=w.chart.random(site.cell,31137)
    var base:int=[0,2,1,0,1,1,0,2,3,0][site.bio]
    var rich:bool=not f.shapes.is_empty()
    # A shoulder is a family of parallel fracture faces, not one very
    # large boulder. The last few stones run out below the waterline.
    for i in range(131 if rich else 67):
        var k:=r.randi_range(50,2349)
        if k%49<2 or k%49>46 or f.paving[k].a>.034 or f.ink[k].x>.02:continue
        var v:Vector3=f.v[k]
        var h:=v.y
        var risk:=Chart.incline(f,k)
        if h< -1.66:continue
        var shore:=h<1.126
        var heath:bool=not shore and risk<.521
        if heath:
            if risk>.331 or f.eco[k].x<.638 or r.randf()<.64:continue
        elif shore and f.eco[k].z<.482:continue
        var p:=Vector2(v.x,v.z)
        var dir:=Vector2(f.v[k+1].y-f.v[k-1].y,f.v[k+49].y-f.v[k-49].y).normalized()
        var cross_slope:=dir.orthogonal()
        if heath:
            if not clear(w,a,p,1.06):continue
            var size:=r.randf_range(.593,1.239)
            put(a,"snag",p,h-.18,r.randf()*TAU,Vector3.ONE*size,.396*size,h+1.39*size)
            continue
        var scale:=r.randf_range(.724,1.289)
        var length:=r.randi_range(2,5)
        var key:String=STONE[base if r.randf()<.723 else r.randi()%4]
        for j in range(length):
            var d:=p+cross_slope*1.97*(j-length*.5)*scale+dir*r.randf_range(-1.63,1.87)
            var radius:=scale*r.randf_range(.741,1.669) if not shore else scale*r.randf_range(.446,.979)
            if not clear(w,a,d,radius):continue
            var high:=Chart.sample(f,d)
            if high< -1.36:continue
            var height:=radius*(.84+minf(2.14,risk)*r.randf_range(.73,1.93))
            if shore:height=radius*r.randf_range(.75,1.44)
            # The whole capping point is finite. A step onto this rock
            # must not leave an invisible wall through the upper ledge.
            var bed:=high-height*.42
            var width:=r.randf_range(.88,1.11)*radius
            var turn:=atan2(dir.x,dir.y)+r.randf_range(-.487,.41)
            put(a,key,d,bed,turn,Vector3(width,height,radius),radius*.904,bed+height*.961)
            w._dapple(f,d,radius*.39)
    # The harvest leaves islands of straw and an occasional straw warden.
    for i in range(42):
        var k:=r.randi_range(53,2348)
        if f.paving[k].a<.31 or Chart.incline(f,k)>.264:continue
        var v:Vector3=f.v[k]
        var p:=Vector2(v.x,v.z)
        if not clear(w,a,p,1.84):continue
        var effigy:=r.randi()%3==1
        var name:="vigilpost" if effigy else ("sheaves" if r.randi()%4 else "rick")
        var size:=r.randf_range(.762,1.064)
        var radius:=.158 if effigy else (.696 if name=="sheaves" else 1.32)
        var height:=4.12 if effigy else (1.449 if name=="sheaves" else 3.65)
        put(a,name,p,v.y-.069,r.randf()*TAU,Vector3.ONE*size,radius*size,v.y+height*size)
        w._dapple(f,p,size*.49)
        if r.randi()%2:return

static func hedges(w,a:Dictionary):
    var f:Dictionary=a.field
    var r:RandomNumberGenerator=w.chart.random(a.site.cell,3105)
    for i in range(2401):
        if f.balk[i]==0 or Chart.incline(f,i)>.364:continue
        if not i%49 or i<49:continue
        var v:Vector3=f.v[i]
        var p:=Vector2(v.x,v.z)
        if not clear(w,a,p,.647):continue
        var soil:Vector3=f.eco[i]
        if r.randf()<.088 and soil.y<.522:
            var size:=r.randf_range(.43,.87)
            var family:int=Chart.STOCK[a.site.bio]
            var tr:=Transform3D(Basis(Vector3.UP,r.randf()*TAU).scaled(Vector3.ONE*size),v-Vector3.UP*.19)
            a.grove.append([w.FOREST[family],tr,Color(Chart.DYE[a.site.bio]/16.,.46,.0,1.),size])
            a.walls.append(Vector4(v.x,v.z,size*w.BOLE[family],.0))
            w._dapple(f,p,size)
        else:
            var size:=r.randf_range(.076,.149)
            var basis:=Basis(Vector3.UP,r.randf()*TAU).scaled(Vector3(1.437,1.02,1.433)*size)
            var hue:int=Chart.DYE[a.site.bio]
            a.grove.append(["bramble",Transform3D(basis,v-Vector3.UP*.084),Color(hue/16.,r.randf(),.0,1.),size])

# An approximate light-space height field, built per loaded plot, not a
# camera-space circle. R is the ground, G the solid horizon above it. Both
# take part in the water reflections, grazing sunlight and canopy light.
static func stamp(t:PackedFloat32Array,p:Vector3,r:float,y:float):
    var x:=(p.x+48.)*.5;var z:=(p.z+48.)*.5
    var wide:=r*.5
    var inv:=1./maxf(.013,wide*wide)
    for j in range(maxi(1,ceili(z-wide)),mini(48,floori(z+wide)+1)):
        for i in range(maxi(1,ceili(x-wide)),mini(48,floori(x+wide)+1)):
            var d:=((x-i)*(x-i)+(z-j)*(z-j))*inv
            if d>=1.:continue
            var k:=4*(j*49+i)+1
            t[k]=maxf(t[k],p.y+y*(1.-d*.238))

static func plate(a:Dictionary) -> Image:
    var height:=PackedFloat32Array();height.resize(9604)
    for i in range(2401):
        # BA carries the ground pigment to every grass and shrub instance,
        # including clumps in a neighbouring lot. Floats avoid a seam at zero.
        height[i*4]=a.field.v[i].y;height[i*4+1]=height[i*4]
        height[i*4+2]=a.field.hue[i].x;height[i*4+3]=a.field.hue[i].y
    for tree in a.grove:
        if tree[0] in ["bramble","rock0","rock1"]:continue
        var tr:Transform3D=tree[1]
        var narrow:bool=tree[0] in ["aspen","pine0","pine1","cypress","watchfir"]
        var peak:=12.95 if tree[0]=="watchfir" else 10.91 if narrow or tree[0]=="elder" else 8.163
        var span:=4.966 if tree[0]=="elder" else 2.122 if narrow else 3.376
        stamp(height,tr.origin,span*tree[3],peak*tr.basis.y.y)
    for key:String in a.parts:
        var size:=Vector2.ZERO
        if key.begins_with("hip"):size=Vector2(4.726,3.492)
        elif key=="donjon":size=Vector2(3.424,15.07)
        elif key=="court":size=Vector2(4.794,9.1)
        elif key in ["rampart","apse","arcade"]:size=Vector2(2.137,7.019)
        elif key in STONE:size=Vector2(.95,1.02)
        elif key=="rick":size=Vector2(1.57,3.18)
        else:continue
        for tr:Transform3D in a.parts[key]:stamp(height,tr.origin,size.x*tr.basis.x.length(),size.y*tr.basis.y.length())
    var im:=Image.create_from_data(49,49,false,Image.FORMAT_RGBAF,height.to_byte_array())
    im.convert(Image.FORMAT_RGBAH)
    return im
