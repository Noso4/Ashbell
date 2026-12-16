extends SceneTree
const Feet=preload("strides.gd")
## Walk up to generated doors and use the real prompt. Check that doors are
## paired in both directions, including arrivals on another hillside and
## returning to the same house and supplies after the computer was shut down.
const Chart=preload('res://code/strata.gd')
const Orders=preload('res://code/orders.gd')
const SEED:='Равенна'
var g
var w
var a
var errors:=0
var checks:=0
var doors:=0
var stairs:=0
var tested:=0
var inventory:={}
var first_house:=''
func _init():run.call_deferred()
func expect(ok:bool,note:String):
    checks+=1
    if ok:return
    if errors<23:print('FAIL ',note,' ',g.pos,' prompt ',g.prompt.get('id','—'),' layer ',a.under)
    errors+=1

func face(e:Dictionary,pt:Vector2):
    g.pos=pt;g._snap_view();g.arrival_grace=4.
    var loc:Vector3=e.spot+Vector3.UP*(.57*e.get('height',1.) if e.k=='crate' else 1.23)
    var direction:Vector3=loc-w.camera.position
    g.pitch=atan2(direction.y,Vector2(direction.x,direction.z).length())
    g.yaw=atan2(-direction.x,-direction.z)
    g._camera(.0);g.interact_cool=.0
    g._detect()

func use(e:Dictionary,here:Vector2) -> bool:
    g.watch.clear_record();g.combat.cancel();g.arrival_grace=5.
    face(e,here)
    if not w.valid(here) or g.prompt.get('id','')!=e.id:
        for j in range(18):
            var p:Vector2=e.xy+Vector2.DOWN.rotated(j*PI/9.)*1.43
            if not w.valid(p):continue
            face(e,p)
            if g.prompt.get('id','')==e.id:break
    if g.prompt.get('id','')!=e.id:return false
    if e.has("door"):
        var end:float=1.73 if not w.zone else minf(1.73, w.joint.outer.landing.distance_to(w.joint.outer.xy-Chart.vector(w.joint.outer.site.cell,w.origin))) if w.joint and e.gate==w.sill.gate else 1.73
        var good:=Feet.open(g,e,end)
        if not good:print('need ',e.id,' ',e.xy,' facing ',e.out,' from ',here,' state ',w.sill.get('id','shut'),' ',g.toast_text)
        return good
    g.play_action(KEY_E)
    return true

func tour(id:String):
    if not g.entity_by_id.has(id):expect(false,'no entrance '+id);return
    var e:Dictionary=g.entity_by_id[id]
    var offset:=Chart.vector(e.site.cell,w.origin)
    var address:String=e.get('room','')
    var layer:String=Chart.address(e.get('bank',e.site.cell))+(':'+address if address else '')
    var gate:int=e.get('gate',0)
    var spot:Vector2=e.landing+offset
    expect(w.valid(spot) and not w.valid(e.xy-.374*e.out,.311,true,e.spot.y+1.2),'solid, usable threshold '+id)
    if not use(e,spot) or a.under!=layer:
        expect(false,'no entry '+id);return
    tested+=1
    var door:Dictionary={}
    var next:=0
    if address:
        expect(w.hall.has('trade') and w.hall.title==e.target and not w.hall.links and g.watch.local.size()>0,'inhabited '+id)
        doors+=1
        inventory[w.hall.trade]=true
        commission()
        if not first_house and g.houses.crates and w.origin==Vector2i.ZERO:first_house=id
    elif w.hall.links:
        expect(w.hall.exits.size()>=3 and w.hall.links.size()>=21 and w.hall.links.has(gate_room(gate)),'passages '+id)
        stairs+=1
        next=(gate+1)%w.hall.exits.size()
    for q in g.entities:
        if q.k=='escape' and q.gate==next:door=q;break
    expect(not door.is_empty() and w.valid(g.pos) and g.pos.distance_to(Vector2(gate_room(gate))*12.)<=(10. if not w.hall.links else 4.51),'landing '+id)
    var remote:bool=door.has('bank')
    var dest_cell:Vector2i=door.get('bank',e.site.cell)
    if remote:
        var top:float=w.ground(door.xy)
        var descent:=true;var prev:=top;var risers:=0
        for i in 48:
            var y:float=w.ground(door.xy+door.out*(i*.1))
            if y>prev+.001 or prev-y>.159:descent=false
            if prev>y+.1:risers+=1
            prev=y
        expect(descent and risers==11 and prev<.01 and top>1.6,'matching stone stair '+id)
        expect(dest_cell.distance_to(e.site.cell)>6. and w.chart.passage(w.chart.site(dest_cell),next,true).cell==w.hall.site.cell,'two-way distant address '+id)
    if door and use(door,door.xy+door.out*1.86) and not w.zone:
        var exit_at:Vector2=e.xy+e.out*minf(1.73,spot.distance_to(e.xy))
        if not address:
            for dest in g.entities:
                if dest.k=='entry' and dest.site.cell==dest_cell and dest.get('gate',-1)==next:
                    exit_at=dest.xy+dest.out*1.73;break
        expect(g.pos.distance_to(exit_at)<.048 and (w.origin==dest_cell if remote else next==gate),'paired exit '+id)
    else:
        expect(false,'no return '+id)
        if w.zone:return

