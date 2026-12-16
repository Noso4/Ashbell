extends "res://code/land.gd"
## Stream a moving, bounded window. Only the 3 x 3 inner neighbourhood has
## active inhabitants and interactables. The 7 x 7 horizon contains real
## terrain and structures, not a sky plate. Every object is in local metres.
const Chart=preload("res://code/strata.gd")
const Joiner=preload("res://code/architect.gd")
const RING:=3
const Beacon=preload("res://code/beacons.gd")
const Copse=preload("res://code/copse.gd")
const Rock=preload("res://code/escarpment.gd")
const Cascade=preload("res://code/cataract.gd")
const Fronts=preload("res://code/fronts.gd")
const FOREST:=["oak0","oak1","pine0","pine1","ash0","ash1","bramble","rock0","rock1","aspen","plum","willow","cypress","elder","watchfir"]
const BOLE:=[.562,.562,.335,.335,.562,.562,.0,.0,.0,.284,.415,.492,.487,.606,.439]
# (x,z,radius,top) of the exposed stones in carving.hedges, in the
# unscaled and unrotated model. Small buried chips share a bigger support.
const BOULDERS:=[
    [Vector4(.0,.0,.8162,.95)],
    [Vector4(.0,.0,.6357,.95), Vector4(.7678,.0629,.2969,.4653), Vector4(-.3459,-.4296,.3901,.5235), Vector4(-.1905,.4803,.2858,.3889)]]
const FLOWERS:=["grass0","grass1","grass2","grass3","bloom0","bloom1","bloom2","bloom3","bloom4","wheat","bulrush","pondleaf","frond","clary","roseherb","lace"]
var chart
var origin:=Vector2i.ZERO
var chunks:Dictionary={}
var pending:Array[Vector2i]=[]
var planting:Array[Vector2i]=[]
var hall:Dictionary={}
var terrain_idx:=PackedInt32Array()
var dist_idx:=PackedInt32Array()
var erected:=0
var erased:=0
var plateau:Image
var homes:=[]
var bright_sky:=false
var ebon_sky:=false

func create(book,word:String):
    chart=Chart.new(word)
    frontier=true
    is_locked=false
    livery=book.livery
    frames=book.frames
    data={"zones":[{"id":0,"decks":[]},{"id":1,"rooms":[]}],"lights":[],"stock":[],"people":[],"foes":[],"pins":[]}
    for i in range(2):
        var stage:=Node3D.new()
        add_child(stage);levels.append(stage)
        _buckets.append({});_emitters.append([]);lamps.append([])
    _lens()
    var belt:=Vector3(chart.noise(0,0,6875),float((chart.key>>16)&3),chart.noise(0,0,37813))
    atmosphere.set_shader_parameter("march",belt)
    plateau=Image.create_empty(241,241,false,Image.FORMAT_RGBAH)
    floor_plate=ImageTexture.create_from_image(plateau)
    # Share mesh buffers, never the materials or lighting state of Veyra.
    for key in book.carvings:
        var src:Dictionary=book.carvings[key]
        carvings[key]={"mesh":src.mesh,"kind":src.kind,"reach":src.reach,"material":material(src.kind)}
    tuft=rye();stems=rye(9);tips=rye(5)
    for j in range(48):
        for i in range(48):
            var k:=j*49+i
            terrain_idx.append_array(PackedInt32Array([k,k+1,k+50,k,k+50,k+49]))
    dist_idx=_border_indices(48)
    var pond:=MeshInstance3D.new()
    pond.mesh=_make_mesh(PackedVector3Array([Vector3(-576,0,-576),Vector3(576,0,-576),Vector3(576,0,576),Vector3(-576,0,576)]),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]))
    pond.material_override=material(3)
    levels[0].add_child(pond)
    add_details()
    for key in FOREST:
        var grove:={"pos":PackedVector3Array(),"bases":[],"data":PackedColorArray(),"radius":PackedFloat32Array(),"lod":[]}
        thickets[key]=grove
        for suffix in ["","_mid","_far"]:
            if not carvings.has(key+suffix):break
            grove.lod.append(_cluster(key+suffix,1280,true))
    for key in FLOWERS:
        beds[key]={"cells":{},"reach":carvings[key].reach,"lod":[_cluster(key,3810,false),_cluster(key+"_small",3810,false)]}
    set_zone(0)

func _base_ground(p:Vector2) -> float:
    if zone!=0:return Joiner.Crypt.step_at(hall,p)
    var off:=Chart.offset(p)
    var chunk:Dictionary=chunks.get(origin+off,{})
    return Chart.sample(chunk.field,p-Vector2(off)*96.) if chunk else -1.5

