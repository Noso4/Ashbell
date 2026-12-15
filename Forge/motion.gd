# 8.0 · Ten live takes at 24 Hz. The locations and hours are set at each
# cut; the player moves at normal speed with the controller. Only the last
# sunrise is accelerated. No profile on disk is read or changed.
# godot --path Ashbell --write-movie /absolute/path/take.png --fixed-fps 24 -s ../Forge/motion.gd
extends SceneTree

const DT := 1.0 / 24.0
const FRAMES := [69, 62, 54, 64, 69, 100, 57, 83, 85, 77]
var game
var world
var proof := ""
var problems := 0
var animal: Dictionary
var walked := false
var sight: Vector3
var goal: Vector2
var met := false
const Feet = preload("strides.gd")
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

func stand(point: Vector2, yaw: float, tilt: float, hour: float, photo := true):
    game.pad.reset()
    game.lamp = false
    game.low = false
    game.photo = photo
    world.time_of_day = hour
    game.pos = point
    game.yaw = yaw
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

# At a cut only. The door sequence in shots 5–6 is driven by E and
# forward input. Keep the global camera and the same occupants throughout.
func glance():
    var delta: Vector2 = animal.p - game.pos
    var deer: bool = animal.kind == "fallow"
    var h: float = world.ground(animal.p) + 0.78 if deer else 0.174
    game.yaw = lerp_angle(game.yaw, atan2(-delta.x, -delta.y), 0.157)
    game.pitch = lerpf(game.pitch, atan2(h - world.camera.position.y, delta.length()) + 0.043, 0.123)

func begin_take(take: int):
    match take:
        0:
            world = game.land
            place(Vector2i.ZERO)
            game.clock = 12.0
            stand(Vector2(0.0, -20.91), -0.074, 0.063, 13.7)
        1:
            place(Vector2i.UP)
            game.clock = 42.0
            animal = world.fauna.packs[world.origin].filter(func(e): return e.kind == "fallow")[0]
            stand(Vector2(-31.735, 29.09), -2.65, 0.23, 11.87)
            for j in range(21): glance()
        2:
            animal = world.fauna.packs[world.origin].filter(func(e): return e.kind == "mallard")[0]
            stand(Vector2(-5.17, -1.325), 0.0, -0.118, 11.9)
            for j in range(21): glance()
        3:
            stand(Vector2(world.chart.bridge_x(), 14.31), 0.031, 0.063, 16.62)
        4:
            place(Chart.NORTH)
            stand(Vector2(0.0, 38.0), 0.013, 0.178, 15.76)
        5:
            place(Vector2i.ZERO)
            var door: Dictionary = find_item("entry")
            stand(door.xy + door.out * 2.24, atan2(door.out.x, door.out.y), -0.05, 15.13, false)
            sight = world.camera.global_position
        6:
            game.yaw = PI
            game.pitch = -0.053
            game.vel = Vector2.ZERO
            game.photo = true
        7:
            place(Chart.NORTH)
            var door: Dictionary = find_item("entry")
            stand(door.xy + door.out * 1.8, atan2(door.out.x, door.out.y), -0.08, 18.04)
            if not Feet.open(game, door):
                problems += 1
                return
            goal = Vector2(world.hall.goal) * 12.0
            stand(goal + Vector2(8.947, 0.43), 1.757, 0.104, 18.04, false)
        8:
            game.command("return_title")  # Leave unsaved combat at the cut.
            game.begin(false)
            world = game.land
            game._relocate(0, Vector2(0.43, 75.4), 1.67, -0.21, true)
            stand(game.pos, 1.67, -0.21, 14.6)
        9:
            game.command("resume")
            game._relocate(0, Vector2(3.0, 33.72), 0.0, 0.126, true)
            stand(game.pos, 0.0, 0.126, 5.03)

