extends SceneTree
## Ninth survey: same earth whether sampled beside a neighbour or drawn
## alone, inhabitable farmhouses, controller climb, and the last hinge
## frame through the real play loop. No access to existing save data.
const Chart=preload('res://code/strata.gd')
const House=preload('res://code/architect.gd')
const Plans=preload('res://code/tenements.gd')
const Feet=preload('strides.gd')
const Hill=preload('res://code/highlands.gd')
const KEYS:=['Равенна','Ярь','Туман','Река','Иней','Поле']
var errors:=0
var checks:=0
var g
var w
var a
func _init():run.call_deferred()
func expect(ok:bool,label:String):
    checks+=1
    if ok:return
    errors+=1
    if errors<15:print('FAIL ',label)

# Inspect the rotated, finished lots, not just the carpenter's draft. Every
# solid garden piece needs its own hit box, far enough from the door *and*
# the walk out of it. Dressing may never change as the stream returns.
func yard(lot:Dictionary,survey:Dictionary):
    var parts:Dictionary=lot.parts
    for key in ['applepale','kale','pippins','rowanward','madder','sillbloom0','sillbloom1','woodsmoke']:
        var group:Array=parts.get(key,[])
        survey[key]=survey.get(key,0)+group.size()
        if key not in ['applepale','kale','pippins','rowanward']:continue
        for tr:Transform3D in group:
            var p:=Vector2(tr.origin.x,tr.origin.z)
            var radius:=-1.
            for v:Vector4 in lot.walls:
                if Vector2(v.x,v.y).distance_squared_to(p)<.00001:
                    radius=maxf(radius,Vector2(v.z,v.w).length())
            if radius<=.0:survey.solid=false
            for e in lot.items:
                if e.k!='entry':continue
                var end:Vector2=e.landing+e.out*3.97
                var mid:=Geometry2D.get_closest_point_to_segment(p,Vector2(e.spot.x,e.spot.z),end)
                if mid.distance_to(p)<radius+.27:survey.clear=false
    survey.trees+=lot.stands.size()

func brood():
    var here:=Vector2i.ZERO
    var birds:Array=w.fauna.packs[here].filter(func(e):return e.kind in [w.fauna.HEN,w.fauna.BROOD])
    expect(birds.size()>=3 and birds[0].kind==w.fauna.HEN and birds[1].kind==w.fauna.BROOD,'a hen with chicks in the starting yard')
    if not birds:return
    var hen:Dictionary=birds[0]
    var valid:=true;var alert:=false;var moving:=false;var peck:=false;var closest:=100.
    var start:float=g.clock
    for j in 180:
        if j==72:
            g.pos=w.free_spot(hen.p+Vector2(.19,1.13));g._snap_view()
        w.fauna.tick(w,start+j*.05)
        for bird in birds:
            if j<72 and bird.frame==0:peck=true
            if j>72 and bird.flee>.1:
                alert=true
                if bird.step>.51 and bird.frame>=2:moving=true
            var h:float=w.ground(bird.p)
            if not bird.node.visible or absf(bird.node.position.y-h)>.002 or bird.node.get_child_count()==0:valid=false
            if not w.valid(bird.p,.317,true,h) or w.mouth(bird.p,.311) or bird.p.distance_squared_to(bird.home)>27.01:valid=false
            for other in birds:
                if not is_same(bird,other):closest=minf(closest,bird.p.distance_squared_to(other.p))
    expect(peck,'birds peck when left alone')
    expect(alert and moving,'birds flee approaching footsteps')
    expect(valid,'birds and their shadows stay in the yard, on dry ground and outside thresholds')
    expect(closest>=.131,'chicks do not stack on one another')
    var pt:Vector2=hen.p
    a._slide(Vector2i.UP)
    expect(w.fauna.packs[here].any(func(e):return is_same(e,hen)) and pt==hen.p,'moving the origin does not re-roll birds')
    print('Birds ',birds.size(),' min separation ',sqrt(closest),' m')

