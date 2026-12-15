extends Node3D
## Loads native, indexed Godot meshes. Spatial cells keep off-screen flowers out of the draw list.
const GROUND = preload("res://shaders/world.gdshader")
const HALO = preload("res://shaders/halo.gdshader")
const Backdrop=preload("res://code/horizon.gd")
const HEAVEN = preload("res://shaders/sky.gdshader")
var floor_plate:ImageTexture
var mountain_ink:ImageTexture
var range_eye:=Vector3.ZERO
var frontier:=false
var weather:=Vector4.ZERO
var realm:=Vector3.ZERO
const TILES = preload("res://art/tiles.png")
const FIELD = preload("res://art/field.png")
const GRID := 289
const HALF := 216.0
const LIMIT := 202.0
var camera := Camera3D.new()
var tripod:=Node3D.new()
# The building and the street occupy different lighting charts, not
# different viewports. The hall is docked before a single hinge moves.
const INNER:=10000
var joint:Dictionary={}
var sill:Dictionary={}
var indoor_page:ImageTexture
const HINGE:=89
var dust_inside:=ShaderMaterial.new()
var shade_inside:=ShaderMaterial.new()
var data: Dictionary
var frames: Dictionary
var levels: Array[Node3D] = []
var zone := 0
var surface := {}
var heightmap := PackedFloat32Array()
var atmosphere := ShaderMaterial.new()
var indices := PackedInt32Array()
var _buckets := []
# Low furniture blocks walking, not a sightline over a bar or lectern.
var lintels:=[{},{}]
var _emitters := []
var is_locked := true
var movable:Dictionary={}
var angles:Dictionary={}
var hinges:Dictionary={}

func door_body(p:Vector2,n:Vector2,w:float,d:float):
    var box:=Vector4(p.x,p.y,absf(n.y)*w+absf(n.x)*d,absf(n.x)*w+absf(n.y)*d)
    if absf(n.x*n.y)>.00001:hinges[box]=Vector4(n.x,n.y,w,d)
    movable_body(box)
var caps:Dictionary={}
var _normal:=Vector2.ZERO
# These three stationary villagers are not masonry. The controller removes
# each footprint with its owner. Only names.contact handles spell height.
var occupied:Array[Vector2]=[]
# Surveyed stairs and permanent balconies; cargo and shutters are simulated
# separately. Only metre-space positions reach the collision and hearing code.
var decks:=[]
var cargo:=[]
var shutters:=[]
var field_sample:Image
var wick_index:Dictionary={}
var signals:Array=[]
var lamps:Array=[]
var active_lamps:Array=[]
var transient_lights:=PackedVector4Array()
var time_of_day := 10.0
var sun := 0.0
var night := 0.0
var curse := 0.0
var victory := false
var flare_sources := PackedVector4Array()
var _last_camera := Vector3(999,999,999)
var _closest := []
var tint := Vector4.ZERO

var fauna=preload("res://code/fauna.gd").new()
var livery:Dictionary

func create_world() -> void:
    data=JSON.parse_string(FileAccess.get_file_as_string("res://world/map.json"))
    assert(data.grid==GRID and data.radius==HALF and data.limit==LIMIT)
    frames=JSON.parse_string(FileAccess.get_file_as_string("res://art/things.json"))
    livery=JSON.parse_string(FileAccess.get_file_as_string("res://art/livery.json"))
    lintels.clear()
    for area in data.zones:
        var node:=Node3D.new()
        add_child(node)
        node.visible=int(area.id)==0
        node.name="Valley" if area.id==0 else "Vault_"+str(area.id)
        levels.append(node)
        var table:={}
        for obs in area.obs:
            _collide(table,Vector4(obs[0],obs[1],obs[2],obs[3]))
        lintels.append({})
        _buckets.append(table)
        _emitters.append([])
    for a in data.lights:
        _emitters[int(a[0])].append(Vector4(a[1],a[2],a[3],a[4]))
    field_sample=FIELD.get_image()
    field_sample.resize(864,864,Image.INTERPOLATE_BILINEAR)
    for i in range(levels.size()):lamps.append([])
    _lens()
    _unpack_world()
    for area in data.zones:
        var tops:Dictionary=lintels[int(area.id)]
        for obs in area.obs:
            if obs[4]>=99:continue
            var shape:=Vector4(obs[0],obs[1],obs[2],obs[3])
            var cap:float=obs[4]
            if obs[3]==0. and area.id==0:cap+=ground(Vector2(obs[0],obs[1]))
            tops[shape]=cap
    _unpack_objects()
    _grow()
    _sow()
    _hang_lights()
    set_zone(0)
    fauna.habitat(self)

func _lens():
    flare_sources.resize(3)
    add_child(tripod)
    tripod.add_child(camera)
    camera.current=true
    camera.keep_aspect=Camera3D.KEEP_HEIGHT
    camera.near=.045
    camera.far=490.
    var env:=Environment.new()
    atmosphere.shader=HEAVEN
    _print_with(atmosphere)
    mountain_ink=Backdrop.paint(get("chart").key if frontier else 1563228)
    atmosphere.set_shader_parameter("ridges",mountain_ink)
    atmosphere.set_shader_parameter("heavens",preload("res://art/heavens.png"))
    atmosphere.set_shader_parameter("storm",preload("res://art/storm.png"))
    atmosphere.set_shader_parameter("zenith",preload("res://art/zenith.png"))
    env.background_mode=Environment.BG_SKY
    env.sky=Sky.new()
    env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
    env.sky.radiance_size=Sky.RADIANCE_SIZE_32
    env.sky.sky_material=atmosphere
    env.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
    env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
    camera.environment=env
    indices.resize(16384*6)
    for i in range(16384):
        var j:=i*6
        indices[j]=i*4
        indices[j+1]=i*4+1
        indices[j+2]=i*4+2
        indices[j+3]=i*4
        indices[j+4]=i*4+2
        indices[j+5]=i*4+3

func _hang_lights():
    var i:=0
    for l in data.lanterns:
        var at:=Vector3(l[1],l[2],l[3])
        var floor_id:=int(l[0])
        var high:float=l[5]
        var flame:bool=l[6]
        var body:MeshInstance3D
        var name_id:="wick_%d"%i
        if flame:body=thing("fire0",at-Vector3.UP*.45*high,high,5,floor_id)
        else:body=model("lantern",at-Vector3.UP*.5*high,high,floor_id)
        var glow:=thing("halo",at,high*(3.37 if flame else 2.61),14 if l[4]>0 else 15,floor_id)
        var item:={"id":name_id,"k":"wick","zone":floor_id,"spot":at,"xy":Vector2(at.x,at.z),"body":body,"ray":glow,"flame":flame,"lit":true,"source":Vector4(at.x,at.y,at.z,l[4]),"wet":.0}
        item.signal=l.size()>7
        if item.signal:
            name_id=l[7]
            item.id=name_id
            item.crown=model("lantern_dark",at+Vector3(0.,3.09,-.32),.91,floor_id)
            item.beacon=thing("halo",at+Vector3(0.,3.45,-.32),5.82,14,floor_id)
            item.beacon.visibility_range_end=111.
            item.crown.visibility_range_end=123.
            signals.append(item)
        lamps[floor_id].append(item)
        wick_index[name_id]=item
        i+=1

