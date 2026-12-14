"""Cut a full-turn, cylindrical woodblock of cloud edges, far hills and cirrus.

Channels are masks rather than RGB: each may be re-inked at dawn or moonrise.
The dome is periodic, never mirrored. Keep the break over the western strait.
"""
from pathlib import Path
import numpy as np
import random, math
from PIL import Image
from scipy.ndimage import map_coordinates

art = Path(__file__).resolve().parents[1] / 'Ashbell' / 'art'
r = random.Random(3456)
gen = np.random.default_rng(2107)
W, H = 1536, 304
Y,X = np.indices((H,W),dtype='f')
X = X-W/2

def noise(horizontal,vertical):
    a=gen.standard_normal((int(H/vertical)+2,round(W/horizontal))).astype('f')
    return map_coordinates(a,[Y/vertical,(X+W/2)*a.shape[1]/W],order=3,mode='grid-wrap')

def ramp(a,b,x):
    t=np.clip((x-a)/(b-a),0,1)
    return t*t*(3-2*t)

def paint():
    # Closed lobes, built back-to-front around a broken contour. Each has
    # its own light falloff, avoiding the line of identical rim highlights.
    bank=np.zeros_like(Y)
    light=np.zeros_like(Y)
    points=[(-775,123,48),(-688,184,29),(-588,184,41),(-489,177,35),
            (-412,196,22),(-289,135,53),(-216,157,32),(-158,178,29),
            (33,152,51),(127,193,31),(206,135,63),(309,192,24),
            (383,173,33),(549,134,57),(651,151,39),(750,112,43)]
    grains=noise(18,12)*2.1+noise(6,6)*1.36+noise(2.4,2.8)*.71+noise(1.4,1.35)*.29
    for xx,yy,sz in points:
        for j in range(57):
            k=r.uniform(-1.55,1.55)
            x=xx+sz*k
            y=yy+sz*(.64*k*k+.32+(.03*j if j>24 else 0)-.33*math.sin(j*31.))
            u=sz*r.uniform(.21,.73)*max(.25,1.1-.27*abs(k))
            if j>40:u*=.42
            v=u*r.uniform(.5,1.28)
            if y>230:continue
            for dx in [0,-W,W]:
                a=x+dx+W*.5
                x0,y0=max(0,int(a-u-10)),max(0,int(y-v-10))
                x1,y1=min(W,int(a+u+10)),min(H,int(y+v+10))
                if x0>=x1 or y0>=y1:continue
                cut=np.s_[y0:y1,x0:x1]
                ry=(Y[cut]-y)/v
                rx=(X[cut]-x-dx)/u+.07*ry
                d=1.-np.hypot(rx,ry)
                ink=d+grains[cut]/(12+u)
                clr=.51-.43*ry-np.sign(x+67)*.18*rx
                band=.138*noise_l(cut,rx,ry,j)
                m=ink>0
                fold=ramp(-.1,.23,ink)
                e=(1.-fold)*np.clip(clr-.3,0,.6)
                shade=clr+band+e*.38-ink*.16-ramp(168,238,Y[cut])*.37
                shade=np.clip(shade,.0,1.)
                prev=light[cut]
                light[cut]=np.where(m, np.maximum(prev*.87,shade),prev)
                bank[cut]=np.maximum(bank[cut],m)
    # Long strokes with broken undersides, and small flanking clouds in the gap.
    rough=noise(44,3)+noise(14,2)*.34+noise(6,1.18)*.33
    brisk=noise(62,13)*.7+rough*.64+noise(109,2)*.35
    bank*=ramp(252,203,Y+rough*5.)
    light=np.clip((light+.053*grains-.04+rough*.039),0,1)
    lit=(.158+light*.841)*bank
    cirrus=ramp(1.25,1.9,brisk)*ramp(8,116,Y)*ramp(252,220,Y)
    lit=np.maximum(lit,.43*ramp(1.12,1.68,rough+.5)*ramp(270,216,Y)*ramp(185,237,Y))
    # Two strata of fractured peaks. Negative space over water faces west.
    hills=np.zeros_like(Y)
    for layer in range(2):
        coast=1.-ramp(215,330,-X)*ramp(548,440,-X)
        rou=0.
        for step,scale in [(96,21),(41,7),(14,4),(4,2),(1,.9)]:
            cells=round(W/step)
            knots=gen.normal(size=cells)
            rou+=np.interp(X[0]+W/2,np.arange(cells+1)*W/cells,np.r_[knots,knots[:1]])*scale
        crest=259.-(34-17*layer+rou)*coast
        h=(Y>=crest) & (coast>.16)
        n = (np.interp((X+.61*Y+W*.5)%W,np.arange(W),rou)-rou)*.014
        hills=np.where(h, .42+.28*(1-layer)+np.clip(n,-.22,.33)+grains*.018 - (Y-crest)*.004,hills)
    block=np.stack((lit,np.where(hills>0,np.maximum(.129,hills),0),cirrus),axis=-1)
    block=np.int16(np.clip(block,0,1)*15+.5)
    Image.fromarray(np.uint8(block*17)).save(art/'heavens.png',optimize=True)

def noise_l(cut,x,y,i):
    return np.sin(x*3+y*4+i*.73)*.33+np.sin(x*5-y*2-i)*.2

if __name__=='__main__':paint()