func tone_at(p:Vector2) -> Color:
    if zone!=0:return Color(.38,.51,0.)
    var off:=Chart.offset(p)
    var chunk:Dictionary=chunks.get(origin+off,{})
    if not chunk:return Color(.0,.57,0.)
    var tone:=Chart.tone(chunk.field,p-Vector2(off)*96.)
    return Color(tone.x,tone.y,0.)

func surface_at(p:Vector2) -> String:
    if zone!=0:return "step" if hall.links else "floor"
    if ground(p)<.21:return "water"
    if ground(p)>_base_ground(p)+.046:return "floor"
    return "step" if tone_at(p).r>.52 else "earth"

# The upper stream is well above sea level. Its sound follows the same
# channel, not the floor of the valley or the centre of a rendering cell.
func torrent(p:Vector2) -> float:
    var off:=Chart.offset(p)
    var lot:Dictionary=chunks.get(origin+off,{})
    if not lot:return .0
    var roar:=.0
    for cut in lot.field.shapes:
        if cut.f.kind!=chart.relief.FALL:continue
        var q:Vector2=p-Vector2(off)*96.+cut.shift-cut.f.p
        var depth:float=q.dot(cut.f.dir)
        var distance:=Vector2(q.dot(cut.f.side),depth-5.).length()
        var stream:=1.-smoothstep(4.,17.,absf(q.dot(cut.f.side))) if depth> -21. and depth<.0 else .0
        roar=maxf(roar,maxf(.53*stream,1.-smoothstep(7.,48.,distance)))
    return roar

func water_edge(p:Vector2) -> float:
    if ground(p)<.47:return .0
    for k in range(4):
        if ground(p+Vector2(Chart.CARDINAL[k])*6.)<.14:return 5.6
    return 22.

func _terrain(t:Dictionary,order:PackedInt32Array) -> ArrayMesh:
    var arrays:=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=t.v
    # Geometric lighting uses the centre of the neighbouring slopes. The
    # contact triangle itself is NOT changed; a sunny half of one quad
    # should not be a white shard in the middle of a whole cliff of shale.
    if not t.has("n"):
        var normals:=PackedVector3Array();normals.resize(t.v.size())
        var v:PackedVector3Array=t.v
        for j in range(49):
            for i in range(49):
                var k:=i+j*49
                var west:=v[k-1].y if i else v[k].y
                var north:=v[k-49].y if j else v[k].y
                var east:=v[k+1].y if i<48 else v[k].y
                var south:=v[k+49].y if j<48 else v[k].y
                normals[k]=Vector3(west-east,4.,north-south).normalized()
        t.n=normals
    arrays[Mesh.ARRAY_NORMAL]=t.n
    arrays[Mesh.ARRAY_TEX_UV]=t.ink
    arrays[Mesh.ARRAY_TEX_UV2]=t.hue
    if not t.paving.is_empty():arrays[Mesh.ARRAY_COLOR]=t.paving
    arrays[Mesh.ARRAY_INDEX]=order
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    return mesh

func _root(lot:Dictionary):
    var parent:=Node3D.new()
    levels[lot.area].add_child(parent)
    lot.root=parent
    if lot.has("fittings"):Joiner.Quays.rig(self,lot,parent)
    lot.rotors=[]
    for key:String in lot.parts:
        var parts:Array=lot.parts[key]
        var shape_data:Dictionary=carvings[key]
        var patch:=MultiMesh.new()
        patch.transform_format=MultiMesh.TRANSFORM_3D
        patch.mesh=shape_data.mesh
        patch.instance_count=parts.size()
        for j in range(parts.size()):patch.set_instance_transform(j,parts[j])
        var obj:=MultiMeshInstance3D.new()
        obj.multimesh=patch;obj.material_override=material(shape_data.kind,0,Vector4.ZERO,lot.area!=0)
        obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if key=="woodsmoke":obj.extra_cull_margin=8.
        if not lot.area:obj.visibility_range_end=shape_data.reach+13.
        parent.add_child(obj)
    for p:Vector3 in lot.spins:
        var blades_node:=Node3D.new()
        parent.add_child(blades_node)
        blades_node.position=p
        lot.rotors.append(blades_node)
        # Four stocks pass through a common iron collar. Scale the
        # whole assembly on low towers; no sail can cut the ground.
        var size:=clampf((p.y-lot.site.h-.436)/6.22,.43,1.)
        for j in range(5):
            var obj:=MeshInstance3D.new()
            var hub:Dictionary=carvings["millwing" if j<4 else "windshaft"]
            obj.mesh=hub.mesh;obj.material_override=hub.material
            obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            obj.rotation.z=j*PI*.5
            obj.scale=Vector3(size,size,size if j<4 else 1.247)
            obj.visibility_range_end=222.
            blades_node.add_child(obj)
    lot.parts.clear()

