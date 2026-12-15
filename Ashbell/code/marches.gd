extends "res://code/land.gd"
## Stream a moving, bounded window. Only the 3 x 3 inner neighbourhood has
## active inhabitants and interactables. The 7 x 7 horizon contains real
## terrain and structures, not a sky plate. Every object is in local metres.
const Chart=preload("res://code/strata.gd")
const Joiner=preload("res://code/architect.gd")
const RING:=3
const Fronts=preload("res://code/fronts.gd")
const FOREST:=["oak0","oak1","pine0","pine1","ash0","ash1","bramble","rock0","rock1","aspen","plum","willow","cypress"]
const BOLE:=[.562,.562,.335,.335,.562,.562,.0,.0,.0,.284,.415,.492,.487]
# (x,z,radius,top) of the exposed stones in carving.hedges, in the
# unscaled and unrotated model. Small buried chips share a bigger support.
const BOULDERS:=[
    [Vector4(0.,0.,.646,.95), Vector4(-.381,-.81,.383,.524), Vector4(.091,-.612,.36,.646)],
    [Vector4(0.,0.,.549,.95), Vector4(-.76,-.229,.274,.44), Vector4(.098,-.952,.457,.63), Vector4(-.664,.238,.342,.556)]]
const FLOWERS:=["grass0","grass1","grass2","grass3","bloom0","bloom1","bloom2","bloom3","bloom4","wheat"]
const PIGMENTS:=[[0,1,2,3],[4,5,6,7],[1,2,6,7],[0,1,2,8],[3,4,6,7],[5,7,8,9],[2,6,8,11],[3,10,12,15],[1,6,9,13],[1,2,6,14]]
const WOODS:=[[0,1,10,12,2,3,9,10],[0,11,4,11,1,12],[2,3,2,3,9,12,4],[4,5,10,1,9,12,10],[4,5,4,12,9],[1,4,5,0,4,9,11],[10,9,9,0,1,10,12],[10,10,10,11,0,10,9],[11,11,9,5,4,10],[2,3,12,12,9,2,3,11]]
var chart
var origin:=Vector2i.ZERO
var chunks:Dictionary={}
var pending:Array[Vector2i]=[]
var planting:Array[Vector2i]=[]
var hall:Dictionary={}
var meadow_mesh:ArrayMesh
var terrain_idx:=PackedInt32Array()
var dist_idx:=PackedInt32Array()
var erected:=0
var erased:=0
var plateau:Image
var homes:=[]
var bright_sky:=false
var ebon_sky:=false

func create(book,word:String,old:=false):
    chart=Chart.new(word,old)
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
    plateau=Image.create_empty(241,241,false,Image.FORMAT_RH)
    floor_plate=ImageTexture.create_from_image(plateau)
    # Share mesh buffers, never the materials or lighting state of Veyra.
    for key in book.carvings:
        var src:Dictionary=book.carvings[key]
        carvings[key]={"mesh":src.mesh,"kind":src.kind,"reach":src.reach,"material":material(src.kind)}
    meadow_mesh=rye()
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
    if zone!=0:return .0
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
    return "step" if tone_at(p).r>.52 else "earth"

func water_edge(p:Vector2) -> float:
    if ground(p)<.47:return .0
    for k in range(4):
        if ground(p+Vector2(Chart.CARDINAL[k])*6.)<.14:return 5.6
    return 22.

func _terrain(t:Dictionary,order:PackedInt32Array) -> ArrayMesh:
    var arrays:=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=t.v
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
        if not lot.area:obj.visibility_range_end=shape_data.reach+13.
        parent.add_child(obj)
    for p:Vector3 in lot.spins:
        var blades_node:=Node3D.new()
        parent.add_child(blades_node)
        blades_node.position=p
        lot.rotors.append(blades_node)
        for j in range(4):
            var hub:=Node3D.new()
            blades_node.add_child(hub);hub.rotation.z=PI*.5*j
            for timber in [true,false]:
                var bar:=MeshInstance3D.new()
                var spec:Dictionary=carvings["ashlar24" if timber else "ashlar4"]
                bar.mesh=spec.mesh;bar.material_override=spec.material
                bar.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                bar.position=Vector3(.0,2.84,.0) if timber else Vector3(.467,3.55,-.04)
                bar.scale=Vector3(.22,5.91,.21) if timber else Vector3(.86,4.11,.116)
                hub.add_child(bar)
    lot.parts.clear()

