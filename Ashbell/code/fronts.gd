extends RefCounted
## Rediscover a cloud bank at the same time and address, regardless of the
## order in which pieces loaded. Never use a float version of global X,Z.
# rain, snow, ochre dust, cloud cover
const HUMIDITY:=[.032,-.06,.089,.178,-.036,-.081,.044,.057,.135,.073]
# Fair intervals are guaranteed even when the player follows a front. One
# short rain window per cycle; wind, mist and high cloud are independent.
# The first part of a freshly created world is always free of precipitation.
static func weather(book,at:Vector2i,hour:float,t:float) -> Vector4:
    var b:int=book.biome(at)
    var period:float=334.+book.key%79
    var interval:=floori(t/period)
    var centre:float=136.+book.salt(interval,13,166)%(int(period)-204)
    var local:float=book.field(at.x,at.y,4,2755)
    var wind:float=book.field(at.x,at.y,3,2801+posmod(interval,811))
    var delay:=fposmod(t,period)-centre-(wind-.5)*51.
    var damp:float=HUMIDITY[b]
    var peak:float=.54+.721*wind+damp
    var front:=1.-smoothstep(8.,33.+33.*damp,absf(delay))
    var fall:=front*smoothstep(.718,1.018,peak)
    var sky:=cos(.031*t+local*4.72+hour*.262)*.253+.139*sin(t*.076+3.91*wind)
    var cover:=maxf(.903*fall,.82*smoothstep(.08,.684,sky+.16+damp))
    var frost:=1. if b==2 else (.84*smoothstep(5.81,8.11,absf(hour-13.)) if b==9 else .0)
    var dry:=1. if b==4 else (.81 if b in [1,5] else .0)
    return Vector4(fall*(1.-dry)*(1.-frost),fall*frost,fall*dry,cover)

static func sample(book,c:Vector2i,p:Vector2,clock:float,hour:float) -> Vector4:
    var cell:=Vector2i(floori(p.x/96.),floori(p.y/96.))
    var u:=smoothstep(.152,.848,p.x/96.-cell.x)
    var v:=smoothstep(.152,.848,p.y/96.-cell.y)
    cell+=c
    var t:=floorf(clock*4.)*.25
    var a:=weather(book,cell,hour,t).lerp(weather(book,cell+Vector2i.RIGHT,hour,t),u)
    var b:=weather(book,cell+Vector2i.DOWN,hour,t).lerp(weather(book,cell+Vector2i.ONE,hour,t),u)
    return a.lerp(b,v)

static func describe(v:Vector4) -> String:
    if v.x>.72:return "Ливень"
    if v.y>.69:return "Метель"
    if v.z>.54:return "Пыльная буря"
    if v.x>.14:return "Дождь"
    if v.y>.14:return "Снег"
    if v.z>.11:return "Суховей"
    if v.w>.57:return "Сырой туман"
    if v.w>.18:return "Облачно"
    return "Ясно"
