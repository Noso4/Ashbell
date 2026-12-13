extends Node3D
## Loads native, indexed Godot meshes. 32 m cells keep flowers off the GPU when out of sight.
const GROUND = preload("res://shaders/world.gdshader")
const HALO = preload("res://shaders/halo.gdshader")
const HEAVEN = preload("res://shaders/sky.gdshader")
const CUTOUTS = preload("res://art/things.png")
const TILES = preload("res://art/tiles.png")
const SKY = preload("res://art/sky.png")
const FIELD = preload("res://art/field.png")
const GRID := 193
var camera := Camera3D.new()
var data: Dictionary
var frames: Dictionary
var levels: Array[Node3D] = []
var zone := 0
var surface := {}
var heightmap := PackedFloat32Array()
var geometry := {}
var atmosphere := ShaderMaterial.new()
var indices := PackedInt32Array()
var _buckets := []
var _emitters := []
var is_locked := true
var time_of_day := 10.0
var sun := 0.0
var night := 0.0
var curse := 0.0
var victory := false
var near_lights := PackedVector4Array()
var flare_sources := PackedVector4Array()
var _last_camera := Vector3(999,999,999)
var _closest := []
var tint := Vector4.ZERO

func create_world() -> void:
    data=JSON.parse_string(FileAccess.get_file_as_string("res://world/map.json"))
    frames=JSON.parse_string(FileAccess.get_file_as_string("res://art/things.json"))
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
                    if not table.has(id): table[id]=[]
                    table[id].append(Vector4(obs[0],obs[1],obs[2],obs[3]))
        _buckets.append(table)
        _emitters.append([])
    for a in data.lights:
        _emitters[int(a[0])].append(Vector4(a[1],a[2],a[3],a[4]))
    near_lights.resize(8)
    flare_sources.resize(3)
    add_child(camera)
    camera.current=true
    camera.fov=63.0
    camera.near=.045
    camera.far=490.
    var env:=Environment.new()
    atmosphere.shader=HEAVEN
    atmosphere.set_shader_parameter("ridge",SKY)
    atmosphere.set_shader_parameter("storm",preload("res://art/storm.png"))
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

func material(kind:int) -> ShaderMaterial:
    if surface.has(kind): return surface[kind]
    var mat:=ShaderMaterial.new()
    if kind==4 or kind==14 or kind==15:
        mat.shader=HALO
    else:
        mat.shader=GROUND
        mat.set_shader_parameter("tiles",TILES)
        mat.set_shader_parameter("field",FIELD)
        mat.set_shader_parameter("figures",CUTOUTS)
        mat.set_shader_parameter("ridge",SKY)
    mat.set_shader_parameter("mode",kind)
    surface[kind]=mat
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

func _unpack_world() -> void:
    var archive:=FileAccess.get_file_as_bytes("res://world/valley.dat")
    var buf:=archive.slice(4).decompress(archive.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
    var k:=GRID*GRID*4
    heightmap=buf.slice(0,k).to_float32_array()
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
        if limit>0: obj.visibility_range_end=limit+13.
        if kind>1: obj.extra_cull_margin=13.0 if limit>=121 else 4.0
        levels[id].add_child(obj)
    assert(k==buf.size())

func shape(key:String) -> ArrayMesh:
    if geometry.has(key): return geometry[key]
    var a:=Vector2.ZERO
    var b:=Vector2.ONE
    var width:=.5
    var low:=0.
    var high:=1.
    if key=="halo":
        low=-.5
        high=.5
    elif key=="gate":
        a=Vector2(4,4)/8.0
        b=a+Vector2(2,.999)
        width=.42
    else:
        var f:Array=frames[key]
        a=(Vector2(f[0],f[1])+Vector2.ONE*.18)/Vector2(1536,1920)
        b=(Vector2(f[0]+f[2],f[1]+f[3])-Vector2.ONE*.18)/Vector2(1536,1920)
        width=.5*f[2]/f[3]
    var uv:=PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)])
    var uv2:=PackedVector2Array([Vector2(-width,high),Vector2(width,high),Vector2(width,low),Vector2(-width,low)])
    var pts:=PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
    if key=="gate":
        pts=PackedVector3Array([Vector3(-3.31,8,0),Vector3(3.31,8,0),Vector3(3.31,0,0),Vector3(-3.31,0,0)])
        uv=PackedVector2Array([Vector2.ZERO,Vector2(1.99,0),Vector2(1.99,.999),Vector2(0,.999)])
        uv2.fill(Vector2(36,1))
    geometry[key]=_make_mesh(pts,uv,uv2)
    return geometry[key]

func thing(key:String,pt:Vector3,height:float=1.,kind:int=8,id:int=-1) -> MeshInstance3D:
    var m:=MeshInstance3D.new()
    m.mesh=shape(key)
    m.material_override=material(kind)
    m.position=pt
    m.scale=Vector3.ONE*height
    m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    m.extra_cull_margin=1.5+height
    m.visibility_range_end=88. if key.begins_with("bird") else 57.
    levels[zone if id<0 else id].add_child(m)
    return m

func set_zone(id:int):
    zone=id
    for i in range(levels.size()): levels[i].visible=i==id
    _last_camera=Vector3(999,999,999)