func _edge(d:Vector2i) -> int:return maxi(absi(d.x),absi(d.y))
func _square(c:Vector2i,waiting:=false):
    var site:Dictionary=chart.site(c)
    var t:Dictionary=chart.terrain(site)
    var joiner:=Joiner.new(chart,site)
    var lot:=joiner.build()
    var f:Dictionary=chart.relief.get_form(chart,c)
    lot.field=t;lot.pin=chart.guide(site)
    if f and f.kind==chart.relief.TOR:Beacon.summit(joiner,f,t)
    lot.grove=[];lot.beds=[]
    _spurs(lot,t)
    _absence(lot)
    _woods(lot)
    lot.plate=Rock.plate(lot)
    _root(lot)
    if f and f.kind==chart.relief.FALL:Cascade.new().span(self,lot,f)
    lot.sod=null
    lot.root.position=Vector3((c.x-origin.x)*96.,.0,(c.y-origin.y)*96.)
    var ground_node:=MeshInstance3D.new()
    lot.root.add_child(ground_node)
    ground_node.material_override=material(24)
    ground_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    lot.soil=ground_node
    lot.nearby=_terrain(t,terrain_idx)
    lot.horizon=lot.nearby if t.shapes else _terrain(t,dist_idx)
    if waiting:
        lot.root.hide()
        _sharpen(lot,_edge(c-destination))
        far_bank[c]=lot
    else:
        _sharpen(lot,_edge(c-origin))
        chunks[c]=lot
    erected+=1

func _sharpen(lot:Dictionary,edge:int):
    lot.soil.mesh=lot.nearby if edge<=1 else lot.horizon
    if edge<=1 and (lot.sod==null or lot.progress<6):_meadow(lot)
    elif edge>2 and lot.sod!=null:
        lot.sod.queue_free();lot.sod=null;lot.progress=0;lot.beds.clear();lot.bunches.clear()

# Keep real paths to every lintel and enough dry space behind a corner
# stair. Paint alone cannot reserve a viaduct's end posts or the apron of
# a non-central court. Leave space for a body to turn around the entrance.
func _reserved(lot:Dictionary,p:Vector2,r:float) -> bool:
    if lot.has('port') and not Joiner.Quays.clear(lot.port,p,r):return true
    for row in lot.get("plots",[]):
        if p.distance_squared_to(row.p)<pow(r+5.237*row.size,2.):return true
    if lot.get("fair",0):
        var d:Vector2=p-lot.site.p
        var ahead:Vector2=chart.ward.direction(lot.site)
        if absf(d.cross(ahead))<11.3+r and absf(d.dot(ahead)-28.66)<10.1+r:return true
    for e in lot.items:
        if e.k=='guild' and p.distance_squared_to(Vector2(e.spot.x,e.spot.z))<pow(r+1.568,2.):return true
        if e.k!="entry":continue
        if p.distance_squared_to(e.landing)<r*r:return true
    if Cascade.wet(lot.field,p,r):return true
    if lot.get("pin",{}).get("feature",0)==chart.relief.TOR and p.distance_to(lot.pin.p)<4.64+r:return true
    for stone:Vector4 in lot.ledges:
        if absf(p.x-stone.x)>stone.z+r:continue
        if p.distance_squared_to(Vector2(stone.x,stone.y))<pow(stone.z+r,2.):return true
    for shelf in lot.site.coves:
        if p.distance_squared_to(shelf.p)<(r+3.54)*(r+3.54):return true
    for shaft in lot.site.shafts:
        if p.distance_squared_to(shaft.p)<(r+3.13)*(r+3.13):return true
    return false