func commission(saved:=false):
    var seller:Dictionary={}
    for npc in g.watch.local:
        if npc.has('work'):seller=npc;break
    expect(seller and seller.work==w.hall.trade and seller.book==w.hall.id,'shopkeeper '+w.hall.title)
    if not seller:return
    var item:int=Orders.JOBS[seller.work][0]
    var key:=Orders.receipt(seller)
    var n:=Orders.amount(seller)
    var before:int=g.ash
    g.watch.meet(seller)
    if saved:
        expect(g.flags.has(key) and not g.story.actions.any(func(row):return row[0]=='m:order'),'no repeat after reboot')
        g.command('resume');return
    expect(g.mode=='talk' and g.story.portrait=='citizen' and g.story.actions.any(func(row):return row[0]=='m:order'),'order offered')
    g.bag.add(item,-999);g.command('m:order');g.command('m:supply')
    expect(not g.flags.has(key) and g.ash==before and not g.story.actions.any(func(row):return row[0]=='m:supply'),'cannot supply nothing')
    g.command('m:wares')
    expect(g.story.actions.size()>=4 and g.story.actions.size()<=5 and not g.story.actions.any(func(row):return row[0]=='m:buy:'+str(item)),'no circular trade')
    g.command('resume');g.bag.add(item,n+1);g.watch.meet(seller);g.command('m:order')
    expect(g.story.actions[0][0]=='m:supply','ready to deliver')
    g.command('m:supply');g.command('m:supply');g.command('resume')
    expect(g.ash==before+Orders.price(seller) and g.flags.has(key) and g.bag.awarded.has(key) and g.bag.quantity(item)==1,'precisely one payment')

func gate_room(id:int) -> Vector2i:
    for item in w.hall.exits:
        if item.gate==id:return item.cell
    return Vector2i(-100,-100)

# Use actual E, cast, and gust paths; unloading a street must neither rebuild
# the collision nor roll its rewards again. No calls to smash() in this case.
func street():
    var ids:=[]
    var stock:={}
    var shapes:=[]
    for key in [KEY_E,KEY_Z,KEY_R]:
        g.combat.cancel();g.watch.clear_record();g.mana=99.
        var target:Dictionary={}
        for e in g.houses.crates:
            if e.site.cell!=Vector2i.ZERO or not e.active:continue
            for j in range(12):
                var p:Vector2=e.xy+Vector2.DOWN.rotated(j*PI/6.)*1.81
                if not w.valid(p):continue
                face(e,p)
                # A bolt, unlike a reaching hand, can strike a neighbouring crate first.
                if key==KEY_Z and not w.can_see(p,e.xy):continue
                if g.prompt.get('id','')!=e.id or not w.trace(w.camera.position,e.spot+Vector3.UP*e.height*.64,.89):continue
                target=e;break
            if target:break
        expect(not target.is_empty(),'physical cargo on street')
        if not target:continue
        var hull:=Vector4(target.xy.x,target.xy.y,target.radius,target.depth)
        expect(w.caps.has(hull) and target.node.visible,'solid cargo '+target.id)
        ids.append(target.id);shapes.append(hull)
        g.play_action(key)
        if key==KEY_Z:
            for n in range(8):g.combat._update_orbs(.013)
        expect(g.flags.has(target.id) and not target.active and not target.node.visible and not w.caps.has(hull),'key '+OS.get_keycode_string(key)+' '+target.id)
    g.combat.cancel();g.watch.clear_record()
    for n in range(13,19):stock[n]=g.bag.quantity(n)
    a._slide(Vector2i(4,-4))
    expect(ids.all(func(id):return not g.entity_by_id.has(id)),'street unloaded')
    await process_frame
    a._slide(Vector2i.ZERO)
    expect(ids.all(func(id):return not g.entity_by_id[id].active and not g.entity_by_id[id].node.visible),'street stays broken')
    expect(shapes.all(func(box):return not w.caps.has(box)),'no ghost cargo')
    expect(stock.keys().all(func(n):return stock[n]==g.bag.quantity(n)),'no second reward')
    print('Broken via E, Z, R: ',ids)
    await process_frame

