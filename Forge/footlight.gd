extends SceneTree
## GPU regression. Translate the actual game camera 1.5 m parallel to a test
## span in the real campaign, at eye height. With an orthographic lens, aligning
## whole pixels reconstructs identical floor points without a resampling error.
## Inspect the old 3.8 m boundary *before* the two-dimensional ink/vignette pass.
func _init():
    run.call_deferred()

func run():
    var opts := OS.get_cmdline_user_args()
    var folder := opts[0]
    var g = load('res://valley.tscn').instantiate()
    g.testing = true
    root.add_child(g)
    g.set_process(false)
    var street := 'street' in opts
    if street:
        g.book.staged=false;g.book.no_disk=true
        g.book.create('Мостовая','Равенна')
    else:g.begin(false)
    await process_frame
    var w = g.land
    var cam: Camera3D = w.camera
    var road: MeshInstance3D
    var origin := Vector3(0, 8, 96)
    if street:
        # Use the actual artist's floor and shader, terrain normals and
        # clustered lights of a seeded town, not a synthetic test texture.
        origin = Vector3(.0, w.ground(Vector2(.0,9.)), 9.)
        road=w.chunks[w.origin].soil
        road.reparent(w,true)
        w.world_beat(5.0)
    else:
        road = MeshInstance3D.new()
        var slab := PlaneMesh.new()
        slab.size = Vector2(32, 32)
        road.mesh = slab
        road.material_override = w.material(0)
        w.add_child(road)
        road.position = origin
    w.levels[0].hide()
    var mat: ShaderMaterial = road.material_override
    w.time_of_day = 11.0
    cam.projection = Camera3D.PROJECTION_ORTHOGONAL
    cam.size = 13.5
    cam.rotation = Vector3(-PI/2, 0, 0)
    var failures := 0
    for on in [false, true]:
        var old: Image
        for i in 2:
            cam.position = origin + Vector3(-0.75+1.5*i, 1.625, 0)
            w.atmosphere_update(5.0)
            mat.set_shader_parameter('shine', Vector4(1.0 if on else 0.0, 0, 0, 0))
            for j in 2:
                await process_frame
                await RenderingServer.frame_post_draw
            var image: Image = g.screen.get_texture().get_image()
            image.save_png(folder.path_join(('lit' if on else 'day')+str(i)+'.png'))
            if i == 0:
                old = image
                continue
            var moved := 0
            var fixed := 0
            var step_px := image.get_height()/9
            for y in range(-step_px, step_px):
                for x in range(-step_px*2, step_px*2):
                    var p := Vector2(x+0.5, y+0.5)*1.5/step_px
                    var r := Vector3(p.x, 1.625, p.y).length()
                    var s := Vector3(p.x-1.5, 1.625, p.y).length()
                    if minf(r,s) >= 3.78 or maxf(r,s) <= 3.82: continue
                    var col := Vector2i(x+image.get_width()/2,y+image.get_height()/2)
                    var a := old.get_pixelv(col)
                    var b := image.get_pixelv(col-Vector2i(step_px,0))
                    if abs(a.r8-b.r8)+abs(a.g8-b.g8)+abs(a.b8-b.b8)>6: moved+=1
                    else: fixed+=1
            print('lamp=',on,' 3.8m crossing, same world texel: ', moved,' changes over 6 codes / ',fixed+moved)
            if fixed+moved<500 or (moved>fixed*0.03 if not on else moved<fixed): failures+=1
    g.free()
    quit(0 if not failures or 'baseline' in opts else 1)
