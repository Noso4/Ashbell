extends RefCounted
## A light-only relief page of the nearby static architecture. One page per
## side of an open doorway, expressed in that floor's own metres. The page
## scrolls by 32 whole texels; filtering a depth across a jamb would make the
## light leak. Proxies are deliberately inset to avoid shading their own face.
const SIZE:=384
const STEP:=.25
const WIDTH:=SIZE*STEP
var offset:=Vector2.INF
var page:ImageTexture
var frame:=Vector3.ZERO

func chart(w,area:int):
    var eye:Vector3=w.levels[area].to_local(w.camera.global_position)
    var base:=Vector2(eye.x,eye.z).snapped(Vector2(8,8))-Vector2.ONE*WIDTH*.5
    if base==offset:return
    offset=base
    frame=Vector3(base.x,base.y,1./WIDTH)
    var active:int=w.zone
    if active!=area:w.chart_for(area)
    var a:=Vector2i(base*.25)
    var cells:Dictionary=w._buckets[area]
    var caps:Dictionary=w.lintels[area]
    var seen:={}
    var marks:=[]
    for j in range(a.y,a.y+24):
        for i in range(a.x,a.x+24):
            for p:Vector4 in cells.get(Vector2i(i,j),[]):
                if seen.has(p):continue
                seen[p]=true
                var pt:=Vector2(p.x,p.y)
                var r:=Vector2(p.z,p.w if p.w>0. else p.z)-Vector2.ONE*.075
                var ix:=Vector2i(((pt-r-base)*4.).round()).maxi(0)
                var end:=Vector2i(((pt+r-base)*4.).round()).mini(SIZE)
                if end.x<=ix.x or end.y<=ix.y:continue
                var top:float=caps.get(p,INF)
                if not is_finite(top):
                    top=clampf(2.7+maxf(r.x,r.y)*.91,3.12,10.)
                    if area==0:top+=w.ground(pt)
                marks.append([top,Rect2i(ix,end-ix),p.w==0.])
    if active!=area:w.chart_for(active)
    # Raster in height order so overlapping columns keep the highest cap.
    marks.sort_custom(func(p,q):return p[0]<q[0])
    var map:=Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RH)
    map.fill(Color(-128.,.0,.0))
    for item in marks:
        var rect:Rect2i=item[1]
        var ink:=Color(item[0],.0,.0)
        if not item[2] or rect.size.x<4:
            map.fill_rect(rect,ink)
        else:
            var radius:=rect.size.y*.5
            for y in rect.size.y:
                var span:=sqrt(maxf(.0,1.-pow((y+.5)/radius-1.,2.)))
                var margin:=roundi(rect.size.x*(1.-span)*.5)
                map.fill_rect(Rect2i(rect.position.x+margin,rect.position.y+y,rect.size.x-2*margin,1),ink)
    if page:page.update(map)
    else:page=ImageTexture.create_from_image(map)
