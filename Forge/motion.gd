# 220-frame demonstration at 24 fps. Godot Movie Maker records the rendered game and
# the actual master bus, not an audio track made in post. No game saves are touched.
# godot --path Ashbell --write-movie /absolute/path/take.png --fixed-fps 24 -s ../Forge/motion.gd
extends SceneTree

const FPS := 24.0
const DT := 1.0 / FPS
var game

func _init():
    run.call_deferred()

func stand(zone: int, point: Vector2, yaw: float, tilt: float):
    game._relocate(zone, point, yaw, tilt)
    game.tip_timer = 0.0
    game.place_time = 0.0
    game.toast_time = 0.0
    game.save_flash = 0.0
    game.interact_cool = 0.0
    game.fade = 0.0

func advance(speed: float):
    # Cancel the idle-input easing, so a scripted walk advances by exactly speed / FPS.
    game.vel = game.forward() * speed * exp(14.0 * DT)

func run():
    seed(221)
    game = load("res://valley.tscn").instantiate()
    game.testing = true
    root.add_child(game)
    game.set_process(false)
    game.sound.silent = false
    game.begin(false)
    stand(0, game.START, -0.023, 0.066)
    for frame in range(220):
        if frame < 62:
            var u := frame / 61.0
            game.yaw = -0.023 - 0.075 * smoothstep(0.0, 0.59, u) + 0.144 * smoothstep(0.6, 1.0, u)
            game.pitch = 0.066 + 0.018 * sin(u * PI)
            advance(3.26 * (1.0 - smoothstep(0.76, 1.0, u)))
        elif frame < 100:
            if frame == 62:
                stand(0, Vector2(-1.84, 77.36), 0.063, -0.164)
                game.play_action(KEY_H)
            game.yaw = 0.063 + 0.028 * smoothstep(62.0, 99.0, frame)
        elif frame < 154:
            if frame == 100:
                game.play_action(KEY_H)
                stand(0, Vector2(-1.30, 92.10), PI / 2.0, -0.046)
            if frame < 113:
                advance(2.18 * (1.0 - smoothstep(107.0, 113.0, frame)))
            if frame == 114:
                game.play_action(KEY_E)
            if frame >= 129:
                game.yaw = -0.111 * smoothstep(129.0, 153.0, frame)
        else:
            if frame == 154:
                assert(game.land.zone == 5, "Expected to cross the inn threshold")
                game.lamp = true
                stand(1, Vector2(0.0, 10.15), -0.073, -0.026)
            if frame == 166:
                game.play_action(KEY_Z)
            if frame == 198:
                game.combat.held = false
        game._process(DT)
        if frame in [0, 61, 99, 114, 128, 153, 165, 205, 219]:
            print(frame, " area ", game.land.zone, "  position ", game.pos, "  hp of foe ", game.combat.units[21].hp)
        await process_frame
    game.sound.shutdown()
    for i in range(8):
        await process_frame
    game.free()
    quit()
