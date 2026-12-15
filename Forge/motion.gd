# 7.0 · Ten live takes at 24 Hz. The locations and hours are set at each
# cut; the player moves at normal speed with the controller. Only the last
# sunrise is accelerated. No profile on disk is read or changed.
# godot --path Ashbell --write-movie /absolute/path/take.png --fixed-fps 24 -s ../Forge/motion.gd
extends SceneTree

const DT := 1.0 / 24.0
const FRAMES := [59, 85, 63, 68, 72, 70, 62, 83, 72, 86]
var game
var world
var proof := ""
var problems := 0
var cargo: Dictionary
var goal: Vector2
var met := false
var switched := false

func _init():
    run.call_deferred()

func place(address: Vector2i):
    game.combat.cancel()
    game.watch.clear_record()
    game.menu("play")
    if world.zone: game.atlas.cross(find_item("escape"))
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

func begin_take(take: int):
    match take:
        0:
            game.command("title")
            game.begin(false)
            world = game.land
            game._relocate(0, Vector2(3.0, 33.72), 0.0, 0.126, true)
            stand(game.pos, 0.0, 0.126, 10.30)
        1:
            game._relocate(0, Vector2(0.43, 75.4), 1.67, -0.21, true)
            stand(game.pos, 1.67, -0.21, 14.6)
        2:
            game.command("resume")
            game.command("title")
            game.book.create("Дорога в Кернталь", "Равенна")
            world = game.land
            stand(game.atlas.START, 0.0, 0.12, 17.32)
        3:
            cargo = game.entity_by_id["crates0.0~load/1"]
            stand(cargo.xy + Vector2(1.946, 0.0), PI * 0.5, -0.48, 21.57, false)
        4:
            var door: Dictionary = {}
            for e in game.entities:
                if e.k == "entry" and e.site.cell == Vector2i.ZERO and e.get("room", "") == "1": door = e
            stand(door.landing, atan2(door.out.x, door.out.y), -0.017, 19.06, false)
        5:
            place(Vector2i(3, -1))
            game.clock = 3.0
            stand(Vector2(-8.0, 19.31), -0.173, 0.174, 16.9)
        6:
            place(Vector2i(3, -4))
            game.clock = 66.0
            stand(Vector2(1.27, 10.02), -0.155, 0.147, 13.1)
        7:
            place(Vector2i.UP)
            game.atlas.cross(find_item("entry"))
            goal = Vector2(world.hall.goal) * 12.0
            # The eastern arch connects to the citadel's innermost room.
            stand(goal + Vector2(8.947, 0.43), 1.757, 0.104, 18.04, false)
        8:
            place(Vector2i.ZERO)
            game.clock = 4.0
            stand(Vector2(0.23, -19.65), 0.013, 0.289, 17.39)
        9:
            world = game.land
            stand(game.atlas.START, 0.0, 0.13, 5.05)

func play_take(take: int, i: int):
    var u: float = float(i) / (FRAMES[take] - 1)
    var s := smoothstep(0.0, 1.0, u)
    match take:
        0:
            game.yaw = 0.021 - 0.046 * s
            game.pitch = 0.13 + 0.062 * s
            game.pad.axes = Vector2.UP * 0.832
        1:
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
        2:
            game.yaw = -0.065 + 0.124 * s
            game.pitch = 0.127 + 0.047 * s
            game.pad.axes = Vector2.UP * 0.722
        3:
            game.pitch = -0.311 - 0.213 * smoothstep(0.0, 0.37, u) + 0.325 * smoothstep(0.74, 1.0, u)
            game.yaw = PI * 0.5 + 0.17 * (1.0 - smoothstep(0.0, 0.39, u)) + 0.56 * smoothstep(0.76, 1.0, u)
            if i == 4: game.play_action(KEY_F)
            if i == 32:
                game.play_action(KEY_Z); game.combat.held = false
        4:
            if i < 13: return
            if i == 13:
                game.play_action(KEY_E)
                game.fade = 0.0
            game.pad.axes = Vector2.UP * 0.71 * smoothstep(0.19, 0.35, u)
            game.yaw = -0.312 * s
            game.pitch = 0.032 - 0.131 * s
        5:
            game.yaw = -0.228 + 0.372 * s
            game.pitch = 0.116 + 0.219 * s
            game.pad.axes = Vector2.UP * 0.511
        6:
            game.pad.axes = Vector2.UP * 0.354
            game.pitch = 0.143 + 0.082 * s
            game.yaw = -0.438 + 0.487 * s
        7:
            for foe in game.combat.units:
                if foe.k != "lord": continue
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
            game.pitch = 0.289 + 0.041 * s
            if i == 29: game.command("pause")
            if i == 33: game.command("w:list")
            if i == 45: game.ui.change_focus(1)
            if i == 69:
                switched = game.mode == "worlds" and game.book.rows.size() == 2
                game.command("w:open:1")
                world = game.land
                game.photo = true
                game.place_time = 0.0
                game.fade = 0.0
                world.time_of_day = 5.05
        9:
            world.time_of_day = 5.05 + 3.34 * smoothstep(0.052, 0.82, u)
            game.pitch = 0.13 + 0.061 * s
            game.pad.axes = Vector2.UP * 0.45

func check_take(take: int):
    var ok: bool = game.mode == "play"
    match take:
        0: ok = ok and game.pos.y < 29.0 and not world.frontier
        1: ok = met and game.entity_by_id.roadkeeper.node.visible
        2: ok = ok and game.book.current == 2 and game.pos.y < 13.0
        3: ok = ok and game.lamp and game.flags.has(cargo.id) and not cargo.active
        4: ok = ok and world.zone == 1 and world.hall.get("trade", -1) == 1 and game.pos.y < 2.1
        5: ok = ok and world.chunks[world.origin].site.kind == 9 and game.pos.y < 17.0
        6: ok = ok and world.weather.x > 0.57 and game.pos.y < 8.1
        7: ok = ok and game.lamp and world.hall.links.size() >= 21 and world.hall.exits.size() >= 3 and game.combat.boss.get("hp", 672) < 672
        8: ok = ok and switched and game.book.current == 1
        9: ok = ok and world.night < 0.14 and game.book.word == "99"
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
    # Let Godot submit the first world before parking it. Avoid retiring
    # unsubmitted render resources on GL. preview.py skips the setup frame.
    game.book.create("Снежные зубцы", "99")
    await process_frame
    if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
    await process_frame
    for take in range(FRAMES.size()):
        begin_take(take)
        if not world.valid(game.pos):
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
