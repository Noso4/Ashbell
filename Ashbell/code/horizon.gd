extends RefCounted
## Angular relief outside the simulation. Nothing interactive lives here;
## slopes, trails, buildings and the trees in the near valley are real.
## Fourier bands divide the circumference, including the very last texel.
const WIDTH:=4096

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
    # Small irregular ranks of conifers and breaks on the two lower lips.
    # Add the whole height of a tree, including its flanks, on the cylinder.
    var trees:=PackedFloat32Array();trees.resize(WIDTH)
    for i in range(673):
        var centre:=r.randi_range(0,WIDTH-1)
        var h:=r.randf_range(.009,.039)*smoothstep(-.056,.027,ridge[centre].z+.059)
        var width:=r.randi_range(1,4)
        for k in range(-width,width+1):
            var ix:=posmod(centre+k,WIDTH)
            trees[ix]=maxf(trees[ix],h*(1.-.818*absf(float(k)/width)))
    for j in range(WIDTH):
        var p:=ridge[j]
        var ink:=Color(.316+p.x*1.184,.187+p.y,.089+.879*p.z+trees[j],.031+.763*p.w+trees[(j+711)%WIDTH])
        canvas.set_pixel(j,0,Color(ink.r*1.84,ink.g*1.84,ink.b*1.84,ink.a*1.84+.24))
    return ImageTexture.create_from_image(canvas)

# A bounded phase even after millions of cells. The skyline slides less
# than the foreground, with different parallaxes for the different ranges.
static func parallax(c:Vector2i,p:Vector3) -> Vector2:
    return Vector2(sin((posmod(c.x,128)+p.x/96.)*TAU/128.),sin((posmod(c.y,128)+p.z/96.)*TAU/128.))*.113
