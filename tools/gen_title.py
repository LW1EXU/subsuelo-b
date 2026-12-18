"""Subsuelo B | MIT | Key art, metal type and title controls at native resolution."""
from gen_prologue import *

DEST=OUT/"title"
ITEMS=("NUEVA PARTIDA","CONTINUAR","VER PRÓLOGO","SALIR","VOLVER","REEMPLAZAR")

def masthead():
    a=canvas(215,48)
    for n,ch in enumerate("SUBSUELOB"):
        x=n*22+(8 if n==8 else 0)
        if n==8:
            trim(a,x-5,0,34,47,20,21,25,9)
            x+=2
        # Condensed block lettering with clipped corners.
        for y,row in enumerate(FONT[ch]):
            for k in range(5):
                if not row & (16>>k):
                    continue
                px=x+4*k
                py=5+y*5
                box(a,px,py+2,5,7,3 if n<8 else 20)
        for y,row in enumerate(FONT[ch]):
            for k in range(5):
                if row & (16>>k):
                    box(a,x+4*k,5+y*5,5,6,8 if n<8 else 0)
        if ch in "OSUB":
            for yy in (10,34):
                box(a,x,yy,1,2,8 if n<8 else 0)
    for _ in range(165):
        x,y=rand(0,211),rand(1,45)
        if a.getpixel((x,y))==P[8]:
            box(a,x,y,1,1,6 if rand(0,5) else 3)
    return a

def custodian(a,x,y):
    # Silhouette with a turned collar and the case from the stairwell.
    b=canvas(60,90)
    poly(b,[(14,57),(40,56),(39,65),(34,85),(30,85),(29,65),(26,64),
            (20,85),(14,85),(18,68)],0)
    box(b,11,84,10,3,0)
    box(b,29,84,9,3,0)
    oval(b,27,10,8,9,0)
    poly(b,[(19,8),(22,1),(32,0),(36,4),(34,13),(32,18),(40,22),(43,29),
            (47,48),(44,53),(39,49),(36,36),(40,64),(9,64),(15,40),(11,52),
            (6,49),(11,24),(22,17)],0)
    poly(b,[(21,18),(26,23),(17,26),(15,39),(10,43),(13,24)],11)
    poly(b,[(18,26),(25,24),(22,47),(15,60)],1)
    poly(b,[(26,25),(36,22),(32,28),(26,41)],1)
    line(b,[(7,46),(11,25),(14,22),(22,18),(19,11),(20,6),(23,2),(31,1)],8)
    line(b,[(10,63),(15,43),(16,34)],10)
    line(b,[(20,18),(25,22),(35,19),(40,23),(46,45)],9)
    trim(b,40,51,10,6,0,2,6,0)
    trim(b,34,54,24,17,0,2,5,0)
    box(b,35,59,21,1,0)
    box(b,44,58,3,3,6)
    a.alpha_composite(b,(x-27,y-86))

