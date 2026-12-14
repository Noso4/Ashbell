# 5.0 · 30 seconds at 24 Hz. Scripted starting conditions; all movement,
# rendering, item effects, dialogue, combat and audio use the live scene.
# godot --path Ashbell --write-movie /absolute/path/take.png --fixed-fps 24 -s ../Forge/motion.gd
extends SceneTree

const DT := 1.0 / 24.0
const FRAMES := [72, 66, 55, 68, 98, 57, 53, 88, 99, 64]
var game
var world
var proof := ""
var problems := 0
var vials := 0
var evaded := false
var initial_hp := 0.0

func _init():
    run.call_deferred()

func stand(area: int, point: Vector2, yaw: float, tilt: float, hour: float, photo := false):
    game.lamp = false
    game.low = false
    game.photo = photo
    world.time_of_day = hour
    # Use the same support query as resuming a save, including deep water.
    game._relocate(area, point, yaw, tilt, true)
    game.tip_timer = 0.0
    game.place_time = 0.0
    game.toast_time = 0.0
    game.bag.banner_time = 0.0
    game.save_flash = 0.0
    game.interact_cool = 0.0
    game.fade = 0.0

func begin_take(take: int):
    match take:
        0: stand(0, game.START, -0.024, 0.061, 14.5)
        1: stand(0, Vector2(0.43, 75.4), 1.67, -0.21, 14.6, true)
        2: stand(0, Vector2(-63.0, 72.0), -1.42, -0.16, 15.1, true)
        3: stand(0, Vector2(3.0, 32.1), 0.0, 0.12, 15.6, true)
        4:
            # Start as in a resumed journey, with Mirena already wounded.
            game.names.restore({"widow": [47.0, 0.0, 0.026, -12.75]})
            stand(2, Vector2(0.0, -9.47), 0.0, -0.077, 17.6)
            vials = game.vials
        5: stand(0, Vector2(-0.64, 101.0), -0.025, 0.11, 22.15, true)
        6: stand(1, Vector2(0.0, 14.45), 0.0, 0.037, 22.25)
        7:
            stand(3, Vector2(0.0, -17.0), 0.0, -0.055, 22.5)
            # Begin on the second attack. The actual chooser selects the note.
            var king: Dictionary = game.combat.enemy("lord")
            king.turns = 1
            king.previous = "crown"
            king.awaiting = 0.12
            initial_hp = game.hp
        8:
            # A different outcome in the village. Her own lantern marks
            # the spot. Reading the tablet, not setup, has to light the wick.
            game.flags["lost/roadkeeper"] = true
            game.names.restore({})
            stand(0, Vector2(-0.9, 77.24), 0.59, -0.516, 6.25)
        9: stand(0, Vector2(3.0, 32.0), 0.0, 0.175, 4.25, true)

func play_take(take: int, i: int):
    var u: float = float(i) / (FRAMES[take] - 1)
    var s := smoothstep(0.0, 1.0, u)
    match take:
        0:
            game.yaw = -0.024 - 0.068 * smoothstep(0.0, 0.55, u) + 0.142 * smoothstep(0.53, 1.0, u)
            game.pitch = 0.061 - 0.154 * sin(u * PI)
            game.pad.axes = Vector2.UP * (1.0 - smoothstep(0.69, 1.0, u))
        1:
            # Circle the keeper with normal strafe input, keeping her in frame.
            var d: Vector2 = game.pos - game.entity_by_id.roadkeeper.xy
            game.yaw = atan2(d.x, d.y)
            game.pitch = -0.214 + 0.072 * s
            var speed := smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.77, 1.0, u))
            game.pad.axes = Vector2(-0.53 * speed, (2.67 - d.length()) * 0.57)
        2:
            game.pitch = -0.16 + 0.31 * s
            game.yaw = -1.42 + 0.323 * s
            game.pad.axes = Vector2.UP * 0.74
        3:
            game.pad.axes = Vector2.UP * 0.84
            game.yaw = -0.1 * s
            game.pitch = 0.123 + 0.07 * s
        4:
            if i < 19: game.pad.axes = Vector2.UP * 0.37 * (1.0 - smoothstep(5.0, 18.0, i))
            if i == 21: game.play_action(KEY_E)
            if i == 73: game.command("n:mend/widow")
        5:
            game.pad.axes = Vector2.UP * 0.61
            game.yaw = -0.025 + 0.184 * s
            game.pitch = 0.11 + 0.135 * s
        6:
            game.pad.axes = Vector2.UP * 0.88
            game.pitch = 0.037 - 0.173 * s
            if i == 4: game.play_action(KEY_F)
            if i == 28:
                game.play_action(KEY_Z)
                game.combat.held = false
        7:
            game.pitch = -0.055 - 0.242 * smoothstep(0.33, 0.59, u) + 0.346 * smoothstep(0.65, 0.9, u)
            for wave in game.combat.waves:
                var remaining: float = game.pos.distance_to(wave.at) - wave.radius
                if remaining > 0.0 and remaining < 3.04 and game.landed: game.play_action(KEY_SPACE)
                if wave.passed and not game.landed: evaded = true
            if i == 76:
                game.play_action(KEY_Z)
                game.combat.held = false
        8:
            game.pitch = -0.516 - 0.188 * smoothstep(0.0, 0.21, u)
            if i == 22: game.play_action(KEY_E)
            if i == 75: game.command("resume")
        9:
            # Only the clock is accelerated on the last crossing.
            world.time_of_day = 4.25 + 4.33 * smoothstep(0.088, 0.87, u)
            game.pitch = 0.175 - 0.027 * s
            game.pad.axes = Vector2.UP * 0.297

func check_take(take: int):
    var ok: bool = game.mode == "play"
    match take:
        0: ok = ok and game.pos.y < 95.0
        1: ok = ok and game.yaw < 0.67 and game.entity_by_id.roadkeeper.node.visible
        2: ok = ok and game.pos.x > -61.0
        3: ok = ok and game.pos.y < 26.0 and not game.swimming
        4: ok = ok and game.names.cast.widow.hp == 73.0 and game.vials == vials - 1
        5: ok = ok and world.night > 0.96
        6: ok = ok and game.lamp and game.pos.y < 10.0
        7: ok = ok and evaded and game.hp == initial_hp and game.landed
        8: ok = ok and game.names.known("roadkeeper") and game.names.stones.roadkeeper.node.mesh == world.carvings.tribute.mesh
        9: ok = ok and world.night < 0.1 and game.names.complete()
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
    game.begin(false)
    world = game.land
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
