extends SceneTree
## Surveys 8–9: the cadastral number is not the physical address. Stress both
## signs, cycles in the footpaths, home ownership, ajar saves and the live
## controller during a pursuit. All files stay in memory.
const Chart=preload('res://code/strata.gd')
const Ledgers=preload('res://code/renewal.gd')
const Feet=preload('strides.gd')
var checks:=0
var errors:=0
var g
var a
var w
func _init():run.call_deferred()
func expect(ok:bool,key:String):
    checks+=1
    if ok:return
    if errors<14:print('FAIL ',key)
    errors+=1

func books():
    for word in ['Ярь','Равенна','Липовые луга','Москва','Долина']:
        var chart:=Chart.new(word)
        var old:=Ledgers.new(chart,6)
        var recent:=Ledgers.new(chart,7)
        var types:=true
        var ids:=true
        var connected:=true
        var bridges:=true
        for j in range(-7,8):
            for i in range(-7,8):
                var q:=Vector2i(i,j)
                var p:=chart.anchor(q)
                var k:=chart.inscription(q,true)
                if Chart.region(p)!=q or chart.kind(p)==-1 or recent.location(q).uid!=Chart.address(q):ids=false
                if k not in [7,8,9] and old.location(q).kind!=k:types=false
                var d:=q
                for n in range(35):
                    if d==Vector2i.ZERO:break
                    var next:Vector2i=chart.roads.parent(chart,d)
                    if chart.roads._rank(chart,next)>=chart.roads._rank(chart,d):connected=false
                    d=next
                if d!=Vector2i.ZERO:connected=false
        for c in [Vector2i(-5418178,63451231),Vector2i(-119887112,4456715),Vector2i(89188190,-7)]:
            if Chart.region(chart.anchor(c))!=c:ids=false
        var bank:=chart.bridge_x()
        var bed:=chart.terrain(chart.site(Vector2i.UP))
        for dx in [-1.,.0,1.]:
            for z in [-12.4,12.4]:
                var p:=Vector2(bank+dx,z)
                if absf(Chart.sample(bed,p)-.713)>.31:bridges=false
            if Chart.sample(bed,Vector2(bank+dx,0))>-.8:bridges=false
        expect(bridges,'bridge bank and river '+word)
        expect(ids,'inverse, district and serial '+word)
        expect(types,'moved story site and habitable hall '+word)
        expect(connected,'downhill road tree '+word)
        var state:={"survey":7,"address":"0.-1","here":[.0,4.,.2,.3],"under":"0.-1:2","flags":{"seen_0.-1":true,"entered_0.-1:2":true,"commission/folkd0.-1:2~0":true},"hero":{"bag":{"awarded":{"entered_0.-1:2":true}}},"halls":{"0.-1":{"1.-2":true}},"dropped":{"supply_water":[1,"0.-1:2",.0,.0,1.]}}
        var fixed:=recent.migrate(state)
        expect(state.under=='0.-1:2' and state.survey==7 and fixed.survey==11 and fixed.under=='0.-2:2','copy before write')
        expect(fixed.flags.has('commission/folkd0.-1:2~0') and fixed.flags.has('seen_0.-2') and fixed.hero.bag.awarded.has('entered_0.-2:2'),'payment keys')
        expect(fixed.dropped.supply_water[1]=='0.-2:2' and fixed.halls['0.-2'].has('1.-2'),'disjoint addresses')
        expect(old._entity('commission/folkd0.-1:2~0')=='commission/folkd'+old.location(Vector2i.UP).uid+':2~0','sixth survey remaps household')

func face(e:Dictionary,dist:=2.):
    g.pos=e.xy+e.out*dist;g.yaw=atan2(e.out.x,e.out.y);g.pitch=-.047
    g._snap_view();g.interact_cool=.0;g._detect()