func wick(e:Dictionary,on:bool):
    if e.lit==on:return
    _page_dirty=true
    e.lit=on
    e.ray.visible=on
    if e.signal:
        var lamp:Dictionary=carvings["lantern" if on else "lantern_dark"]
        e.crown.mesh=lamp.mesh
        e.crown.material_override=lamp.material
        e.beacon.visible=on
    if e.flame:e.body.visible=on
    else:
        var shape_key:="lantern" if on else "lantern_dark"
        e.body.mesh=carvings[shape_key].mesh
        e.body.material_override=material(carvings[shape_key].kind,0,Vector4.ZERO,e.zone!=0)
    _last_camera=Vector3(999,999,999)

func tone_at(p:Vector2) -> Color:
    if zone!=0:return Color(.52,.61,0.)
    return field_sample.get_pixel(clampi(floori((p.x+HALF)*2.),0,863),clampi(floori((p.y+HALF)*2.),0,863))

func surface_at(p:Vector2) -> String:
    if zone==0:
        if ground(p)<.39:return "water"
        if p.x< -174. or (absf(p.y-18.)<13. and (absf(p.x+34.)<2. or absf(p.x-166.)<2.)):return "floor"
        return "step" if tone_at(p).r>.43 else "earth"
    if zone==2 or zone>=5 and zone not in [10,16,18,19,21,22,24,25,30,32] or ground(p)>.28:return "floor"
    return "step"

# The studio changes a single lighting rig; it never instantiates another
# world. Newly streamed lots and articulated poses inherit the same press.
var press:=0
var dials:=Vector4(5.,.55,.5,.45)
var finish:=Vector4(.7,.45,.5,2.)
var relief_pages:=[preload("res://code/occlusion.gd").new(),preload("res://code/occlusion.gd").new()]

func _print_with(mat:ShaderMaterial):
    mat.set_shader_parameter("press",press)
    mat.set_shader_parameter("dials",dials)
    mat.set_shader_parameter("finish",finish)

func set_press(id:int,lighting:Vector4,print_settings:Vector4):
    press=id;dials=lighting;finish=print_settings
    if atmosphere.shader:_print_with(atmosphere)
    for mat:ShaderMaterial in surface.values():_print_with(mat)

func material(kind:int,pose_id:=0,pose:=Vector4.ZERO,inside:=false) -> ShaderMaterial:
    var slot:=kind+pose_id*100+(INNER if inside else 0)
    if surface.has(slot): return surface[slot]
    var mat:=ShaderMaterial.new()
    if kind==14 or kind==15:
        mat.shader=HALO
    else:
        mat.shader=GROUND
        mat.set_shader_parameter("survey",Transform3D.IDENTITY)
        mat.set_shader_parameter("motion",pose)
        mat.set_shader_parameter("floor_plate",floor_plate)
        mat.set_shader_parameter("ridges",mountain_ink)
        if kind in [6,16,22]:mat.set_shader_parameter("tier_scale",1.68 if swift else 1.)
        mat.set_shader_parameter("wash",preload("res://art/washes.png"))
        mat.set_shader_parameter("tiles",TILES)
        mat.set_shader_parameter("brush",preload("res://art/marks.png"))
        mat.set_shader_parameter("leafinks",preload("res://art/leafinks.png"))
        mat.set_shader_parameter("field",FIELD)
        mat.set_shader_parameter("span",2.*HALF)
        if frontier:mat.set_shader_parameter("domain",Vector3(0.,0.,1.) if inside else realm)
    _print_with(mat)
    mat.set_shader_parameter("mode",kind)
    surface[slot]=mat
    return mat

func _vectors(bytes:PackedByteArray, pos:int, count:int, dim:int):
    var k:=bytes.slice(pos-8,pos+4*dim*count)
    k.encode_u32(0,TYPE_PACKED_VECTOR3_ARRAY if dim==3 else TYPE_PACKED_VECTOR2_ARRAY)
    k.encode_u32(4,count)
    return bytes_to_var(k)

func _make_mesh(points:PackedVector3Array, uv:PackedVector2Array, meta:PackedVector2Array) -> ArrayMesh:
    var arrays:=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=points
    arrays[Mesh.ARRAY_TEX_UV]=uv
    arrays[Mesh.ARRAY_TEX_UV2]=meta
    arrays[Mesh.ARRAY_INDEX]=indices.slice(0,points.size()*3/2)
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    return mesh

# Far tiles use the same 37 × 37 vertices. Every outside point is retained
# by a stitched border so neighbours of different detail cannot open seams.
# Inner 3 × 3 patches need just two triangles instead of eighteen.
func _border_indices(side:int) -> PackedInt32Array:
    var indices_far:=PackedInt32Array()
    var stride:=side+1
    for z in range(0,side,3):
        for x in range(0,side,3):
            var nw:=z*stride+x
            var ne:=nw+3
            var sw:=nw+3*stride
            var se:=sw+3
            if x!=0 and z!=0 and x+3!=side and z+3!=side:
                indices_far.append_array(PackedInt32Array([nw,ne,se,nw,se,sw]))
                continue
            var mid:=nw+1+stride
            var origin:=[nw,ne,se,sw]
            var advances:=[1,stride,-1,-stride]
            var exterior:=[z==0,x+3==side,z+3==side,x==0]
            for j in range(4):
                var p:int=origin[j]
                var delta:int=advances[j]*(1 if exterior[j] else 3)
                for i in range(3 if exterior[j] else 1):
                    indices_far.append_array(PackedInt32Array([mid,p,p+delta]))
                    p+=delta
    return indices_far

var tiles:=[]
var swift:=false
func set_budget(reduced:bool):
    swift=reduced
    last_lens=-1.
    for key in [6,16,22]:
        if surface.has(key):surface[key].set_shader_parameter("tier_scale",1.68 if swift else 1.)
    for patch in blades:patch.visibility_range_end=36. if swift else 53.

# Terrain triangles use the same NW/SE split as _base_ground. Rebuild just
# their shared indices and grid coordinates locally; no second copy of heights.
func _meadows(shade:PackedByteArray,roughness:PackedByteArray):
    const SIDE:=36
    const STRIDE:=SIDE+1
    var distant:=_border_indices(SIDE)
    var elements:=PackedInt32Array()
    for row in range(SIDE):
        for col in range(SIDE):
            var k:=row*STRIDE+col
            elements.append_array(PackedInt32Array([k,k+1,k+STRIDE+1,k,k+STRIDE+1,k+STRIDE]))
    var verts:=PackedVector3Array()
    var uv:=PackedVector2Array()
    var ramps:=PackedVector2Array()
    verts.resize(STRIDE*STRIDE)
    uv.resize(verts.size())
    ramps.resize(verts.size())
    for z in range(0,GRID-1,SIDE):
        for x in range(0,GRID-1,SIDE):
            var slot:=0
            for v in range(z,z+STRIDE):
                for u in range(x,x+STRIDE):
                    var i:=v*GRID+u
                    var p:=Vector2(1.5*u-HALF,1.5*v-HALF)
                    verts[slot]=Vector3(p.x,heightmap[i],p.y)
                    uv[slot]=p/2.8
                    ramps[slot]=Vector2(shade[i]/128.,roughness[i]/64.)
                    slot+=1
            var arrays:=[]
            arrays.resize(Mesh.ARRAY_MAX)
            arrays[Mesh.ARRAY_VERTEX]=verts
            arrays[Mesh.ARRAY_TEX_UV]=uv
            arrays[Mesh.ARRAY_TEX_UV2]=ramps
            arrays[Mesh.ARRAY_INDEX]=elements
            var mesh:=ArrayMesh.new()
            mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
            var obj:=MeshInstance3D.new()
            obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            obj.mesh=mesh
            obj.material_override=material(0)
            levels[0].add_child(obj)
            var horizon:=ArrayMesh.new()
            arrays[Mesh.ARRAY_INDEX]=distant
            horizon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
            tiles.append({"obj":obj,"nearby":mesh,"horizon":horizon,"center":verts[verts.size()/2],"far":false})

