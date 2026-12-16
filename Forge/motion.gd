# 9.0 · Ten live takes at 24 Hz. The locations and hours are set at each
# cut; the player moves at normal speed with the controller. Only the last
# change in daylight is accelerated. No profile on disk is read or changed.
# godot --path Ashbell --write-movie /absolute/path/take.png --fixed-fps 24 -s ../Forge/motion.gd
extends SceneTree

const DT := 1.0 / 24.0
const FRAMES := [74, 68, 68, 63, 54, 84, 68, 65, 79, 97]
var game
var world
var proof := ""
var problems := 0
var target: Dictionary
var herd: Array
var yaw: float
var walked := false
var sight: Vector3
var goal: Vector2
var latched := false
const Hill = preload("res://code/highlands.gd")
const Chart = preload("res://code/strata.gd")

func _init():
    run.call_deferred()

func place(address: Vector2i):
    game.combat.cancel()
    game.watch.clear_record()
    game.menu("play")
    assert(not world.zone)
    if world.origin != address: game.atlas._slide(address)
    while world.pending: world.look_ahead()

func find_item(kind: String) -> Dictionary:
    for e in game.entities:
        if e.k == kind and (world.zone or e.site.cell == world.origin): return e
    return {}

func stand(point: Vector2, facing: float, tilt: float, hour: float, photo := true):
    game.pad.reset()
    game.lamp = false
    game.low = false
    game.photo = photo
    world.time_of_day = hour
    game.pos = point
    game.yaw = facing
    game.pitch = tilt
    game._snap_view()
    game.tip_timer = 0.0
    game.place_time = 0.0
    game.toast_time = 0.0
    game.bag.banner_time = 0.0
    game.save_flash = 0.0
    game.interact_cool = 0.0
    game.fade = 0.0
    game._detect()

func yard(site: Vector2i, x: float, z: float, ratio: float, hour: float):
    place(site)
    var lot: Dictionary = world.chunks[site].site
    var v := Vector2(x, z).rotated(-lot.turn * PI * 0.5)
    var point: Vector2 = lot.p + v * float(lot.pad)
    yaw = atan2(v.x, v.y)
    stand(point, yaw, ratio, hour)

# Camera locations are set only at cuts. For 5-6 the *same* moving camera
# goes into a leased room and turns to watch the latch. No visibility trick.
func begin_take(take: int):
    game.clock = 3.0
    match take:
        0:
            world = game.land
            place(Vector2i.ZERO)
            stand(Vector2(0.0, -12.91), -0.074, 0.091, 12.81)
        1:
            place(Vector2i.UP)
            stand(Vector2(world.chart.bridge_x(), 13.61), 0.042, 0.069, 13.82)
        2:
            var source: Vector2i = world.chart.relief.source(world.chart)
            place(source)
            var f: Dictionary = world.chart.relief.get_form(world.chart, source)
            var p := Hill.axis(f, 2.79, 33.0)
            yaw = atan2(p.x - f.p.x, p.y - f.p.y)
            stand(p, yaw, 0.099, 14.03)
        3:
            place(Vector2i(2,5))
            var lot: Dictionary = world.chunks[world.origin]
            herd = world.fauna.packs[world.origin].filter(func(e): return e.kind == 'ewe')
            goal = lot.fold
            var offset := Vector2(6.44, -1.94).rotated(-lot.site.turn * PI * 0.5)
            var at: Vector2 = world.free_spot(goal + offset)
            yaw = atan2(at.x - goal.x, at.y - goal.y)
            stand(at, yaw, -0.148, 14.29)
        4:
            yard(Vector2i(1,0), -0.213, 1.19, 0.134, 16.15)
        5:
            var door := find_item("entry")
            target = door
            stand(door.xy + door.out * 2.17, door.bearing, -0.105, 15.71, false)
            sight = world.camera.global_position
        6:
            yaw = game.yaw
            game.vel = Vector2.ZERO
            game.pad.reset()
            game.photo = true
        7:
            game.houses.Sill.unhook(game.houses)
            if world.zone:
                # A film cut, not a level transition. Reopen the same seed
                # in memory; never create or discard a player save on disk.
                game.command("return_title")
                game.book.create("Каменные пороги", "Равенна")
                world = game.land
            yard(Vector2i(-1,-2), -0.213, 1.19, 0.152, 17.71)
        8, 9:
            var c := Vector2i(-4,-1)
            var f: Dictionary = world.chart.relief.get_form(world.chart, c)
            var edge: Array = f.trail[3 if take == 8 else 12]
            var cell := c + Chart.offset(edge[0])
            place(cell)
            var path: Vector2 = edge[1] - edge[0]
            yaw = atan2(-path.x, -path.y)
            var p: Vector2 = edge[0] + Chart.vector(c, cell)
            stand(p, yaw, 0.193, 13.89 if take == 8 else 5.06)