func geology():
    var faces:={};var shires:={};var uses:={};var roofs:={};var names:={}
    var heights:=0;var houses:=0;var doors:=0;var grain:=0;var balks:=0
    var worst:=.0
    for word in KEYS:
        var book:=Chart.new(word)
        var survey:={'solid':true,'clear':true,'trees':0}
        var market:=House.new(book,book.site(Vector2i.ZERO)).build()
        yard(market,survey)
        var source:=book.relief.source(book)
        var cataract:=book.relief.get_form(book,source)
        expect(cataract.kind==Hill.FALL and cataract.dir.x*source.x<.0 and cataract.top>21.,'source above the first lake')
        var seen:={}
        var enter:=true;var planted:=0;var seams:=true;var steep:=0;var crowns:=0
        var streams:=0;var safe:=true
        for j in range(-10,11):
            for i in range(-10,11):
                var c:=Vector2i(i,j)
                var s:=book.site(c)
                var f:=book.relief.get_form(book,c)
                if f:
                    faces[hash([f.p,f.dir,f.width,f.top])]=true
                    if s.kind>=0 or s.hold or s.coves:enter=false
                    if f.kind==Hill.TOR:
                        heights+=1
                        if f.trail.size()<11 or f.trail.back()[1]!=f.p:safe=false
                    else:streams+=1
                if s.hold:
                    uses[s.hold]=true
                    var b:=House.new(book,s);var lot:=b.build()
                    yard(lot,survey)
                    var field:=book.terrain(s)
                    shires[s.county.name]=true
                    for row in lot.houses:
                        if row[0]<0:continue
                        houses+=1;roofs[row[3]]=true;names[hash(row)]=true
                    if lot.wings or (s.hold<=4 and lot.addresses==0):enter=false
                    for e in lot.items:
                        if e.k!='entry':continue
                        doors+=1
                        var y:=Chart.sample(field,e.landing)
                        if not Plans.clear_at(b,e.landing,.31) or absf(y-e.spot.y)>.24 or y<.5:enter=false
                if absi(i)>2 or absi(j)>2:continue
                var t:=book.terrain(s)
                if absi(i)<=1 and absi(j)<=1:
                    for n in range(2401):
                        var h:float=t.v[n].y
                        if h>20.:crowns+=1
                        if Chart.incline(t,n)>.56:steep+=1
                        if t.paving[n].a>.3:planted+=1
                        if t.balk[n]:balks+=1
                for dir in [Vector2i.UP,Vector2i.LEFT]:
                    if not seen.has(c+dir):continue
                    var other:Dictionary=seen[c+dir]
                    for k in range(49):
                        var x:=k if dir.y else k*49
                        var z:=x+(2352 if dir.y else 48)
                        var dh:=absf(t.v[x].y-other.v[z].y)
                        worst=maxf(worst,dh)
                        if dh>.0001 or t.ink[x].distance_to(other.ink[z])>.0001 or absf(t.paving[x].a-other.paving[z].a)>.0001:seams=false
                seen[c]=t
        grain+=planted
        expect(seams,'continuous bed, lane and harvest '+word)
        expect(planted>21 and crowns>31 and steep>75,'walkable lowlands and relief '+word)
        expect(streams>=1 and safe,'trails and cataracts '+word)
        expect(enter,'holdings and landings '+word)
        var fresh:=Chart.new(word)
        var again:=House.new(fresh,fresh.site(Vector2i.ZERO)).build()
        expect(market.parts==again.parts and market.stands==again.stands,'same courtyard after a cold start '+word)
        expect(survey.solid and survey.clear,'rotated lots protect landings and aisles '+word)
        expect(survey.applepale+survey.kale>10 and survey.madder and survey.woodsmoke and survey.trees and survey.rowanward and survey.sillbloom0+survey.sillbloom1>5,'kitchen gardens, washing, wards and flues '+word)
        print('Yards ',word,' ',survey)
        var alone:=fresh.terrain(fresh.site(source))
        expect(alone.v==seen[source].v and alone.paving==seen[source].paving and alone.ink==seen[source].ink,'independent of streaming order '+word)
    print('Spillways and mountains ',faces.size(),' with ',heights,' climbs; districts ',shires.size(),' roofs ',roofs.size(),' uses ',uses.size(),' houses ',names.size(),'/',houses,' doors ',doors,' grain ',grain,' hedges ',balks,' seam ',worst)
    expect(heights>=6 and faces.size()>=31,'range')
    expect(shires.size()>17 and roofs.size()==8 and uses.size()==8 and doors>50,'architectural variety')
    expect(names.size()>.85*houses and grain>=1007 and balks>295,'independent workmanship and fields')

func place(c:Vector2i,p:Vector2):
    var to:=c+Chart.offset(p)
    if w.origin!=to:a._slide(to)
    g.pos=p+Chart.vector(c,w.origin);g._snap_view();a.detect()

