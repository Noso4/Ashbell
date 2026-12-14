# 4.0 · 26 seconds at 24 Hz. Scripted starting conditions; all movement,
# rendering, item effects, dialogue, combat and audio use the live scene.
# godot --path Ashbell --write-movie /absolute/path/take.png --fixed-fps 24 -s ../Forge/motion.gd
extends SceneTree

const DT := 1.0 / 24.0
const FRAMES := [72, 48, 48, 64, 112, 78, 50, 88, 64]
var game
var world
var proof := ""
var problems := 0
var cleared := false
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
        0: stand(0, game.START, -0.024, 0.061, 10.57)
        1: stand(0, Vector2(-1.45, 86.58), PI / 2.0, -0.22, 10.3)
        2: stand(0, Vector2(28.0, 120.0), 1.12, -0.2, 10.1, true)
        3: stand(0, Vector2(-75.0, 34.21), 0.064, -0.12, 10.1)
        4:
            # Start the crossing after promising Rada to answer the signal.
            game.life.wet_time = 0.0
            game.story.dialogue("roadkeeper")
            game.command("e:rada")
            game.command("e:pledge")
            stand(0, Vector2(3.0, 30.6), 0.0, 0.05, 10.1)
        5:
            # Cut to the hand-in. Only a real quest reward unlocks this cloak.
            game.command("e:release")
            game.command("resume")
            stand(0, Vector2(-0.01, 78.2), 1.05, -0.01, 14.7)
            game.story.dialogue("roadkeeper")
            game.command("e:rada")
            game.command("e:give")
            game.command("resume")
            game.menu("bag")
            game.command("bag:look:5")
        6:
            game.command("back")
            stand(0, Vector2(-157.0, 81.2), 0.13, 0.045, 20.72, true)
        7:
            # Begin on the second attack in the hall. The actual chooser
            # selects the note and the hero must jump as the ring arrives.
            stand(3, Vector2(0.0, -17.0), 0.0, -0.055, 22.5)
            var king: Dictionary = game.combat.enemy("lord")
            king.turns = 1
            king.previous = "crown"
            king.awaiting = 0.12
            initial_hp = game.hp
        8: stand(0, Vector2(23.0, -52.1), 0.0, 1.36, 18.4, true)

func play_take(take: int, i: int):
    var u: float = float(i) / (FRAMES[take] - 1)
    var s := smoothstep(0.0, 1.0, u)
    match take:
        0:
            game.yaw = -0.024 - 0.068 * smoothstep(0.0, 0.55, u) + 0.142 * smoothstep(0.53, 1.0, u)
            game.pitch = 0.061 - 0.14 * sin(u * PI)
            game.pad.axes = Vector2.UP * (1.0 - smoothstep(0.69, 1.0, u))
        1:
            game.pad.axes = Vector2.UP * (1.0 - smoothstep(0.76, 1.0, u))
            if i == 14: game.play_action(KEY_SPACE)
            game.pitch = -0.22 - 0.27 * smoothstep(0.22, 0.51, u) + 0.506 * smoothstep(0.55, 0.98, u)
            if not game.landed and game.pos.x < -4.6: cleared = true
        2:
            game.yaw = 1.12 + 0.26 * s
            game.pitch = -0.2 + 0.353 * s
            game.pad.axes = Vector2.UP * 0.85
        3:
            game.pad.axes = Vector2.UP
            game.pitch = -0.12 - 0.121 * sin(PI * u) + 0.23 * s
            game.yaw = 0.064 + 0.126 * s
            if i in [31, 53]: game.play_action(KEY_SPACE)
        4:
            if i < 34:
                game.pad.axes = Vector2.UP
                game.pitch = 0.05 + 0.066 * smoothstep(0.0, 33.0, i)
            if i == 34: game.play_action(KEY_R)
        5:
            if i == 15: game.command("bag:use")
            if i == 40: game.command("bag:page:2")
            if i == 55: game.command("bag:skill:2")
        6:
            game.yaw = 0.13 - 0.185 * s
            game.pitch = 0.045 + 0.285 * s
            game.pad.axes = Vector2.UP * 0.78 * (1.0 - smoothstep(0.55, 0.98, u))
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
            game.pad.axes = Vector2.UP * 0.79
            game.pitch = 1.36 - 1.03 * smoothstep(0.06, 0.89, u)

func check_take(take: int):
    var ok: bool = game.mode == "play"
    match take:
        0: ok = ok and game.pos.y < 95.0
        1: ok = ok and cleared and game.landed and game.pos.x < -5.65
        3: ok = ok and game.swimming and game.pos.y < 27.74 and game.swim_distance > 3.0 and game.bag.found.has(11)
        4: ok = game.mode == "talk" and game.story.actions.any(func(row): return row[0] == "e:release")
        5: ok = game.mode == "bag" and game.flags.has("kept_vow") and game.bag.worn(5) and game.bag.ranks[2] == 1
        7: ok = ok and evaded and game.hp == initial_hp and game.landed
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
            elif i in [0, FRAMES[take] / 2, FRAMES[take] - 1] or take in [1, 3, 4, 5, 7, 8] and i % 12 == 0:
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
