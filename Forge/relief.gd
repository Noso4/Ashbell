extends SceneTree
## A plan, not a screenshot: the same 16 × 9 cells, shading and legend for
## all three generators. Read actual vertices and lane paint, not a second
## implementation of the terrain. North is up, one pixel is two metres.
## godot --headless --path Ashbell -s ../Forge/relief.gd -- /tmp/field.png Равенна
const Chart = preload('res://code/strata.gd')
const ORIGIN = Vector2i(-8, -4)
const AREA = Vector2i(16, 9)
const WIDTH = 48
const SPRING = Color('548b60')
const HILL = Color('b1b771')
const ROCK = Color('e2d4aa')
const HIGHLAND = Color('f4ebcf')
const LANE = Color('ffce80')
const WATER = Color('16445d')
const SHALLOW = Color('3f848a')
const INK = Color('2d2325')
const POINT = Color('de643b')
const LIGHT = Color('ffe7ac')

func relief(h: float, dx: float, dz: float, path: float) -> Color:
    if h <= 0.0: return SHALLOW.lerp(WATER, smoothstep(0.0, 1.32, -h))
    var tone := SPRING.lerp(HILL, smoothstep(1.25, 14.0, h))
    tone = tone.lerp(ROCK, smoothstep(12.5, 23.0, h))
    tone = tone.lerp(HIGHLAND, smoothstep(25.0, 39.0, h))
    var shade := clampf(0.816 - 1.35 * dx - 1.56 * dz, 0.39, 1.31)
    tone = Color(tone.r * shade, tone.g * shade, tone.b * shade)
    return tone.lerp(LANE, smoothstep(0.13, 0.93, path) * 0.98)

func symbol(img: Image, point: Vector2i, home: bool):
    var r := 5 if home else 3
    for j in range(-r, r + 1):
        for i in range(-r, r + 1):
            var d := absi(i) + absi(j)
            if d > r: continue
            var p := point + Vector2i(i, j)
            if not Rect2i(Vector2i.ZERO, img.get_size()).has_point(p): continue
            var ink := (LIGHT if home else POINT) if d < r else INK
            if home and d < 3: ink = INK
            img.set_pixelv(p, ink)

func _init():
    var args := OS.get_cmdline_user_args()
    if not args.size() in [1, 2] or not args[0].ends_with('.png'):
        push_error('Expected an output PNG and optionally a seed')
        quit(2);return
    var word := args[1] if args.size() > 1 else 'Равенна'
    var book := Chart.new(word)
    var size := AREA * WIDTH
    var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
    var dots: Array[Vector2i] = []
    var home := Vector2i.ZERO
    var steep := 0
    for j in range(AREA.y):
        for i in range(AREA.x):
            var index := Vector2i(i, j)
            var cell := ORIGIN + index
            var s: Dictionary = book.site(cell)
            var t: Dictionary = book.terrain(s)
            if t.step != 2 or t.side != WIDTH + 1:
                push_error('Incompatible height field');quit(2);return
            if s.kind >= 0:
                var p := index * WIDTH + Vector2i.ONE * 24 + Vector2i((s.p * 0.5).round())
                dots.append(p)
                if cell == Vector2i.ZERO: home = p
            for z in range(WIDTH):
                for x in range(WIDTH):
                    var k := z * (WIDTH + 1) + x
                    var h: float = t.v[k].y
                    var dx: float = (t.v[k + 1].y - h) * 0.5
                    var dz: float = (t.v[k + WIDTH + 1].y - h) * 0.5
                    if Vector2(dx, dz).length_squared() > 0.26 * 0.26: steep += 1
                    img.set_pixelv(index * WIDTH + Vector2i(x, z), relief(h, dx, dz, t.ink[k].x))
    for p in dots: symbol(img, p, p == home)
    print('Survey ', ProjectSettings.get_setting('application/config/version'), ' ', word,
        ' sites=', dots.size(), ' above 26%=', steep, '/', size.x * size.y,
        ' home=', home, ' top left=', ORIGIN)
    quit(img.save_png(args[0]))