func _edge(d:Vector2i) -> int:return maxi(absi(d.x),absi(d.y))
func _square(c:Vector2i):
    var site:Dictionary=chart.site(c)
    var lot:=Joiner.new(chart,site).build()
    var t:Dictionary=chart.terrain(site)
    lot.field=t
    var height:=PackedFloat32Array();height.resize(2401)
    for i in range(2401):height[i]=t.v[i].y
    var im:=Image.create_from_data(49,49,false,Image.FORMAT_RF,height.to_byte_array())
    im.convert(Image.FORMAT_RH);lot.plate=im
    _spurs(lot,t)
    _root(lot)
    lot.sod=null
    lot.root.position=Vector3((c.x-origin.x)*96.,.0,(c.y-origin.y)*96.)
    var ground_node:=MeshInstance3D.new()
    lot.root.add_child(ground_node)
    ground_node.material_override=material(24)
    ground_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    lot.soil=ground_node
    lot.nearby=_terrain(t,terrain_idx)
    lot.horizon=_terrain(t,dist_idx)
    lot.grove=[];lot.beds=[]
    _woods(lot)
    _sharpen(lot,_edge(c-origin))
    chunks[c]=lot
    erected+=1

func _sharpen(lot:Dictionary,edge:int):
    lot.soil.mesh=lot.nearby if edge<=1 else lot.horizon
    if edge<=1 and (lot.sod==null or lot.progress<6):_meadow(lot)
    elif edge>2 and lot.sod!=null:
        lot.sod.queue_free();lot.sod=null;lot.progress=0;lot.beds.clear()

# Keep real paths to every lintel and enough dry space behind a corner
# stair. Paint alone cannot reserve a viaduct's end posts or the apron of
# a non-central court. Leave space for a body to turn around the entrance.
func _reserved(lot:Dictionary,p:Vector2,r:float) -> bool:
    for e in lot.items:
        if e.k!="entry":continue
        if p.distance_squared_to(e.landing)<r*r:return true
    for shelf in lot.site.coves:
        if p.distance_squared_to(shelf.p)<(r+3.54)*(r+3.54):return true
    for shaft in lot.site.shafts:
        if p.distance_squared_to(shaft.p)<(r+3.13)*(r+3.13):return true
    return false

# Rock shelves in the high country. Four separate attempts per summit;
# none permitted on a trail, in a town, in a harbour or on the tile join.
func _spurs(lot:Dictionary,t:Dictionary):
    var site:Dictionary=lot.site
    if site.kind==5:return
    var r:RandomNumberGenerator=chart.random(site.cell,1454)
    var key:String=["scree","mesa","serac","scree","mesa","scree","scree","mesa","serac","scree"][site.bio]
    for x in [-1,1]:
        for z in [-1,1]:
            if r.randi()%7> (4 if site.bio in [2,4,5,8,9] else 2):continue
            var best:=10. if site.bio in [2,4,5] else 19.
            var point:=Vector2.ZERO
            for pick in range(4):
                var p:=Vector2(x*r.randf_range(24.,39.5),z*r.randf_range(26.,39.5))
                var gap:Vector2=abs(p-site.p)
                if maxf(gap.x,gap.y)<site.pad+7.5 or Chart.tone(t,p).x>.02:continue
                var h:=Chart.sample(t,p)
                if h<=best:continue
                best=h;point=p
            if point==Vector2.ZERO:continue
            var bulk:=r.randf_range(.71,1.42)
            if _reserved(lot,point,1.78+4.52*bulk):continue
            var h:=r.randf_range(.57,1.35)
            var tr:=Transform3D(Basis(Vector3.UP,r.randf_range(.0,TAU)).scaled(Vector3(bulk,h,bulk)),Vector3(point.x,best-1.61,point.y))
            lot.parts.get_or_add(key,[]).append(tr)
            # Fit each stone lobe separately. One cylinder on the centre
            # both missed the outcrops and walled off the gaps between them.
            var sizes:=[1.58,1.72,1.74,3.1]
            for j in range(4):
                var delta:=tr.basis*Vector3(sin(j*TAU/3.),.0,cos(j*TAU/3.))*(2.63 if j<3 else .0)
                var ridge:=Vector4(point.x+delta.x,point.y+delta.z,sizes[j]*bulk*(1.031 if key=="serac" else .94),.0)
                lot.walls.append(ridge)

