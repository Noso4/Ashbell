extends RefCounted
## Rediscover a cloud bank at the same time and address, regardless of the
## order in which pieces loaded. Never use a float version of global X,Z.
# rain, snow, ochre dust, cloud cover
const HUMIDITY:=[.09,-.08,.143,.199,-.02,.023,.062,.118,.218,.139]
static func weather(book,at:Vector2i,hour:float,t:float) -> Vector4:
    var b:int=book.biome(at)
    var phase:float=(book.key%9511)*.013
    var flow:float=(book.salt(at.x,at.y,2755)%1311)*.00261
    var curl:float=cos(t*.0241+phase+.38*flow+hour*.261799)
    var low:=sin(t*.0632+phase*.69+flow+.391*curl)
    var charge:float=.397+curl*.264+low*.287+HUMIDITY[b]
    var cover:=smoothstep(.346,.871,charge)
    var fall:=smoothstep(.58,.963,charge)
    var frost:=1. if b==2 else (.74*smoothstep(5.81,8.11,absf(hour-13.)) if b==9 else .0)
    var dry:=1. if b==4 else (.69 if b in [1,5] else .0)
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
