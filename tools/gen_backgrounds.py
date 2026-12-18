"""MIT | Subsuelo B. Native 480x270 scene plates. python -B tools/gen_backgrounds.py"""
import json
import math
import numpy as np
from PIL import Image
from gen_desk_art import (ROOT, OUT, PRE, P, N, canvas, box, poly, oval, trim,
                          line, label, rings, save, sheet, rng, rand, wood)
from pixel_pipeline import BAYER_4X4

Y,X=np.indices((270,480))
D=np.tile(BAYER_4X4,(68,120))[:270]
COL=np.array(P,dtype=np.uint8)

def bands(q,colors):
    idx=np.clip(np.floor(q+D+.5).astype(int),0,len(colors)-1)
    return Image.fromarray(COL[colors][idx])

def wire(a,x,y,u,v,sag,c=0,w=1):
    pts=[]
    for k in range(x,u+1):
        t=(k-x)/(u-x)
        pts.append((k,round(y+(v-y)*t+4*sag*t*(1-t))))
    line(a,pts,c,w)

def cloud(a,x,y,w,c):
    for j in range(12):
        rx=rand(6,w//3)
        oval(a,x+rand(-w//2,w//2),y-rand(0,5),rx,rand(1,7),c)
    box(a,x-w//2-12,y+5,w+36,1,c)

def skyline(a,base,height,c,side,lit):
    x=-5
    while x<480:
        w=rand(9,26)
        y=base-rand(9,height)
        box(a,x,y,w,base-y,c)
        box(a,x+w-4,y,4,base-y,side)
        box(a,x+2,y-4,5,4,c)
        if rand(0,2)==0:
            box(a,x+4,y-14,1,13,c)
        for i in range(x+2,x+w-5,4):
            for j in range(y+3,base-2,5):
                if rand(0,5)==0:
                    box(a,i,j,2,2,lit)
        x+=w+rand(-2,3)

def cracked(a):
    # Starved reservoir, with the last waterline cut into its banks.
    for y in range(121,270):
        half=(y-111)*2
        box(a,190-half,y,2*half,1,6 if y<164 else 4)
    for _ in range(110):
        x,y=rand(0,355),rand(127,263)
        size=(y-106)//9
        line(a,[(x,y),(x+size,y-size//3),(x+size*2,y),(x+size*3,y-size//2)],3 if y>161 else 4)
    for x in (35,133,252):
        line(a,[(x,270),(x+23,240),(x+18,222),(x+54,210),(x+62,183)],2,2)
        line(a,[(x+18,222),(x-3,205),(x-23,204)],3,2)

def crisis(basin_only=False):
    a=bands((Y-20)/34,[9,10,6,8])
    oval(a,98,54,36,36,28)
    for x,y,w in [(19,32,63),(174,57,111),(132,70,52),(283,24,88)]:
        cloud(a,x,y,w,6)
    for i,c in enumerate((4,9,3)):
        pts=[(x,round(91+12*i+14*math.sin(x/33+i)+rand(-3,3))) for x in range(0,490,6)]
        poly(a,pts+[(480,270),(0,270)],c)
    cracked(a)
    # Intake towers and dry spillways.
    poly(a,[(43,90),(295,90),(324,146),(8,146)],3)
    for x in range(51,295,26):
        poly(a,[(x,94),(x+15,94),(x+14,132),(x-3,132)],2)
        poly(a,[(x-3,94),(x,94),(x-2,132),(x+2,143),(x-9,143)],5)
        for y in range(98,130,6):
            box(a,x,y,13,1,3)
    box(a,40,89,261,3,2)
    box(a,40,88,261,1,7)
    for x in (64,262):
        trim(a,x,67,21,65,2,4,6,3)
        trim(a,x-3,63,27,15,2,5,8,3)
        box(a,x+1,67,17,4,2)
        box(a,x-1,135,24,4,2)
        for y in range(84,125,5):
            box(a,x+2,y,6,1,8)
    for x in range(44,298,11):
        box(a,x,82,1,7,2)
    box(a,42,82,258,1,2)
    for i in range(24):
        x,y=rand(80,262),rand(146,157)
        box(a,x,y,rand(2,14),1,5)
    if basin_only:
        return a
    # Receding bank of disconnected racks.
    for j in range(4):
        x=285+j*51
        y=68-j*28
        bottom=166+j*23
        poly(a,[(x,y),(x+14,y-10),(x+68,y-7),(x+68,bottom+15),(x,bottom)],0)
        box(a,x+1,y,10,bottom-y,11)
        box(a,x+2,y,2,bottom-y,13)
        trim(a,x+12,y-6,55,bottom-y+14,0,1,12,0)
        for k in range(y+1,bottom-3,12):
            trim(a,x+16,k,46,11,0,1,11,0)
            for b in range(7):
                box(a,x+19+b*4,k+3,2,5,0)
            box(a,x+51,k+4,3,2,21 if k<y+30 and j==0 else 11)
            box(a,x+56,k+4,2,2,12)
        if j==2:
            trim(a,x+16,52,45,30,0,8,7,4)
            label(a,x+21,58,"IA-04",2)
            box(a,x+18,69,40,10,20)
            label(a,x+21,70,"CORTE",8)
    for j in range(4):
        wire(a,300,66+j*4,475,-40,rand(17,49),0,2)
    for j in range(3):
        wire(a,310+j*20,166+j*10,479,205+j*18,35,0,3)
    return ration_line(a)

def ration_line(a):
    # A ration truck, hose and queue with mismatched jerry cans.
    for x in (30,87):
        oval(a,x,191,12,12,0)
        oval(a,x,191,6,6,11)
    trim(a,-6,178,116,12,0,11,13,1)
    for x in (11,89):
        oval(a,x,159,16,23,1)
    box(a,10,136,81,46,1)
    for y,h,c in [(137,8,13),(145,19,12),(164,13,11),(140,2,14)]:
        box(a,4,y,90,h,c)
    for x in (13,78):
        trim(a,x,135,6,47,0,11,13,1)
    label(a,22,148,"AGUA",1,2)
    line(a,[(95,169),(115,169),(115,181)],0,5)
    box(a,111,163,8,2,21)
    for j,x in enumerate([129,149,167,186,213,240,270,306]):
        s=1+j*.10
        y=194+round(j**1.6*1.9)
        h=round(s*36)+(j%3)*3
        r=round(4*s)
        shade=[1,2,0][j%3]
        poly(a,[(x-r,y),(x+5*r,y+6),(x+6*r,y+4),(x+r,y-2)],3)
        for dx in (-r,r):
            line(a,[(x,y-h//2),(x+dx,y)],0,r)
            box(a,x+dx-r,y-2,r+2,3,0)
        poly(a,[(x-r,y-h+2*r),(x+r,y-h+2*r),(x+2*r,y-h//3),(x-2*r,y-h//3)],shade)
        oval(a,x,y-h+r,r,r+1,shade)
        line(a,[(x-r,y-h+r),(x-r+1,y-h),(x+2,y-h-1)],6)
        if j%2:
            box(a,x-r-3,y-h+2,2*r+3,3,0)
        line(a,[(x-r,y-h+2*r),(x-r-2,y-h//3)],0,3)
        trim(a,x-2*r,y-h//3,r+2,2*r,2,27 if j%3==0 else 5,8,3)
    return a

def rosy():
    a=canvas(c=27)
    for j in range(28):
        t=j*math.pi/14
        poly(a,[(240,134)]+[(240+round(340*math.cos(u)),134+round(340*math.sin(u))) for u in (t,t+.108)],28)
    oval(a,240,104,92,92,8)
    oval(a,240,104,88,88,28)
    for x,y,w in [(35,80,89),(121,102,110),(420,80,132),(303,119,118)]:
        cloud(a,x,y,w,15)
    skyline(a,184,68,14,13,15)
    for x,h in [(36,97),(91,137),(132,86),(350,100),(395,140),(449,84)]:
        y=186-h
        box(a,x,y-18,2,h,29)
        oval(a,x,y-18,2,2,15)
        poly(a,[(x-23,189),(x-12,y+12),(x,y),(x+12,y+12),(x+23,189)],29)
        poly(a,[(x-19,184),(x-10,y+12),(x,y+2),(x+1,184)],15)
        poly(a,[(x+1,y+3),(x+10,y+13),(x+20,184),(x+1,184)],30)
        for i in range(4):
            box(a,x+3+i*2,y+18+i*4,1,h-20-i*4,31)
    for x in (52,422):
        oval(a,x,183,58,54,29)
        oval(a,x,183,55,51,31)
        oval(a,x,183,40,51,30,False)
        line(a,[(x-47,161),(x-38,149),(x-25,141)],15,3)
    box(a,181,175,117,31,14)
    box(a,0,183,480,87,29)
    for y,h,c in [(183,2,15),(186,18,30),(204,4,31),(209,46,14),(254,16,29)]:
        box(a,0,y,480,h,c)
    for i in range(150):
        box(a,rand(0,475),rand(187,203),rand(1,19),1,rng.choice([31,15]))
    # Pearl fountain with two tiers of water and gilded basin.
    for side in (-1,1):
        for n in range(3):
            pts=[(240+side*k,round(126+n*13-k*1.33+.019*k*k)) for k in range(101-n*6)]
            line(a,pts,29,6)
            line(a,pts,31,4)
            line(a,[(x,y-2) for x,y in pts],15)
    for y,w in [(165,71),(131,45),(102,24)]:
        poly(a,[(240-w,y),(240+w,y),(254,y+17),(249,y+32),(231,y+32),(226,y+17)],29)
        poly(a,[(242-w,y),(240,y),(240,y+29),(232,y+29),(228,y+15)],14)
        oval(a,240,y,w,5,15)
        box(a,240-w,y,w*2,3,27)
        for x in range(240-w+3,240+w,5):
            box(a,x,y+3,2,rand(9,20),31)
    for c,dx,dy in [(3,1,2),(27,0,0),(15,-1,-1)]:
        for i in range(5):
            x,y=240+(i-2)*29,58+(i%2)*22
            for r in range(18,18+[8,6,2][[3,27,15].index(c)]):
                oval(a,x+dx,y+dy,r,r,c,False)
    for x,y in [(172,37),(309,61),(271,22),(135,113),(339,109)]:
        for d in range(-6,7):
            w=max(0,3-abs(d)*2)
            box(a,x-w,y+d,2*w+1,1,15)
    for edge in (0,480):
        sign=1 if edge==0 else -1
        for i in range(20):
            x=edge+sign*rand(0,78)
            y=rand(210,272)
            oval(a,x,y,rand(10,22),rand(11,29),17)
            oval(a,x,y-8,9,12,18)
            for dx,dy in [(-6,0),(5,0),(0,6),(0,-6)]:
                oval(a,x+dx,y+dy,6,6,24)
            oval(a,x-2,y-3,6,6,25)
            oval(a,x,y,3,3,28)
    trim(a,78,207,324,46,29,29,15,1)
    box(a,80,210,320,2,27)
    box(a,80,248,320,2,27)
    label(a,240,217,"UNA SOLA RAZA",15,2,True)
    label(a,240,235,"UN SOLO DESTINO",28,1,True)
    return a

def offer(layer="all"):
    a=bands((Y-22)/39,[11,12,5,6,8])
    oval(a,295,88,29,29,8)
    for x,y,w in [(189,47,87),(340,64,108),(215,93,65)]:
        cloud(a,x,y,w,5)
    skyline(a,157,57,4,3,8)
    for x,h in [(230,36),(253,51),(273,80),(302,60),(319,42)]:
        box(a,x,149-h,10,h,27)
        box(a,x,149-h,3,h,8)
        box(a,x+3,136-h,1,20,28)
        box(a,x+8,149-h,3,h,4)
    for x in (244,306):
        oval(a,x,136,29,21,27)
        oval(a,x,135,26,19,8)
        oval(a,x,136,16,19,27,False)
    box(a,200,139,140,6,8)
    skyline(a,178,46,12,11,27)
    box(a,178,0,302,1,11)
    poly(a,[(0,270),(0,154),(480,154),(480,270)],11)
    for x in range(-500,930,140):
        line(a,[(261,155),(x,269)],1)
    for y in (165,181,207,246):
        box(a,0,y,480,1,1)
    for _ in range(166):
        x,y=rand(5,478),rand(166,269)
        box(a,x,y,rand(1,18),1,rng.choice([1,12,13,5 if abs(x-265)<32 else 11]))
    # Monolithic housing, facing a narrow service road.
    for x,y,w,b,side in [(157,69,48,165,1),(340,76,57,166,-1),
                          (75,25,96,185,1),(366,22,105,189,-1),
                          (-20,-31,120,219,1),(432,-45,94,240,-1)]:
        trim(a,x,y,w,b-y,0,1,12,0)
        xside=x+w if side>0 else x
        poly(a,[(xside,y),(xside+side*26,y+28),(xside+side*26,b-17),(xside,b)],11)
        for row in range(y+6,b-13,16):
            box(a,x+1,row,w-2,3,11)
            for col in range(x+5,x+w-5,12):
                trim(a,col,row+4,9,10,0,rng.choice([11,11,0,0,27]),12,0)
                box(a,col+4,row+4,1,9,1)
            if row>y+20:
                line(a,[(xside,row),(xside+side*26,row+round((139-row)*.23))],1,2)
        box(a,x+4,b-15,w-8,14,0)
        box(a,xside-1,y,2,b-y,12 if side<0 else 0)
        for i in range(5):
            box(a,x+rand(1,w-4),y-2,2,rand(3,31),0)
    for j in range(5):
        wire(a,70,rand(-85,21),466,rand(-10,35),rand(38,62),1,1+j%2)
    for x in (144,337):
        box(a,x,53,4,129,0)
        line(a,[(x,70),(x-14,57),(x-31,57)],0,3)
        box(a,x-34,58,9,3,27)
    trim(a,31,38,63,49,0,11,13,1)
    label(a,41,48,"9B",14,4)
    for x in (34,88):
        box(a,x,42,2,2,13)
        box(a,x,81,2,2,0)
    if layer=="city":
        return a
    for _ in range(125):
        x,y=rand(0,475),rand(0,240)
        line(a,[(x,y),(x-2,y+6)],12)
    if layer=="letter":
        a=canvas()
    # Rinaldi reaches in from the left. Original, stepped outlines on both hands.
    poly(a,[(0,130),(72,156),(128,164),(154,192),(125,238),(0,222)],0)
    poly(a,[(0,134),(67,158),(128,168),(109,219),(0,209)],11)
    poly(a,[(0,135),(76,160),(118,166),(99,177),(63,169),(0,161)],12)
    poly(a,[(0,192),(52,207),(92,199),(70,207),(106,208),(106,220),(0,212)],1)
    poly(a,[(95,158),(139,166),(126,230),(81,221)],0)
    poly(a,[(99,161),(136,168),(123,224),(86,218)],16)
    line(a,[(103,164),(93,214),(121,219)],12,2)
    oval(a,112,204,5,5,0)
    oval(a,111,203,3,3,5)
    poly(a,[(129,181),(152,160),(203,148),(233,166),(223,198),(199,212),(157,222),(125,211)],2)
    poly(a,[(132,182),(154,162),(201,151),(214,188),(163,211),(127,201)],4)
    poly(a,[(159,148),(307,132),(315,207),(166,222)],2)
    poly(a,[(162,150),(305,135),(312,205),(168,219)],8)
    poly(a,[(162,150),(237,185),(305,135),(240,191)],5)
    line(a,[(169,218),(218,178)],5)
    line(a,[(311,204),(260,171)],5)
    for r,c in [(12,3),(11,20),(9,21),(7,20)]:
        oval(a,239,186,r,r,c)
    label(a,237,182,"B",7)
    for i in range(3):
        line(a,[(258,190+i*4),(296-i*7,186+i*4)],4)
    poly(a,[(137,179),(153,163),(187,159),(198,163),(197,172),(174,181),(160,194)],2)
    poly(a,[(132,183),(155,165),(186,161),(195,164),(194,171),(171,180),(152,201)],5)
    line(a,[(153,165),(183,162),(193,164)],7,2)
    poly(a,[(179,164),(193,163),(193,169),(181,172)],7)
    for i in range(3):
        x=163+i*13
        oval(a,x,216,7,8,2)
        oval(a,x,214,5,6,4)
    if layer=="letter":
        return a
    if layer=="hand":
        a=canvas()
    # The archivist takes the other corner.
    poly(a,[(282,270),(278,235),(265,216),(268,192),(277,185),(285,190),(290,207),
            (311,190),(308,164),(318,160),(330,178),(345,222),(373,270)],2)
    poly(a,[(288,270),(281,227),(268,213),(270,194),(277,189),(283,192),(288,216),
            (315,197),(313,166),(318,164),(327,181),(339,223),(365,270)],4)
    poly(a,[(286,239),(270,212),(271,195),(279,191),(285,222),(315,205)],6)
    poly(a,[(268,270),(270,247),(343,218),(374,236),(414,270)],0)
    poly(a,[(275,269),(275,250),(341,222),(369,241),(390,269)],1)
    line(a,[(279,267),(279,252),(341,227),(364,243)],12,3)
    return a

def archive(empty=False):
    a=bands((Y-12)/45,[2,20,9,10,27])
    oval(a,240,138,66,66,28)
    for y in range(89,180,9):
        box(a,151,y,170,1,27)
    skyline(a,193,61,9,3,27)
    skyline(a,200,43,3,2,6)
    skyline(a,206,34,2,0,27)
    box(a,0,206,480,64,2)
    poly(a,[(210,206),(267,206),(379,270),(86,270)],4)
    for y in [209,216,230,257]:
        box(a,0,y,480,2,0)
    for x in range(-100,620,76):
        line(a,[(240,190),(x,270)],2)
    # Stacks of archive cartons share the skyline silhouette and converge inward.
    for side in (-1,1):
        for j,(offset,y,w,h,rows) in enumerate([(52,187,27,16,6),(85,205,43,24,10),
                                                (139,223,71,39,5),(246,255,100,59,6)]):
            x=240+side*offset
            for i in range(rows):
                bottom=y-i*h
                top=bottom-h
                x0=x+rand(-2,2)
                x1=x0+side*w
                depth=w//3
                dy=round((149-top)*.12)
                poly(a,[(x0,top),(x0-side*depth,top+dy),(x0-side*depth,bottom+dy-2),(x0,bottom)],0)
                poly(a,[(x0,top+1),(x0-side*(depth-2),top+dy+1),
                        (x0-side*(depth-2),bottom+dy-4),(x0,bottom-2)],3 if side<0 else 4)
                l=min(x0,x1)
                trim(a,l,top,w,h,0,2 if j<2 else 1,4 if side==1 else 3,0)
                box(a,l,top+4,w,2,0)
                box(a,l,top+1,w,2,3 if j<2 else 11)
                line(a,[(x0,top+4),(x0-side*depth,top+dy+4)],2,2)
                box(a,x0-1,top+1,2,h-2,6 if side==1 else 4)
                if w>=43:
                    trim(a,l+w//4,top+h//3,w//2,h//2,0,5 if j==1 else 12,6,2)
                    box(a,l+w//3,top+h//3+3,w//3,3,0)
                    if j>1:
                        label(a,l+w//2,top+h//3+8,str(rand(100,899)),1,1,True)
                else:
                    box(a,l+8,top+7,11,5,5)
                    box(a,l+10,top+8,7,2,2)
    if empty:
        return a
    for _ in range(37):
        x,y=rand(194,280),rand(29,154)
        poly(a,[(x,y),(x+4,y-2),(x+5,y),(x+2,y+2)],8 if x%2 else 3)
    poly(a,[(235,211),(245,211),(286,270),(179,270)],0)
    oval(a,240,169,5,6,0)
    poly(a,[(231,176),(237,172),(244,172),(249,177),(252,194),(248,195),
            (246,186),(248,199),(245,199),(246,212),(241,212),(240,197),
            (238,212),(233,212),(234,199),(231,199),(233,184),(230,194),(227,194)],0)
    line(a,[(227,192),(231,176),(236,173)],7)
    line(a,[(232,198),(237,180),(236,198)],11)
    trim(a,246,192,14,10,0,2,6,0)
    return a

def pipe(a,x,top,h,width=15):
    trim(a,x,top,width,h,0,11,12,1)
    box(a,x+3,top,2,h,13)
    box(a,x+width-5,top,4,h,1)
    for y in range(top+19,top+h-5,59):
        trim(a,x-3,y,width+6,8,0,11,12,1)
        box(a,x+1,y+1,3,3,14)
        box(a,x+width-2,y+6,2,5,3)

def valve(a,x,y):
    for r,c in [(15,0),(14,20),(13,9),(12,20)]:
        oval(a,x,y,r,r,c,False)
    for i in range(4):
        t=i*math.pi/2+.6
        line(a,[(x,y),(x+round(13*math.cos(t)),y+round(13*math.sin(t)))],20,3)
    oval(a,x,y,5,5,2)
    oval(a,x-1,y-1,3,3,12)
    line(a,[(x-12,y-7),(x-7,y-12),(x-4,y-13)],25)

def basement():
    # A hanging bulb, its cone and a closed room beyond the freight lift.
    q=(X-216-Y*.1)
    a=bands(2.4-(q/130)**2-(Y-125)**2/22000,[0,1,11,12])
    for x in range(83,409,81):
        box(a,x,0,2,216,1)
        for y in range(23,208,59):
            for dx in (7,74):
                oval(a,x+dx,y,1,1,1)
    for y in (13,86,159,212):
        box(a,0,y,480,2,1)
    for _ in range(170):
        x=rand(84,390)
        y=rng.choice([0,14,87,159])
        box(a,x,y,rand(1,2),rand(1,19),1)
    for x in (47,68,372,394,432):
        pipe(a,x,-7,235)
    valve(a,75,123)
    for i in range(4):
        wire(a,5,rand(-44,-10),381,rand(-89,-8),rand(42,82),0,2)
    trim(a,104,36,68,36,0,11,12,1)
    for j in range(6):
        box(a,108,40+j*5,60,4,0)
        box(a,110,41+j*5,58,1,12)
    label(a,312,57,"B",1,7)
    label(a,317,111,"-02-",1)
    box(a,0,214,480,56,0)
    for x in range(-200,740,87):
        line(a,[(240+(x-240)//2,214),(x,269)],1)
    for y in (221,238,259):
        box(a,0,y,480,1,1)
    for x in (1,405):
        trim(a,x,99,71,143,0,1,11,0)
        for j in range(5):
            y=102+j*27
            trim(a,x+3,y,65,26,0,1,11,0)
            trim(a,x+22,y+4,28,10,0,12,3,2)
            trim(a,x+24,y+17,23,6,0,0,11,0)
    yy,xx=np.indices((270,480))
    z=((xx-225-.09*(yy-54))/(np.maximum(yy-45,0)+12))**2
    mask=(yy>52)&(yy<184)&(z<.52+.07*D)
    pix=np.array(a)
    for src,dst in [(11,5),(1,3),(12,6)]:
        pix[mask&(np.array(a)==P[src]).all(2)]=P[dst]
    a=Image.fromarray(pix)
    for _ in range(37):
        y=rand(68,164)
        box(a,225+rand(52-y,y-52)//2,y,1,1,8)
    box(a,222,0,4,46,0)
    trim(a,217,40,15,12,0,3,4,2)
    oval(a,224,56,7,9,27)
    oval(a,223,56,5,8,28)
    box(a,221,52,4,9,15)
    for x in (138,325):
        trim(a,x,192,18,61,0,2,3,0)
    trim(a,153,197,176,29,0,2,3,0)
    trim(a,122,192,237,13,0,3,6,2)
    poly(a,[(122,192),(151,166),(328,166),(358,192)],2)
    poly(a,[(126,191),(153,167),(326,167),(354,191)],4)
    oval(a,236,178,76,10,6)
    for y in (170,178,187):
        x=153-(y-167)
        box(a,x,y,480-2*x,1,3)
    for i in range(45):
        box(a,rand(155,310),rand(169,190),rand(2,14),1,5)
    return a

def pov():
    a=canvas()
    wood(a)
    # Receding plank joins and a stitched leather writing surface.
    for x in (38,103,368,428):
        line(a,[(x,70),(x+(x-240)//3,264)],2,2)
    for k,c in [(0,0),(2,3),(4,2),(7,16)]:
        poly(a,[(70+k,88+k),(387-k,88+k),(426-k,246-k),(27+k,246-k)],c)
    for x in range(75,382,6):
        box(a,x,93,3,1,5)
    for x in range(36,418,6):
        box(a,x,241,3,1,4)
    for j in range(98,240,6):
        for x in (75-(j-88)*43//158,382+(j-88)*39//158):
            box(a,x,j,1,3,4)
    for x,y,dx,dy in [(70,88,1,1),(387,88,-1,1),(27,246,1,-1),(426,246,-1,-1)]:
        for k,c in [(0,2),(1,4),(2,6)]:
            poly(a,[(x+dx*k,y+dy*k),(x+dx*(21-k),y+dy*k),
                    (x+dx*(k-dy*4),y+dy*(17-k))],c)
        oval(a,x+dx*6,y+dy*5,2,2,3)
        box(a,x+dx*6-1,y+dy*5-1,2,1,8)
    for _ in range(155):
        box(a,rand(80,375),rand(99,236),rand(1,3),1,rng.choice([17,1]))
    box(a,0,0,480,79,0)
    for j in range(6):
        for x in range(-24*(j%2),480,48):
            y=j*12
            trim(a,x,y,48,12,0,rng.choice([1,1,16]),11,0)
            for _ in range(4):
                box(a,x+rand(0,40),y+2,rand(1,4),rand(1,8),1)
    trim(a,-3,67,489,11,0,11,12,1)
    for x in (12,141,157,427,461):
        pipe(a,x,-7,83)
    valve(a,157,39)
    trim(a,35,-3,95,81,0,11,13,1)
    trim(a,41,3,83,67,0,1,0,12)
    box(a,47,5,71,60,0)
    for x in (47,114):
        box(a,x,5,4,59,11)
        box(a,x+1,5,1,59,12)
    for y in (7,11):
        box(a,51,y,63,4,11)
        box(a,51,y,63,1,12)
    for x in range(44,120,10):
        line(a,[(x,75),(x+5,70)],27,3)
    trim(a,29,76,108,8,0,12,13,1)
    trim(a,188,48,104,26,0,2,6,3)
    label(a,240,57,"SUBSUELO B",8,1,True)
    for x in (195,284):
        oval(a,x,60,2,2,4)
        box(a,x-1,59,2,1,28)
    for x in (311,366):
        trim(a,x,-4,55,78,0,1,11,0)
        for y in (0,24,48):
            trim(a,x+2,y,51,23,0,11,12,1)
            trim(a,x+11,y+2,33,13,2,8,6,3)
            label(a,x+16,y+5,("A-" if x==311 else "B-")+"0"+str(y//24+1),2)
            trim(a,x+15,y+16,25,6,0,0,4,1)
    return a

def build():
    paths=[s["sprite_path"].removeprefix("res://assets/sprites/")[:-4]
           for s in json.loads((ROOT/"data/prologue.json").read_text("utf8"))["scenes"]]
    assert len(paths)==5 and all(p.startswith("prologue/scene_0") and ".." not in p for p in paths)
    frames=[]
    for i,(draw,path) in enumerate(zip([crisis,rosy,offer,archive,basement,pov],paths+["desk/desk_pov_bg"])):
        rng.seed(2094+i)
        a=save(draw(),path)
        frames.append(a)
        with Image.open(OUT/(path+".png")) as test:
            assert test.size==(480,270) and test.mode=="RGBA"
            assert all(color in P for _,color in test.getcolors(32))
            print(path,len(test.getcolors()),test.getchannel("A").getextrema())
    save(sheet(frames,2),"preview/backgrounds",False)

if __name__=="__main__":
    build()
