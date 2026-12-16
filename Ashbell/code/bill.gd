extends RefCounted
## Harbour tickets, drawn in the same safe plate and focus list as the
## other in-world journals. The fare is never paid just by choosing a row.
static func flag(u,pt:Vector2,scale:=1.):
    u.draw_set_transform(pt,.0,Vector2.ONE*scale)
    u.draw_colored_polygon(PackedVector2Array([Vector2(-21,5),Vector2(22,5),Vector2(11,13),Vector2(-11,13)]),u.GOLD)
    u.draw_colored_polygon(PackedVector2Array([Vector2(-1,-19),Vector2(-1,2),Vector2(-16,2)]),u.PALE)
    u.draw_colored_polygon(PackedVector2Array([Vector2(2,-12),Vector2(2,1),Vector2(16,1)]),u.CYAN)
    u._line(.0,-23.,.0,7.,u.HONEY,1.5)
    u._line(-15,17,3,17,u.BRASS);u._line(7,17,17,17,u.BRASS)
    u.draw_set_transform(Vector2.ZERO)

static func span(minutes:int) -> String:
    return ('%d ч %02d мин'%[minutes/60,minutes%60]) if minutes>=60 else ('%d мин'%minutes)

static func amount(trip:Dictionary) -> String:
    return '%d искры'%trip.fare if trip.fare else 'По корешку'

static func distance(trip:Dictionary) -> String:
    return ('%.1f км'%(trip.metres/1000.)).replace('.',',') if trip.metres>=1000 else '%d м'%trip.metres

static func book(s,u):
    var g=s.g;var d:Dictionary=s.counter
    u._rect(0,0,1152,648,Color('100e1c94'))
    u._frame(Rect2(181,53,790,542))
    u._rect(212,83,728,97,Color('1e2430'))
    u._line(212,180,940,180,u.BRASS)
    flag(u,Vector2(268,132),1.71)
    u._text('ПАССАЖИРСКИЙ РЕЕСТР     /     '+d.title.to_upper(),332,105,15,u.CYAN,false,u.FACE,0,419)
    u._big('«'+d.ship+'»',332,147,42,u.PALE,false,413.)
    u._diamond(802,130,9,u.GOLD,false);u._star(802,130,6,u.HONEY)
    u._text('Искры: %d'%g.ash,821,130,21,u.HONEY)
    if s.selection<0:
        u._text('Куда держите путь?',576,218,27,u.HONEY,true,u.BOOK)
        var off:float=280.+(3-s.sailings.size())*33.
        for k in s.sailings.size():
            var trip:Dictionary=s.sailings[k]
            var y:float=off+k*68.
            var r:=Rect2(227,y-28,698,56)
            var over:bool=u._hot(r,'s:route:'+str(k))
            u.draw_rect(r,Color('49242c') if over else Color('201c27'))
            u.draw_rect(r,u.GOLD if over else Color('665039'),false,1.5)
            u._text('%02d'%(k+1),257,y,16,u.BRASS,true)
            u._text(trip.to.title,288,y,24,u.PALE if over else u.PAPER,false,u.BOOK,0.,223.)
            u._text(distance(trip)+'  ·  '+span(trip.minutes),621,y,17,u.MUTED,true,u.FACE,0.,223.)
            u._text(amount(trip),828,y,20,u.HONEY if trip.fare else u.CYAN,true,u.FACE,0.,174.)
        u._text('В цену входит обратный рейс. Весельной лодкой можно пользоваться бесплатно.',576,479,17,u.MUTED,true,u.FACE,0.,697.)
        u._button('resume','Остаться в порту',576,536,301,48,2,21)
        return
    var trip:Dictionary=s.sailings[s.selection]
    u._text('БИЛЕТ   /   НА ПАЛУБЕ',576,222,16,u.GOLD,true)
    var mid:=576
    u._big(d.title,392,284,33,u.PALE,true,283.)
    u._big(trip.to.title,755,284,33,u.PALE,true,283.)
    u._line(542,282,609,282,u.BRASS,2.)
    u._diamond(609,282,6,u.HONEY)
    u._rule(288,332,576)
    u._text(distance(trip)+'     ·     '+span(trip.minutes)+'     ·     '+amount(trip),mid,372,23,u.HONEY,true)
    var body:='Сохраните корешок. По нему можно один раз вернуться бесплатно.' if trip.fare else 'Этот рейс оплачен. После посадки корешок останется у капитана.'
    if s.note:body=s.note
    u._prose(body,mid,424,636.,20,u.BLOOD if s.note else u.MUTED,true)
    u._button('s:buy' if g.ash>=trip.fare else '',('Купить и отплыть' if trip.fare else 'Отплыть') if g.ash>=trip.fare else 'Не хватает искр',725,523,314,54,1,23)
    u._button('s:back','К расписанию',400,523,244,48,2,20)

static func at_sea(s,u):
    var trip:Dictionary=s.sailings[s.selection]
    var x:float=321.+s.crossing*510.
    var shade:=1.-smoothstep(.0,.093,s.crossing)+smoothstep(.897,1.,s.crossing)
    if shade>.0:u._rect(0,0,1152,648,Color(.029,.019,.061,shade))
    u._rect(0,0,1152,57,Color('0e0d1afe'))
    u._rect(0,526,1152,122,Color('0e0d1af0'))
    u._text('«'+s.counter.ship+'»     ·     '+span(trip.minutes),576,29,19,u.HONEY,true,u.FACE,0.,796.)
    u._big(s.counter.title,172,582,28,u.PALE,true,244.)
    u._big(trip.to.title,980,582,28,u.PALE,true,244.)
    u._text('По воде   ·   '+distance(trip),576,617,16,u.MUTED,true)
    u._line(321,582,831,582,Color('706348'))
    u._line(321,582,x,582,u.HONEY,2.)
    for side in [321,831]:u._diamond(side,582,5,u.GOLD)
    flag(u,Vector2(x,562),.788)

static func afloat(s,u):
    if s.g.mode!='play':return
    u._compass()
    var touch:bool=s.g.pad.enabled
    var words:='Стик — грести и поворачивать    ·    Ладонь — выйти' if touch else 'W / S   грести      A / D   руль      Shift   быстрее      E   выйти'
    u._ribbon(576,599,691,58,.9)
    u._text(words,576,599,18,u.PAPER,true,u.FACE,3.,512. if touch else 630.)
    if s.g.toast_time>0.:return
    var speed:=('%.1f м/с'%absf(s.glide)).replace('.',',')
    u._text(speed,576,560,17,u.CYAN,true,u.FACE,4.)
