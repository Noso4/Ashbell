extends RefCounted
## Build falling water *in* a particular channel, from its actual collision
## triangles. The bed, lip, plunge, fan and spray share one arc-length UV.
const Chart=preload("res://code/strata.gd")
const Land=preload("res://code/highlands.gd")
var verts:=PackedVector3Array()
var ink:=PackedVector2Array()
var wash:=PackedVector2Array()

static func channel(f:Dictionary,x:float,z:float) -> Vector2:
    return Land.axis(f,x+Land.runnel(f,z),z)

# Leave the rock shoulders available to ferns and pines, but not the
# stream itself. This exclusion is shared by trees, scree and the sward.
static func wet(t:Dictionary,p:Vector2,margin:=.0) -> bool:
    for cut:Dictionary in t.shapes:
        var f:Dictionary=cut.f
        if f.kind!=Land.FALL:continue
        var q:Vector2=p+cut.shift-f.p
        var z:=q.dot(f.dir)
        if z>13.+margin or z< -24.-margin:continue
        if absf(q.dot(f.side)-Land.runnel(f,z))<f.width*.56+margin:return true
    return false

func corner(p:Vector3,x:float,y:float,tag:Vector2):
    verts.push_back(p);ink.push_back(Vector2(x,y));wash.push_back(tag)

func stream(t:Dictionary,f:Dictionary,r:RandomNumberGenerator):
    var width:float=f.width*.497
    var old:=PackedVector3Array()
    var arc:=.0
    var h:=Chart.sample(t,channel(f,.0,-1.83))+.256
    var strip:=10
    # A 2 m grid cannot describe the separate overhanging jets. Leave
    # the lip tangentially and land in the scour below, not on a decal.
    var source:=r.randf_range(15.,23.4)
    var fork:=r.randf_range(-.56,.56)
    for j in range(43):
        var fall:=maxf(.0,(float(j)-24.)/18.)
        var z:=lerpf(-source,-1.83,minf(1.,float(j)/24.))+fall*9.86
        var edge:=width*(.69+.268*sin(z*.41+f.phase)+.133*cos(z*1.71))
        edge=lerpf(edge,width*(.79+fall*.421),smoothstep(-8.,-.63,z))
        edge*=smoothstep(.0,6.,j)
        var row:=PackedVector3Array()
        for i in range(strip+1):
            var u:=float(i)*.2-1.
            var x:=u*edge
            var forward:=z+(.62*sin(5.7*u+f.phase)+.93*sin(9.*u))*fall
            var p:=channel(f,x,forward)
            var y:=Chart.sample(t,p)+.144+.21*(1.-u*u)
            if j==0:y-=.32
            if j>=24:
                var drop:=lerpf(h,-.77,fall*fall)
                y=lerpf(y,drop+.086*sin(12.*u),smoothstep(.0,.158,fall))
            row.push_back(Vector3(p.x,y,p.y))
        if old:
            var next:=arc+row[5].distance_to(old[5])
            var tag:=Vector2(fork,fall)
            for i in range(strip):
                var a:=i*.2-1.;var b:=a+.2
                corner(old[i],a,arc,tag);corner(old[i+1],b,arc,tag)
                corner(row[i+1],b,next,tag);corner(row[i],a,next,tag)
            arc=next
        old=row
    var point:=channel(f,.0,8.03)
    # Broken white water follows a downstream fan; each stroke has its
    # own height. No transparent sorting or two coplanar water surfaces.
    for i in range(54):
        var k:=r.randf()
        var p:Vector2=point+f.side*r.randf_range(-width*1.42,width*1.42)*(1.+k)+f.dir*(k*7.6-1.6)
        var dir:Vector2=f.side.rotated(r.randf_range(-.42,.42))
        var side:=dir*r.randf_range(.36,1.689)
        var reach:=dir.orthogonal()*r.randf_range(.202,.769)
        for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
            var at:Vector2=p+side*v.x+reach*v.y
            corner(Vector3(at.x,.037+.0013*i,at.y),v.x,v.y,Vector2(k,2.))
    # Near spray: crossed, torn, rising veils. A camera can walk through
    # the impact plume and look up the back of the falling stream.
    for j in range(68):
        var side:=Vector2.from_angle(r.randf()*TAU)
        var p:Vector2=point+side*r.randf_range(.21,1.38)*width
        var height:=r.randf_range(.36,3.66)
        var tag:=Vector2(r.randf(),3.)
        for v in [Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(-1,1)]:
            var at:Vector2=p+side*(v.x+.49*v.y)*(.64+.52*height)
            corner(Vector3(at.x,v.y*height-.23,at.y),v.x,v.y,tag)

func span(w,lot:Dictionary,form:Dictionary):
    stream(lot.field,form,w.chart.random(form.cell,8691))
    var m:=MeshInstance3D.new()
    m.mesh=w._make_mesh(verts,ink,wash)
    m.material_override=w.material(26)
    m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    lot.root.add_child(m)
    lot.stream=m