func play_take(take: int, i: int):
    var u: float = float(i) / (FRAMES[take] - 1)
    var s := smoothstep(0.0, 1.0, u)
    match take:
        0:
            game.yaw = -0.104 + 0.196 * s
            game.pitch = 0.126 - 0.081 * s
            game.pad.axes = Vector2.UP * 0.785
        1:
            game.yaw = 0.104 + 1.29 * smoothstep(0.46, 1.0, u)
            game.pitch = 0.069 + 0.123 * s
            game.pad.axes = Vector2.UP * 0.919 * (1.0 - smoothstep(0.34, 0.56, u))
        2:
            game.yaw = yaw - 0.138 + 0.186 * s
            game.pitch = 0.059 + 0.497 * s
            game.pad.axes = Vector2.UP * 0.791
        3:
            game.yaw = yaw - 0.171 + 0.374 * s
            game.pitch = -0.109 - 0.126 * s
            game.pad.axes = Vector2(0.15, -0.27)
        4:
            game.yaw = yaw - 0.209 + 0.514 * s
            game.pitch = 0.079 + 0.109 * s
            game.pad.axes = Vector2.UP * 0.647
        5:
            if i == 10: game.play_action(KEY_E)
            if i == 21: game.photo = true
            if i == 23: walked = world.joint and world.joint.clear and world.zone == 0 and world.camera.global_position.distance_to(sight) < 0.10
            if i >= 24: game.pad.axes = Vector2.UP * 0.433 * smoothstep(0.256, 0.32, u)
            game.pitch = -0.105 + 0.158 * s
        6:
            game.yaw = yaw + PI * smoothstep(0.0, 0.557, u)
            game.pitch = 0.053 - 0.179 * s
            if i == 43:
                game.play_action(KEY_E)
                latched = game.houses.closing
        7:
            game.yaw = yaw + 0.17 - s * 0.262
            game.pitch = 0.037 + s * 0.162
            game.pad.axes = Vector2.UP * 0.478
        8:
            game.yaw = yaw - 0.254 * sin(PI*u)
            game.pitch = 0.18 + 0.059 * s
            game.pad.axes = Vector2.UP * 0.734
        9:
            world.time_of_day = 5.05 + 5.12 * smoothstep(0.052, 0.824, u)
            game.yaw = yaw - 0.59 * smoothstep(0.564, 0.935, u)
            game.pitch = 0.201 + 0.092 * s + 0.123 * smoothstep(0.614, 0.918, u)
            game.pad.axes = Vector2.UP * 0.735

func check_take(take: int):
    var ok: bool = game.mode == "play"
    match take:
        0: ok = ok and game.pos.y < -18.0 and world.chunks[world.origin].site.kind == 0
        1: ok = ok and not game.swimming and absf(game.feet - 0.713) < 0.063
        2: ok = ok and game.swimming and world.torrent(game.pos)>0.408
        3: ok = ok and herd.size()>=3 and herd[0].node.visible and herd.any(func(e): return e.step>0.01)
        4: ok = ok and world.chunks[world.origin].site.hold==4
        5: ok = ok and walked and world.zone == 1 and world.joint and world.joint.outer.id == target.id and game.fade == 0.0
        6: ok = ok and world.zone == 1 and not world.joint and latched and game.fade == 0.0
        7: ok = ok and world.chunks[world.origin].site.hold==8
        8: ok = ok and game.landed and game.feet>12.0
        9: ok = ok and world.night < 0.14 and game.feet>75.0 and game.landed
    print("take ",take," area ",world.zone," position ",game.pos," ground ",game.feet," mode ",game.mode," result ",ok)
    if not ok:problems+=1

func run():
    seed(221)
    var args := OS.get_cmdline_user_args()
    if args.size() > 0:
        proof = args[0]
        DirAccess.make_dir_recursive_absolute(proof)
    game = load("res://valley.tscn").instantiate()
    game.testing = true
    root.add_child(game)
    game.set_process(false)
    game.sound.silent = not proof.is_empty() or DisplayServer.get_name() == "headless"
    game.book.no_disk = true
    # Let Godot submit the first world. Avoid retiring
    # unsubmitted render resources on GL. preview.py skips the setup frame.
    game.book.create("Каменные пороги", "Равенна")
    await process_frame
    if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
    await process_frame
    for take in range(FRAMES.size()):
        begin_take(take)
        if not world.valid(game.pos, 0.31, false, game.feet, take == 2):
            print("Obstructed start for take ", take, " at ", game.pos)
            problems += 1
        for i in range(FRAMES[take]):
            play_take(take, i)
            game._process(DT)
            if proof.is_empty():
                await process_frame
            elif i in [0, FRAMES[take] / 2, FRAMES[take] - 1] or i % 12 == 0:
                await process_frame
                await RenderingServer.frame_post_draw
                var image := root.get_texture().get_image()
                image.resize(576, 324, Image.INTERPOLATE_LANCZOS)
                image.save_png(proof.path_join("%02d-%03d.png" % [take, i]))
        check_take(take)
    game.sound.shutdown()
    for i in range(8): await process_frame
    game.free()
    quit(1 if problems else 0)
