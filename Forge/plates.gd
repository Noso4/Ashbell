# Recreate the same campaign views on 4.0, 5.0, 6.0, 7.0 and 8.0, e.g.:
# godot --path Ashbell -s ../Forge/plates.gd -- "$PWD/.cache/plates"
extends SceneTree

# Key, zone, X, Z, yaw, pitch (radians), local hour. Height comes from the
# actual ground in each build, so a change of support also shows in the log.
const VIEWS := [
    ["alders",    0,    3.00,  32.00,  0.000,  0.143, 10.30],
    ["street",    0,   -0.74, 101.34, -0.019,  0.070, 10.60],
    ["road",      0,    1.20,  94.50,  0.000, -0.450, 10.80],
    ["fast",      0,   -0.74, 101.34, -0.019,  0.070, 10.60],
    ["meadow",    0,  -10.00,  31.00, -0.260,  0.173, 10.30],
    ["farm",      0,  -63.00,  72.00, -1.420, -0.062, 10.30],
    ["night",     0,   -0.64, 101.00, -0.025,  0.100, 22.15],
    ["rada",      0,   -0.74,  77.90,  0.490, -0.158, 10.10],
    ["rada_side", 0,    0.43,  75.40,  1.600, -0.139, 10.10],
    ["widow",     2,    0.00, -10.00,  0.000, -0.072, 10.10],
    ["tomb",      1,    0.00,  21.00,  0.000,  0.083, 10.10],
    ["king",      3,    0.50, -17.00,  0.000,  0.160, 20.10],
    ["sea",       0, -156.00,  95.00,  0.000,  0.120, 21.30],
    ["saint",     0,    3.02,  20.90, -0.041,  0.160, 13.40],
    ["moonrise",  0,    3.00,  32.00,  0.000,  0.175, 21.40],
    ["dusk",      0,   -0.74, 101.34, -0.019,  0.070, 18.27],
]

func _init():
    run.call_deferred()

func run():
    var args := OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.size() != 1 or not args[0].is_absolute_path():
        printerr("A graphics display and an absolute output directory after -- are required.")
        quit(2)
        return
    var folder := args[0]
    if DirAccess.make_dir_recursive_absolute(folder) != OK:
        printerr("Cannot create ", folder)
        quit(2)
        return
    seed(452)
    var g = load("res://valley.tscn").instantiate()
    g.testing = true
    root.add_child(g)
    g.set_process(false)
    var world = g.land
    g.begin(false)
    await process_frame
    var errors := 0
    for row in VIEWS:
        var key: String = row[0]
        g.lamp = false
        g.photo = false
        if key == "fast": g.command("pixels")
        world.time_of_day = row[6]
        g.watch.load_state({})
        g._relocate(row[1], Vector2(row[2], row[3]), row[4], row[5])
        g.clock = 4.3
        g.real_time = 5.9
        g.bag.banner_time = 0.0
        g.tip_timer = 0.0
        g.fade = 0.0
        g.place_time = 0.0
        g.save_flash = 0.0
        g.toast_time = 0.0
        g.animate_entities()
        world.world_beat(g.clock)
        world.atmosphere_update(g.clock)
        g._detect()
        g.ui.queue_redraw()
        # Flush the nested viewports before reading either layer.
        for frame in range(2):
            await process_frame
            await RenderingServer.frame_post_draw
        var ink: Image = g.plate.get_texture().get_image()
        var hud: Image = root.get_texture().get_image()
        if ink.get_size() != (g.screen.size if 'lens' in g else Vector2i(384, 216)) or g.swift != (key == "fast"): errors += 1
        if ink.save_png(folder.path_join(key + ".png")) != OK: errors += 1
        if hud.save_png(folder.path_join(key + "-hud.png")) != OK: errors += 1
        print("camera ", key, ": ", world.camera.position, " turn=", world.camera.rotation,
            " fov=", world.camera.fov, " hour=", world.time_of_day)
        if key == "fast":
            g.command("pixels")
            g.command("pixels")
    g.free()
    quit(0 if errors == 0 else 1)