# Rock shelves in the high country. Four separate attempts per summit;
# none permitted on a trail, in a town, in a harbour or on the tile join.
func _spurs(lot:Dictionary,t:Dictionary):
    var site:Dictionary=lot.site
    lot.ledges=PackedVector4Array()
    for cut in t.shapes:
        if cut.f.kind==chart.relief.TOR:Beacon.turns(self,lot,cut)
        elif cut.f.cell==site.cell:Beacon.drowned(self,lot,cut.f)
    Rock.ribs(self,lot)
    if site.kind>=0 or site.hold or site.cell==Vector2i.UP:return
    var r:RandomNumberGenerator=chart.random(site.cell,1454)
    var key:String=["scree","mesa","serac","scree","mesa","scree","scree","mesa","serac","scree"][site.bio]
    for x in [-1,1]:
        for z in [-1,1]:
            if r.randi()%7> (4 if site.bio in [2,4,5,8,9] else 2):continue
            var best:=15. if site.bio in [2,4,5] else 21.
            var point:=Vector2.ZERO
            for pick in range(4):
                var p:=Vector2(x*r.randf_range(24.,39.5),z*r.randf_range(26.,39.5))
                var gap:Vector2=abs(p-site.p)
                if maxf(gap.x,gap.y)<site.pad+7.5 or _on_track(t,p,8.):continue
                var h:=Chart.sample(t,p)
                if h<=best:continue
                best=h;point=p
            if point==Vector2.ZERO:continue
            var bulk:=r.randf_range(.51,1.13)
            if _reserved(lot,point,1.78+4.52*bulk):continue
            var h:=r.randf_range(.32,.82)
            var tr:=Transform3D(Basis(Vector3.UP,r.randf_range(.0,TAU)).scaled(Vector3(bulk,h,bulk)),Vector3(point.x,best-1.61,point.y))
            lot.parts.get_or_add(key,[]).append(tr)
            # Fit each stone lobe separately. One cylinder on the centre
            # both missed the outcrops and walled off the gaps between them.
            var sizes:=[1.58,1.72,1.74,3.1]
            for j in range(4):
                var delta:=tr.basis*Vector3(sin(j*TAU/3.),.0,cos(j*TAU/3.))*(2.63 if j<3 else .0)
                var ridge:=Vector4(point.x+delta.x,point.y+delta.z,sizes[j]*bulk*(1.031 if key=="serac" else .94),.0)
                lot.walls.append(ridge)
                lot.tops[ridge]=tr.origin.y+h*[8.12,13.7,6.74,17.82][j]

func _on_track(t:Dictionary,p:Vector2,d:float) -> bool:
    for k in range(8):
        if Chart.tone(t,p+Vector2.from_angle(k*PI*.25)*d).x>.11:return true
    return Chart.tone(t,p).x>.02

# Variation is attached to the roots, not the viewer. Neighbouring trunks
# cast a shared pool of broken shade in the actual terrain vertex colours.
func _dapple(field:Dictionary,p:Vector2,size:float):
    var cells:PackedVector2Array=field.ink
    var at:=p+Vector2(1.82,-.79)*size
    var x:=roundi((at.x+48.)*.5);var z:=roundi((at.y+48.)*.5)
    var radius:=2.71+2.39*size
    var end:=ceili(radius*.5)
    for j in range(maxi(1,z-end),mini(48,z+end+1)):
        for i in range(maxi(1,x-end),mini(48,x+end+1)):
            var u:=i*2.-48.-at.x
            var v:=j*2.-48.-at.y
            var k:=j*49+i
            var d:=(u*u+.32*u*v+v*v*1.27)/(radius*radius)
            if d>=1.:continue
            cells[k].y=minf(cells[k].y,.513+.391*d)

