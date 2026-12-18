"""Subsuelo B | MIT | Generate with python -B tools/gen_desk_art.py after gen_ui_kit.py."""
import json
import math
import random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from pixel_pipeline import BAYER_4X4

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/sprites"
PRE = OUT / "preview"
P = [tuple(c["rgb"]) + (255,) for c in json.loads(
    (ROOT / "docs/palette.json").read_text("utf8"))["colors"]]
CLEAR = (0,0,0,0)
rng = random.Random(2094)
rand = rng.randint
N = Image.Resampling.NEAREST

# Original 5x7 type for the archive's engraved signs, typewriter and rubber dies.
letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-./%"
glyphs = """0e11111f111111 1e11111e11111e 0f10101010100f 1e11111111111e 1f10101e10101f 1f10101e101010
0f10101311110f 1111111f111111 0e04040404040e 0702020212120c 11121418141211 1010101010101f
111b1515111111 11191513111111 0e11111111110e 1e11111e101010 0e11111115120d 1e11111e141211
0f10100e01011e 1f040404040404 1111111111110e 11111111110a04 11111115151b11 11110a040a1111
11110a04040404 1f01020408101f 0e11131519110e 040c040404040e 0e11010204081f 1e01010e01011e
02060a121f0202 1f10101e01011e 0e10101e11110e 1f010204080808 0e11110e11110e 0e11110f01010e
0000001f000000 00000000000606 01010204081010 18190204081303""".split()
FONT = dict(zip(letters, map(bytes.fromhex, glyphs)))

def canvas(w=480,h=270,c=None):
    return Image.new("RGBA",(w,h),CLEAR if c is None else P[c])

def box(im,x,y,w,h,c):
    im.paste(P[c] if c is not None else CLEAR,(x,y,x+w,y+h))

def line(im,pts,c,w=1):
    ImageDraw.Draw(im).line(pts,P[c],width=w)

def poly(im,pts,c):
    ImageDraw.Draw(im).polygon(pts,P[c])

def oval(im,x,y,rx,ry,c,fill=True):
    ImageDraw.Draw(im).ellipse((x-rx,y-ry,x+rx,y+ry),P[c] if fill else None,P[c])

def label(im,x,y,s,c,k=1,center=False):
    if center:
        x -= (len(s)*6-1)*k//2
    for ch in s:
        for j,row in enumerate(FONT.get(ch,())):
            for i in range(5):
                if row & (16>>i):
                    box(im,x+i*k,y+j*k,k,k,c)
        x+=6*k

def trim(im,x,y,w,h,edge,face,hi,lo):
    box(im,x,y,w,h,edge)
    box(im,x+1,y+1,w-2,h-2,face)
    line(im,[(x+1,y+h-3),(x+1,y+1),(x+w-3,y+1)],hi)
    line(im,[(x+2,y+h-2),(x+w-2,y+h-2),(x+w-2,y+2)],lo)

def rings(im,x,y,c,r=3):
    for i in range(5):
        oval(im,x+(i-2)*r,y+(i%2)*r,r,r,c,False)

def save(im,name,preview=True):
    file=OUT/(name+".png")
    file.parent.mkdir(exist_ok=True,parents=True)
    im.save(file)
    if preview:
        im.resize((im.width*4,im.height*4),N).save(PRE/(file.stem+"_x4.png"))
    return im