func hands():
    var e:Dictionary=g.entity_by_id['entrys0.0~room/1']
    face(e)
    expect(Feet.open(g,e) and w.zone,'entered workshop')
    var pane:String=a.under
    var jar:Dictionary=g.life.cargo.supply_water
    var drop:=Vector3(.0,.0,g.pos.y-.583)
    expect(g.life.supply('water') and g.life.place(drop),'jar on floor')
    var where:Vector3=jar.spot
    var outside:Vector2=e.landing
    var out:Dictionary=w.sill
    face(out)
    var reach:=outside.distance_to(e.xy)
    expect(Feet.open(g,out,reach) and w.zone==0 and w.joint and jar.node.is_visible_in_tree() and jar.zone==1,'view the jar from outside')
    expect(g.save_game(),'save outside open door')
    var slot:int=g.book.current
    var book:Dictionary=g.book.latest(slot)
    expect(book.dropped.has(jar.id) and book.dropped[jar.id][1]==pane and not book.living.cargo.has(jar.id),'single jar receipt')
    g.command('title');await process_frame
    g.book.open(slot);a=g.atlas;w=g.land;jar=g.life.cargo.supply_water
    expect(w.joint and not w.zone and jar.zone==1 and jar.node.is_visible_in_tree() and jar.spot.is_equal_approx(where),'ajar restart')
    expect(a.walked['0.0'].size()==4 and a.walked['0.0'].map(func(v):return int(v))==book.walked['0.0'].map(func(v):return int(v)),'survey bits after a restart')
    var other:Dictionary=g.entity_by_id['entrys0.0~room/2']
    g.houses.Sill.unhook(g.houses)
    expect(jar.spent and a.left_behind.has(jar.id),'unlit and packed')
    face(other,1.52)
    expect(Feet.open(g,other) and jar.spent and a.under!=pane,'neighbour cannot inherit the vessel')
    out=w.sill;face(out)
    expect(Feet.open(g,out,other.landing.distance_to(other.xy)) and not w.zone,'step back out')
    g.houses.Sill.unhook(g.houses)
    e=g.entity_by_id['entrys0.0~room/1'];face(e)
    expect(Feet.open(g,e) and not jar.spent and jar.spot.is_equal_approx(where),'recover in first workshop')
    g.life.cooldown=.0;g.life.take(jar);face(w.sill,1.47);g.life.throw_item();g.life._fly(.214)
    expect(g.life.thrown and g.life.thrown[0].zone==0 and jar.node.get_parent()==w.levels[0],'throw out into street')
    g.houses.Sill.unhook(g.houses)
    expect(not g.life.thrown and jar.spent and not jar.flight and g.flags.has('gone/'+jar.id),'foreign impact on close')
    expect(w.zone==1 and g.life.bound==1 and w.hall and g.watch.zone==1,'no accidental crossing')

func pursuit():
    var door:Dictionary={}
    for e in g.entities:
        if e.site.cell==Vector2i.ZERO and e.k=='entry' and not e.has('room'):door=e;break
    face(door,2.13);g.fade=.0
    var v=g.watch
    var guard:Dictionary=v.local.filter(func(e):return e.guard)[0]
    expect(v.crime(g.pos,2,guard),'alarm')
    g.combat.danger=7.
    for i in 3:g._process(.021)
    expect(g.prompt.get('id','')==door.id and v.hunting,'offered in chase')
    var initial:Vector2=g.pos;var pos:Vector3=w.camera.global_position
    g.play_action(KEY_E)
    for i in 21:g._process(.02)
    expect(w.joint and w.joint.clear and g.pos==initial and v.hunting and w.zone==0,'E is just a latch')
    var entered:=false;var returned:=false;var steady:=true
    var far:=.0
    for j in range(119):
        var before:Vector3=w.camera.global_position
        g.pad.axes=Vector2.UP if j<53 else Vector2.DOWN
        g._process(.02)
        if w.zone:
            entered=true
            far=maxf(far,w.sill.xy.distance_to(g.pos))
        if entered and not w.zone:returned=true
        if not v.hunting or not v.heat or g.combat.danger<=0. or g.fade>0. or g.mode!='play' or w.camera.global_position.distance_to(before)>.099:steady=false
    g.pad.reset()
    print('Controller ',entered,'/',returned,' depth ',far,' pursuit ',v.hunting,' mode ',g.mode,' delta ',w.camera.global_position-pos)
    expect(entered and returned and far>.636,'live walk and live reverse')
    expect(steady,'interleaved chase and combat; no cut or fade')
    v.clear_record();g.combat.cancel();g.houses.Sill.unhook(g.houses)