def corridor(cx):
    rng.seed(68)
    a=bands((Y-24)/32,[1,2,20,9,10,27])
    oval(a,cx,129,55,55,27)
    oval(a,cx,129,52,52,28)
    for y in range(109,175,7):
        box(a,cx-57,y,115,1,27)
    for j in range(14):
        x=rand(cx-170,cx+130)
        y=rand(60,146)
        if abs(x-cx)>43:
            cloud(a,x,y,rand(26,72),9 if y>100 else 3)
    for i,(h,c,shade,lit) in enumerate([(46,10,9,28),(40,3,2,27),(23,2,0,6)]):
        skyline(a,177+i*5,h,c,shade,lit)
    for dx in (-54,40,63):
        y=rand(77,120)
        x=cx+dx
        trim(a,x,y,11,73,3,3,10,2)
        box(a,x+1,y+7,9,4,9)
        box(a,x+4,y-17,1,17,2)
        box(a,x+4,y-18,2,2,27)
    for l in range(4):
        wire(a,cx-178,-40+l*18,cx+159,-48+l*9,79+l*8,0,2 if l==0 else 1)
    box(a,0,184,480,86,0)
    poly(a,[(cx-52,184),(cx+52,184),(cx+175,270),(cx-175,270)],2)
    poly(a,[(cx-24,184),(cx+24,184),(cx+100,270),(cx-94,270)],9)
    for j in range(300):
        y=rand(184,269)
        u=rand(-y+162,y-162)
        box(a,cx+u,y,rand(1,15),1,10 if abs(u)<26 else 3)
    for x in range(-280,300,43):
        line(a,[(cx,161),(cx+x,270)],2)
    for y in (188,196,209,231,264):
        box(a,0,y,480,2,0)
    # Banks of steel filing drawers converge toward the light.
    for side in (-1,1):
        for n,(offset,w,h,base) in enumerate([(54,26,15,191),(90,38,24,209),
                                                (146,62,35,239),(229,86,49,271)]):
            near=cx+side*offset
            far=near+side*w
            inside=near-side*(w//3)
            x=min(near,far)
            top=base-(8 if n==0 else 11)*h
            c=2 if n<2 else 1
            for y in range(base-h,top-1,-h):
                dy=(153-y)//6
                poly(a,[(inside,y+dy),(near,y),(near,y+h),(inside,y+h+dy-2)],0)
                poly(a,[(inside+side,y+dy),(near,y+1),(near,y+h-2),(inside+side,y+h+dy-3)],3 if n<2 else 11)
                trim(a,x,y,w,h,0,c,4 if n<2 else 11,0)
                box(a,near,y,1,h,10 if n<2 else 4)
                box(a,inside,y+dy,1,h-2,27 if n==0 else 9)
                trim(a,x+w//4,y+h//5,w//2,h//3,0,5 if n<2 else 12,6,2)
                box(a,x+w//3,y+h//5+2,w//3,1,2)
                trim(a,x+w//4,y+h*3//5,w//2,h//4,0,0,4,0)
                if n>=2:
                    text(a,x+w//2,y+h//5+2,str(rand(101,968)),1)
        for x in (cx+side*91,cx+side*174):
            pipe(a,x,0,228 if abs(x-cx)>100 else 96,10)
    poly(a,[(cx-13,211),(cx+9,211),(cx+50,269),(cx-48,269)],0)
    custodian(a,cx,212)
    for k in range(26):
        x=cx+rand(-104,95)
        y=rand(52,236)
        if abs(cx-x)<31 and y>117:
            continue
        d=rand(-5,5)
        w=rand(3,10)
        poly(a,[(x,y),(x+w,y+d),(x+w-2,y+d+3),(x-1,y+4)],6 if k%3 else 8)
    return a

def menu():
    a=corridor(357)
    box(a,0,0,245,270,0)
    for x,c in [(8,1),(237,1),(241,11),(244,2),(247,0)]:
        box(a,x,0,2,270,c)
    for y in (9,257):
        for x in (9,237):
            oval(a,x,y,3,3,11)
            line(a,[(x-1,y+1),(x+1,y-1)],0)
    for y in (25,233):
        box(a,23,y,198,1,11)
    rings(a,42,38,27,5)
    text(a,73,35,"ARCHIVO ÚNICO   /   2094",27,1,False)
    a.alpha_composite(masthead(),(15,49))
    text(a,122,245,"MANCOMUNIDAD HUMANA",13)
    return a

def option(i,state):
    a=canvas(202,26,0)
    focus=state==1
    if focus:
        box(a,0,0,202,26,27)
        box(a,0,0,202,1,8)
        box(a,0,25,202,1,9)
        poly(a,[(8,7),(14,12),(8,17)],0)
    else:
        box(a,0,25,202,1,1)
    text(a,22,6,ITEMS[i],0 if focus else 8 if not state else 12,2,False)
    text(a,187,10,"0"+str(i+1),3 if focus else 12)
    return a

def cover():
    a=corridor(240)
    trim(a,113,6,254,74,0,0,4,2)
    for x in (122,357):
        oval(a,x,41,2,2,5)
    a.alpha_composite(masthead(),(134,12))
    text(a,240,65,"ARCHIVO ÚNICO   /   2094",27)
    return a

def confirm():
    a=canvas(208,126,0)
    text(a,104,8,"YA HAY UNA PARTIDA",27)
    text(a,104,23,"¿REEMPLAZAR EL PROGRESO GUARDADO?",8)
    return a

def skip():
    a=canvas(88,16,0)
    text(a,44,4,"ESC / OMITIR",8)
    return a

def export_title():
    DEST.mkdir(exist_ok=True)
    base=menu()
    demo=base.copy()
    for i in range(4):
        demo.alpha_composite(option(i,[1,2,0,0][i]),(21,109+i*30))
    for name,a in [("cover",cover()),("menu",base),("confirm",confirm()),("skip",skip()),("options",sheet(
            [option(i,state) for i in range(6) for state in range(3)],3)),("menu_demo",demo)]:
        assert all(c in P for _,c in a.getcolors(32))
        if name!="menu_demo":
            a.save(DEST/(name+".png"))
        a.resize((a.width*4,a.height*4),N).save(PRE/(name+"_4x.png"))

if __name__=="__main__":
    export_title()