func _woods(lot:Dictionary):
    var site:Dictionary=lot.site
    var c:Vector2i=site.cell
    var field:Dictionary=lot.field
    var r:RandomNumberGenerator=chart.random(c,181)
    var b:int=site.bio
    Rock.hedges(self,lot)
    for row in lot.stands:
        var basis:=Basis(Vector3.UP,row[4]).scaled(Vector3.ONE*row[2])
        lot.grove.append([FOREST[row[0]],Transform3D(basis,row[1]),Color(row[3]/16.,.54,0.,1.),row[2]])
        _dapple(field,Vector2(row[1].x,row[1].z),row[2])
    if site.kind==0 or site.hold:
        for key in ["applepale","kale","pippins","rowanward","well","trestle","rick","torchpost"]:
            for tr:Transform3D in lot.parts.get(key,[]):
                var feet:=Vector2(tr.origin.x,tr.origin.z)
                _dapple(field,feet,.192 if key in ["pippins","torchpost","kale"] else .384)
    Copse.new().plant(self,lot)
    var drifts:=PackedVector2Array()
    for j in range(278):
        var p:=Vector2(r.randf_range(-47.64,47.64),r.randf_range(-47.64,47.64))
        var stone:=j>=229
        var shrub:=not stone
        # Cut inwards from both lines of the road. A hedge often consists
        # of several low, differently sized crowns from the same root.
        if shrub and j%4 and not drifts.is_empty():
            p=drifts[drifts.size()-1]+Vector2.from_angle(r.randf_range(0.,TAU))*r.randf_range(.42,1.94)
            if maxf(absf(p.x),absf(p.y))>47.64:continue
        var a:Vector2=p-site.p
        var dist:=maxf(absf(a.x),absf(a.y))
        if (site.kind>=0 or site.hold) and dist<site.pad+(.6 if shrub else 1.92):continue
        if site.kind==5 and a.y>11. and a.x> -18. and a.x<.42:continue
        if site.kind==7 and absf(a.y)<6.74 and absf(a.x)<32.:continue
        if c==Vector2i.UP and absf(p.x-chart.bridge_x())<4.87 and absf(p.y)<16.8:continue
        var cell:=roundi((p.y+48.)*.5)*49+roundi((p.x+48.)*.5)
        if field.paving[cell].a>.12:continue
        var edge:float=field.ink[cell].x
        if edge>(.282 if shrub else .062):continue
        var h:=Chart.sample(field,p)
        if h<(-.31 if stone else (.04 if shrub else .135)):continue
        if _reserved(lot,p,1.86 if shrub else 2.48):continue
        var risk:=Chart.incline(field,cell)
        if risk>(.86 if stone else 1.19):continue
        var soil:Vector3=field.eco[cell]
        var thicket:=smoothstep(.326,.657,soil.x)
        var bank:=1.-smoothstep(.084,1.82,h)
        var verge:=smoothstep(.001,.21,edge)
        var family:=r.randf()
        var size:=r.randf_range(.69,1.255)
        if stone and (_on_track(field,p,1.32) or _reserved(lot,p,size*1.79+.47)):continue
        if shrub:
            if family>.414+.49*thicket+.416*bank+.32*verge:continue
            if j%4==0 or drifts.is_empty():drifts.append(p)
        var id:int=7+r.randi()%2 if stone else 6
        var pigment:int=Chart.DYE[b]
        var angle:=r.randf_range(.0,TAU)
        var shape:=Vector3.ONE
        if stone:size*=r.randf_range(.278,1.174)
        elif shrub:
            size=r.randf_range(.043,.117)+.013*thicket
            shape=Vector3(1.37,.88,1.012)
        var tr:=Transform3D(Basis(Vector3.UP,angle).scaled(shape*size),Vector3(p.x,h-.073,p.y))
        lot.grove.append([FOREST[id],tr,Color(pigment/16.,r.randf(),0.,1.),size])
        if stone:
            for tip:Vector4 in BOULDERS[id-7]:
                var pt:=tr*Vector3(tip.x,tip.w,tip.y)
                var ridge:=Vector4(pt.x,pt.z,tip.z*size,.0)
                lot.walls.append(ridge);lot.tops[ridge]=pt.y

const FLORA:=[
    [0,1,12,12,13,15,6,0], [0,3,5,8,0,12,4,15], [0,1,0,13,7,13,1,6],
    [1,0,12,12,14,13,15,7], [0,3,0,4,12,3,5,14], [1,13,14,8,7,13,1,6],
    [0,1,5,6,13,15,7,4], [0,1,6,12,14,8,15,4], [0,1,15,6,12,13,14,7], [0,1,0,12,13,15,12,6]]

# Collect exclusions once, before the first strip. The bridge, a stone
# apron or the floor of a house must not sprout reeds from the riverbed.
func _absence(lot:Dictionary):
    var table:=PackedByteArray();table.resize(2401)
    for shape:Vector4 in lot.walls:
        var a:=shape.z+1.39
        var b:=(shape.w if shape.w>.0 else shape.z)+1.39
        for j in range(maxi(0,ceili((shape.y+48.-b)*.5)),mini(49,floori((shape.y+48.+b)*.5)+1)):
            for i in range(maxi(0,ceili((shape.x+48.-a)*.5)),mini(49,floori((shape.x+48.+a)*.5)+1)):
                table[j*49+i]=1
    for deck in lot.get("decks",[]):
        for i in range(2401):
            if absf(i%49*2.-48.-deck[0])<deck[2]+1.65 and absf(i/49*2.-48.-deck[1])<deck[3]+1.65:table[i]=1
    if lot.field.shapes:
        for i in range(2401):
            var p:Vector3=lot.field.v[i]
            if Cascade.wet(lot.field,Vector2(p.x,p.z),.846):table[i]=1
    lot.bare=table

