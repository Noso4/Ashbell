extends Node3D
## Loads native, indexed Godot meshes. Spatial cells keep off-screen flowers out of the draw list.
const GROUND = preload("res://shaders/world.gdshader")
const HALO = preload("res://shaders/halo.gdshader")
const HEAVEN = preload("res://shaders/sky.gdshader")
var players_tex:ImageTexture
var floor_plate:ImageTexture
const TILES = preload("res://art/tiles.png")
const FIELD = preload("res://art/field.png")
const GRID := 289
const HALF := 216.0
const LIMIT := 202.0
var camera := Camera3D.new()
var data: Dictionary
var frames: Dictionary
var levels: Array[Node3D] = []
var zone := 0
var surface := {}
var heightmap := PackedFloat32Array()
var atmosphere := ShaderMaterial.new()
var indices := PackedInt32Array()
var _buckets := []
var sills:Dictionary={}
var _emitters := []
var is_locked := true
var movable:=[]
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

# A portrait is four idle cels. Translate alpha indices into the same cloth,
# hair and skin ramps used by the model maker. Do this once per conversation partner.
var portraits:Dictionary={}
var fabric:Image
var livery:Dictionary
func portrait(a:Dictionary) -> ImageTexture:
    if portraits.has(a.id):return portraits[a.id]
    var image:=fabric.get_region(Rect2i(8*72,a.style*312,4*72,104))
    for y in range(104):
        for x in range(288):
            var key:=image.get_pixel(x,y).a8-208
            if key>=0 and key<21:image.set_pixel(x,y,fabric.get_pixel(key,1872+a.dye))
    portraits[a.id]=ImageTexture.create_from_image(image)
    return portraits[a.id]

func _atlas(filename:String) -> ImageTexture:
    var sheet:=Image.new()
    if sheet.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/"+filename))!=OK:
        push_error("Missing animation atlas: "+filename)
        return null
    if filename=="citizens.png":
        fabric=sheet
        livery=JSON.parse_string(FileAccess.get_file_as_string("res://art/livery.json"))
        return ImageTexture.create_from_image(sheet)
    sheet.fix_alpha_edges()
    return ImageTexture.create_from_image(sheet)

func create_world() -> void:
    data=JSON.parse_string(FileAccess.get_file_as_string("res://world/map.json"))
    assert(data.grid==GRID and data.radius==HALF and data.limit==LIMIT)
    frames=JSON.parse_string(FileAccess.get_file_as_string("res://art/things.json"))
    clips=JSON.parse_string(FileAccess.get_file_as_string("res://art/players.json"))
    # UI portraits only. All in-world figures are solids.
    players_tex=_atlas("players.png")
    _atlas("citizens.png")
    for area in data.zones:
        var node:=Node3D.new()
        add_child(node)
        node.visible=int(area.id)==0
        node.name="Valley" if area.id==0 else "Vault_"+str(area.id)
        levels.append(node)
        var table:={}
        for obs in area.obs:
            var w:float=obs[2]+.8
            var depth:float=(obs[3] if obs[3]>0.0 else obs[2])+.8
            for x in range(floori((obs[0]-w)*.25),floori((obs[0]+w)*.25)+1):
                for z in range(floori((obs[1]-depth)*.25),floori((obs[1]+depth)*.25)+1):
                    var id:=Vector2i(x,z)
                    if area.id==0 and obs[4]<9. and obs[3]==0.:
                        if not sills.has(id):sills[id]=[]
                        sills[id].append(Vector4(obs[0],obs[1],obs[2],obs[4]))
                        continue
                    if not table.has(id): table[id]=[]
                    table[id].append(Vector4(obs[0],obs[1],obs[2],obs[3]))
        _buckets.append(table)
        _emitters.append([])
    for a in data.lights:
        _emitters[int(a[0])].append(Vector4(a[1],a[2],a[3],a[4]))
    field_sample=FIELD.get_image()
    field_sample.resize(864,864,Image.INTERPOLATE_BILINEAR)
    for i in range(levels.size()):lamps.append([])
    flare_sources.resize(3)
    add_child(camera)
    camera.current=true
    camera.keep_aspect=Camera3D.KEEP_HEIGHT
    camera.near=.045
    camera.far=490.
    var env:=Environment.new()
    atmosphere.shader=HEAVEN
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
    _unpack_world()
    _unpack_objects()
    _grow()
    _sow()
    _hang_lights()
    set_zone(0)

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
        e.body.material_override=carvings[shape_key].material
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