func play_take(take: int, i: int):
    var u: float = float(i) / (FRAMES[take] - 1)
    var s := smoothstep(0.0, 1.0, u)
    match take:
        0:
            game.yaw = -0.132 + 0.179 * s
            game.pitch = -0.091 + 0.178 * s
            game.pad.axes = Vector2.UP * 0.605
        1:
            glance()
            game.pad.axes = Vector2.UP * (0.623 - 0.35 * s)
        2:
            glance()
            game.pad.axes = Vector2(-0.101, -0.178)
        3:
            game.yaw = 0.031 - 0.16 * s
            game.pitch = -0.084 + 0.195 * s
            game.pad.axes = Vector2.UP * 0.876
        4:
            game.pitch = 0.145 + 0.137 * s
            game.pad.axes = Vector2.UP * 0.974
        5:
            if i == 12: game.play_action(KEY_E)
            if i == 21: game.photo = true
            if i == 28: walked = world.joint and world.joint.clear and world.zone == 0 and world.camera.global_position.distance_to(sight) < 0.1
            if i >= 29: game.pad.axes = Vector2.UP * 0.61 * smoothstep(0.28, 0.43, u)
            game.pitch = -0.05 + 0.099 * s
        6:
            game.yaw = PI + 1.41 * smoothstep(0.55, 1.0, u)
            game.pad.axes = Vector2.UP * 0.731
            game.pitch = -0.037 + 0.123 * s
        7:
            for foe in game.combat.units:
                if foe.k != "lord" or foe.area != world.zone: continue
                var d: Vector2 = game.pos - foe.p
                game.yaw = lerp_angle(game.yaw, atan2(d.x, d.y), 0.125)
                game.pitch = atan2(0.512, maxf(d.length(), 1.0))
            game.pad.axes = Vector2(0.053 * (1.0 - s), 0.127 * s)
            if i == 5: game.play_action(KEY_F)
            if i == 18 or i == 37:
                game.play_action(KEY_Z)
                game.combat.held = false
            if i == 54: game.combat.start_ward()
        8:
            if i > 40: return
            var d: Vector2 = game.pos - game.entity_by_id.roadkeeper.xy
            game.yaw = atan2(d.x, d.y)
            game.pitch = -0.216 + 0.052 * s
            var speed := 1.0 - smoothstep(0.31, 0.47, u)
            game.pad.axes = Vector2(-0.673 * speed, (2.55 - d.length()) * 0.61)
            if i == 38: game.photo = false
            if i == 40:
                game.play_action(KEY_E)
                met = game.mode == "talk" and game.story.portrait == "roadkeeper"
        9:
            world.time_of_day = 5.05 + 4.92 * smoothstep(0.052, 0.82, u)
            game.yaw = 0.021 - 0.046 * s
            game.pitch = 0.13 + 0.062 * s
            game.pad.axes = Vector2.UP * 0.83

func check_take(take: int):
    var ok: bool = game.mode == "play"
    match take:
        0: ok = ok and game.pos.y < -25.71 and world.chunks[world.origin].site.kind == 0
        1: ok = ok and animal.node.visible and animal.step > 2.7
        2: ok = ok and animal.node.visible and game.swimming
        3: ok = ok and not game.swimming and absf(game.feet - 0.713) < 0.063
        4: ok = ok and world.chunks[world.origin].site.kind == 1 and game.pos.y < 30.8
        5: ok = ok and walked and world.zone == 1 and world.joint and game.pos.y < 4.57 and game.fade == 0.0
        6: ok = ok and not world.zone and world.joint and game.fade == 0.0
        7: ok = ok and game.lamp and world.hall.links.size() >= 21 and world.hall.exits.size() >= 3 and game.combat.boss.get("hp", 672) < 672
        8: ok = met and game.entity_by_id.roadkeeper.node.visible
        9: ok = ok and world.night < 0.14 and not world.frontier and game.pos.y < 29.0
    print("take ", take, " area ", world.zone, " position ", game.pos, " mode ", game.mode, " result ", ok)
    if not ok: problems += 1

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
    game.book.create("Дорога через луг", "Равенна")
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