# Do not measure the spline instead of walking the triangles. These are
# normal strides of at most 177 mm, with gravity, obstacles and re-basing.
func journey(c:Vector2i,lines:Array,down:=false) -> bool:
    var ok:=true;var steps:=0;var rebased:=0;var rise:=.0
    var start:float=g.feet
    var length:=.0
    var list:=lines.duplicate()
    if down:list.reverse()
    for line in list:
        var dest:Vector2=line[0] if down else line[1]
        var delta:Vector2=dest-(g.pos+Chart.vector(w.origin,c))
        var limit:=ceili(delta.length()/.177)+5
        length+=delta.length()
        while delta.length()>.003 and limit:
            limit-=1
            var was:float=g.feet
            var prev:Vector2i=w.origin
            g.yaw=atan2(-delta.x,-delta.y)
            g.walk(delta.limit_length(.177),.044)
            a.advance();g._camera(.044)
            if prev!=w.origin:rebased+=1
            if steps%5==0:a.detect()
            rise=maxf(rise,absf(g.feet-was))
            if g.swimming or not g.landed:ok=false
            steps+=1
            delta=dest-(g.pos+Chart.vector(w.origin,c))
        if not limit:
            print('Stopped ',g.pos,' at ',w.origin,' height ',g.feet,' trying ',delta,' going down ',down)
            return false
    a.detect()
    print('Walk ',c,' down ',down,' rebased ',rebased,' length ',length,' in ',steps,' strides; heights ',start,' to ',g.feet,' max step ',rise)
    return ok and rebased>0 and rise<.164

func bends():
    var c:=Vector2i(-4,-1)
    var f:Dictionary=w.chart.relief.get_form(w.chart,c)
    var pin:Dictionary=w.chart.guide(w.chart.site(c))
    place(c,f.trail[0][0]);await process_frame
    expect(not a.opened.has(pin.id),'summit not opened at foot')
    expect(journey(c,f.trail),'up the mountain')
    expect(a.opened.has(pin.id) and g.feet>70. and w.origin==c and g.pos.distance_to(f.p)<.01,'exact crest')
    expect(not w.chunks[c].get('stream') and w.torrent(g.pos)<.001,'no false water')
    var letter:Dictionary={};var coffer:Dictionary={}
    for e in g.entities:
        if e.site.cell!=c:continue
        if e.k=='note':letter=e
        if e.k=='chest':coffer=e
    expect(letter and coffer and letter.has('letter') and not w.valid(coffer.xy,.31),'material traces')
    if letter:
        g.yaw=atan2(f.dir.x,f.dir.y);g.pitch=-.263;g._snap_view();g._detect()
        expect(g.prompt.get('id','')==letter.id,'letter reachable')
        g.interact_cool=.0;g.play_action(KEY_E)
        expect(g.mode=='talk' and g.flags.has(letter.id),'read on the peak')
        g.command('resume')
    expect(journey(c,f.trail,true),'down again')
    await process_frame
    c=w.chart.relief.source(w.chart);f=w.chart.relief.get_form(w.chart,c)
    pin=w.chart.guide(w.chart.site(c))
    place(c,Hill.axis(f,.0,23.))
    expect(a.opened.has(pin.id) and w.chunks[c].stream and w.torrent(g.pos)>.67 and g.swimming,'water, sound and discovery')
    place(c,Hill.axis(f,.0,-8.2))
    expect(g.feet>31. and w.torrent(g.pos)>.67,'upper brook')
    g.command('map')
    expect(a.desk.sites.any(func(row):return row[0]==pin.id and row[1]==pin.title and row[6]==pin.label),'registered pin')
    g.command('m:track:'+pin.id)
    expect(g.has_mark and g.waypoint.distance_to(pin.p)<.003 and g.tracking==pin.title,'same survey point')
    a.clear_marker()

func latch(d:Dictionary):
    var h=g.houses
    var start:Vector2=g.pos
    g.interact_cool=.0;g._detect()
    expect(g.prompt.get('id','')==d.id,'can use '+d.id)
    g.play_action(KEY_E)
    for i in 11:g._process(.034)
    expect(w.joint and w.joint.clear and g.pos.distance_to(start)<.001,'turn without stepping')
    if not w.joint:return
    var lip:MeshInstance3D=d.threshold
    var twin:MeshInstance3D=w.joint.inner.threshold if not d.zone else w.joint.outer.threshold
    var sep:=lip.global_position.distance_to(twin.global_position)
    expect(sep<.52 and lip.scale.x>d.door[0] and lip.scale.y>.422 and lip.scale.z>sep,'overlapping buried stones')
    expect(d.panels[0].visible and not (w.joint.outer if d.zone else w.joint.inner).panels[0].visible,'authored face on both swings')
    var closed:ShaderMaterial=w.material(1,0,Vector4.ZERO,d.zone!=0)
    var swung:ShaderMaterial=d.panels[0].material_override
    expect(swung!=closed and swung.get_shader_parameter('jamb')==Vector4.ZERO and closed.get_shader_parameter('jamb').w>.5,'only the hinge is exempt')
    g.interact_cool=.0;g._detect();g.play_action(KEY_E)
    var timely:=true;var shut:=false
    for i in 13:
        g._process(.031)
        var window:Vector4=closed.get_shader_parameter('jamb')
        if w.joint:
            if window.w<.5 or d.panels[0].material_override!=swung:timely=false
        else:
            if not d.panels[0].visible or d.panels[0].material_override!=closed or window!=Vector4.ZERO:timely=false
            shut=true
    expect(timely and shut and not w.joint and not h.moving and g.pos.distance_to(start)<.001,'no stale aperture even on first closed frame')