func material(kind:int,pose_id:=0,pose:=Vector4.ZERO) -> ShaderMaterial:
    var slot:=kind+pose_id*100
    if surface.has(slot): return surface[slot]
    var mat:=ShaderMaterial.new()
    if kind==14 or kind==15:
        mat.shader=HALO
    else:
        mat.shader=GROUND
        mat.set_shader_parameter("motion",pose)
        mat.set_shader_parameter("floor_plate",floor_plate)
        if kind in [6,16,22]:mat.set_shader_parameter("tier_scale",1.68 if swift else 1.)
        mat.set_shader_parameter("wash",preload("res://art/washes.png"))
        mat.set_shader_parameter("tiles",TILES)
        mat.set_shader_parameter("brush",preload("res://art/marks.png"))
        mat.set_shader_parameter("leafinks",preload("res://art/leafinks.png"))
        mat.set_shader_parameter("field",FIELD)
        mat.set_shader_parameter("span",2.*HALF)
        if kind==22:mat.set_shader_parameter("figures",preload("res://art/tufts.png"))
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
        else: obj.material_override=material(kind)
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
    var rise:=1.53+.27*sin(p.x*.191+p.z*.316)+(.21 if fir else .0)
    if size<.65:rise=minf(rise,1.35)
    var height:=size*rise
    var width:=size*1.086
    if p.z<15. and p.z> -62.:
        var gap:=absf(p.x-(7.-.19*p.z))
        var corridor:=1.-smoothstep(6.1,10.,gap+.138*p.z)
        var west:=1.-smoothstep(5.,10.,absf(p.x+4.+.32*p.z))
        var prune:=maxf(corridor,west*.81)
        var limit:=.477-.0034*p.z+.068*sin(p.x*2.41+p.z*.217)
        height=lerpf(height,minf(height,limit),prune)
        width=lerpf(width,minf(width,.84*limit+.163),prune)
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
        carvings[key]={"mesh":mesh,"material":material(kind),"reach":reach}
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
        obj.material_override=form.material
        if id==0:obj.visibility_range_end=form.reach+27.
        levels[id].add_child(obj)
    assert(k==buf.size())

func model(key:String,p:Vector3,size:float=1.,id:int=-1) -> MeshInstance3D:
    var spec:Dictionary=carvings[key]
    var m:=MeshInstance3D.new()
    m.mesh=spec.mesh
    m.material_override=spec.material
    m.position=p
    m.scale=Vector3.ONE*size
    m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    m.visibility_range_end=spec.reach
    levels[zone if id<0 else id].add_child(m)
    return m

# Two-dimensional drawings are confined to the dialogue panel.
var clips:Dictionary={}
func cel(clip:String,index:int) -> Array:
    var seq:Array=clips[clip]
    return seq[posmod(index,seq.size())]

# A small pose cache shared by different costumes. Never rebuild the geometry
# on a change of view, nor turn a figure towards a camera for presentation.
const CEL_COUNT={"wait":4,"speak":4,"advance":8,"flap":6,"hurt":2,"summon":5,"release":5,"fade":8}
const CEL_BANK={"wait":1,"speak":5,"advance":9,"flap":17,"hurt":23,"summon":25,"release":30,"fade":35}
func gesture(actor:MeshInstance3D,clip:String,index:int,kind:=18):
    var frame:=posmod(index,CEL_COUNT[clip])
    var id:int=CEL_BANK[clip]+frame
    var slot:=kind+100*id
    if surface.has(slot):
        if actor.material_override!=surface[slot]:actor.material_override=surface[slot]
        return
    var move:=Vector4.ZERO # stride, gesture, breath, dissolve
    match clip:
        "wait":move.z=[.0,1.,.0,-.65][frame]
        "speak":
            move.y=[.15,.38,.56,.31][frame]
            move.z=[.0,1.,.0,-1.][frame]
        "advance":
            move.x=sin(frame*PI*.25)
            move.z=absf(move.x)
        "flap":move.x=sin(frame*PI/3.)
        "hurt":move.y=-.31 if frame==0 else -.19;move.z=-2.
        "summon":move.y=.12+.21*frame;move.z=frame*.46
        "release":move.y=.96-.2*frame;move.z=-2.8+frame*.57
        "fade":move.w=frame/7.;move.y=-.36
    actor.material_override=material(kind,id,move)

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
    m.material_override=material(kind)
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
var sward_count:=0
func _sow():
    var file:=FileAccess.get_file_as_bytes('res://world/sward.dat')
    var bytes:=file.slice(4).decompress(file.decode_u32(0),FileAccess.COMPRESSION_ZSTD)
    assert(bytes.slice(0,4).get_string_from_ascii()=='SOD1')
    # A bent fan. The ridge has real depth; both ends keep the bearing
    # authored in the field, including on an orbit around the clump.
    var corners:=PackedVector3Array([Vector3(-.5,1,-.08),Vector3(.0,1,.18),Vector3(.0,0,.18),Vector3(-.5,0,-.08),
        Vector3(.0,1,.18),Vector3(.5,1,-.08),Vector3(.5,0,-.08),Vector3(.0,0,.18)])
    var uvs:=PackedVector2Array([Vector2.ZERO,Vector2(.5,0.),Vector2(.5,1.),Vector2.DOWN,Vector2(.5,0.),Vector2.RIGHT,Vector2.ONE,Vector2(.5,1.)])
    var brushstroke:=_make_mesh(corners,uvs,uvs)
    var offset:=4
    while offset<bytes.size():
        var count:=bytes.decode_u32(offset)
        var x:=bytes.decode_float(offset+4)
        var z:=bytes.decode_float(offset+8)
        offset+=12
        var patch:=MultiMesh.new()
        patch.transform_format=MultiMesh.TRANSFORM_3D
        patch.use_custom_data=true
        patch.mesh=brushstroke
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
        blades.append(obj)
        levels[0].add_child(obj)
    assert(offset==bytes.size())