func _unpack_world() -> void:
    var archive:=FileAccess.get_file_as_bytes("res://world/valley.dat")
    var buf:=archive.slice(4).decompress(archive.decode_u32(0),FileAccess.COMPRESSION_ZSTD)
    var k:=GRID*GRID*4
    heightmap=buf.slice(0,k).to_float32_array()
    # Half floats allow bilinear sampling of the valley floor in WebGL as well.
    var plate:=Image.create_from_data(GRID,GRID,false,Image.FORMAT_RF,buf.slice(0,k))
    plate.convert(Image.FORMAT_RH)
    floor_plate=ImageTexture.create_from_image(plate)
    assert(buf.slice(k,k+4).get_string_from_ascii()=="INK3")
    k+=4
    var side:=GRID*GRID
    _meadows(buf.slice(k,k+side),buf.slice(k+side,k+2*side))
    k+=2*side
    var count:=buf.decode_u32(k)
    k+=4
    for m in range(count):
        var id:=buf.decode_u32(k)
        var kind:=buf.decode_u32(k+4)
        var limit:=buf.decode_u32(k+8)
        var n:=buf.decode_u32(k+12)*4
        k+=16
        var mesh:=_make_mesh(_vectors(buf,k,n,3),_vectors(buf,k+n*12,n,2),_vectors(buf,k+n*20,n,2))
        k+=n*28
        var obj:=MeshInstance3D.new()
        obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        obj.mesh=mesh
        if kind==7:
            obj.position=Vector3(-66.,18.2,89.12)
            obj.material_override=material(1)
            rotors.append(obj)
        else: obj.material_override=material(kind,0,Vector4.ZERO,id!=0)
        if limit>0: obj.visibility_range_end=maxf(limit+13.,141. if kind in [4,5] else .0)
        if kind>1: obj.extra_cull_margin=13.0 if limit>=121 else 4.0
        levels[id].add_child(obj)
    assert(k==buf.size())

# One template per family. In particular, trees share branch and crown solids;
# the transform and pigment are instance data, never derived from the camera.
var carvings:Dictionary={}
var instance_count:=0
func _canopy(p:Vector3,size:float,fir:bool) -> Vector3:
    # The forest above both banks frames the castle. The orchard below the
    # gates is kept low. These are permanent survey lines, not view effects:
    # even the far silhouette keeps the same size when approached sideways.
    var age:=sin(p.x*.191+p.z*.316)+.47*sin(p.z*.127-p.x*.782)
    var rise:=1.057+.273*age+(.097 if fir else .0)
    if p.z>48. and p.x< -32.:rise=minf(rise,.887)
    var height:=size*rise
    var width:=size
    if p.z<15. and p.z> -62.:
        var gap:=absf(p.x-(7.-.19*p.z))
        var corridor:=1.-smoothstep(6.1,10.,gap+.138*p.z)
        var west:=1.-smoothstep(5.,10.,absf(p.x+4.+.32*p.z))
        var prune:=maxf(corridor,west*.81)
        var limit:=.477-.0034*p.z+.068*sin(p.x*2.41+p.z*.217)
        height=lerpf(height,minf(height,limit),prune)
    return Vector3(width,height,width)

func _unpack_objects():
    var archive:=FileAccess.get_file_as_bytes("res://world/objects.dat")
    var buf:=archive.slice(4).decompress(archive.decode_u32(0),FileAccess.COMPRESSION_ZSTD)
    var k:=4
    var keys:=[]
    for i in range(buf.decode_u32(0)):
        var key:=buf.slice(k,k+16).get_string_from_ascii()
        var kind:=buf.decode_u32(k+16)
        var reach:=buf.decode_u32(k+20)
        var n:=buf.decode_u32(k+24)*4
        k+=28
        var mesh:=_make_mesh(_vectors(buf,k,n,3),_vectors(buf,k+n*12,n,2),_vectors(buf,k+n*20,n,2))
        k+=n*28
        keys.append(key)
        carvings[key]={"mesh":mesh,"material":material(kind),"reach":reach,"kind":kind}
    var count:=buf.decode_u32(k)
    k+=4
    for i in range(count):
        var id:=buf.decode_u32(k)
        var label:String=keys[buf.decode_u32(k+4)]
        var form:Dictionary=carvings[label]
        var n:=buf.decode_u32(k+8)
        k+=12
        # Keep the source transforms in CPU space. Reading them back from a
        # temporary MultiMesh also returns identities on the headless backend.
        var forest:bool=id==0 and carvings.has(label+"_mid")
        var meadow:bool=id==0 and carvings.has(label+"_small")
        var grove:Dictionary={}
        var mult:MultiMesh
        if meadow:
            if not beds.has(label):beds[label]={"count":0,"cells":{},"lod":[],"reach":form.reach}
            grove=beds[label]
            grove.count+=n
        elif forest:
            if not thickets.has(label):thickets[label]={"pos":PackedVector3Array(),"bases":[],"data":PackedColorArray(),"radius":PackedFloat32Array(),"lod":[]}
            grove=thickets[label]
        else:
            mult=MultiMesh.new()
            mult.transform_format=MultiMesh.TRANSFORM_3D
            mult.use_custom_data=true
            mult.mesh=form.mesh
            mult.instance_count=n
        instance_count+=n
        for j in range(n):
            var p:=Vector3(buf.decode_float(k),buf.decode_float(k+4),buf.decode_float(k+8))
            var size:=buf.decode_float(k+12)
            var angle:=buf.decode_float(k+16)
            var palette:=buf.decode_float(k+20)
            var scale3:=Vector3.ONE*size
            if forest and label!="bramble" and not label.begins_with("rock"):
                scale3=_canopy(p,size,label.begins_with("pine"))
            var transform3:=Transform3D(Basis(Vector3.UP,angle).scaled(scale3),p)
            var color:=Color(palette/16.,fposmod(angle*.913,1.),0.,1.)
            if meadow:
                var key:=Vector2i(floori(p.x/BED),floori(p.z/BED))
                if not grove.cells.has(key):grove.cells[key]=[]
                grove.cells[key].append(transform3)
            elif forest:
                grove.pos.push_back(p)
                grove.bases.append(transform3)
                grove.data.push_back(color)
                grove.radius.push_back(size)
            else:
                mult.set_instance_transform(j,transform3)
                mult.set_instance_custom_data(j,color)
            k+=24
        if forest or meadow:continue
        var obj:=MultiMeshInstance3D.new()
        obj.multimesh=mult
        obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        obj.material_override=material(form.kind,0,Vector4.ZERO,id!=0)
        if id==0:obj.visibility_range_end=form.reach+27.
        levels[id].add_child(obj)
    assert(k==buf.size())

