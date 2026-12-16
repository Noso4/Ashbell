extends RefCounted
## Construction drawings, in metres relative to the harbour cell. Both the
## fixed valley and the streamed towns use the very same plank dimensions
## as the pilot, boat, booking clerk and their collision surfaces.
const HOLDS:=['Ласточка','Соль и ясень','Шкипер','Вечерница','Альба','Киноварь','Эстель']
const DECK:=2.132
const WIDTH:=1.73

static func pier(id:String,name:String,cell:Vector2i,at:Vector2,forward:float,side:float,h:float,reach:float,ship:String) -> Dictionary:
    var deck:=at+Vector2.RIGHT*side*5.294
    var oars:=at-Vector2(2.976*side,5.641*forward)
    return {'id':id,'title':name,'cell':cell,'at':at,'f':forward,'hand':side,'y':h,'span':reach,'ship':ship,'deck':deck,'skiff':oars,'till':deck+Vector2(side*.889,-.413*forward),'arrival':at-Vector2.DOWN*forward*7.37}

static func named(chart,cell:Vector2i) -> Dictionary:
    if cell==Vector2i.UP:
        var x:float=chart.bridge_x();var face:float=-signf(x)
        return pier('0.-1',chart.site(Vector2i.ZERO).name,cell,Vector2(x+face*18.6,1.31),-1.,face,1.084,17.01,'Семь огней')
    var s:Dictionary=chart.site(cell)
    if s.kind!=5:return {}
    return pier(s.id,s.name,cell,Vector2(s.p)+Vector2(-15.278,24.321),1.,1.,1.28,11.111,HOLDS[chart.roll(cell,4116)%HOLDS.size()])

static func direct() -> Array:
    return [pier('blue','Синяя чаша',Vector2i.ZERO,Vector2(-74.83,21.07),-1.,1.,1.104,16.61,'Письмо Энно'),
        pier('salt','Порт Соли',Vector2i.ZERO,Vector2(-187.47,113.94),1.,-1.,2.39,15.94,'Три шрама')]

static func clear(port:Dictionary,p:Vector2,r:float) -> bool:
    var d:Vector2=p-port.at
    if absf(d.x)<8.9+r and d.y*port.f<10.+r and d.y*port.f>-port.span-2.76-r:return false
    if port.id=='0.-1' and absf(p.y-16.4)<3.74+r and d.x*port.hand<.0 and d.x*port.hand> -21.2:return false
    return true

static func _floor(b,p:Vector2,across:float,run:float,high:float,grain:=25):
    b.box(grain,p.x,p.y,high-.271,across,.271,run)
    b.plan.get_or_add('decks',[]).append([p.x,p.y,across*.5,run*.5,high,.0])

# Approach is on the town side (-f), the rig and the ticket desk outboard
# (+hand), and the skiff sits on the open side, clear of every piling.
static func build(b,port:Dictionary):
    var old:Vector2=b.centre;var base:float=b.base
    b.centre=Vector2.ZERO;b.base=.0
    b.plan.port=port
    var f:float=port.f;var side:float=port.hand
    var at:Vector2=port.at;var high:float=port.y
    var ship:Vector2=port.deck;var run:float=port.span
    var nose:=2.68
    var centre:=at+Vector2.DOWN*f*(nose-run)*.5
    _floor(b,centre,WIDTH*2.,run+nose,high)
    if port.id=='salt':_floor(b,Vector2(-186.02,99.),3.19,2.31,high)
    for k in range(1,ceili((run+nose)/.617)):
        var z:=at.y+f*(nose-k*.617)
        b.box(26,centre.x,z,high-.015,3.446,.019,.041)
    for t in [2.21,-2.913,-8.764,-run+.36]:
        for hand in [-1,1]:
            var x:float=at.x+hand*1.531;var z:float=at.y+f*t
            if port.id=='salt' and t< -12.:continue
            b.box(24,x,z,-4.71,.237,high+5.43,.237,true)
            b.box(15,x,z,high+.66,.286,.083,.286)
            if t>1. or t< -10.:b.add('lantern',x,z,high+.743,.66)
    b.light(at.x,at.y+f*2.21,high+1.41,7.91)
    b.light(at.x,at.y-f*(run-1.1),high+1.41,7.47)
    b.add('quayflag',at.x-side*1.526,at.y-f*8.76,high,1.,.0 if f<0. else PI)
    # The gangway stays at the quay when the packet leaves.
    # Real treads lead over the freeboard to an inhabited deck. The gap
    # between the guard rails lines up with the gangplank on either tack.
    for i in range(9):
        var pos:=at+Vector2.RIGHT*side*(1.662+i*.226)
        var y:=lerpf(high,DECK+.288,float(i+1)/9.)
        _floor(b,pos,.236,1.887,y,26 if i%3==0 else 25)
        if i%4==1:
            for hand in [-1,1]:b.box(15,pos.x,pos.y+hand*.907,y,.073,.51,.073)
    _floor(b,at+Vector2.RIGHT*side*3.744,.353,1.891,DECK+.144)
    var quay:Dictionary=b.plan.parts
    b.plan.parts={}
    b.add('packet',ship.x,ship.y,.0,1.,.0 if f<0. else PI)
    _floor(b,ship+Vector2.DOWN*f*1.1,4.61,7.78,DECK)
    b.wall(ship.x,ship.y-f*5.713,2.23,3.064)
    b.wall(ship.x,ship.y+f*6.21,1.966,2.038)
    b.wall(ship.x,ship.y+f*8.41,.827,.661)
    b.wall(ship.x,ship.y+f*2.83,.176)
    b.wall(ship.x+side*2.478,ship.y, .106,4.611)
    b.wall(ship.x-side*2.478,ship.y+f*2.893,.106,1.756)
    b.wall(ship.x-side*2.478,ship.y-f*1.945,.106,.814)
    b.light(ship.x+side*1.48,ship.y,3.82,8.61)
    var x:float=port.till.x
    var z:float=port.till.y
    b.add('trestle',x,z,DECK,.782,PI*.5)
    b.add('parchment',x,z,DECK+.801,1.,-side*PI*.5)
    b.add('lantern',x,z+.99*f,DECK+.801,.698)
    b.rail(x,z,.409,1.51,DECK+.823)
    b.add('quayflag',x+.358*side,z-1.38*f,DECK,.827,-side*PI*.5)
    b.plan.fittings=b.plan.parts;b.plan.parts=quay
    b.centre=old;b.base=base

# The hull, furniture, passenger register and sails all move together. The
# fixed landing is only used when the player has control, i.e. in port.
static func rig(w,lot:Dictionary,parent:Node3D):
    var root:=Node3D.new()
    var dock:Dictionary=lot.port
    var centre:=Vector3(dock.deck.x,.0,dock.deck.y)
    parent.add_child(root);root.position=centre
    dock.craft=root
    for key in lot.fittings:
        for part:Transform3D in lot.fittings[key]:
            var node:MeshInstance3D=w.model(key,Vector3.ZERO,1.,0)
            node.reparent(root,false);part.origin-=centre;node.transform=part
    lot.erase('fittings')