func ground(p:Vector2) -> float:
    if zone!=0:
        if zone==3 and p.y< -29.2 and absf(p.x)<9.84:
            return clampf((-p.y-29.2)*.34+.09,0.,1.6)
        return 0.0
    var gx:=clampf((p.x+144.)/1.5,0.,191.9999)
    var gz:=clampf((p.y+144.)/1.5,0.,191.9999)
    var idx:=int(gz)*GRID+int(gx)
    var u:=gx-int(gx)
    var v:=gz-int(gz)
    var h:=heightmap[idx]
    if u<v: h+=(heightmap[idx+GRID]-h)*v+(heightmap[idx+GRID+1]-heightmap[idx+GRID])*u
    else: h+=(heightmap[idx+1]-h)*u+(heightmap[idx+GRID+1]-heightmap[idx+1])*v
    if absf(p.y-22.0)<27.:
        for bridge in data.bridges:
            if absf(p.x-bridge[0])<bridge[2] and absf(p.y-bridge[1])<bridge[3]: return maxf(h,bridge[4])
    return h

func valid(p:Vector2,r:float=.31,projectile:bool=false) -> bool:
    if zone==0:
        if absf(p.x)>129.2 or absf(p.y)>129.2: return false
        if not projectile and ground(p)<0.04: return false
    else:
        var within:=false
        for rect in data.zones[zone].rooms:
            if p.x>rect[0]+r and p.y>rect[1]+r and p.x<rect[2]-r and p.y<rect[3]-r:
                within=true
                break
        if not within: return false
        if zone==1 and is_locked and absf(p.y+17.58)<.19+r: return false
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

func move(p:Vector2,velocity:Vector2,r:float=.31) -> Vector2:
    var steps:=maxi(1,ceili(velocity.length()/.136))
    var dv:=velocity/steps
    for j in range(steps):
        var test:=p+dv
        if valid(test,r) and ground(test)-ground(p)<.32:
            p=test
        else:
            var tx:=p+Vector2(dv.x,0.)
            if valid(tx,r) and ground(tx)-ground(p)<.32: p=tx
            var tz:=p+Vector2(0.,dv.y)
            if valid(tz,r) and ground(tz)-ground(p)<.32: p=tz
    return p

func _nearby(location:Vector3):
    _closest.clear()
    var priority:=[]
    for source:Vector4 in _emitters[zone]:
        var d:=location.distance_to(Vector3(source.x,source.y,source.z))-.51*absf(source.w)
        if d>34.: continue
        var j:=priority.bsearch(d)
        if j>=8:continue
        priority.insert(j,d)
        _closest.insert(j,source)
        if priority.size()>8:
            priority.pop_back()
            _closest.pop_back()
    _last_camera=location

func atmosphere_update(clock:float,lantern:float=0.,ward:float=0.,cast:float=0.):
    var pos:=camera.position
    var intensity:=smoothstep(0.,.85,cos((time_of_day-12.)*PI/12.)+.42)
    night=1.-intensity
    sun=1.-smoothstep(.03,.31,absf(cos((time_of_day-12.)*PI/12.)))
    var citadel:=Vector2(pos.x-23.,pos.z+90.).length()
    var beacon:=Vector2(pos.x-101.,pos.z+95.).length()
    curse=0. if victory else maxf(1.-smoothstep(27.,117.,citadel),1.-smoothstep(17.,69.,beacon))
    var light_cycle:=Vector4(clock,night,curse,zone)
    tint=Vector4(lantern,ward,cast,sun)
    if _last_camera.distance_squared_to(pos)>.91: _nearby(pos)
    for j in range(8):
        if j<_closest.size():
            var m:Vector4=_closest[j]
            var r:=m.x+m.z
            m.w*=1.+.042*sin(clock*7.+r)+.039*cos(r*.68+clock*10.8)+.021*sin(clock*19.5+r*1.81)
            near_lights[j]=m
        else: near_lights[j]=Vector4.ZERO
    for key in surface:
        var mat:ShaderMaterial=surface[key]
        mat.set_shader_parameter("cycle",light_cycle)
        mat.set_shader_parameter("shine",tint)
        if key!=4 and key!=14 and key!=15:
            mat.set_shader_parameter("lights",near_lights)
            mat.set_shader_parameter("motes",flare_sources)
    atmosphere.set_shader_parameter("cycle",light_cycle)
    atmosphere.set_shader_parameter("sunset",sun)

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
            for coord in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
                pts.push_back(info[0])
                uv.push_back(coord)
                aux.push_back(Vector2(t,info[1]))
        var haze:=MeshInstance3D.new()
        haze.mesh=_make_mesh(pts,uv,aux)
        haze.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        haze.extra_cull_margin=188.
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

func world_beat(t:float):
    dust_mat.set_shader_parameter("cycle",Vector4(t,night,curse,zone))
    if zone!=0:return
    for m in rotors:m.rotation.z=t*.32
    for i in range(crows.size()):
        var bird:=crows[i]
        var j:=i%5
        var k:=i/5
        var anchor:Vector3=[Vector3(-13,24,39),Vector3(-76,12,3),Vector3(24,47,-63)][k]
        var turn:=t*(.079+.027*k)+j*.185+.12*sin(t*.13)
        bird.position=anchor+Vector3(25.*sin(turn),j*1.4+cos(t*.77+j),19.*cos(turn))
        var picture:int=[0,1,2,1,0,0,0][int(t*8.+.3*i)%7]
        bird.mesh=shape("bird"+str(picture))

func free_spot(p:Vector2,r:float=.31) -> Vector2:
    if valid(p,r):return p
    for n in range(1,22):
        for j in range(16):
            var d:=Vector2.DOWN.rotated(j*TAU/16.)
            var v:=p+d*.263*n
            if valid(v,r):return v
    return p
