extends RefCounted
## A light-only relief page of the nearby static architecture. One page per
## side of an open doorway, expressed in that floor's own metres. The page
## scrolls by 32 whole texels. Depth premultiplied by coverage keeps an
## empty neighbour from pulling a lintel down to floor level in a filter.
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
                var table:Vector4=w.angles.get(p,Vector4.ZERO) if not area else Vector4.ZERO
                marks.append([top,Rect2i(ix,end-ix),p.w==0.,table,(pt-base)*4.,r*4.])
    if active!=area:w.chart_for(active)
    # Raster in height order so overlapping columns keep the highest cap.
    marks.sort_custom(func(p,q):return p[0]<q[0])
    var map:=Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBAF)
    map.fill(Color(.0,.0,.0,.0))
    for item in marks:
        var rect:Rect2i=item[1]
        var ink:=Color(item[0],1.,item[0],1.)
        var mid:Vector2=item[4]
        var axis:Vector4=item[3]
        if axis!=Vector4.ZERO:
            var width:float=maxf(axis.z*4.-.25,.44)/absf(axis.y)
            var depth:float=maxf(axis.w*4.-.25,.44)/absf(axis.x)
            for y in range(rect.position.y,rect.end.y):
                var v:float=y+.5-mid.y
                var side:float=mid.x+v*axis.x/axis.y
                var along:float=mid.x-v*axis.y/axis.x
                var left:=maxi(rect.position.x,roundi(maxf(side-width,along-depth)))
                var right:=mini(rect.end.x,roundi(minf(side+width,along+depth)))
                if right>left:map.fill_rect(Rect2i(left,y,right-left,1),ink)
        elif item[2]:
            var radius:float=item[5].y
            for y in range(rect.position.y,rect.end.y):
                var span:=sqrt(maxf(.0,radius*radius-pow(y+.5-mid.y,2.)))
                var left:=maxi(rect.position.x,roundi(mid.x-span))
                var right:=mini(rect.end.x,roundi(mid.x+span))
                if right>left:map.fill_rect(Rect2i(left,y,right-left,1),ink)
        else:map.fill_rect(rect,ink)
    if not area:
        # Sweep along the sun's azimuth exactly once when the page moves.
        # BA hold the highest *continuous* projection reaching each texel.
        # No marching in six giant steps that stamp detached square copies
        # of a post. The phase is anchored to global quarter metres.
        var a0:=roundi(base.y*4.)
        var data:=map.get_data().to_float32_array()
        for z in range(1,SIZE):
            var hop:=1 if posmod(z+a0,3)!=1 else 0
            var stride:=(SIZE+hop)*4
            var lo:=hop
            for k in range(4*(z*SIZE+lo)+2,4*(z*SIZE+SIZE),4):
                var src:=k-stride
                if data[src+1]<.5:continue
                var y:=data[src]-.202
                if y< -6. or (data[k+1]>.5 and data[k]>=y):continue
                data[k]=y;data[k+1]=1.
        map=Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_RGBAF,data.to_byte_array())
    map.convert(Image.FORMAT_RGBAH)
    if page:page.update(map)
    else:page=ImageTexture.create_from_image(map)