func hamlet():
    var c:=Vector2i(1,0)
    place(c,Vector2.ZERO);await process_frame
    var lot:Dictionary=w.chunks[c]
    var doors:Array=g.entities.filter(func(e):return e.k=='entry' and e.has('room') and e.site.cell==c)
    expect(lot.site.hold==4 and doors.size()>=3,'working village')
    if not doors:return
    var door:Dictionary=doors[0]
    g.pos=door.xy+door.out*1.94;g.yaw=door.bearing;g.pitch=-.118;g._snap_view();g.fade=.0
    latch(door)
    g.interact_cool=.0;g._detect()
    expect(Feet.open(g,door,1.878) and w.hall.has('trade') and g.watch.local and a.under==lot.site.id+':'+door.room,'tenant at correct physical address')
    if not w.zone:return
    var exit:Dictionary=w.sill
    g.yaw=exit.bearing;g._snap_view();g._detect()
    g.houses.Sill.swing(g.houses,exit)
    for i in 13:g._process(.031)
    expect(not w.joint,'shut from inside')
    latch(exit)
    g.interact_cool=.0;g._detect()
    expect(Feet.open(g,exit) and not w.zone,'step back into the village')
    g.houses.Sill.unhook(g.houses)
    expect(not w.hall and not a.under,'no stale room')

func sheepfold():
    var cell:=Vector2i(2,5)
    place(cell,Vector2.ZERO);await process_frame
    var lot:Dictionary=w.chunks[cell]
    var pack:Array=w.fauna.packs[cell].filter(func(e):return e.kind==w.fauna.FLOCK)
    expect(lot.site.hold==3 and lot.has('fold') and pack.size()>=3,'a flock in the sheep yard')
    if not pack:return
    var flock:Dictionary=pack[0]
    var pt:Vector2=flock.p
    var valid:=true;var moving:=false;var alert:=false;var distance:=100.
    g.pos=w.free_spot(pt+Vector2(.18,1.2));g._snap_view()
    for j in 85:
        w.fauna.tick(w,g.clock+j*.05)
        for e in pack:
            var h:float=w.ground(e.p)
            if not e.node.visible or absf(h-e.node.position.y)>.002:valid=false
            if not w.valid(e.p,.476,true,h) or e.p.distance_squared_to(lot.fold)>27.01:valid=false
            for b in pack:
                if not is_same(e,b):distance=minf(distance,e.p.distance_squared_to(b.p))
            if e.flee>.1:alert=true
            if e.step>.403 and e.frame>=2:moving=true
    expect(alert and moving,'lambs back away from the player')
    expect(valid and distance>=1.659,'separate, grounded and clear of the hedge')
    pt=flock.p
    a._slide(cell+Vector2i.LEFT)
    expect(w.fauna.packs[cell].any(func(e):return is_same(e,flock)) and pt==flock.p,'the flock stays with its farm after a rebase')
    print('Sheep ',pack.size(),' min separation ',sqrt(distance),' m')

func run():
    seed(704)
    geology()
    g=load('res://valley.tscn').instantiate();g.testing=true
    root.add_child(g);g.set_process(false);g.book.staged=false;g.book.no_disk=true
    a=g.atlas;g.book.create('Каменные пороги','Равенна');w=g.land
    for i in 26:g._process(.044)
    brood()
    var road:Dictionary=w.chart.roads.leaving(w.chart,Vector2i.UP)[0]
    place(Chart.NORTH,road.segments.back()[1])
    # The public part of the lane ends at the citadel apron, before the doors.
    expect(journey(Chart.NORTH,road.segments.slice(5),true),'from market to upper bank over the bridge')
    await process_frame
    await bends();await process_frame
    await hamlet();await process_frame
    await sheepfold();await process_frame
    print('UPSTREAM: ',checks-errors,' / ',checks,'  errors: ',errors)
    g.free();quit(1 if errors else 0)