func _woods(lot:Dictionary):
    var site:Dictionary=lot.site
    var r:RandomNumberGenerator=chart.random(site.cell,181)
    var b:int=site.bio
    var tries:int=[162,99,117,84,46,71,113,153,85,196][b]
    if not chart.heritage:tries=roundi(tries*r.randf_range(.69,1.38))
    for row in lot.get("stands",[]):
        var basis:=Basis(Vector3.UP,row[4]).scaled(Vector3.ONE*row[2])
        lot.grove.append([FOREST[row[0]],Transform3D(basis,row[1]),Color(row[3]/16.,.54,0.,1.),row[2]])
    for j in range(tries+68):
        var p:=Vector2(r.randf_range(-46.8,46.8),r.randf_range(-46.8,46.8))
        var a:=p-Vector2(site.p)
        if maxf(absf(a.x),absf(a.y))<site.pad+1.6 or Chart.tone(lot.field,p).x>.05:continue
        if site.cell==Vector2i.ZERO and absf(p.x)<10.7:continue
        if site.cell==Vector2i.UP and p.y>13. and absf(p.x-site.p.x*.63)<9.4:continue
        if site.kind==5 and a.y>12. and a.x> -16. and a.x< -1.:continue
        if site.kind==7 and absf(a.y)<6.74 and absf(a.x)<32.:continue
        if _reserved(lot,p,2.197):continue
        var h:=Chart.sample(lot.field,p)
        var stone:=j>=tries+37
        var shrub:=j>=tries and not stone
        if h<(.04 if not stone else -.62) or h>39.1 and not stone:continue
        if not shrub and not stone:
            var slope:=absf(Chart.sample(lot.field,p+Vector2.RIGHT)-h)+absf(Chart.sample(lot.field,p+Vector2.DOWN)-h)
            if slope>1.66:continue
        var id:int=(7+r.randi()%2) if stone else (6 if shrub else WOODS[b][r.randi()%WOODS[b].size()])
        var size:=r.randf_range(.721,1.51)
        if stone:size*=1.87
        elif shrub:size*=.125
        elif p.y<.0 and site.cell==Vector2i.ZERO:size*=.83
        var pigment:float=PIGMENTS[b][r.randi()%PIGMENTS[b].size()]
        if id==6 and r.randf()<.34:pigment=8.+r.randi()%2
        var angle:=r.randf_range(.0,TAU)
        var age:=fposmod(angle*.618,.9999)
        if not stone and not shrub:
            if age<.39:size*=.478+.761*age
            if id==10:
                size=minf(size,1.014)
                pigment=[8,10,12,10,3,15,8,10,12,2][b] if age<.54 else [2,8,11,2,11,1,11,15,13,6][b]
            if id==9:pigment=[11,13,13,2,2,15,2,10,13,14][b]
            if id==11:pigment=[1,11,13,2,2,15,11,10,6,6][b]
            if id==12:pigment=[1,1,14,3,3,15,11,12,13,1][b]
            if b==2 and id in [2,3] and age<.42:pigment=13
        var aspect:=Vector3.ONE if stone or shrub else Vector3(1.,1.029+.207*sin(p.x*.521),1.)
        var tr:=Transform3D(Basis(Vector3.UP,angle).scaled(aspect*size),Vector3(p.x,h-(.11 if stone or shrub else .24),p.y))
        var tone:=Color(pigment/16.,r.randf(),0.,1.)
        # Consume the same draws even if an outer lobe would fill a doorway.
        # Keep these out of the approach instead of planting a hollow stone.
        if stone and _reserved(lot,p,size*1.54+.464):continue
        lot.grove.append([FOREST[id],tr,tone,size])
        if not stone and not shrub:lot.walls.append(Vector4(p.x,p.y,BOLE[id]*size,.0))
        elif stone:
            for tip:Vector4 in BOULDERS[id-7]:
                var pt:=tr*Vector3(tip.x,tip.w,tip.y)
                var ridge:=Vector4(pt.x,pt.z,tip.z*size,.0)
                lot.walls.append(ridge);lot.tops[ridge]=pt.y

