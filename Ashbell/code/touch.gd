extends RefCounted
## All touch hit-tests are in the same 1152×648 letterboxed space as the HUD.
## A finger retains its role until lifted: e.g. a drag starting on the staff also aims,
## but a pan across the staff never fires. Walking and looking can run concurrently.
const CENTRE=Vector2(144,494)
const BUTTONS={
    "menu":[1089,56,32],"map":[1009,56,32],"book":[929,56,32],"lamp":[849,56,32],"bag":[769,56,32],
    "photo":[281,47,25],"drink":[68,126,35],
    "low":[68,225,33],"carry":[68,312,33],"throw":[155,274,34],"jump":[1093,585,36],
    "cast":[1056,472,52],"block":[935,449,42],"dodge":[986,580,41],"gust":[874,552,39],
    "act":[1054,340,43]}
const WATER={"menu":[1089,56,32],"map":[1009,56,32],"lamp":[849,56,32],"photo":[281,47,25],"act":[1054,507,51]}
const FLIGHT={"menu":[1089,56,32],"map":[1009,56,32],"studio":[929,56,32],"lamp":[849,56,32],
    "photo":[281,47,25],"rise":[1052,427,49],"dive":[1052,550,49]}
const ACTIONS={"low":KEY_B,"carry":KEY_G,"throw":KEY_T,"jump":KEY_SPACE,"drink":KEY_Q,"lamp":KEY_F,"gust":KEY_R,"dodge":KEY_ALT,"act":KEY_E,"cast":KEY_Z,"block":KEY_X,"photo":KEY_H,"map":KEY_M,"book":KEY_J,"bag":KEY_I,"menu":KEY_P}
const HINTS=["Слева — движение. Проведите справа, чтобы осмотреться.","Ведите левый палец дальше от центра, чтобы бежать.","Ладонь — нести. Дуга — бросить. Фигура — красться."]
var enabled:=false
var anchor:=CENTRE
var offset:=Vector2.ZERO
var axes:=Vector2.ZERO
var run:=false
var fingers:Dictionary={}
var last_tap:=-10.
var g

func prepare(owner):
    g=owner
    enabled=OS.has_feature("android") or OS.has_feature("ios") or OS.get_cmdline_user_args().has("--touch")

func reset():
    anchor=CENTRE
    offset=Vector2.ZERO
    axes=Vector2.ZERO
    run=false
    fingers.clear()

func _held(role:String)->bool:
    for v in fingers.values():
        if v.role==role:return true
    return false

func _decide(at:Vector2)->String:
    if not g.photo:
        var buttons:Dictionary=FLIGHT if g.scout.flying else (WATER if g.sail.rowing else BUTTONS)
        for id in buttons:
            if id=="act" and not g.prompt:continue
            var rec:Array=buttons[id]
            if at.distance_to(Vector2(rec[0],rec[1]))<=rec[2]+8.:return id
        if g.prompt and g.ui.prompt_box().has_point(at):return "act"
    if at.x<462 and at.y>169 and not _held("stick"):return "stick"
    return "look"

func consume(event):
    if not enabled:
        enabled=true
        g.pointer_free=true
        if not g.testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
        g.ui.queue_redraw()
    var id:int=event.index
    var at:Vector2=event.position
    if g.mode=="debug":
        if event is InputEventScreenDrag:g.lab.motion(at,id)
        elif not event.pressed or event.canceled:g.lab.release(id)
        elif not g.lab.press(at,id):g.ui.click(at)
        return
    if event is InputEventScreenTouch:
        if not event.pressed or event.canceled:
            if not fingers.has(id):return
            var state:Dictionary=fingers[id]
            fingers.erase(id)
            match state.role:
                "stick":
                    axes=Vector2.ZERO
                    offset=Vector2.ZERO
                    run=false
                    anchor=CENTRE
                "cast":g.combat.held=_held("cast")
                "block":g.combat.guarding=_held("block")
                "look":
                    if g.photo and not event.canceled and state.path<12.:g.photo=false
            return
        g.sound.start()
        if g.mode!="play":
            # Menu hitboxes are rebuilt on the next draw, not reused for the next scene.
            g.ui.click(at)
            return
        if not g.ui.ALL.has_point(at):return
        var action:=_decide(at)
        fingers[id]={"role":action,"path":.0,"last":at}
        if action=="stick":anchor=at
        elif action=="studio":g.command("debug")
        elif action in ["menu","map","book","bag"]:
            g.command({"menu":"pause","map":"map","book":"journal","bag":"bag"}[action])
        elif ACTIONS.has(action):
            g.play_action(ACTIONS[action])
        return
    if g.mode!="play" or not fingers.has(id):return
    var f:Dictionary=fingers[id]
    # On the Web, the first relative vector of a second simultaneous touch
    # can start at the canvas origin. Both absolute samples are already in
    # HUD coordinates. Keep their difference private to this finger (also
    # when a pointer ID is reused after lifting or cancelling a gesture).
    var motion:Vector2=at-f.last
    f.last=at
    f.path+=motion.length()
    if f.role=="stick":
        var d:=at-anchor
        var radius:=d.length()
        offset=d.limit_length(76.)
        run=radius>89.
        axes=d.normalized()*clampf((radius-7.)/53.,.0,1.)
    elif f.role in ["look","cast","block"]:
        g.mouse_delta+=motion*1.83