func model(key:String,p:Vector3,size:float=1.,id:int=-1) -> MeshInstance3D:
    var spec:Dictionary=carvings[key]
    var m:=MeshInstance3D.new()
    m.mesh=spec.mesh
    m.material_override=material(spec.kind,0,Vector4.ZERO,(zone if id<0 else id)!=0)
    m.position=p
    m.scale=Vector3.ONE*size
    m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    m.visibility_range_end=spec.reach
    levels[zone if id<0 else id].add_child(m)
    return m

# A small pose cache shared by different costumes. Never rebuild the geometry
# on a change of view, nor turn a figure towards a camera for presentation.
const CEL_COUNT={"wait":4,"speak":4,"advance":8,"flap":6,"hurt":2,"summon":5,"release":5,"fade":8}
const CEL_BANK={"wait":1,"speak":5,"advance":9,"flap":17,"hurt":23,"summon":25,"release":30,"fade":35}
func gesture(actor:MeshInstance3D,clip:String,index:int,kind:=18):
    var frame:=0 if clip=="speak" else posmod(index,CEL_COUNT[clip])
    var id:int=CEL_BANK[clip]+frame
    var inside:=actor.get_parent()!=levels[0]
    var slot:=kind+100*id+(INNER if inside else 0)
    if surface.has(slot):
        if actor.material_override!=surface[slot]:actor.material_override=surface[slot]
        return
    var move:=Vector4.ZERO # stride, gesture, breath, dissolve
    match clip:
        "wait":move.z=[.0,1.,.0,-.65][frame]
        "speak":move.y=.091
        "advance":
            move.x=sin(frame*PI*.25)
            move.z=absf(move.x)
        "flap":move.x=sin(frame*PI/3.)
        "hurt":move.y=-.31 if frame==0 else -.19;move.z=-2.
        "summon":move.y=.12+.21*frame;move.z=frame*.46
        "release":move.y=.96-.2*frame;move.z=-2.8+frame*.57
        "fade":move.w=frame/7.;move.y=-.36
    actor.material_override=material(kind,id,move,inside)

func performer(key:String,at:Vector3,height:float,area:int=-1) -> MeshInstance3D:
    var actor:=model(key,at,height,area)
    actor.extra_cull_margin=height*.44
    return actor

func shape(key:String) -> ArrayMesh:
    return carvings["pollen" if key=="crystal" else key].mesh

func thing(key:String,pt:Vector3,height:float=1.,kind:int=8,id:int=-1) -> MeshInstance3D:
    if key=="halo":key="aura0" if kind==14 else "aura1"
    if key=="crystal":key="pollen"
    var m:=model(key,pt,height,id)
    m.material_override=material(kind,0,Vector4.ZERO,(zone if id<0 else id)!=0)
    m.extra_cull_margin=height*.44
    return m

# Re-bin close, middle and silhouette meshes per instance, not by a whole chunk. No
# billboard impostors. A generous guard cone covers rapid mouse pans between updates.
var thickets:Dictionary={}
var last_eye:=Vector3(1e4,1e4,1e4)
var last_gaze:=Vector3.ZERO
var last_lens:=-1.
# SOD1 contains little-endian MultiMesh buffers, grouped into 18 m clumps.
# A clump is rooted at both ends on the same surface used for walking.
var blades:=[]
var tuft:ArrayMesh
var stems:ArrayMesh
var tips:ArrayMesh
var patches:=[]
var sward_count:=0
# The same indexed tuft grows on both sides of the frontier. Each shoot has
# its own root, rib, raking edge and bowed tip in model space. A leaf can
# turn edge-on without dragging the rest of the tuft round with the viewer.
# UV is (ink along the vein, rise in metres before settling onto the slope).
func rye(count_blades:=19) -> ArrayMesh:
    var points:=PackedVector3Array()
    var ink:=PackedVector2Array()
    var weave:=PackedInt32Array()
    var dice:=RandomNumberGenerator.new();dice.seed=27223
    for i in range(count_blades):
        var upright:=i%4==0
        var angle:=i*2.39996+dice.randf_range(-.417,.417)
        var outward:=Vector3(sin(angle),.0,cos(angle))
        var p:=outward*(.043+.354*sqrt((i+.25)/19.))
        var reach:=dice.randf_range(.098,.249)+(.0 if upright else .077)
        var length:=dice.randf_range(.737,1.067) if upright else dice.randf_range(.411,.816)
        var wide:=dice.randf_range(.011,.023) if upright else dice.randf_range(.015,.028)
        var lean:=outward.rotated(Vector3.UP,dice.randf_range(-1.23,1.18))
        var n:=lean.cross(Vector3.UP).rotated(Vector3.UP,dice.randf_range(-.671,.671))
        var light:=dice.randf_range(-.145,.176)
        var first:=points.size()
        var count:=3 if i%3==1 else 2
        for j in range(count+1):
            var u:=float(j)/count
            var h:=length*(u*(1.13-.13*u) if upright else u*(1.739-.84*u))
            var stem:=p+lean*reach*u*u+outward*.047*u
            var edge:=n.rotated(Vector3.UP,.918*u)*wide*(1.07-.93*u*u)
            var v:=.126+light+u*.827+(2. if i>=9 else (4. if i>=5 else .0))
            for half in [-1,1]:
                points.append(stem+edge*half+Vector3.UP*h)
                ink.append(Vector2(v+.048*half,h))
            if j==0:continue
            var k:=first+2*(j-1)
            weave.append_array(PackedInt32Array([k,k+1,k+3,k,k+3,k+2]))
    var arrays:=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=points
    arrays[Mesh.ARRAY_TEX_UV]=ink
    arrays[Mesh.ARRAY_INDEX]=weave
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    mesh.set_meta("faces",weave.size()/3)
    return mesh

func _sow():
    var file:=FileAccess.get_file_as_bytes('res://world/sward.dat')
    var bytes:=file.slice(4).decompress(file.decode_u32(0),FileAccess.COMPRESSION_ZSTD)
    assert(bytes.slice(0,4).get_string_from_ascii()=='SOD1')
    tuft=rye();stems=rye(9);tips=rye(5)
    var offset:=4
    while offset<bytes.size():
        var count:=bytes.decode_u32(offset)
        var x:=bytes.decode_float(offset+4)
        var z:=bytes.decode_float(offset+8)
        offset+=12
        var patch:=MultiMesh.new()
        patch.transform_format=MultiMesh.TRANSFORM_3D
        patch.use_custom_data=true
        patch.mesh=tuft
        patch.instance_count=count
        patch.buffer=bytes.slice(offset,offset+count*64).to_float32_array()
        offset+=count*64
        sward_count+=count
        var obj:=MultiMeshInstance3D.new()
        obj.multimesh=patch
        obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        obj.material_override=material(22)
        var mid:=_base_ground(Vector2(x+9.,z+9.))
        obj.custom_aabb=AABB(Vector3(x-1.,mid-11.,z-1.),Vector3(20.,23.,20.))
        obj.visibility_range_end=36. if swift else 53.
        patches.append([Vector2(x+9.,z+9.),patch,0,true,count])
        blades.append(obj)
        levels[0].add_child(obj)
    assert(offset==bytes.size())