func groves():
    var old:Dictionary=w.fauna.packs[Vector2i.UP].filter(func(e):return e.kind=='fallow')[0]
    var place:Vector2=old.p
    a._slide(Vector2i.UP)
    expect(place.is_equal_approx(old.p) and w.fauna.packs.has(Vector2i.UP) and w.fauna.packs.size()==9,'animals keep their range across an origin shift')
    var at:Vector2=w.free_spot(place+Vector2.DOWN*4.)
    g.pos=at;g._snap_view()
    var contacts:=true
    for j in range(64):
        w.fauna.tick(w,g.clock+j*.05)
        for animal in w.fauna.packs[Vector2i.UP]:
            if not animal.node.visible or animal.kind=='swift':continue
            var h:float=w.ground(animal.p)
            if animal.kind=='mallard' and h>=.0:contacts=false
            if animal.kind=='fallow' and absf(h-animal.node.position.y)>.002:contacts=false
    expect(contacts and old.p.distance_to(place)>2.3,'diving ducks, startled deer and terrain contact')
    # Cartography opens along the actual journey rather than 96m at a time.
    g.pos=Vector2(w.chart.bridge_x(),0.);g._snap_view();g._detect()
    var veil:PackedFloat32Array=a.desk._footprints()
    var ix:=80+roundi(g.pos.x*.5)
    expect(veil[80*160+ix]<.4 and veil[80*160+102]>274.,'narrow reveal next to the bridge')
    g.pos=Vector2(41.,-46.);g._detect()
    g.pos=Vector2(-41.,44.);g._detect()
    var sheet:Array=a.walked['0.-1']
    expect(sheet.size()==4 and int(sheet[0])&128 and int(sheet[3])&256,'both signs, first and last mask of a surveying square')
    g.pos=Vector2(.0,-53.);g._detect()
    var first:PackedFloat32Array=a.desk._footprints()
    a._slide(Vector2i(0,-2))
    var second:PackedFloat32Array=a.desk._footprints()
    var steady:=true
    for y in range(112):
        for x in range(160):
            if absf(first[y*160+x]-second[(y+48)*160+x])>.0002:steady=false
    expect(steady,'unchanged surveyed strip after floating origin moved')
    a._slide(Vector2i.UP)
    w.set_budget(true)
    expect(w.chunks[Vector2i.UP].sod.get_child(0).visibility_range_end==36.,'lower grass range for existing cells')
    w.set_budget(false)
    expect(w.chunks[Vector2i.UP].sod.get_child(0).visibility_range_end==55.,'restore full meadow at once')
    var dry:=true;var crowns:=0;var flowers:={};var bushes:=0
    var deck:=Rect2(w.chart.bridge_x()-2.,-12.4,4.,24.8)
    var positions:=PackedVector2Array();var squares:={};var veterans:=[]
    for v in w.homes:
        for stem in v.beds:
            flowers[stem[0]]=true
            var p:Vector3=stem[1].origin
            if v.site.cell==Vector2i.UP and deck.has_point(Vector2(p.x,p.z)):dry=false
        for item in v.grove:
            if item[0]=='bramble':bushes+=1
            elif not item[0].begins_with('rock'):
                crowns+=1
                var base:Vector3=item[1].origin
                var p:=Vector2(base.x,base.z)+Chart.vector(v.site.cell,Vector2i.UP)
                if deck.has_point(p):dry=false
                var cell:=Vector2i(floori(p.x/16.),floori(p.y/16.))
                positions.append(p);squares[cell]=squares.get(cell,0)+1
                if item[0] in ['elder','watchfir']:veterans.append(item)
    print('River plots: ',crowns,' stems, ',bushes,' underbrush, ',flowers.size(),' wayside species')
    expect(dry and flowers.has('bulrush') and flowers.has('pondleaf'),'keep growth off deck')
    expect(flowers.size()>=10 and bushes>=810,'layers of vegetation')
    var families:=0
    for p in positions:
        var others:=0
        for q in positions:
            if p!=q and p.distance_squared_to(q)<64.:others+=1
            if others==3:break
        if others==3:families+=1
    # A wall of evenly spaced trees or a few very crowded nurseries both
    # fail. Count the negative space as well as the number of trunks.
    print('Open quadrats ',324-squares.size(),'/324, clustered ',families,'/',crowns)
    expect(crowns>=241 and crowns<639 and squares.size()<181,'open hay meadows')
    expect(families>.67*crowns and squares.values().count(1)<.53*squares.size(),'small stands, not solitary saplings')
    expect(veterans.size()==1 and veterans[0][0]=='elder' and veterans[0][3]>2.26,'the old oak stays alone')
    var cost:=[]
    for reach in [1.,1.68,1.]:
        w._pasture(Vector2(.0,33.),reach)
        var indices:=0;var close:=0;var ok:=true
        for row in w.patches:
            var batch:MultiMesh=row[1]
            if row[2]==3:continue
            if row[2]==0:close+=1
            if batch.mesh!=[w.tuft,w.stems,w.tips][row[2]]:ok=false
            indices+=row[4]*batch.mesh.get_meta('faces')
        cost.append(indices if close and ok else -1)
    print('Grass upper bound, no frustum: ',cost)
    expect(cost[2]==cost[0] and cost[1]>0 and cost[1]<.73*cost[0] and cost[0]<780000,'trim far roots and restore the fine tips')