def sheet(frames,n):
    w,h=frames[0].size
    assert len(frames)%n==0
    out=canvas(w*n,h*(len(frames)//n))
    for i,im in enumerate(frames):
        out.paste(im,((i%n)*w,(i//n)*h))
    return out

def wood(im):
    # Perspective seams, waney grain and pools of tungsten light.
    y,x=np.indices((270,480))
    r=((x-198)/245)**2+((y-135)/152)**2
    threshold=np.tile(BAYER_4X4+.5,(68,120))[:270]
    index=np.select([r<.84,r<.94+(threshold-.5)*.25,r<1.68+(threshold-.5)*.23],[3,3,2],0)
    im.paste(Image.fromarray(np.array(P,np.uint8)[index]))
    for top,bottom in zip([54,79,109,145,188,235],[79,109,145,188,235,264]):
        for i in range(61):
            x=rand(-60,470)
            y=rand(top+3,bottom-3)
            width=rand(5,88)
            col=(4 if rand(0,5)==0 else 2) if im.getpixel((max(x,0),y))==P[3] else 0
            line(im,[(x+t,y+round(math.sin((x+t)*.072+y))) for t in range(0,width,3)],col)
        box(im,0,top,480,2,0)
        box(im,38,top+2,330,1,2)
        box(im,90,top+2,rand(115,230),1,4)
        for x in (20,452):
            oval(im,x,top+8,2,1,0)
            box(im,x-1,top+7,2,1,3)
    for x,y in [(52,126),(308,216),(415,169),(139,91),(115,245)]:
        for rx,ry in [(18,4),(12,3),(6,2)]:
            oval(im,x,y,rx,ry,2 if x<390 else 0,False)
        box(im,x-5,y,9,1,2)
    for y,c in enumerate((4,3,2,0,2,0),264):
        box(im,0,y,480,1,c)

def desk():
    a=canvas()
    wood(a)
    box(a,0,0,480,54,0)
    # Painted iron back wall, conduits, and a storm drain overlooking the city.
    for x in range(-31,480,59):
        trim(a,x,-7,59,54,0,1,11,0)
        for j in range(9):
            box(a,x+rand(3,53),0,rand(1,3),rand(4,37),16)
        for i in (5,52):
            oval(a,x+i,40,2,2,0)
            box(a,x+i-1,39,2,1,12)
    for y in (6,18):
        for dy,h,c in [(0,11,0),(1,6,11),(2,1,13),(5,2,12)]:
            box(a,0,y+dy,480,h,c)
        for x in (14,73,131,321,417):
            trim(a,x,y-2,9,14,0,12,13,1)
    trim(a,156,-8,169,55,0,12,13,1)
    trim(a,162,-6,157,48,0,11,1,13)
    box(a,165,0,151,39,12)
    for layer in (11,1):
        for x in range(165,311,10):
            y=rand(6,23)+(layer==1)*11
            box(a,x,y,rand(8,14),39-y,layer)
            if rand(0,1):
                box(a,x+3,y-6,2,6,layer)
            for j in range(y+3,36,5):
                box(a,x+rand(1,6),j,2,2,rng.choice([13,27,12]))
    for _ in range(39):
        x,y=rand(166,314),rand(0,33)
        line(a,[(x,y),(x-1,y+4)],13)
    for x in range(170,316,18):
        box(a,x,0,4,39,0)
        box(a,x,0,1,39,11)
    box(a,165,12,151,3,0)
    trim(a,0,46,480,10,0,11,12,1)
    box(a,0,56,480,4,0)
    # Brass nameplate.
    trim(a,188,36,104,21,0,2,6,3)
    for x in (194,284):
        oval(a,x,46,2,2,3)
        box(a,x-1,45,2,1,27)
    label(a,240,43,"SUBSUELO B",8,1,True)
    # Card catalogue with index tabs.
    for i in range(2):
        x=330+i*71
        trim(a,x,-3,71,68,0,1,12,0)
        for j in range(2):
            y=j*30
            trim(a,x+3,y,65,29,0,11,12,1)
            trim(a,x+16,y+4,39,13,2,8,5,3)
            label(a,x+36,y+7,["A-01","A-02","B-01","B-02"][i*2+j],2,1,True)
            trim(a,x+22,y+19,27,7,0,3,6,2)
            box(a,x+26,y+23,19,3,0)
    # Pneumatic mail terminal, pressure gauge and brass release lever.
    for x,w,c in [(12,36,0),(14,30,3),(16,17,4),(18,5,6),(23,1,8),(39,4,2)]:
        box(a,x,0,w,49,c)
    for y in (6,33):
        trim(a,10,y,39,8,0,12,14,1)
    trim(a,5,41,51,28,0,11,13,1)
    trim(a,10,47,41,16,0,0,1,12)
    box(a,12,59,35,2,4)
    for r,c in [(13,0),(11,4),(10,2),(9,8)]:
        oval(a,59,26,r,r,c)
    for i in range(7):
        t=i*math.pi/6
        box(a,59+round(7*math.cos(t)),26-round(7*math.sin(t)),1,2,2)
    line(a,[(59,28),(63,20)],20,2)
    oval(a,59,27,2,2,2)
    # Worn inset blotter with stitched edging and brass corner guards.
    for pad,c in [(0,0),(2,3),(3,2),(6,16)]:
        box(a,59+pad,75+pad,307-2*pad,176-2*pad,c)
    for x in range(66,361,5):
        for y in (79,246):
            box(a,x,y,2,1,5)
    for x in (63,361):
        for y in range(82,244,5):
            box(a,x,y,1,2,5)
    for x,dx in [(59,1),(365,-1)]:
        for y,dy in [(75,1),(250,-1)]:
            for off,c in [(0,2),(1,4),(2,6),(3,4)]:
                poly(a,[(x+dx*off,y+dy*off),(x+dx*(18-off),y+dy*off),(x+dx*off,y+dy*(18-off))],c)
            oval(a,x+5*dx,y+5*dy,2,2,2)
            box(a,x+5*dx-1,y+5*dy-1,2,1,27)
    for i in range(100):
        x,y=rand(76,348),rand(87,239)
        box(a,x,y,rand(1,4),1,17 if i%3 else 1)
    # Cast-iron ink rack with replaceable name strips.
    trim(a,379,86,88,159,0,11,13,1)
    for i,s in enumerate(["EXHIBIR","RESERVA","DESTRUIR"]):
        y=89+51*i
        trim(a,382,y,82,48,0,1,12,0)
        oval(a,423,y+23,28,9,0)
        trim(a,391,y+33,64,13,0,8,5,3)
        label(a,423,y+36,s,[17,29,20][i],1,True)
        for x in (386,457):
            box(a,x,y+37,3,4,[19,30,21][i])
    return a

def lamp(i):
    a=canvas(96,80)
    for x,y,rx,ry,c in [(52,71,31,7,0),(44,68,26,7,2),(44,66,24,6,4),(44,66,22,5,3),(41,65,17,3,6)]:
        oval(a,x,y,rx,ry,c)
    for w,c in [(9,0),(6,4),(3,6)]:
        line(a,[(44,65),(25,48),(25,24),(42,10)],c,w)
    for y in (25,48):
        for r,c in [(6,0),(5,4),(3,27),(2,3)]:
            oval(a,25,y,r,r,c)
    trim(a,38,3,23,12,0,4,6,2)
    for d,c in [(0,0),(2,17),(4,18)]:
        poly(a,[(7+d,30),(12+d,18),(23,10+d),(70,10+d),(81-d,15+d),(88-d,30)],c)
    poly(a,[(53,12),(70,12),(79,17),(86,30),(68,30)],17)
    line(a,[(14,24),(19,17),(26,14),(49,14)],19,2)
    box(a,24,15,12,1,8)
    oval(a,47,30,41,7,0)
    oval(a,47,30,39,5,4)
    oval(a,47,31,35,4,[27,28,27,6][i])
    oval(a,43,33,14,5,[28,15,28,27][i])
    box(a,36,32,16,2,15 if i!=3 else 28)
    line(a,[(78,33),(78,50)],4)
    oval(a,78,52,2,3,27)
    for x,y in [(16,45),(40,48),(61,55),(83,40)]:
        box(a,x+i,y-i*2,1,1,6)
    return a

def notebook():
    a=canvas(146,112)
    trim(a,0,4,146,104,2,3,4,2)
    for x in (4,74):
        trim(a,x,3,68,101,2,5,6,4)
        for y in (97,99,101):
            box(a,x+2,y,64,1,8)
        box(a,x+1,2,66,94,8)
        box(a,x+2,1,61,1,7)
        box(a,x+4,0,53,1,6)
        box(a,x+1,4,1,92,6)
        for y in range(25,95,9):
            box(a,x+6,y,55,1,7)
        box(a,x+5,18,56,1,4)
    for x,c in enumerate([7,6,5,4,2,3,5,6,7],69):
        box(a,x,4,1,94,c)
    for y in range(11,94,13):
        trim(a,68,y,10,4,2,12,14,11)
    poly(a,[(116,97),(123,97),(123,111),(119,108),(116,111)],20)
    box(a,117,97,2,11,21)
    return a

def document():
    a=canvas(123,154)
    trim(a,1,5,122,149,2,4,6,3)
    trim(a,3,3,118,148,3,7,8,5)
    box(a,0,0,118,148,6)
    box(a,1,1,116,145,8)
    for y in range(9,143,15):
        oval(a,5,y,1,1,3)
    box(a,9,3,1,140,7)
    box(a,13,23,99,1,3)
    box(a,13,25,99,1,5)
    box(a,13,119,99,1,5)
    poly(a,[(107,147),(117,136),(117,147)],4)
    poly(a,[(106,146),(116,136),(106,136)],7)
    return a

def folder():
    a=canvas(64,64)
    trim(a,1,5,27,17,2,6,8,4)
    trim(a,0,11,63,49,2,6,7,3)
    for x,y in [(5,10),(3,13)]:
        trim(a,x,y,54,43,3,8,7,5)
    trim(a,0,17,64,44,2,5,6,3)
    trim(a,5,23,34,16,3,8,7,6)
    line(a,[(2,52),(62,52)],4)
    box(a,51,16,4,44,20)
    box(a,51,17,1,42,21)
    return a

def envelope():
    a=canvas(64,40)
    trim(a,0,0,64,40,2,6,8,3)
    poly(a,[(2,37),(31,15),(61,37)],8)
    poly(a,[(1,2),(62,2),(33,26),(30,26)],4)
    poly(a,[(1,1),(62,1),(33,23),(30,23)],8)
    for x,y,r,c in [(32,23,8,2),(31,22,7,20),(30,21,6,21),(31,22,5,20)]:
        oval(a,x,y,r,r,c)
    label(a,29,19,"V",25)
    box(a,26,16,4,1,25)
    return a

def photo(back):
    a=canvas(108,69,8)
    if back:
        label(a,11,9,"GUARDIA",20)
        label(a,11,20,"71-S",20)
        line(a,[(9,6),(57,6),(57,30),(9,30),(9,6)],20)
    else:
        box(a,3,3,102,62,5)
        for x in range(3,100,12):
            box(a,x,26,10,27,3)
            box(a,x+2,29,7,22,2)
            box(a,x+3,39,5,17,7)
        box(a,3,52,102,13,4)
        box(a,39,9,61,14,8)
        rings(a,69,14,3)
        for x in (13,23,33,43,64,88):
            big=x>50
            y=35 if big else 43
            r=6 if big else 4
            oval(a,x,y,r,r+2,2)
            box(a,x-r+1,y-2,2*r-2,r+2,6)
            box(a,x-2,y,2,1,2)
            poly(a,[(x-r-4,63),(x-r-2,y+r+3),(x,y+r),(x+r+2,y+r+3),(x+r+4,63)],8 if big else 2)
            if big:
                poly(a,[(x-3,42),(x+3,42),(x,59)],3)
            elif x==43:
                box(a,x-6,y-7,13,4,2)
            else:
                box(a,x-3,y+1,6,3,8)
        for x in range(6,42,6):
            line(a,[(x,46),(x+6,64)],3)
        box(a,4,46,38,2,2)
        for x in (73,79):
            box(a,x,42,4,5,8)
            box(a,x+1,47,1,4,8)
            box(a,x,50,4,1,8)
    for y in range(69):
        w=round(5+2*math.sin(y*.58)+max(0,y-43)*.52)
        x=108-w if back else 0
        box(a,x,y,w,1,None)
        box(a,x-1 if back else w,y,1,1,7)
    return a

def props():
    for era in ("mh","reg"):
        seal=canvas(26,18)
        if era=="mh":
            rings(seal,13,6,3,4)
        else:
            for y in (3,8,13):
                box(seal,3,y,20,2,3)
        save(seal,"props/seal_"+era)
    for name,im in [("notebook_open",notebook()),("document_open",document()),
                    ("document_closed",folder()),("bribe",envelope()),
                    ("photo_front",photo(False)),("photo_back",photo(True))]:
        save(im,"props/"+name)
    for action,s,c in [("exhibit","EXHIBIR",17),("reserve","RESERVA",29),("destroy","DESTRUIR",20)]:
        base=Image.open(OUT/f"props/stamp_{action}.png").convert("RGBA")
        down=canvas(32,32)
        down.paste(base.crop((0,0,32,25)),(0,3))
        down.paste(base.crop((0,27,32,32)),(0,27))
        save(down,f"props/stamp_{action}_pressed")
        a=canvas(64,22)
        for off in (1,3):
            ImageDraw.Draw(a).rectangle((off,off,63-off,21-off),outline=P[c])
        for _ in range(58):
            box(a,rand(0,63),rand(0,21),1,1,None)
        label(a,32,8,s,c,1,True)
        save(a,f"props/ink_{action}")

def overview(bg,light,t=0):
    a=bg.copy()
    a.alpha_composite(light,(69,0))
    def put(name,x,y,shadow=True):
        obj=Image.open(OUT/("props/"+name+".png"))
        if shadow:
            a.paste(canvas(*obj.size,0),(x+3,y+3),obj.getchannel("A"))
        a.alpha_composite(obj,(x,y))
    for i,s in enumerate(["exhibit","reserve","destroy"]):
        if i!=1:
            put("stamp_"+s,407,90+51*i)
    put("notebook_open",71,108)
    label(a,108,117,"MANUAL",3,1,True)
    label(a,178,117,"REGISTRO",3,1,True)
    for i,s in enumerate(["2062","FIN DE IA","","2068","PACTO MH","","2079","ARCHIVO"]):
        label(a,82,127+i*9,s,2)
    rings(a,164,141,29)
    label(a,155,155,"MH-74",29)
    label(a,151,182,"09/09/2074",2)
    put("document_open",229,85)
    put("seal_mh",239,89,False)
    label(a,268,94,"ARCHIVO UNICO",2)
    for i,s in enumerate(["MH-74-0909","09/09/2074","","MEMORANDUM","CONFIDENCIAL","","CUENCA SUR","DESVIO 38%"]):
        label(a,245,117+i*10,s,20 if i in (3,4) else 2)
    put("bribe",8,185)
    put("document_closed",4,87)
    label(a,12,114,"MH-69",3)
    if t>=15:
        put("ink_reserve",257,207,False)
    u=min(1,max(0,min(t-5,27-t)/9))
    u=u*u*(3-2*u)
    put("stamp_reserve_pressed" if 15<=t<=17 else "stamp_reserve",
        round(407-134*u),round(141+49*u-36*math.sin(math.pi*u)))
    return a

def main():
    bg=save(desk(),"desk/desk_bg")
    lamps=[lamp(i) for i in range(4)]
    save(sheet(lamps,4),"desk/lamp")
    props()
    sequence=[overview(bg,lamps[[0,0,1,2,0,0,0,3,2,0][(t//2)%10]],t) for t in range(35)]
    save(sequence[0],"preview/desk_pov")
    gif(sequence,"desk_demo.gif",[100]*34+[1100])



def stairwell():
    a=canvas(c=1)
    # Cold concrete panels. Broad shafts of dusty light under the ceiling vents.
    y,x=np.indices((270,480))
    d=np.tile(BAYER_4X4+.5,(68,120))[:270]
    q=x-y*.49
    luminous=(q>78)&(q<275)&((q-78)%51<45)
    value=np.select([luminous&(q<180)&(y<158+42*d),luminous&(y<201+48*d),
                     (x<54+17*d)|(x>445+28*d)],[12,11,0],1)
    a.paste(Image.fromarray(np.array(P,np.uint8)[value]))
    for x in range(20,480,68):
        line(a,[(x,0),(x,235)],1)
        for y in range(28,233,53):
            for dx in (4,63):
                oval(a,x+dx,y,1,1,1)
            for j in range(4):
                box(a,x+rand(1,64),y+rand(-5,5),1,rand(1,13),1)
    for y in (51,104,157,210):
        box(a,0,y,468,1,1)
    for x in (76,127,178,229):
        trim(a,x,-8,50,32,0,11,12,1)
        box(a,x+3,0,44,19,13)
        for i in range(4,44,7):
            box(a,x+i,0,2,20,1)
        box(a,x+2,11,45,2,1)
    # Wall stencil and wayfinding.
    label(a,353,39,"B",12,11)
    label(a,353,125,"- 02 -",13)
    label(a,353,138,"ARCHIVO",13)
    poly(a,[(304,84),(311,77),(327,93),(327,83),(335,83),(335,108),(310,108),(310,100),(320,100)],13)
    for i in range(74):
        box(a,rand(353,402),rand(39,115),rand(1,5),1,1)
    # Electrical conduit, a hanging tungsten cage and the service door.
    for x in (33,45,420,440):
        trim(a,x,-2,12,236,0,1,11,0)
        for y in range(36,220,50):
            trim(a,x-2,y,16,7,0,11,12,1)
    line(a,[(254,0),(254,36)],0,3)
    poly(a,[(245,35),(263,35),(272,44),(236,44)],0)
    box(a,238,44,33,2,27)
    oval(a,254,47,6,4,28)
    box(a,252,45,4,4,15)
    for x in (248,254,260):
        box(a,x,46,1,7,3)
    box(a,248,52,13,1,3)
    trim(a,366,157,59,83,0,11,12,0)
    trim(a,371,161,50,69,0,1,11,0)
    trim(a,379,168,34,17,0,27,3,12)
    for x in range(383,411,6):
        box(a,x,169,2,14,2)
    box(a,378,199,10,2,13)
    # Stairs with individually lit nosings, pipe rail on the far wall.
    for i in range(11):
        x,y=115+20*i,110+11*i
        box(a,x,y,20,270-y,0)
        box(a,x,y,20,3,11)
        box(a,x,y,20,1,13)
        box(a,x,y+3,19,4,1)
        box(a,x+17,y,3,1,27)
    for x,y,w in [(0,110,115),(335,220,145)]:
        box(a,x,y,w,270-y,0)
        box(a,x,y,w,2,12)
    for i in range(0,11,2):
        x,y=120+20*i,110+11*i
        box(a,x,y-41,4,41,0)
        box(a,x,y-41,1,40,11)
    for dy,c,w in [(0,0,5),(-2,13,1)]:
        line(a,[(0,69+dy),(120,69+dy),(320,179+dy),(355,179+dy)],c,w)
    for x in range(354,478,16):
        line(a,[(x,226),(x+6,220)],3,3)
    # Dark framing beams and industrial cables.
    poly(a,[(0,0),(159,0),(103,29),(27,30),(27,270),(0,270)],0)
    box(a,449,0,31,270,0)
    for i in (0,9,19):
        line(a,[(x,round(8+i+20*math.sin((x-290)*.018))) for x in range(256,480)],0,3)
    return a

def worker(a,t):
    # Each shoe stays fixed on its tread while the trailing foot swings forward.
    i=min(int(t),9)
    f=t-i
    def tread(n):
        return 125+20*n,110+11*max(n,0)
    landing=tread(i)
    u=f*f*(3-2*f)
    x0,y0=tread(i-1)
    x1,y1=tread(i+1)
    swing=(round(x0+(x1-x0)*u),round(y0+(y1-y0)*u-10*math.sin(math.pi*f)))
    feet=[landing,swing] if i%2==0 else [swing,landing]
    x=round(117+20*t)
    y=round(76+11*t-3*math.sin(math.pi*f))
    def leg(foot,c):
        fx,fy=foot
        dx,dy=fx-x,fy-4-y
        dist=max(1,math.hypot(dx,dy))
        bend=math.sqrt(max(0,21**2-(dist/2)**2))
        knee=(round(x+dx/2+bend*dy/dist),round(y+dy/2-bend*dx/dist))
        line(a,[(x,y),knee],c,10)
        line(a,[knee,(fx-2,fy-4)],c,7)
        box(a,fx-6,fy-6,10,6,c)
        box(a,fx-3,fy-4,11,4,c)
    leg(feet[0],1)
    leg(feet[1],0)
    arm=round(11*math.cos(math.pi*t))
    line(a,[(x+7,y-24),(x+11,y-9),(x+11-arm,y+1)],0,7)
    poly(a,[(x-7,y-26),(x+3,y-32),(x+13,y-28),(x+11,y-9),
            (x+14,y+7),(x-15,y+8),(x-10,y-12)],0)
    line(a,[(x-14,y+5),(x-8,y-24),(x-3,y-28)],11)
    # Neck, brow, nose, collar and the lit edge of the coat.
    box(a,x+2,y-37,9,10,0)
    oval(a,x+8,y-40,8,10,0)
    poly(a,[(x+14,y-43),(x+19,y-37),(x+15,y-37),(x+14,y-30),(x+6,y-32)],0)
    line(a,[(x+1,y-45),(x+5,y-50),(x+11,y-50),(x+14,y-48)],13)
    line(a,[(x-4,y-30),(x+2,y-32),(x+7,y-27)],12)
    hx=x-5+arm
    line(a,[(x-3,y-23),(x-6,y-8),(hx,y+2)],1,7)
    line(a,[(x-4,y-23),(x-7,y-8),(hx-1,y+2)],0,5)
    trim(a,hx-5,y+1,11,7,0,1,11,0)
    trim(a,hx-13,y+5,26,18,0,2,4,0)
    box(a,hx-11,y+11,22,1,0)
    box(a,hx-2,y+10,4,3,6)

def card(week):
    a=canvas(c=0)
    for x in (166,310):
        for y in range(-6,104,8):
            trim(a,x,y,5,9,1,0,11,1)
    trim(a,118,94,244,82,0,11,13,1)
    trim(a,122,98,236,74,2,1,4,3)
    for x in (128,351):
        for y in (104,164):
            oval(a,x,y,2,2,0)
            box(a,x-1,y-1,2,1,13)
    label(a,240,109,"ARCHIVO UNICO  /  SUBSUELO B",13,1,True)
    box(a,145,121,190,1,12)
    if week:
        label(a,240,128,f"SEMANA {week}",8,4,True)
    for x in range(148,332,8):
        line(a,[(x,164),(x+3,161)],27,2)
    return a

def gif(ims,path,ms):
    # Indexed output without GIF quantization or interpolation.
    pal=canvas(1,1).convert("P")
    pal.putpalette([v for col in P for v in col[:3]])
    frames=[im.convert("RGB").quantize(palette=pal,dither=Image.Dither.NONE)
            for im in ims]
    frames[0].save(PRE/path,save_all=True,append_images=frames[1:],
                   duration=ms,loop=0,optimize=False,disposal=1)

def transitions():
    base=stairwell()
    frames=[]
    for i in range(48):
        im=base.copy()
        for k in range(39):
            x=round(102+(k*137+i*.7)%224)
            y=round(29+(k*61+i*.6)%125)
            box(im,x,y,1,1,13)
        worker(im,min(10,i/4))
        # Stepped dither to ink, with no alpha blending.
        if i>=41:
            m=np.tile(BAYER_4X4+.5,(68,120))[:270] <= (i-40)/7
            im.paste(P[0],(0,0,480,270),Image.fromarray(m))
        frames.append(im)
    save(sheet(frames,6),"transitions/descent",False)
    save(frames[20],"preview/descent",True)
    for w in (0,1,2):
        title=save(card(w),"transitions/week_"+str(w))
        if w:
            seq=frames.copy()
            for offset in [-168,-118,-52,-15,5,0]:
                f=canvas(c=0)
                f.paste(title,(0,offset))
                seq.append(f)
            save(sheet(seq[-6:],3),f"transitions/sign_{w}")
            gif(seq,f"week_{w}.gif",[100]*53+[1400])



def audit():
    allowed={p[:3] for p in P}
    files=list(OUT.rglob("*.png"))
    for path in files:
        with Image.open(path) as im:
            colors=im.convert("RGBA").getcolors(256)
            if not colors or any(a not in (0,255) or (a and (r,g,b) not in allowed)
                                 for _,(r,g,b,a) in colors):
                raise ValueError(f"Palette or alpha: {path}")
    print(f"{len(files)} PNGs checked")
    with Image.open(OUT/"transitions/descent.png") as im:
        assert im.size==(2880,2160)
        frames=[im.crop((x,y,x+480,y+270)) for y in range(0,2160,270) for x in range(0,2880,480)]
    for i in (1,2):
        with Image.open(OUT/f"transitions/sign_{i}.png") as im:
            assert im.size==(1440,540)
            sign=[im.crop((x,y,x+480,y+270)) for y in (0,270) for x in (0,480,960)]
        with Image.open(PRE/f"week_{i}.gif") as gif_file:
            assert gif_file.n_frames==54
            for n,frame in enumerate(frames+sign):
                gif_file.seek(n)
                assert frame.convert('RGB').tobytes()==gif_file.convert('RGB').tobytes(), (i,n)
    print("Both week animations match the sprite sheets")

if __name__ == '__main__':
    main()
    transitions()
    audit()