# 36,525 wildflowers, grass clumps and sheaves, not 36,525 scene nodes.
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
                        high.set_instance_transform(n,plant)
                        n+=1
                    else:
                        low.set_instance_transform(m,plant)
                        m+=1
        high.visible_instance_count=n
        low.visible_instance_count=m

func _tree_cull():
    var eye:=camera.position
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
                var color:Color=grove.data[j]
                color.b=level*.25
                color.a=.5 if shrubs else 1.
                mult.set_instance_transform(next,grove.bases[j])
                mult.set_instance_custom_data(next,color)
                counts[level]+=1
        for i in range(grove.lod.size()):grove.lod[i].visible_instance_count=counts[i]

func set_zone(id:int):
    zone=id
    decks=data.zones[id].get("decks",[])
    active_lamps=lamps[id]
    _page_dirty=true
    cargo.clear()
    shutters.clear()
    transient_lights.clear()
    for i in range(levels.size()): levels[i].visible=i==id
    _last_camera=Vector3(999,999,999)
    last_eye=_last_camera

func ground(p:Vector2) -> float:
    var m:=_base_ground(p)
    for deck in decks:
        if absf(p.x-deck[0])<=deck[2] and absf(p.y-deck[1])<=deck[3]+.01:
            m=maxf(m,deck[4]-deck[5]*clampf(.5+(p.y-deck[1])/(2.*deck[3]),0.,1.))
    return m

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

func rail_top(p:Vector2,r:float) -> float:
    if zone!=0:return -999.
    var key:=Vector2i(floori(p.x*.25),floori(p.y*.25))
    if not sills.has(key):return -999.
    var h:=-999.
    for item:Vector4 in sills[key]:
        var at:=Vector2(item.x,item.y)
        if p.distance_squared_to(at)<(item.z+r)*(item.z+r):h=maxf(h,ground(at)+item.w)
    return h

func support(p:Vector2,r:=.29) -> float:
    var h:=maxf(ground(p),rail_top(p,r))
    for box:Vector3 in cargo:
        if absf(box.x-p.x)<r+.47 and absf(box.z-p.y)<r+.47:h=maxf(h,box.y+.96)
    return h