# Tiny hand-drawn emblems. Labels in the help screen use the same emblems and positions.
func emblem(ui,key:String,at:Vector2,c:Color,scale:float=1.):
    ui.draw_set_transform(at,0.,Vector2.ONE*scale)
    var lines:=[]
    match key:
        "rise","dive":
            var sign_y:=-1 if key=="rise" else 1
            for y in [-10,4]:lines.append([[-18,y*sign_y],[0,(y+14)*sign_y],[18,y*sign_y]])
        "studio":
            for n in 3:
                var y:=n*10-10
                ui._line(-16,y,16,y,c,2.3)
                ui._diamond([4,-8,9][n],y,4.,c)
        "menu":
            for x in [-7,6]:ui._rect(x-2,-12,5,25,c)
        "map":
            lines=[[[-16,-10],[-5,-15],[6,-10],[16,-15],[16,10],[6,15],[-5,10],[-16,15],[-16,-10]],[[-5,-15],[-5,10]],[[6,-10],[6,15]]]
        "book":
            lines=[[[-13,-14],[11,-14],[11,14],[-13,14],[-13,-14]],[[-7,-14],[-7,14]],[[0,-14],[0,1],[4,-2],[7,1],[7,-14]],[[-13,10],[11,10]]]
        "bag":
            lines=[[[ -16,-9],[16,-9],[16,14],[-16,14],[-16,-9]], [[-16,-6],[0,3],[16,-6]], [[-8,-9],[-6,-15],[6,-15],[8,-9]]]
            ui._diamond(0,4,4,c)
        "lamp":
            lines=[[[-14,-7],[0,-17],[14,-7],[-14,-7]],[[-10,-7],[-9,11],[9,11],[10,-7]],[[-13,15],[13,15]]]
            ui._star(0,2,4.6,c)
        "low":
            ui._diamond(1,-11,5,c)
            lines=[[[-14,14],[17,14]],[[1,-5],[-7,2],[2,6],[-3,13]],[[1,-5],[6,0],[14,0]]]
        "carry":
            lines=[[[-12,1],[-12,-4],[-9,-4],[-9,-12],[-5,-12],[-5,-17],[-1,-17],[-1,-4],[1,-15],[6,-15],[6,-2],[8,-11],[12,-11],[11,6],[5,14],[-6,14],[-15,2],[-16,-4],[-12,1]]]
        "throw":
            ui._diamond(-12,8,4.4,c)
            lines=[[[-12,0],[-9,-7],[-4,-12],[3,-13],[9,-10],[15,-4]],[[14,-11],[15,-4],[9,-3]]]
        "jump":lines=[[[-12,13],[13,13]],[[0,7],[0,-14]],[[-10,-4],[0,-14],[10,-4]]]
        "photo":
            lines=[[[0,-9],[10,-5],[16,0],[10,5],[0,9],[-10,5],[-16,0],[-10,-5],[0,-9]]]
            ui._diamond(0,0,5.,c)
        "drink":ui.draw_texture_rect(ui.DRINK,Rect2(-16,-21,28,41),false)
        "cast":
            ui._star(0,0,17.,c)
            for d in [-1,1]:
                for v in [-1,1]:
                    ui._line(11*d,11*v,18*d,18*v,c,2.4)
                    ui._diamond(20*d,20*v,2.5,c)
            ui._diamond(0,0,5.4,Color("2a7182"))
        "block":
            lines=[[[0,-19],[-17,-12],[-15,3],[-10,13],[0,20],[10,13],[15,3],[17,-12],[0,-19]]]
            ui._star(0,-1,8.7,c)
        "gust":
            lines=[[[-16,-6],[8,-6],[14,-11],[11,-16],[6,-16]],[[0,1],[17,1]],
                [[-21,8],[7,8],[10,13],[7,17],[1,17]]]
            ui._diamond(-5,1,3.5,c)
        "dodge":
            for p in [-14,1]:lines.append([[p,-15],[p+14,0],[p,15]])
            ui._line(-23,0,-10,0,c,3.)
        "act":
            for p in [11,19]:ui._diamond(0,0,p,c,false)
            ui._star(0,0,6.,c)
            for p in [-24,24]:ui._diamond(p,0,2.45,c)
    for row in lines:
        var path:=PackedVector2Array()
        for p in row:path.push_back(Vector2(p[0],p[1]))
        ui.draw_polyline(path,c,3.65 if key=="dodge" else 2.3)
    ui.draw_set_transform(Vector2.ZERO)