# 53,834 clumps of grass and flowers, sedges, ferns and sheaves in Veyra.
# Keep their authored transforms in metre-space bins. Only the occupied part
# of the few bins in view goes to the GPU; no sorting or copying on idle frames.
const BED:=16.
var beds:Dictionary={}

func _cluster(key:String,count:int,custom:bool) -> MultiMesh:
    var form:Dictionary=carvings[key]
    var mult:=MultiMesh.new()
    mult.transform_format=MultiMesh.TRANSFORM_3D
    mult.use_custom_data=custom
    mult.mesh=form.mesh
    mult.instance_count=count
    mult.visible_instance_count=0
    var obj:=MultiMeshInstance3D.new()
    obj.multimesh=mult
    obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    obj.material_override=form.material
    obj.custom_aabb=AABB(Vector3(-224,-12,-224),Vector3(448,130,448))
    levels[0].add_child(obj)
    return mult

func _grow():
    for key in thickets:
        var grove:Dictionary=thickets[key]
        for suffix in ["","_mid","_far"]:
            if not carvings.has(key+suffix):break
            grove.lod.append(_cluster(key+suffix,grove.pos.size(),true))
    for key in beds:
        var bed:Dictionary=beds[key]
        for suffix in ["","_small"]:bed.lod.append(_cluster(key+suffix,bed.count,false))

func _field_cull(eye:Vector3,gaze:Vector3,fov:float,scale_factor:float):
    for key in beds:
        var bed:Dictionary=beds[key]
        var cells:Dictionary=bed.cells
        # The last blade finishes tapering before the camera can move past
        # this guard band. The shader makes the fade independent of cell edges.
        var reach:float=bed.reach/scale_factor+1.51
        var limit:=reach*reach
        var high:MultiMesh=bed.lod[0]
        var low:MultiMesh=bed.lod[1]
        var n:=0
        var m:=0
        for z in range(floori((eye.z-reach)/BED),floori((eye.z+reach)/BED)+1):
            for x in range(floori((eye.x-reach)/BED),floori((eye.x+reach)/BED)+1):
                var index:=Vector2i(x,z)
                if not cells.has(index):continue
                for plant:Transform3D in cells[index]:
                    var delta:=plant.origin-eye
                    var dd:=delta.length_squared()
                    if dd>limit:continue
                    var dist:=sqrt(dd)
                    if delta.dot(gaze)<dist*fov-4.:continue
                    if dist*scale_factor<8.2+10.8*plant.basis.y.y:
                        if n>=high.instance_count:continue
                        high.set_instance_transform(n,plant)
                        n+=1
                    else:
                        if m>=low.instance_count:continue
                        low.set_instance_transform(m,plant)
                        m+=1
        high.visible_instance_count=n
        low.visible_instance_count=m

# Closest horizontal root in this square, plus the full 1.45 m motion
# guard. Discard a tier only *after* all its blades have tapered to the
# ground in world.gdshader. The remaining blades share exactly the same
# indices, colour and orientation on either side of a tier change.
func _pasture(eye:Vector2,scale_factor:float):
    var half_span:=Vector2.ONE*(8. if frontier else 9.)
    var bands:=[tuft,stems,tips]
    var near:=13.26/scale_factor+1.52
    var middle:=21.3/scale_factor+1.52
    for row in patches:
        var d2:=((eye-Vector2(row[0])).abs()-half_span).max(Vector2.ZERO).length_squared()
        var active:float=(40.83 if row[3] else 33.03)/scale_factor+1.52
        var tier:=3 if d2>active*active else (2 if d2>middle*middle else (1 if d2>near*near else 0))
        if tier==row[2]:continue
        var batch:MultiMesh=row[1]
        if tier==3:batch.visible_instance_count=0
        else:
            batch.mesh=bands[tier]
            if row[2] in [-1,3]:batch.visible_instance_count=row[4]
        row[2]=tier

func _tree_cull():
    var eye:=camera.global_position
    var gaze:=-camera.global_transform.basis.z
    if camera.fov==last_lens and eye.distance_squared_to(last_eye)<2.1 and gaze.dot(last_gaze)>.994:return
    last_lens=camera.fov
    last_eye=eye
    last_gaze=gaze
    var fov:=cos(atan(tan(deg_to_rad(camera.fov*.5))*2.04)+.17)
    # Hysteresis avoids swapping triangle sets when hovering on a boundary.
    var budget:=123. if swift else 184.
    for tile in tiles:
        var threshold:=budget+(-5. if tile.far else 5.)
        var far:=eye.distance_squared_to(tile.center)>threshold*threshold
        if tile.far!=far:
            tile.far=far
            tile.obj.mesh=tile.horizon if far else tile.nearby
    var scale_factor:=1.68 if swift else 1.
    _pasture(Vector2(eye.x,eye.z),scale_factor)
    _field_cull(eye,gaze,fov,scale_factor)
    for key in thickets:
        var grove:Dictionary=thickets[key]
        var pebble:bool=key.begins_with("rock")
        var shrubs:bool=key=="bramble"
        var reach:=pow((47. if pebble else (66. if shrubs else 195.))*(.66 if swift else 1.),2.)
        # A guard band around the two boundaries permits a continuous, complementary
        # ink-dissolve over several metres, even when coarse visibility is unchanged.
        var first:float=(13. if shrubs else 26.)/scale_factor
        var second:float=(34. if shrubs else 66.)/scale_factor
        var pad1:float=1.51+(1.48 if shrubs else 3.48)/scale_factor
        var pad2:float=1.51+(2.45 if shrubs else 6.45)/scale_factor
        var counts:=[0,0,0]
        var pts:PackedVector3Array=grove.pos
        for j in range(pts.size()):
            var delta:=pts[j]-eye
            var dd:=delta.length_squared()
            if dd>reach:continue
            var distance:=sqrt(dd)
            if delta.dot(gaze)<distance*fov-(3.5 if shrubs or pebble else maxf(21.,grove.radius[j]*22.)):continue
            var start:=0 if distance<first+pad1 else (1 if distance<second+pad2 else 2)
            var end:=0 if distance<first-pad1 else (1 if distance<second-pad2 else 2)
            if pebble:
                # The distant version retains all five stones. Pay for the
                # turned rims only while the tallest stone is ~11 px or more.
                start=0 if distance*scale_factor<grove.radius[j]*17.6 else 1
                end=start
            for level in range(start,end+1):
                var mult:MultiMesh=grove.lod[level]
                var next:int=counts[level]
                if next>=mult.instance_count:continue
                var color:Color=grove.data[j]
                color.b=level*.25
                color.a=.5 if shrubs else 1.
                mult.set_instance_transform(next,grove.bases[j])
                mult.set_instance_custom_data(next,color)
                counts[level]+=1
        for i in range(grove.lod.size()):grove.lod[i].visible_instance_count=counts[i]