func _meadow(lot:Dictionary,strip:=-1):
    if lot.sod==null:
        lot.sod=Node3D.new()
        lot.root.add_child(lot.sod)
        lot.progress=0
    var root:Node3D=lot.sod
    var bio:int=lot.site.bio
    var field:Dictionary=lot.field
    var scale_factor:float=[1.,.86,.31,.93,.47,.74,1.16,.98,.67,.81][bio]
    # Sixteen-metre frustum bins; no grass impostors at any distance.
    for j in range(6):
        if (strip>=0 and j!=strip) or j<lot.progress:continue
        var r:RandomNumberGenerator=chart.random(lot.site.cell,833+j)
        for i in range(6):
            var sprouts:=[]
            var x0:=i*16-48;var z0:=j*16-48
            var count:=int(246*scale_factor)
            for k in range(count):
                var p:=Vector2(x0+r.randf()*16.,z0+r.randf()*16.)
                var grime:=Chart.tone(field,p)
                if grime.x>.28:continue
                var d:Vector2=p-lot.site.p
                if maxf(absf(d.x),absf(d.y))<lot.site.pad+.71:continue
                var y:=Chart.sample(field,p)
                if y<.071 or y>31.6:continue
                var a:=r.randf_range(.0,TAU)
                var pt:=Vector3(p.x,y,p.y)
                if k<48:
                    var n:int=[0,3,1,1,2,2,3,0,1,2][bio]
                    if r.randf()<(.54 if bio in [6,7] else .278):n=4+r.randi()%5
                    if lot.site.kind==9 and absf(d.x)>9.:n=9
                    var v:=r.randf_range(.19,.59) if n<9 else r.randf_range(.7,1.13)
                    lot.beds.append([FLOWERS[n],Transform3D(Basis(Vector3.UP,a).scaled(Vector3.ONE*v),pt)])
                else:
                    var sx:=Chart.sample(field,p+Vector2(.5,0))-Chart.sample(field,p-Vector2(.5,0))
                    var sz:=Chart.sample(field,p+Vector2(0,.5))-Chart.sample(field,p-Vector2(0,.5))
                    if absf(sx)+absf(sz)>1.28:continue
                    var width:=r.randf_range(.29,.917)
                    var h:=r.randf_range(.28,.582)
                    var variant:float=[1,3,2,5,4,4,3,4,5,2][bio]
                    pt.y-=.068
                    sprouts.append([Transform3D(Basis(Vector3.UP,a).scaled(Vector3(width,h,width)),pt),Color((variant*8.+r.randi()%8)/64.,grime.y,sx+.5,sz+.5)])
            if not sprouts:continue
            var patch:=MultiMesh.new()
            patch.transform_format=MultiMesh.TRANSFORM_3D;patch.use_custom_data=true
            patch.mesh=meadow_mesh;patch.instance_count=sprouts.size()
            for k in range(sprouts.size()):
                patch.set_instance_transform(k,sprouts[k][0]);patch.set_instance_custom_data(k,sprouts[k][1])
            var obj:=MultiMeshInstance3D.new();obj.multimesh=patch
            obj.material_override=material(22);obj.visibility_range_end=49.
            obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
    _buckets[0].clear();_emitters[0].clear();data.zones[0].decks.clear()
    homes.clear();rotors.clear();lintels[0].clear()
    for c:Vector2i in chunks:
        var d:=c-origin
        var lot:Dictionary=chunks[c]
        var p:Vector2=Chart.vector(c,origin)
        var v:=Vector3(p.x,.0,p.y)
        lot.root.position=v
        if _edge(d)>2:continue
        var shift:=Vector4(p.x,p.y,0.,0.)
        for obs:Vector4 in lot.walls:_collide(_buckets[0],obs+shift)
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
        for row in lot.beds:
            var cells:Dictionary=beds[row[0]].cells
            var tr:Transform3D=row[1];tr.origin+=v
            var key:=Vector2i(floori(tr.origin.x/BED),floori(tr.origin.z/BED))
            if not cells.has(key):cells[key]=[]
            cells[key].append(tr)
    floor_plate.update(plateau)
    _ink_frame()

# Spread the initial 25 playable lots over five frames. centre() reuses
# them, assembles the collision map and queues the horizon as in a slide.
func first_row(at:Vector2i,index:int):
    origin=at
    for x in range(-2,3):_square(origin+Vector2i(x,index-2))

# Hysteresis at ±52 avoids rebuilding a grazing boundary. One leading
# strip of distant lots is prefetched over the following frames. All
# playable ground is resident before this method returns, even on a jump.
func centre(c:Vector2i,immediate:=false):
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
    hall.root.hide();hall.root.queue_free();hall={}
    _buckets[1].clear();_emitters[1].clear();lintels[1].clear()
    levels[1].transform=Transform3D.IDENTITY
    if zone:set_zone(0)
    _ink_frame()

func world_beat(clock:float):
    # No hidden campaign landmarks or cursed circles in an unrelated world.
    curse=.0
    var view:=camera.global_position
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