func paint(ui):
    var b=g.combat
    var a:Vector2=anchor.round()
    var knob:Vector2=(anchor+offset).round()
    var strength:=.82 if offset!=Vector2.ZERO else .47
    ui.draw_circle(a,85.,Color(.046,.032,.09,strength*.43))
    for i in range(4):
        var angle:=i*PI*.5
        var p:=a+Vector2.from_angle(angle)*74.
        ui._diamond(p.x,p.y,4.5,Color(ui.HONEY,strength))
        ui.draw_arc(a,74.,angle+.141,angle+PI*.5-.141,15,Color(ui.HONEY,strength),2.)
    ui.draw_circle(knob,32.,Color(.08,.06,.102,.48))
    ui.draw_arc(knob,32.,0.,TAU,32,Color(ui.CYAN if run else ui.HONEY,strength),2.)
    ui._diamond(knob.x,knob.y,9.,Color(ui.CYAN if run else ui.HONEY,strength*.91),false)
    ui._diamond(knob.x,knob.y,4.,Color(ui.CYAN if run else ui.HONEY,strength*.91))
    var buttons:Dictionary=FLIGHT if g.scout.flying else (WATER if g.sail.rowing else BUTTONS)
    for id in buttons:
        if id=="act" and not g.prompt:continue
        var v:Array=buttons[id]
        var p:=Vector2(v[0],v[1])
        var r:float=v[2]
        var flash:bool=_held(id) or id=="lamp" and g.lamp or id=="act" or id=="low" and g.low or id=="carry" and not g.life.hand.is_empty()
        var cold:bool=id=="cast" or id=="block" or id=="dodge"
        var col:Color=ui.CYAN if cold or (id=="bag" and g.bag.points()>0) else ui.HONEY
        var cool:float=b.roll_cd/g.bag.dash_delay() if id=="dodge" else (b.wave_cd/g.bag.wave_delay() if id=="gust" else 0.)
        var inactive:bool=cool>0. or (id=="drink" and (g.vials<=0 or g.hp>=g.max_hp())) or (id=="cast" and g.mana<7.) or (id=="gust" and g.mana<31.)
        ui.draw_circle(p,r+3,Color("08081155"))
        ui.draw_circle(p,r,Color("175567cb" if cold else "803e23dc") if flash else Color("100e2098"))
        ui.draw_arc(p,r,0.,TAU,40,Color(col,.89 if flash else .54),2.)
        if flash or id=="cast":ui.draw_arc(p,r-5.,0.,TAU,40,Color(col,.63),1.)
        if cool>0.:ui.draw_arc(p,r-3.,-PI*.5,-PI*.5+(1.-cool)*TAU,37,ui.PALE,3.)
        emblem(ui,id,p,Color(col,.41 if inactive else .97))
        if id=="drink":ui._text(str(g.vials),p.x+17,p.y+14,22,ui.PAPER,true,ui.FACE,3.)