# Lighting/collision address is independent of visibility: a visible neighbour
# must not take the active hero, player input, inventory or camera with it.
func chart_for(id:int):
    zone=id
    decks=data.zones[id].get("decks",[])
    active_lamps=lamps[id]
    sill=(joint.inner if id else joint.outer) if joint else {}

func show_charts():
    for page in relief_pages:page.offset=Vector2.INF
    for i in range(levels.size()):
        levels[i].visible=i==zone or (joint and i in [0,joint.inner.zone])
    tripod.transform=levels[zone].transform
    _page_dirty=true
    _last_camera=Vector3(999,999,999)
    last_eye=_last_camera

func set_zone(id:int):
    chart_for(id)
    cargo.clear();shutters.clear();transient_lights.clear()
    show_charts()

func ground(p:Vector2) -> float:
    var m:=_base_ground(p)
    for deck in decks:
        if absf(p.x-deck[0])<=deck[2] and absf(p.y-deck[1])<=deck[3]+.01:
            m=maxf(m,deck[4]-deck[5]*clampf(.5+(p.y-deck[1])/(2.*deck[3]),0.,1.))
    if sill:
        var d:Vector2=p-sill.xy
        if absf(d.cross(sill.out))<joint.width+.21:
            m=lerpf(m,sill.spot.y,1.-smoothstep(.05,.89,absf(d.dot(sill.out))))
    return m

# Cut the jamb out of the architectural hull only. Loose cargo, a standing
# person and a closed door all remain real obstacles. No actor can approach
# through the back of a wall, or leave a floor by clipping a corner.
func mouth(p:Vector2,r:float) -> bool:
    if not sill or not joint.clear:return false
    var d:Vector2=p-sill.xy
    var u:float=d.dot(sill.out)
    return u>=-.17 and u<.694+r and absf(d.cross(sill.out))+r<joint.width-.032

func _base_ground(p:Vector2) -> float:
    if zone!=0:
        if zone>=5 and data.zones[zone].has("loft"):
            var ramp:Array=data.zones[zone].loft
            if p.y<=ramp[2]:return ramp[4]
            if absf(p.x-ramp[0])<=ramp[1]*.5:return ramp[4]*(1.-clampf((p.y-ramp[2])/ramp[3],0.,1.))
        if zone==3 and p.y< -29.2 and absf(p.x)<9.84:
            return clampf((-p.y-29.2)*.34+.09,0.,1.6)
        return 0.0
    var gx:=clampf((p.x+HALF)/1.5,0.,GRID-1.0001)
    var gz:=clampf((p.y+HALF)/1.5,0.,GRID-1.0001)
    var idx:=int(gz)*GRID+int(gx)
    var u:=gx-int(gx)
    var v:=gz-int(gz)
    var h:=heightmap[idx]
    if u<v: h+=(heightmap[idx+GRID]-h)*v+(heightmap[idx+GRID+1]-heightmap[idx+GRID])*u
    else: h+=(heightmap[idx+1]-h)*u+(heightmap[idx+GRID+1]-heightmap[idx+1])*v
    if absf(p.y-22.0)<27. or p.x< -165.:
        for bridge in data.bridges:
            if absf(p.x-bridge[0])<bridge[2] and absf(p.y-bridge[1])<bridge[3]: return maxf(h,bridge[4])
    return h

func _collide(table:Dictionary,o:Vector4):
    var w:=o.z+.79
    var d:=o.w+.79 if o.w>.0 else w
    for z in range(floori((o.y-d)*.25),floori((o.y+d)*.25)+1):
        for x in range(floori((o.x-w)*.25),floori((o.x+w)*.25)+1):
            var key:=Vector2i(x,z)
            if not table.has(key):table[key]=[]
            table[key].append(o)

# The same solid is used for a step, a sightline and a spell. A missing cap
# denotes a real wall. Movable hulls have their own small spatial index so
# sliding the world or destroying a barrel cannot leave a stale obstacle.
func movable_body(o:Vector4,top:=INF):
    _collide(movable,o)
    if is_finite(top):caps[o]=top

# Circle against the exact nearest point, including the round join from a
# jamb to its face. Keep the normal of the last rejected motion for slide().
func _contact(p:Vector2,r:float,o:Vector4) -> bool:
    var dx:=p.x-o.x
    if absf(dx)>=o.z+r:return false
    var dz:=p.y-o.y
    if o.w>0.:
        if absf(dz)>=o.w+r:return false
        if not zone and (angles.has(o) or hinges.has(o)):
            var shape:Vector4=angles.get(o,hinges.get(o,Vector4.ZERO))
            var n:=Vector2(shape.x,shape.y)
            var q:=Vector2(dx,dz)
            var x:=q.cross(n);var z:=q.dot(n)
            x-=clampf(x,-shape.z,shape.z);z-=clampf(z,-shape.w,shape.w)
            if x*x+z*z>=r*r:return false
            _normal=n*z+Vector2(n.y,-n.x)*x
            return true
        dx-=clampf(dx,-o.z,o.z)
        dz-=clampf(dz,-o.w,o.w)
    else:r+=o.z
    if dx*dx+dz*dz>=r*r:return false
    _normal=Vector2(dx,dz)
    return true

func support(p:Vector2,r:=.31) -> float:
    var h:=ground(p)
    var through:=mouth(p,r)
    var key:=Vector2i(floori(p.x*.25),floori(p.y*.25))
    var cells:Dictionary=_buckets[zone]
    if not through and cells.has(key):
        var levels_here:Dictionary=lintels[zone]
        for o:Vector4 in cells[key]:
            if levels_here.has(o) and _contact(p,r,o):h=maxf(h,levels_here[o])
    if movable.has(key):
        for o:Vector4 in movable[key]:
            if caps.has(o) and _contact(p,r,o):h=maxf(h,caps[o])
    for box:Vector3 in cargo:
        if _contact(p,r,Vector4(box.x,box.z,.47,.47)):h=maxf(h,box.y+.96)
    return h

func valid(p:Vector2,r:float=.31,projectile:bool=false,feet:float=-999.,aquatic:=false) -> bool:
    _normal=Vector2.ZERO
    var through:=mouth(p,r)
    if through and not projectile and feet!=-999. and feet+1.61>sill.spot.y+joint.height:return false
    if zone==0:
        if absf(p.x)>LIMIT or absf(p.y)>LIMIT:return false
        if not projectile and not aquatic and ground(p)<0.04:return false
    else:
        var within:=false
        for rect in data.zones[zone].rooms:
            if p.x>rect[0]+r and p.y>rect[1]+r and p.x<rect[2]-r and p.y<rect[3]-r:
                within=true
                break
        if not within and not through:return false
        if zone==1 and is_locked and _contact(p,r,Vector4(.0,-17.58,3.36,.19)):return false
    if not projectile:
        for centre:Vector2 in occupied:
            if _contact(p,r,Vector4(centre.x,centre.y,.31,.0)):return false
    for fence:Vector4 in shutters:
        if _contact(p,r,fence):return false
    for box:Vector3 in cargo:
        if feet<box.y+.94 and _contact(p,r,Vector4(box.x,box.z,.47,.47)):return false
    var key:=Vector2i(floori(p.x*.25),floori(p.y*.25))
    if movable.has(key):
        for shape:Vector4 in movable[key]:
            if feet<caps.get(shape,INF)-.02 and _contact(p,r,shape):return false
    var colliders:Dictionary=_buckets[zone]
    if not through and colliders.has(key):
        var tops:Dictionary=lintels[zone]
        for obs:Vector4 in colliders[key]:
            if feet<tops.get(obs,INF)-.02 and _contact(p,r,obs):return false
    return true