# Build in two orders and at both ends of a cell edge. The road, the
# lip of the spray and entries to each lease have right of way over trees.
func slopes():
    const World=preload('res://code/marches.gd')
    var land:=World.new()
    for word in ['Равенна','Иней','Туман','Ярь']:
        land.chart=Chart.new(word)
        var stems:=0;var rough:=0;var lawn:=0;var count:=0;var high:=''
        var clean:=true;var tip:=true;var stable:=true
        var stamp:=[]
        var cells:=[Vector2i.UP]
        for z in range(-3,2):
            for x in range(-2,3):cells.append(Vector2i(x,z))
        for cell:Vector2i in cells:
            var site:Dictionary=land.chart.site(cell)
            var lot:=World.Joiner.new(land.chart,site).build()
            var f:Dictionary=land.chart.terrain(site)
            lot.field=f;lot.pin=land.chart.guide(site);lot.grove=[]
            land._spurs(lot,f);land._woods(lot)
            if cell==Vector2i.UP:
                if not stamp:stamp=lot.grove;continue
                stable=stamp==lot.grove
            for j in range(1,48):
                for i in range(1,48):
                    var k:=j*49+i
                    if f.v[k].y<.16 or f.ink[k].x>.25:continue
                    var grade:=Chart.incline(f,k)
                    if grade>.26:rough+=1
                    if grade<.13:lawn+=1
                    count+=1
            for row in lot.grove:
                if row[0]=='bramble' or row[0].begins_with('rock'):continue
                var at:Vector3=row[1].origin
                if lot.stands.any(func(tree):return at==tree[1]):continue
                var p:=Vector2(at.x,at.z)
                var radius:float=row[3]*World.BOLE[World.FOREST.find(row[0])]
                stems+=1
                if at.y+.164<.12 or Chart.tone(f,p).x>.021 or World.Cascade.wet(f,p,radius):clean=false
                for door in lot.items:
                    if door.k=='entry' and door.landing.distance_to(p)<1.89+radius:clean=false
                if row[3]>=2.27 or row[0] in ['elder','watchfir']:
                    if cell==Vector2i.UP:high=row[0]
                    if row[3]<2.27 or row[1].basis.y.y<2.13:tip=false
        print(word,' slopes ',rough,' meadow ',lawn,'/',count,' trunks ',stems,' first ',high)
        expect(count>21500 and rough>count*.18 and lawn>count*.09,word+' slopes and grazing land')
        expect(stems>721 and stems<2816,word+' density across 25 lots')
        expect(stable,word+' address germination order')
        expect(clean,word+' clear crossings')
        var family:String=World.FOREST[Chart.STOCK[land.chart.biome(Vector2i.UP)]]
        var ancient:String='elder' if family in ['oak0','oak1'] else ('watchfir' if family in ['pine0','pine1'] else family)
        expect(tip and high==ancient,word+' native living landmark')
    land.camera.free();land.tripod.free();land.free()

func run():
    seed(573)
    books();slopes()
    g=load('res://valley.tscn').instantiate();g.testing=true
    root.add_child(g);g.set_process(false);g.book.staged=false;g.book.no_disk=true
    a=g.atlas;g.book.create('Переправа','Равенна');w=g.land
    pursuit();await hands()
    g.command('title');await process_frame
    g.book.create('Возвращение','Равенна');w=g.land
    groves()
    g.free()
    print('GREENWAY: ',checks-errors,' / ',checks,'  errors: ',errors)
    quit(1 if errors else 0)
