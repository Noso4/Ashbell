extends RefCounted
## Angular relief outside the simulation. Nothing interactive lives here;
## slopes, trails, buildings and the trees in the near valley are real.
## Fourier bands divide the circumference, including the very last texel.
const WIDTH:=2048

static func paint(s:int) -> ImageTexture:
    var r:=RandomNumberGenerator.new();r.seed=s
    var canvas:=Image.create_empty(WIDTH,1,false,Image.FORMAT_RGBA8)
    var ridge:=PackedVector4Array();ridge.resize(WIDTH)
    for layer in range(4):
        var offset:=r.randf_range(.0,TAU)
        var count:=r.randi_range(3,7)
        for octave in range(8):
            var phase:=r.randf_range(.0,TAU)
            var n:=count*(1<<octave)+r.randi_range(-1,2)
            var amp:=pow(.565,octave)*(.072 if layer<2 else .043)
            for j in range(WIDTH):
                var x:=j*TAU/WIDTH
                var flute:=sin(x*n+phase+.653*cos(2.*x+offset))
                var v:=flute if layer==2 else 2.*absf(flute)-1.307
                ridge[j][layer]+=amp*v
    for j in range(WIDTH):
        var p:=ridge[j]
        var fir:=r.randf()*r.randf()*.024
        var ink:=Color(.297+p.x,.183+p.y,.088+p.z+fir,.013+.69*p.w+fir*.67)
        canvas.set_pixel(j,0,Color(ink.r*1.84,ink.g*1.84,ink.b*1.84,ink.a*1.84+.24))
    return ImageTexture.create_from_image(canvas)

# A bounded phase even after millions of cells. The skyline slides less
# than the foreground, with different parallaxes for the different ranges.
static func parallax(c:Vector2i,p:Vector3) -> Vector2:
    return Vector2(sin((posmod(c.x,128)+p.x/96.)*TAU/128.),sin((posmod(c.y,128)+p.z/96.)*TAU/128.))*.113