func can_see(p:Vector2,to:Vector2) -> bool:
    var count:=ceili(p.distance_to(to)*2.3)
    for j in range(1,count-1):
        if not valid(p.lerp(to,float(j)/count),.01,true): return false
    return true

func trace(p:Vector3,q:Vector3,trim:=.18) -> bool:
    var dist:=p.distance_to(q)
    var n:=ceili(dist*3.67)
    for i in range(1,n):
        if dist*(1.-float(i)/n)<trim:break
        var point:=p.lerp(q,float(i)/n)
        var at:=Vector2(point.x,point.z)
        if not valid(at,.018,true,point.y) or ground(at)>point.y+.04:return false
    return true

func move(p:Vector2,velocity:Vector2,r:float=.31,feet:float=-999.,aquatic:=false) -> Vector2:
    var steps:=maxi(1,ceili(velocity.length()/.122))
    var dv:=velocity/steps
    for j in range(steps):
        var test:=p+dv
        var step:=maxf(feet,ground(p))+.32
        if valid(test,r,false,feet,aquatic) and ground(test)<step:
            p=test
            continue
        # Move up to contact, not a whole rejected substep short of it. The
        # residual follows the actual tangent even on a diagonal tree trunk.
        var lo:=.0
        var hi:=1.
        var normal:=_normal
        for i in range(5):
            var mid:=(lo+hi)*.5
            var at:=p+dv*mid
            if valid(at,r,false,feet,aquatic) and ground(at)<step:lo=mid
            else:hi=mid;normal=_normal
        p+=lo*dv
        var rest:=dv*(1.-lo)
        if normal.length_squared()>.000001:
            var along:=rest.slide(normal.normalized())
            if along.length_squared()<.000000001:continue
            test=p+along
            if valid(test,r,false,feet,aquatic) and ground(test)<step:
                p=test
                continue
        # Orthogonal room limits, shores and grade discontinuities do not
        # supply a hull normal. Do not let them absorb the parallel step.
        for axis in [Vector2(rest.x,.0),Vector2(.0,rest.y)]:
            if axis==Vector2.ZERO:continue
            test=p+axis
            if valid(test,r,false,feet,aquatic) and ground(test)<step:p=test
    return p

# Cluster in world space, not eye space. A source is written to every cell
# its largest flickering footprint intersects. Walking past a busier street
# cannot remove an unrelated lamp from the wall being looked at.
const LIGHT_BINS:=72
const LIGHT_STRIDE:=21
var light_page:ImageTexture
var _glints:=PackedVector4Array()
var _page_dirty:=true
var light_load:=0
var wake:=Vector4.ZERO
func _light_image() -> Image:
    var table:=Image.create_empty(LIGHT_BINS*LIGHT_STRIDE,LIGHT_BINS,false,Image.FORMAT_RGBAF)
    if joint:
        var other:int=joint.inner.zone if not zone else 0
        var beyond:=_illuminate(other,Image.create_empty(LIGHT_BINS*LIGHT_STRIDE,LIGHT_BINS,false,Image.FORMAT_RGBAF))
        if indoor_page==null:indoor_page=ImageTexture.create_from_image(beyond)
        else:indoor_page.update(beyond)
    _illuminate(zone,table)
    if light_page==null:light_page=ImageTexture.create_from_image(table)
    else:light_page.update(table)
    _page_dirty=false
    _last_camera=Vector3(999,999,999)
    return table

func _illuminate(area:int,table:Image) -> Image:
    var active:Array=_emitters[area].duplicate()
    for wick_data in lamps[area]:
        if wick_data.lit:active.append(wick_data.source)
    if area==zone:
        _glints=transient_lights.duplicate()
        for flare in _glints:active.append(flare)
    light_load=0
    for source:Vector4 in active:
        var radius:=absf(source.w)*1.11
        if radius<.001:continue
        var index:=Vector2(source.x+HALF,source.z+HALF)/6.
        var rr:=radius/6.
        var tint_r:=Color(source.x,source.y,source.z,source.w)
        for x in range(maxi(0,floori(index.x-rr)),mini(LIGHT_BINS,floori(index.x+rr)+1)):
            for z in range(maxi(0,floori(index.y-rr)),mini(LIGHT_BINS,floori(index.y+rr)+1)):
                var dx:=maxf(absf(x+.5-index.x)-.5,0.)
                var dz:=maxf(absf(z+.5-index.y)-.5,0.)
                if dx*dx+dz*dz>rr*rr:continue
                var u:=x*LIGHT_STRIDE
                var n:=int(table.get_pixel(u,z).r)+1
                if n>=LIGHT_STRIDE:continue
                light_load=maxi(light_load,n)
                table.set_pixel(u+n,z,tint_r)
                table.set_pixel(u,z,Color(n,0.,0.))
    return table

# The simulation reads all nearby sources on the CPU to calculate visibility.
func _nearby(location:Vector3):
    _closest.clear()
    for source:Vector4 in _emitters[zone]:
        if location.distance_squared_to(Vector3(source.x,source.y,source.z))<pow(absf(source.w)+3.,2.):_closest.append(source)
    for lamp in active_lamps:
        if lamp.lit and lamp.spot.distance_squared_to(location)<pow(absf(lamp.source.w)+3.,2.):_closest.append(lamp.source)
    for flare in transient_lights:_closest.append(flare)
    _last_camera=location

# One exposure every quarter-second, independent of render rate, input,
# navigation, collision tests and the simulation clock.
func exposure(clock:float) -> float:return floorf(clock*4.)*.25