func _sow_banks(lot:Dictionary,x:int,z:int,r:RandomNumberGenerator):
    var t:Dictionary=lot.field
    var b:int=lot.site.bio
    var village:bool=lot.site.kind>=0 or lot.site.hold>0
    # An umbel or a spike occurs in drifts, not a uniform lottery per stalk.
    for n in range(14):
        var root:=Vector2(x+r.randf_range(1.,15.),z+r.randf_range(1.,15.))
        var code:int=FLORA[b][r.randi()%8]
        var h:=Chart.sample(t,root)
        if h< -1.08:continue
        if h<.12:code=11 if h<-.31 or r.randf()<.22 else 10
        elif h<.81 and r.randf()<.71:code=10
        var amount:=r.randi_range(4,9)
        var scale:=r.randf_range(.47,.927)
        if code==10:scale*=1.214
        if b==2 and code!=10 and n>7:continue
        for i in range(amount):
            var p:=root+Vector2(r.randf_range(-1.8,1.8),r.randf_range(-1.08,1.08))
            if absf(p.x)>47.98 or absf(p.y)>47.98:continue
            var cell:=roundi((p.y+48.)*.5)*49+roundi((p.x+48.)*.5)
            var shade:Vector2=t.ink[cell]
            if (shade.x>.41 or (shade.x>.001 and Chart.wear(t,p)>.28)) or lot.bare[cell] or t.paving[cell].a>.11 or Chart.incline(t,cell)>.93:continue
            var gap:Vector2=abs(p-lot.site.p)
            var garden:bool=village and maxf(gap.x,gap.y)<lot.site.pad
            if garden and (shade.x>.301 or gap.x<3.4 or _reserved(lot,p,1.67)):continue
            var y:=Chart.sample(t,p)
            var flower:=code
            if code==11:
                if y>-.181:continue
                y=.016
            elif code==10:
                if y<-.342 or y>1.14:continue
            elif y<.023:continue
            elif lot.site.kind==9 and gap.x>9. and gap.x<27.:flower=9
            elif shade.y<.675 and b not in [2,4]:flower=12 if n%2 else 1
            elif shade.x>.08 and n%2:flower=13 if b!=7 else 14
            var size:=scale*r.randf_range(.746,1.118)*(.72 if garden else 1.)
            var basis:=Basis(Vector3.UP,r.randf_range(.0,TAU)).scaled(Vector3.ONE*size)
            lot.beds.append([FLOWERS[flower],Transform3D(basis,Vector3(p.x,y,p.y))])

func set_budget(reduced:bool):
    super.set_budget(reduced)
    # In a streamed world the rows belong to a lot, not the fixed sward
    # array. Retire whole strips once the last blade has tapered to zero.
    for lot in chunks.values():
        if not lot.sod:continue
        for node in lot.sod.get_children():node.visibility_range_end=36. if swift else 55.

func _meadow(lot:Dictionary,strip:=-1):
    if lot.sod==null:
        lot.sod=Node3D.new();lot.root.add_child(lot.sod);lot.progress=0;lot.bunches=[]
    var root:Node3D=lot.sod
    var bio:int=lot.site.bio
    var field:Dictionary=lot.field
    var rate:float=[1.,.935,.531,1.125,.828,1.,1.148,1.033,.961,1.027][bio]
    var crop:int=[1,0,2,1,3,2,0,0,1,2][bio]
    # Six strips load ahead of the walker. The roots keep their seed across
    # a slide, even if the budget switches between coarse and fine ink.
    for j in range(6):
        if (strip>=0 and j!=strip) or j<lot.progress:continue
        var r:RandomNumberGenerator=chart.random(lot.site.cell,833+j)
        for i in range(6):
            var x0:=i*16-48;var z0:=j*16-48
            _sow_banks(lot,x0,z0,r)
            # Stratified pockets on the meadow, rather than a sparse lottery
            # which can leave two metres of bare earth beside fat clumps.
            var across:=roundi(22.*sqrt(rate))
            var count:=across*across
            var patch:=MultiMesh.new()
            patch.transform_format=MultiMesh.TRANSFORM_3D;patch.use_custom_data=true
            patch.mesh=stems;patch.instance_count=count
            var has_corn:=false
            var bottom:=INF;var top:=-INF
            var k:=0
            for line in range(count):
                var p:=Vector2(x0,z0)+Vector2(line%across+r.randf(),line/across+r.randf())*(16./across)
                var c:=roundi((p.y+48.)*.5)*49+roundi((p.x+48.)*.5)
                var grime:Vector2=field.ink[c]
                if lot.bare[c] or grime.x>.679:continue
                var wear:=Chart.wear(field,p)
                if wear>.496 or (wear>.294 and r.randf()<.51):continue
                var gap:Vector2=abs(p-lot.site.p)
                var garden:bool=(lot.site.kind>=0 or lot.site.hold>0) and maxf(gap.x,gap.y)<lot.site.pad
                if garden and (gap.x<2.38 or wear>.368):continue
                var y:=Chart.sample(field,p)
                if y<-.073:continue
                var ci:=clampi(c,49,2351)
                var di:=clampi(c%49,1,47)
                ci=ci/49*49+di
                var sx:float=(field.v[ci+1].y-field.v[ci-1].y)*.25
                var sz:float=(field.v[ci+49].y-field.v[ci-49].y)*.25
                if sx*sx+sz*sz>.619:continue
                var wet:Vector3=field.eco[c]
                var ripe:=smoothstep(.27,.683,wet.y)
                var verge:=smoothstep(.001,.182,grime.x)
                var variant:=crop
                if grime.y<.681:variant=1
                elif ripe>.718 and bio in [6,1]:variant=3
                elif y<.49:variant=5
                var width:=r.randf_range(1.014,1.621)
                var height:=r.randf_range(.322,.657)*(.65+.593*ripe+.189*verge)
                var trim:=smoothstep(.042,.477,wear)
                height*=1.-.734*trim
                width*=1.-.427*trim
                if garden:height*=.68
                if bio==2 or y>38.:height*=.61
                if y>48.+wet.y*9.:continue
                var grain:float=field.paving[c].a
                if grain>.21:
                    has_corn=true
                    variant=7 if grain>.719 else 6
                    height=(.26 if grain<.47 else .69+grain*.54)*r.randf_range(.861,1.115)
                    width*=1.126
                    if grain>.459 and r.randf()<.363:
                        var b:=Basis(Vector3.UP,r.randf_range(.0,TAU)).scaled(Vector3.ONE*height)
                        lot.beds.append(["wheat",Transform3D(b,Vector3(p.x,y+.017,p.y))])
                var basis:=Basis(Vector3.UP,r.randf_range(.0,TAU)).scaled(Vector3(width,height,width))
                bottom=minf(bottom,y);top=maxf(top,y)
                patch.set_instance_transform(k,Transform3D(basis,Vector3(p.x,y-.049,p.y)))
                patch.set_instance_custom_data(k,Color((variant*8.+r.randi()%8)/64.,grime.y,sx+.5,sz+.5));k+=1
            if k==0:continue
            patch.visible_instance_count=k
            var obj:=MultiMeshInstance3D.new();obj.multimesh=patch
            obj.material_override=material(22);obj.visibility_range_end=36. if swift else 55.
            obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            # Unused instances have identity transforms. Don't let them
            # extend a patch's cull box all the way back to the origin.
            obj.custom_aabb=AABB(Vector3(x0-1.89,bottom-1.531,z0-1.89),Vector3(19.78,top-bottom+4.71,19.78))
            lot.bunches.append([Vector2(x0+8,z0+8),patch,has_corn,k])
            root.add_child(obj)
    if strip<0:lot.progress=6

