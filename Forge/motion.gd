# 6.0 · Ten live takes at 24 Hz. The locations and hours are set at each
# cut; the player moves at normal speed with the controller. Only the clock
# at the final dawn is accelerated. No profile on disk is read or changed.
# godot --path Ashbell --write-movie /absolute/path/take.png --fixed-fps 24 -s ../Forge/motion.gd
extends SceneTree

const DT := 1.0 / 24.0
const FRAMES := [72, 62, 55, 79, 68, 75, 65, 72, 76, 96]
var game
var world
var proof := ""
var problems := 0
var hostess: Dictionary
var goal: Vector2
var heard := false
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
            game.book.create("Через чёрные горы", "Равенна")
            world = game.land
            stand(game.atlas.START, 0.0, 0.12, 17.32)
        1:
            game.command("title")
            game.begin(false)
            world = game.land
            game._relocate(0, Vector2(0.43, 75.4), 1.67, -0.21, true)
            stand(game.pos, 1.67, -0.21, 14.6)
        2:
            game.book.open(2)
            world = game.land
            stand(Vector2(-0.28, 1.42), 0.71, 0.075, 21.57)
        3:
            game.atlas.cross(find_item("entry"))
            hostess = game.watch.people["folkd0.0~0"]
            stand(hostess.p + Vector2(0.39, 4.41), 0.08, -0.057, 16.7)
        4:
            place(Vector2i(6, -3))
            stand(Vector2(6.37, 5.11), 0.121, 0.126, 16.76)
        5:
            place(Vector2i(0, -2))
            goal = find_item("verse").xy
            stand(goal - Vector2(0.0, 8.84), 2.68, 0.092, 17.32, false)
        6:
            place(Vector2i(-1, 2))
            stand(Vector2(3.47, 20.21), -0.021, 0.234, 17.7)
        7:
            place(Vector2i.UP)
            game.atlas.cross(find_item("entry"))
            goal = Vector2(world.hall.goal) * 12.0
            stand(goal + Vector2(-0.84, 7.96), -0.304, 0.145, 18.04, false)
        8:
            place(Vector2i.ZERO)
            stand(Vector2(0.23, -19.65), 0.013, 0.289, 17.39)
        9:
            world = game.land
            stand(game.atlas.START, 0.0, 0.13, 5.05)

func play_take(take: int, i: int):
    var u: float = float(i) / (FRAMES[take] - 1)
    var s := smoothstep(0.0, 1.0, u)
    match take:
        0:
            game.yaw = -0.02 + 0.092 * s
            game.pitch = 0.12 + 0.073 * s
            game.pad.axes = Vector2.UP * 0.697
        1:
            # The campaign keeper stays in place as the camera walks round.
            var d: Vector2 = game.pos - game.entity_by_id.roadkeeper.xy
            game.yaw = atan2(d.x, d.y)
            game.pitch = -0.214 + 0.072 * s
            var speed := smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.77, 1.0, u))
            game.pad.axes = Vector2(-0.62 * speed, (2.67 - d.length()) * 0.57)
        2:
            game.pad.axes = Vector2(-0.08, -0.516)
            game.pitch = 0.075 - 0.095 * s
            game.yaw = 0.54 + 0.38 * s
        3:
            game.pitch = -0.057 - 0.044 * s
            game.pad.axes = Vector2(-0.047, -0.422) * (1.0 - smoothstep(0.25, 0.819, u))
            var d: Vector2 = game.pos - hostess.p
            game.yaw = atan2(d.x, d.y)
            if i == 66: game.photo = false
        4:
            game.pad.axes = Vector2.UP * 0.43
            game.yaw = 0.121 - 0.435 * s
            game.pitch = 0.126 - 0.113 * s
        5:
            game.yaw = 2.65 + 0.49 * smoothstep(0.0, 0.7, u)
            game.pitch = 0.092 - 0.216 * s
            game.pad.axes = Vector2(-sin(game.yaw), cos(game.yaw)) * 0.856 * (1.0 - smoothstep(0.69, 0.99, u))
            if i == 71:
                heard = game.prompt.get("k", "") == "verse"
        6:
            game.pad.axes = Vector2.UP * 0.61
            game.pitch = 0.234 + 0.082 * s
        7:
            var lord: Dictionary = {}
            for foe in game.combat.units:
                if foe.k == "lord": lord = foe
            if lord:
                var d: Vector2 = game.pos - lord.p
                game.yaw = lerp_angle(game.yaw, atan2(d.x, d.y), 0.12)
            game.pitch = 0.145 + 0.046 * s
            game.pad.axes = Vector2(0.02, -0.31 * (1.0 - smoothstep(0.0, 0.62, u)))
            if i == 5: game.play_action(KEY_F)
            if i == 18 or i == 37:
                game.play_action(KEY_Z)
                game.combat.held = false
            if i == 50: game.combat.start_ward()
        8:
            game.pitch = 0.289 + 0.041 * s
            if i == 13: game.command("pause")
            if i == 21: game.command("w:list")
            if i == 36: game.ui.change_focus(1)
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
            game.pad.axes = Vector2.UP * 0.32

func check_take(take: int):
    var ok: bool = game.mode == "play"
    match take:
        0: ok = ok and game.pos.y < 13.0 and game.book.current == 2
        1: ok = ok and game.yaw < 0.67 and game.entity_by_id.roadkeeper.node.visible
        2: ok = ok and world.night > 0.96 and game.pos.x < -2.0
        3: ok = ok and is_same(game.prompt, hostess)
        4: ok = ok and game.pos.y < 2.0 and world.chunks[world.origin].site.bio == 2
        5: ok = ok and heard and not game.swimming
        6: ok = ok and world.curse > 0.2 and game.pos.y < 16.0
        7: ok = ok and game.lamp and world.hall.links.size() == 9 and game.combat.boss.get("hp", 672) < 672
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