func atmosphere_update(clock:float,lantern:float=0.,ward:float=0.,cast:float=0.):
    var pos:=camera.position
    if zone==0 or joint:_tree_cull()
    var intensity:=smoothstep(0.,.85,cos((time_of_day-12.)*PI/12.)+.42)
    night=1.-intensity
    sun=1.-smoothstep(.03,.31,absf(cos((time_of_day-12.)*PI/12.)))
    if not frontier:
        var view:=camera.global_position if joint else pos
        var citadel:=Vector2(view.x-23.,view.z+90.).length()
        var beacon:=Vector2(view.x-101.,view.z+95.).length()
        curse=0. if victory else maxf(1.-smoothstep(27.,117.,citadel),1.-smoothstep(17.,69.,beacon))
    var tick:=exposure(clock)
    var light_cycle:=Vector4(tick,snappedf(night,.015625),snappedf(curse,.015625),zone)
    var lift:=.97+.015*roundf(3.*sin(tick*.844))
    tint=Vector4(lantern*lift,ward,cast,snappedf(sun,.015625))
    if _page_dirty or _glints!=transient_lights:_light_image()
    if _last_camera.distance_squared_to(pos)>.36:_nearby(pos)
    var id:int=joint.inner.zone if joint else zone
    var back:Transform3D=levels[id].transform.affine_inverse() if id else Transform3D.IDENTITY
    var window:=Vector4.ZERO
    var normal:=Vector4.ZERO
    if joint:
        var e:Dictionary=joint.outer
        window=Vector4(e.spot.x,e.spot.y,e.spot.z,joint.width)
        var axis:Vector2=-e.out if zone else e.out
        normal=Vector4(axis.x,axis.y,joint.height,1.)
    var air:=light_cycle;air.w=.0
    var interior:=light_cycle;interior.w=id
    if frontier and id and not get("hall").get("links",{}):interior.w=6.
    if press==1:
        if joint or not zone:relief_pages[0].chart(self,0)
        if id:relief_pages[1].chart(self,id)
    for key in surface:
        var inner:bool=key>=INNER
        var mat:ShaderMaterial=surface[key]
        var peek:bool=inner!=(zone!=0)
        if peek and not joint:continue
        # The actual leaves swing through the cut. Only those two meshes
        # are exempt from it. Their light and survey still match their room.
        _reveal(mat,peek,Vector4.ZERO if key%INNER==1+100*HINGE else window,normal)
        mat.set_shader_parameter("cycle",interior if inner else air)
        if key%INNER in [14,15]:continue
        if press==1:
            var mask=relief_pages[1 if inner else 0]
            mat.set_shader_parameter("blockers",mask.page)
            mat.set_shader_parameter("block_frame",mask.frame)
        if inner:mat.set_shader_parameter("survey",back)
        mat.set_shader_parameter("shine",tint)
        if key==3:mat.set_shader_parameter("wake",wake)
        if key==26:mat.set_shader_parameter("cycle",Vector4(floorf(clock*16.)/16.,air.y,air.z,.0))
        if frontier and not inner:
            mat.set_shader_parameter("weather",weather)
            mat.set_shader_parameter("range_eye",range_eye)
        mat.set_shader_parameter("torches",indoor_page if peek else light_page)
        mat.set_shader_parameter("motes",flare_sources if not peek else _no_flare)
    _reveal(shade_inside,not zone,window,normal)
    _reveal(shade_mat,zone!=0,window,normal)
    _reveal(dust_mat,zone!=0,window,normal)
    _reveal(dust_inside,not zone,window,normal)
    dust_mat.set_shader_parameter("cycle",air)
    dust_inside.set_shader_parameter("cycle",interior)
    atmosphere.set_shader_parameter("cycle",air if joint else light_cycle)
    atmosphere.set_shader_parameter("sunset",tint.w)
    if frontier:atmosphere.set_shader_parameter("weather",weather)

var _no_flare:=PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO])
func _reveal(mat:ShaderMaterial,other:bool,window:Vector4,normal:Vector4):
    if other:normal.w=-1.
    mat.set_shader_parameter("jamb",window)
    mat.set_shader_parameter("reveal",normal)

var dust_mat:=ShaderMaterial.new()
var crows:Array[MeshInstance3D]=[]
var rotors:Array[Node3D]=[]
var shade_mat:=ShaderMaterial.new()
var stain:=PlaneMesh.new()

func add_details():
    var rng:=RandomNumberGenerator.new()
    rng.seed=34681
    shade_mat.shader=preload("res://shaders/ink.gdshader")
    shade_inside.shader=shade_mat.shader
    stain.size=Vector2.ONE
    dust_mat.shader=preload("res://shaders/embers.gdshader")
    dust_inside.shader=dust_mat.shader
    for i in range(levels.size()):
        var pts:=PackedVector3Array()
        var uv:=PackedVector2Array()
        var aux:=PackedVector2Array()
        var sparks:=[]
        for j in range(164):sparks.append([Vector3(rng.randf()*22.,rng.randf()*9.,rng.randf()*22.),0.])
        if frontier and i==0:
            for j in range(2356):sparks.append([Vector3(rng.randf()*24.,rng.randf()*11.,rng.randf()*24.),2.])
        for src in _emitters[i]:
            if src.w<0.0:continue
            for j in range(5):sparks.append([Vector3(src.x+rng.randf_range(-.17,.17),src.y+.18,src.z+rng.randf_range(-.15,.15)),1.])
        for info in sparks:
            var t:=rng.randf()*56.
            # Two quads folded into a tetrahedron: not a camera-facing mote.
            for k in [0,1,2,3,0,1,3,2]:
                var dir:Vector3=[Vector3.UP,Vector3(1,-1,0),Vector3(-.5,-1,.87),Vector3(-.5,-1,-.87)][k]
                # Wrap the origin, never individual vertices. Otherwise a
                # speck straddling a cell boundary stretches across the sky.
                pts.push_back(info[0])
                uv.push_back(Vector2(dir.x,dir.z))
                aux.push_back(Vector2(t,info[1]))
        var haze:=MeshInstance3D.new()
        haze.mesh=_make_mesh(pts,uv,aux)
        haze.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        haze.extra_cull_margin=293.
        haze.material_override=dust_mat if i==0 else dust_inside
        levels[i].add_child(haze)
    if frontier:return
    for i in range(15):crows.append(thing("bird0",Vector3.ZERO,rng.randf_range(.39,.91),8,0))

func shadow_marker(at:Vector3,radius:float=1.,id:int=-1) -> MeshInstance3D:
    var m:=MeshInstance3D.new()
    m.mesh=stain
    m.position=at+Vector3.UP*.043
    m.scale=Vector3.ONE*radius
    m.material_override=shade_mat if (zone if id<0 else id)==0 else shade_inside
    m.visibility_range_end=23.
    m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    levels[id if id>=0 else zone].add_child(m)
    return m

func world_beat(clock:float):
    dust_mat.set_shader_parameter("cycle",Vector4(exposure(clock),snappedf(night,.015625),snappedf(curse,.015625),zone))
    var t:=exposure(clock)
    if zone!=0 and not joint:return
    fauna.tick(self,clock)
    for m in rotors:m.rotation.z=t*.32
    for i in range(crows.size()):
        var bird:=crows[i]
        var j:=i%5
        var k:=i/5
        var anchor:Vector3=[Vector3(-13,24,39),Vector3(-76,12,3),Vector3(24,47,-63)][k]
        var turn:=t*(.079+.027*k)+j*.185+.12*sin(t*.13)
        bird.position=anchor+Vector3(25.*sin(turn),j*1.4+cos(t*.77+j),19.*cos(turn))
        var picture:int=[0,1,2,1,0,0,0][int(t*4.+.3*i)%7]
        bird.rotation.y=atan2(25.*cos(turn),-19.*sin(turn))
        bird.mesh=shape("bird"+str(picture))

func free_spot(p:Vector2,r:float=.31) -> Vector2:
    if valid(p,r):return p
    for n in range(1,22):
        for j in range(16):
            var d:=Vector2.DOWN.rotated(j*TAU/16.)
            var v:=p+d*.263*n
            if valid(v,r):return v
    return p
