# 20 s, 8 takes. Movie Maker records the normal game image and master bus.
# Camera and starting conditions are scripted; no user files are read or written.
# godot --path Ashbell --write-movie /absolute/path/take.png --fixed-fps 24 -s ../Forge/motion.gd
extends SceneTree

const DT := 1.0 / 24.0
const FRAMES := [66, 48, 48, 102, 48, 48, 72, 48]
var game
var world
var proof := ""
var problems := 0

func _init():
    run.call_deferred()

func stand(area: int, point: Vector2, yaw: float, tilt: float, hour: float, photo := false):
    game.lamp = false
    game.low = false
    game.photo = photo
    world.time_of_day = hour
    game._relocate(area, point, yaw, tilt)
    game.tip_timer = 0.0
    game.place_time = 0.0
    game.toast_time = 0.0
    game.save_flash = 0.0
    game.interact_cool = 0.0
    game.fade = 0.0

func advance(speed: float):
    # Counter the input easing for a precise walk. Ground, collisions, animation,
    # noise and footsteps are still the live player's, not a second camera.
    game.vel = game.forward() * speed * exp(14.0 * DT)

func face(at: Vector3, blend := 1.0):
    var d: Vector3 = at - world.camera.position
    game.yaw = lerp_angle(game.yaw, atan2(-d.x, -d.z), blend)
    game.pitch = lerpf(game.pitch, atan2(d.y, Vector2(d.x, d.z).length()), blend)

func begin_take(take: int):
    match take:
        0: stand(0, game.START, -0.024, 0.061, 10.57)
        1: stand(0, Vector2(-168.5, 87.0), 1.06, 0.09, 10.16, true)
        2: stand(0, Vector2(-157.0, 81.2), 0.15, 0.057, 18.76, true)
        3:
            # The west wing. Start with the archive's own oil jar in hand.
            stand(32, Vector2(-10.13, 2.41), 0.0, -0.26, 20.9)
            game.life.take(game.life.cargo.sealing_oil)
            stand(32, Vector2(-10.11, -0.38), 0.0, -0.205, 20.9)
        4: stand(0, Vector2(129.0, 48.3), 0.35, 0.055, 15.0, true)
        5: stand(0, Vector2(-106.04, 98.22), -0.25, 0.25, 22.4)
        6:
            # A later visit, with the Tide already learned and fresh water.
            game.flags.tide = true
            game.flags.overtone = true
            stand(1, Vector2(0.47, 8.32), 0.0, -0.083, 22.5)
            game.life.supply("water")
            game.lamp = true
            game.toast_time = 0.0
        7: stand(0, Vector2(-25.0, -139.0), 2.58, 0.067, 18.03, true)

func play_take(take: int, i: int):
    var u: float = float(i) / (FRAMES[take] - 1)
    var s := smoothstep(0.0, 1.0, u)
    match take:
        0:
            game.yaw = -0.024 - 0.068 * smoothstep(0.0, 0.55, u) + 0.142 * smoothstep(0.53, 1.0, u)
            game.pitch = 0.061 + 0.018 * sin(u * PI)
            advance(3.26 * (1.0 - smoothstep(0.76, 1.0, u)))
        1:
            game.yaw = 1.17 + 0.367 * s
            game.pitch = 0.089 + 0.039 * s
            advance(0.92)
        2:
            game.yaw = 0.16 - 0.208 * s
            game.pitch = 0.05 + 0.286 * s
            advance(2.31 * (1.0 - smoothstep(0.65, 1.0, u)))
        3:
            game.pitch = -0.205 - 0.137 * smoothstep(0.0, 0.29, u) + 0.256 * smoothstep(0.47, 0.93, u)
            if i == 12: game.play_action(KEY_T)
            if i == 33:
                game.play_action(KEY_Z)
                game.combat.held = false
            if i > 87: advance(1.65)
        4:
            game.yaw = 0.35 - 0.434 * s
            game.pitch = 0.055 + 0.234 * s
            advance(2.48)
        5:
            if i < 15: face(world.wick_index.signal_21.spot, 0.26)
            if i == 16:
                game.play_action(KEY_Z)
                game.combat.held = false
            if i > 21:
                game.pitch += 0.014 * sin((i - 21) * PI / 27.0)
                advance(1.37)
        6:
            var spirit: Dictionary = game.combat.enemy("foe21")
            if i <= 11: game.pitch = lerpf(-0.083, -0.35, smoothstep(0., 11., i))
            if i == 11: game.play_action(KEY_T)
            if i > 12 and spirit.alive: face(game.combat.focus_point(spirit), 0.165)
            if i >= 17 and i < 38: advance(2.69 * (1.0 - smoothstep(27., 38., i)))
            if i == 45: game.play_action(KEY_E)
        7:
            game.yaw = 2.58 + 0.373 * s
            game.pitch = 0.067 + 0.166 * s

func check_take(take: int):
    var ok: bool = game.mode == "play"
    if take == 3: ok = ok and game.life.cargo.timber.open
    if take == 5: ok = ok and world.wick_index.signal_21.lit
    if take == 6: ok = ok and game.flags.has("spared/foe21")
    print("take ", take, " area ", world.zone, " position ", game.pos, " result ", ok)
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
            elif i in [0, FRAMES[take] / 2, FRAMES[take] - 1] or take in [3, 5, 6] and i % 14 == 0:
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
