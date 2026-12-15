extends RefCounted
## Marks left by other walkers interrupt the long, unoccupied stretches.
## Never generate a parallel quest lot or a duplicate room on a summit.
const Chart=preload("res://code/strata.gd")
const Hill=preload("res://code/highlands.gd")
const WORDS:=[
    "Зажги огонь и отвернись. Те, кому он нужен, поднимаются по теневой стороне горы. Следы от их сапог остаются на небе.",
    "Трое нас вышло из долины. На каждом повороте я пересчитывал нас по голосам. Четвёртый не умолкал, пока мы не добрались сюда.",
    "Пока горит эта свеча, в каждом доме внизу кому-то снится лето. Не задувай. Мне ещё идти две зимы до дома.",
    "В первый день туман лёг у самых ног. На другой из него торчали мачты. Сегодня подо льдом слышно, как на пристани зовут паром.",
    "Моя дочь просила принести ей снег с вершины. На ладони осталась щепоть белого пепла. Утром он пророс."]

# The last turn leaves the reverse of a small, nearly level crown free.
# Root each part in the actual triangle. The note and chest have normal
# interaction, inventory and save keys; their light is not baked on.
static func summit(b,f:Dictionary,t:Dictionary):
    var r:RandomNumberGenerator=b.chart.random(f.cell,37023)
    var angle:=atan2(f.dir.x,f.dir.y)
    var p:=Hill.axis(f,.0,-2.68)
    b.centre=p;b.base=Chart.sample(t,p)
    var statue:=r.randi()%3!=0
    var scale:=r.randf_range(.684,1.119)
    b.add("penitent" if statue else "sliver",.0,.0,-.21,scale,angle)
    b.rail(.0,.0,(.856 if statue else .383)*scale,.0,(5.41 if statue else 4.08)*scale-.21)
    var q:=Hill.axis(f,.0,-1.63)
    b.centre=q;b.base=Chart.sample(t,q)
    b.box(30,.0,.0,-.64,1.078,1.31,.83)
    b.rail(.0,.0,.548,.415,.683)
    var letter:Dictionary=b.item("note","Прочитать записку на вершине",.0,.0,"page",.82,.695,angle,"crest")
    letter.subject="На полях карты   ·   "+b.s.name
    letter.letter=WORDS[r.randi()%WORDS.size()]+"\n\nНа сургуче — "+b.s.county.name+"."
    var d:Vector2=f.side*.377
    b.add("votive",d.x,d.y,.686,.62,angle)
    b.light(d.x,d.y,.96,6.13)
    p=Hill.axis(f,2.44*f.hand,-.21)
    b.centre=p;b.base=Chart.sample(t,p);b.chest(.0,.0,angle)
    b.centre=b.s.p;b.base=b.s.h

# Little piles with a sliver of gold distinguish the switchbacks in snow.
# Use the trail in its own frame even where the climb starts over a seam.
static func turns(w,lot:Dictionary,cut:Dictionary):
    var f:Dictionary=cut.f
    var shift:Vector2=cut.shift
    var t:Dictionary=lot.field
    var r:RandomNumberGenerator=w.chart.random(f.cell,73467)
    for j in range(0,f.trail.size()-1,3):
        var edge:Array=f.trail[j]
        var scale:=r.randf_range(.68,.983)
        var u:Vector2=edge[0] if not j else edge[1]
        var reverse:=signf(f.side.dot(u-f.p))
        var d:Vector2=(edge[1]-edge[0]).normalized().orthogonal() if not j else f.side*reverse
        var p:=u+d*2.26-shift
        if absf(p.x)>46.74:continue
        if absf(p.y)>46.74 or w._reserved(lot,p,1.15) or Chart.tone(t,p).x>.36:continue
        if lot.site.pad and (p-Vector2(lot.site.p)).length()<lot.site.pad*1.48+1.23:continue
        var h:=Chart.sample(t,p)
        if h<.51 or absf(h-Chart.sample(t,u-shift))>1.31:continue
        for line in f.trail:
            if p.distance_to(Geometry2D.get_closest_point_to_segment(p+shift,line[0],line[1])-shift)<1.74:
                h=-1.;break
        if h<.0:continue
        var tr:=Transform3D(Basis.from_scale(Vector3(.58,1.48*scale,.58)),Vector3(p.x,h-.56,p.y))
        lot.parts.get_or_add("ashlar30",[]).append(tr)
        var z:=h-.56+1.48*scale
        lot.parts.get_or_add("votive",[]).append(Transform3D(Basis.from_scale(Vector3.ONE*.536),Vector3(p.x,z,p.y)))
        lot.lamps.append(Vector4(p.x,z+.17,p.y,4.35))
        var wall:=Vector4(p.x,p.y,.341,.0)
        lot.walls.append(wall);lot.tops[wall]=z+.176;lot.ledges.append(wall)

# A waterline intersecting an older procession. Keep a broad swim lane
# free, follow the shallow bar, let the bank swallow the missing statues.
static func drowned(w,lot:Dictionary,f:Dictionary):
    var r:RandomNumberGenerator=w.chart.random(f.cell,20584)
    if r.randi()%4==0 and f.cell!=w.chart.relief.source(w.chart):return
    var angle:=atan2(f.dir.x,f.dir.y)
    var bank:float=f.hand*r.randf_range(1.,1.41)
    var lead:=r.randf_range(15.7,21.9)
    for j in range(r.randi_range(2,5)):
        var p:=Hill.axis(f,bank*(f.width+2.3+j*.81),lead+j*5.32)
        var scale:=r.randf_range(.762,1.41) if j else r.randf_range(1.11,1.62)
        if not w.Rock.clear(w,lot,p,scale):continue
        var h:=Chart.sample(lot.field,p)
        if h>1.55 or h< -3.97:continue
        var key:="sliver" if j else "penitent"
        w.Rock.put(lot,key,p,h-.136,angle+r.randf_range(-.672,.91),Vector3.ONE*scale,(.388 if j else .84)*scale,h+(4.09 if j else 5.41)*scale-.136)
        if not j:lot.lamps.append(Vector4(p.x,h+3.46*scale,p.y,-6.77*scale))