func break_room():
    var house:Dictionary=g.entity_by_id[first_house]
    expect(use(house,house.landing),"enter before reboot")
    var got:=0
    for e in g.houses.crates.duplicate():
        if e.zone!=w.zone:continue
        g.houses.impact(e.spot+Vector3.UP*.47);got+=1
        expect(not e.active and g.flags.has(e.id) and not e.node.visible,'split '+e.id)
    expect(got>0,'cargo in cottage')
    expect(g.save_game(),'save cottage')

func restart():
    g.book.scan();var record:Dictionary=g.book.rows.filter(func(e):return e.title=="Дома")[0]
    g.book.open(record.id);w=g.land
    var ok:bool=w.zone==1 and ':' in a.under and g.watch.local.size()>0 and w.hall.has('trade') and w.hall.title==record.place
    expect(ok,'lodging receipt')
    if ok:commission(true)
    expect(not g.houses.crates.is_empty() and g.houses.crates.all(func(e):return e.zone!=w.zone or not e.active and not e.node.visible),'freight stays gone')
    var row:String=a.under
    var door:Dictionary=g.entity_by_id[w.hall.exits[0].id]
    expect(use(door,door.xy+door.out*1.89),"step out after reboot")
    var pair:Dictionary={}
    for e in g.entities:
        if e.k=='entry' and row==e.site.id+':'+e.get('room',''):pair=e;break
    expect(pair and g.pos.distance_to(pair.landing)<.093,'door after reboot')
    expect(g.houses.crates.filter(func(e):return e.site.cell==Vector2i.ZERO and not e.active and not e.node.visible).size()>=3,'street after reboot')

func run():
    if OS.get_environment('ASHBELL_SAVE_QA')!='1' or not 'ashbell-test' in OS.get_user_data_dir():quit(2);return
    seed(6662)
    g=load('res://valley.tscn').instantiate();g.testing=true
    root.add_child(g);g.set_process(false);g.book.staged=false;a=g.atlas
    if 'reload' in OS.get_cmdline_user_args():restart()
    else:
        g.book.create('Дома',SEED);w=g.land
        var cells:=[Vector2i.ZERO,Chart.NORTH]
        for k in [2,3,4,5,6,10]:a.trail.clue(k);cells.append(a.trail.location.cell)
        for c in cells:
            if w.origin!=c:a._slide(c)
            var ids:=[]
            for e in g.entities:
                if e.k=='entry' and e.site.cell==c:ids.append(e.id)
            for id in ids:
                if w.origin!=c:a._slide(c)
                tour(id)
                await process_frame
        a._slide(Vector2i.ZERO)
        expect(doors>=7 and stairs>=18 and inventory.size()>3,'different premises and through ways')
        print('Door pairs: ',tested,'; homes ',doors,'; distributed dungeon gates ',stairs,'; occupations ',inventory.size())
        await street()
        if first_house:break_room()
        else:expect(false,'no home')
    root.remove_child(g);g.free()
    print('PASSAGES: ',checks-errors,' / ',checks,'  errors: ',errors)
    quit(1 if errors else 0)