func valid(p:Vector2,r:float=.31,projectile:bool=false,feet:float=-999.,aquatic:=false) -> bool:
    if zone==0:
        if absf(p.x)>LIMIT or absf(p.y)>LIMIT: return false
        if not projectile and not aquatic and ground(p)<0.04:return false
        if feet<rail_top(p,r)-.024:return false
    else:
        var within:=false
        for rect in data.zones[zone].rooms:
            if p.x>rect[0]+r and p.y>rect[1]+r and p.x<rect[2]-r and p.y<rect[3]-r:
                within=true
                break
        if not within: return false
        if zone==1 and is_locked and absf(p.y+17.58)<.19+r: return false
    if not projectile:
        for centre:Vector2 in occupied:
            if p.distance_squared_to(centre)<(.31+r)*(.31+r):return false
    for shape:Vector4 in movable:
        if absf(p.x-shape.x)<shape.z+r and absf(p.y-shape.y)<shape.w+r:return false
    for fence:Vector4 in shutters:
        if absf(p.x-fence.x)<fence.z+r and absf(p.y-fence.y)<fence.w+r:return false
    for box:Vector3 in cargo:
        if feet<box.y+.91 and absf(box.x-p.x)<r+.47 and absf(box.z-p.y)<r+.47:return false
    var key:=Vector2i(floori(p.x*.25),floori(p.y*.25))
    var colliders:Dictionary=_buckets[zone]
    if colliders.has(key):
        for obs:Vector4 in colliders[key]:
            var dx:=absf(p.x-obs.x)
            var dz:=absf(p.y-obs.y)
            if dx>=obs.z+r: continue
            if obs.w>0.:
                if dz<obs.w+r:return false
            elif dx*dx+dz*dz<(obs.z+r)*(obs.z+r):return false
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
    var steps:=maxi(1,ceili(velocity.length()/.136))
    var dv:=velocity/steps
    for j in range(steps):
        var test:=p+dv
        var step:=maxf(feet,ground(p))+.32
        if valid(test,r,false,feet,aquatic) and ground(test)<step:
            p=test
        else:
            var tx:=p+Vector2(dv.x,0.)
            if valid(tx,r,false,feet,aquatic) and ground(tx)<step: p=tx
            var tz:=p+Vector2(0.,dv.y)
            if valid(tz,r,false,feet,aquatic) and ground(tz)<step: p=tz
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
    var active:Array=_emitters[zone].duplicate()
    for wick_data in active_lamps:
        if wick_data.lit:active.append(wick_data.source)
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
    if light_page==null:light_page=ImageTexture.create_from_image(table)
    else:light_page.update(table)
    _page_dirty=false
    _last_camera=Vector3(999,999,999)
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
    if zone==0:_tree_cull()
    var intensity:=smoothstep(0.,.85,cos((time_of_day-12.)*PI/12.)+.42)
    night=1.-intensity
    sun=1.-smoothstep(.03,.31,absf(cos((time_of_day-12.)*PI/12.)))
    var citadel:=Vector2(pos.x-23.,pos.z+90.).length()
    var beacon:=Vector2(pos.x-101.,pos.z+95.).length()
    curse=0. if victory else maxf(1.-smoothstep(27.,117.,citadel),1.-smoothstep(17.,69.,beacon))
    var tick:=exposure(clock)
    var light_cycle:=Vector4(tick,snappedf(night,.015625),snappedf(curse,.015625),zone)
    var lift:=.97+.015*roundf(3.*sin(tick*.844))
    tint=Vector4(lantern*lift,ward,cast,snappedf(sun,.015625))
    if _page_dirty or _glints!=transient_lights:_light_image()
    if _last_camera.distance_squared_to(pos)>.36:_nearby(pos)
    for key in surface:
        var mat:ShaderMaterial=surface[key]
        mat.set_shader_parameter("cycle",light_cycle)
        if key!=14 and key!=15:mat.set_shader_parameter("shine",tint)
        if key==3:mat.set_shader_parameter("wake",wake)
        if key!=14 and key!=15:
            mat.set_shader_parameter("torches",light_page)
            mat.set_shader_parameter("motes",flare_sources)
    atmosphere.set_shader_parameter("cycle",light_cycle)
    atmosphere.set_shader_parameter("sunset",tint.w)

var dust_mat:=ShaderMaterial.new()
var crows:Array[MeshInstance3D]=[]
var rotors:Array[MeshInstance3D]=[]
var shade_mat:=ShaderMaterial.new()
var stain:=PlaneMesh.new()

func add_details():
    var rng:=RandomNumberGenerator.new()
    rng.seed=34681
    shade_mat.shader=preload("res://shaders/ink.gdshader")
    stain.size=Vector2.ONE
    dust_mat.shader=preload("res://shaders/embers.gdshader")
    for i in range(levels.size()):
        var pts:=PackedVector3Array()
        var uv:=PackedVector2Array()
        var aux:=PackedVector2Array()
        var sparks:=[]
        for j in range(164):sparks.append([Vector3(rng.randf()*22.,rng.randf()*9.,rng.randf()*22.),0.])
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
        haze.material_override=dust_mat
        levels[i].add_child(haze)
    for i in range(15):crows.append(thing("bird0",Vector3.ZERO,rng.randf_range(.39,.91),8,0))

func shadow_marker(at:Vector3,radius:float=1.,id:int=-1) -> MeshInstance3D:
    var m:=MeshInstance3D.new()
    m.mesh=stain
    m.position=at+Vector3.UP*.043
    m.scale=Vector3.ONE*radius
    m.material_override=shade_mat
    m.visibility_range_end=23.
    m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    levels[id if id>=0 else zone].add_child(m)
    return m

func world_beat(clock:float):
    dust_mat.set_shader_parameter("cycle",Vector4(exposure(clock),snappedf(night,.015625),snappedf(curse,.015625),zone))
    var t:=exposure(clock)
    if zone!=0:return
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