func _ink_frame():
    # Wrap *only* high-frequency pigment, never terrain or simulation.
    realm=Vector3(posmod(origin.x+256,512)-256, posmod(origin.y+256,512)-256,1.)
    realm.x*=96.;realm.y*=96.

    for key in surface:
        if key<INNER and key not in [14,15]:surface[key].set_shader_parameter("domain",realm)
    _page_dirty=true;last_lens=-1.;_last_camera=Vector3.ONE*999.

func _survey():
    for a in thickets.values():
        a.pos.clear();a.bases.clear();a.data.clear();a.radius.clear()
    for a in beds.values():a.cells.clear()
    angles.clear()
    _buckets[0].clear();_emitters[0].clear();data.zones[0].decks.clear()
    patches.clear();homes.clear();rotors.clear();lintels[0].clear()
    for c:Vector2i in chunks:
        var d:=c-origin
        var lot:Dictionary=chunks[c]
        var p:Vector2=Chart.vector(c,origin)
        var v:=Vector3(p.x,.0,p.y)
        lot.root.position=v
        if _edge(d)>2:continue
        var shift:=Vector4(p.x,p.y,0.,0.)
        for obs:Vector4 in lot.walls:_collide(_buckets[0],obs+shift)
        for obs:Vector4 in lot.axes:angles[obs+shift]=lot.axes[obs]
        for obs:Vector4 in lot.tops:lintels[0][obs+shift]=lot.tops[obs]
        for lamp:Vector4 in lot.lamps:_emitters[0].append(lamp+Vector4(p.x,.0,p.y,.0))
        for row in lot.get("decks",[]):data.zones[0].decks.append([row[0]+p.x,row[1]+p.y,row[2],row[3],row[4],row[5]])
        for blade:Node3D in lot.rotors:rotors.append(blade)
        plateau.blit_rect(lot.plate,Rect2i(0,0,49,49),(d+Vector2i(2,2))*48)
        for row in lot.grove:
            var grove:Dictionary=thickets[row[0]]
            var tr:Transform3D=row[1];tr.origin+=v
            grove.pos.push_back(tr.origin);grove.bases.append(tr)
            grove.data.push_back(row[2]);grove.radius.push_back(row[3])
        if _edge(d)>1:continue
        homes.append(lot)
        for row in lot.bunches:patches.append([p+row[0],row[1],-1,row[2],row[3]])
        for row in lot.beds:
            var cells:Dictionary=beds[row[0]].cells
            var tr:Transform3D=row[1];tr.origin+=v
            var key:=Vector2i(floori(tr.origin.x/BED),floori(tr.origin.z/BED))
            if not cells.has(key):cells[key]=[]
            cells[key].append(tr)
    floor_plate.update(plateau)
    _ink_frame()

# Another shore may be kilometres away. Assemble its normal terrain in
# the background, one hidden lot at a time. Never move a live actor,
# borrow the active collision indices or switch the camera to do this.
var destination:=Vector2i.ZERO
var far_bank:Dictionary={}
func forget_bank():
    for lot in far_bank.values():lot.root.queue_free();erased+=1
    far_bank.clear()

func soundings(c:Vector2i) -> bool:
    if c==origin:return true
    if c!=destination:
        forget_bank();destination=c
    var n:=far_bank.size()
    if n<25:_square(c+Vector2i(n%5-2,n/5-2),true)
    return far_bank.size()==25

# Spread the initial 25 playable lots over five frames. centre() reuses
# them, assembles the collision map and queues the horizon as in a slide.
func first_row(at:Vector2i,index:int):
    origin=at
    for x in range(-2,3):_square(origin+Vector2i(x,index-2))

# Hysteresis at ±52 avoids rebuilding a grazing boundary. One leading
# strip of distant lots is prefetched over the following frames. All
# playable ground is resident before this method returns, even on a jump.
func centre(c:Vector2i,immediate:=false):
    if c==destination and far_bank:
        for key in far_bank:
            if not chunks.has(key):
                chunks[key]=far_bank[key];far_bank[key].root.show()
            else:far_bank[key].root.queue_free();erased+=1
        far_bank.clear()
    else:forget_bank()
    origin=c;pending.clear();planting.clear()
    for old:Vector2i in chunks.keys():
        var distance:=_edge(old-c)
        if distance>RING:
            chunks[old].root.queue_free();chunks.erase(old);erased+=1
        else:_sharpen(chunks[old],distance)
    for j in range(-RING,RING+1):
        for i in range(-RING,RING+1):
            var d:=Vector2i(i,j)
            if chunks.has(c+d):continue
            if immediate or _edge(d)<RING:_square(c+d)
            else:pending.append(c+d)
    for cell:Vector2i in chunks:
        if _edge(cell-origin)==2 and (chunks[cell].sod==null or chunks[cell].progress<6):planting.append(cell)
    _survey();set_zone(0)
    fauna.habitat(self)

func look_ahead():
    if zone!=0:return
    if pending:_square(pending.pop_back())
    elif planting:
        var lot:Dictionary=chunks[planting.back()]
        var slice_no:int=lot.get("progress",0)
        _meadow(lot,slice_no)
        lot.progress=slice_no+1
        if slice_no>=5:planting.pop_back()

func interior(c:Vector2i,flat:="",select:=true):
    assert(hall.is_empty())
    levels[1].transform=Transform3D.IDENTITY
    var lease:Dictionary={}
    if flat:
        for e in chunks[c].items:
            if e.k=="entry" and e.get("room","")==flat:lease=e;break
    hall=Joiner.new(chart,chart.site(c),true,lease).build()
    _root(hall)
    _buckets[1].clear()
    for obs:Vector4 in hall.walls:_collide(_buckets[1],obs)
    lintels[1]=hall.tops.duplicate()
    _emitters[1]=hall.lamps.duplicate()
    data.zones[1].rooms=hall.rooms
    if select:set_zone(1)
    _ink_frame()

func clear_hall():
    if not hall:return
    forget_bank()
    hall.root.hide();hall.root.queue_free();hall={}
    _buckets[1].clear();_emitters[1].clear();lintels[1].clear()
    levels[1].transform=Transform3D.IDENTITY
    if zone:set_zone(0)
    _ink_frame()

func world_beat(clock:float):
    # No hidden campaign landmarks or cursed circles in an unrelated world.
    curse=.0
    var view:=camera.global_position
    var parallax:=Backdrop.parallax(origin,view)
    range_eye=Vector3(parallax.x,parallax.y,view.y)
    atmosphere.set_shader_parameter("parallax",parallax)
    atmosphere.set_shader_parameter("range_eye",range_eye)
    weather=Vector4.ZERO if zone and not joint else Fronts.sample(chart,origin,Vector2(view.x,view.z),clock,time_of_day)
    dust_mat.set_shader_parameter("weather",weather)
    dust_mat.set_shader_parameter("elapsed",floorf(clock*16.)/16.)
    if (zone==0 or joint) and not bright_sky:
        for lot in homes:
            if lot.site.kind!=6:continue
            var gap:=Vector2(view.x,view.z)-Chart.vector(lot.site.cell,origin)-Vector2(lot.site.p)
            curse=maxf(curse,.71*(1.-smoothstep(12.,56.,gap.length())))
        if ebon_sky:curse=maxf(curse,.51)
    super.world_beat(clock)
