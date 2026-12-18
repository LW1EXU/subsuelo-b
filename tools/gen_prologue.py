"""Subsuelo B / La última gota. Original 120-second pixel film. MIT."""
import sys
import wave
from gen_backgrounds import *
from gen_desk_art import FONT, lamp
from math import sin,pi
from functools import lru_cache

CINE=OUT/'prologue'/'film'
CINE.mkdir(exist_ok=True,parents=True)
STEM='SubsueloB-Prologo-v2'
# Subtitle breaks are deliberate. Each cue lasts six seconds.
SCRIPT=[
("MÓDULO 9B  /  2094","Mi madre, Marta, todavía recuerda el sabor","del agua del río. Yo crecí con el gusto","a cloro del agua que llega al barrio."),
("2042  /  CRISIS HÍDRICA","Las reservas de agua dulce empezaron","a agotarse en todo el mundo. En pocos años,","varias ciudades se quedaron sin agua potable."),
("2051  /  GUERRAS DE LAS CUENCAS","Los ejércitos luchaban por controlar los ríos.","En los barrios, cada familia hacía fila para","recibir su ración de agua."),
("2059  /  MORATORIA DEL SILICIO","Los centros de inteligencia artificial usaban","el agua de ciudades enteras para enfriarse.","Amara Okafor impulsó un freno a las obras."),
("21/10/2062  /  TRATADO DE DESCONEXIÓN TOTAL","En 2062, los gobiernos acordaron apagar","para siempre toda inteligencia artificial.","Volvimos al papel, la tinta y la firma a mano."),
("2064  /  FIN OFICIAL DE LA CRISIS","Cuando se declaró el fin de la crisis,","los consorcios del Norte ya controlaban las","reservas de agua y las plantas de filtrado."),
("01/01/2068  /  PACTO DE GINEBRA-SUR","El pacto abolió las fronteras y fundó la","Mancomunidad Humana. Los cinco anillos","representaban las cinco cuencas del mundo."),
("MANCOMUNIDAD HUMANA  /  DISTRIBUCIÓN DE AGUA","En las Zonas Claras había agua potable hasta","para regar los jardines. En los Módulos","Periféricos el agua reciclada se racionaba."),
("2079  /  MINISTERIO DE ARMONÍA","El Ministerio cerró los museos y los archivos","municipales. Sus colecciones pasaron a manos","de una sola institución, el Archivo Único."),
("14/11/2086  /  REBELIÓN DE LOS FILTROS","Héctor Castro abrió la válvula B2 para llevar","agua a las clínicas. La prensa oficial lo","acusó de sabotaje. Murió bajo custodia."),
("2094  /  MÓDULO 9B","Mi hijo Tomás tiene nueve años. El humo de las","fábricas le provocó bronquitis crónica. Cada","inhalador cuesta diez créditos."),
("MÓDULO 9B  /  CUENTAS DE LA SEMANA","Me lastimé la espalda reparando caños y me","despidieron. Con lo que gana Elena cosiendo","uniformes apenas llegamos a fin de mes."),
("ARCHIVO ÚNICO  /  OFICINA DE PERSONAL","Faltaban cinco minutos para el cierre cuando","Rinaldi, mi compañero del turno de noche,","me alcanzó la solicitud de empleo."),
("ARCHIVO ÚNICO  /  CONTRATACIÓN","Me dieron el puesto. Elena hizo la cuenta.","Los cuarenta créditos semanales alcanzan","para el alquiler, la comida y la calefacción."),
("PRIMER TURNO  /  SUBSUELO B","Rinaldi me prestó su guardapolvo gris.","Bajé por la escalera hasta la sala donde","se decide qué va a conservar el Archivo."),
("SALA DE DESCARTE  /  MESA DE CLASIFICACIÓN","Las cajas traen cartas, fotos y expedientes.","Mi trabajo es comparar las fechas, las firmas","y los sellos con el manual del Archivo."),
("MANUAL DE VERIFICACIÓN  /  DICTAMEN","Si el documento es auténtico, tengo que","sellarlo para exhibición. Si es falso,","debo enviarlo al horno."),
("MANUAL DE VERIFICACIÓN  /  RESERVA SECRETA","Si faltan pruebas, puedo guardar el original","en la Reserva Secreta y volver a examinarlo","cuando aparezca otro documento."),
("SUBSUELO B  /  CORRESPONDENCIA PRIVADA","Hay quienes pagan por hacer desaparecer","documentos auténticos. Del sueldo de esta","semana no sobra nada para el inhalador."),
("ARCHIVO ÚNICO  /  MH-69-0108","La primera carta está fechada el 22 de mayo","de 2069. Rosaura Méndez pide que protejamos","las cajas 14 a 19 de la Cuenca Austral.")
]
# Use the same hand-cut alphabet as the desk plates.
FONT.update({ch:bytes.fromhex(s) for ch,s in {
',':'00000000060604',':':'00060000060000','?':'0e110102040004',
'¿':'0400040810110e','«':'0000050a140a05','»':'0000140a050a14'}.items()})
def text(a,x,y,s,c=8,k=1,center=True):
    s=s.upper()
    if center:
        x-=(len(s)*6-1)*k//2
    for ch in s:
        if ch in 'ÁÉÍÓÚ':
            line(a,[(x+2*k,y-1),(x+3*k,y-2)],c,k)
            ch='AEIOU'['ÁÉÍÓÚ'.index(ch)]
        if ch=='Ñ':
            line(a,[(x,y-1),(x+k,y-2),(x+3*k,y-1),(x+4*k,y-2)],c)
            ch='N'
        assert ch==' ' or ch in FONT,ch
        label(a,x,y,ch,c,k)
        x+=6*k

@lru_cache(None)
def load(name):
    return Image.open(OUT/(name+'.png')).convert("RGBA")
def put(a,name,x,y):
    a.alpha_composite(load(name),(x,y))

def wipe(a,strength):
    if strength>0:
        a.paste(P[0],(0,0,480,270),Image.fromarray(D+.5<strength))
    return a

# Proportional cut of the desk alphabet, with descenders and accents.
LOWER=dict(zip("abcdefghijklmnopqrstuvwxyz", map(bytes.fromhex, """
00000e010f110f 10101e1111111e 00000f1010100f 01010f1111110f 00000e111f100e
0304081e080808 00000f11110f010e 10101e11111111 04000404040404 020002020202020c
10101214181412 08080808080804 00001a15151515 00001e11111111 00000e1111110e
00001e11111e1010 00000f11110f0101 00001619101010 00000f100e011e 08081e08080806
0000111111110f 00001111110a04 0000111115150a 0000110a040a11 00001111110f010e
00001f0204081f""".split())))

@lru_cache(None)
def subtitle(s):
    a=canvas(650,20)
    x=0
    for ch in s:
        if ch==" ":
            x+=5
            continue
        key=ch.translate(str.maketrans("áéíóúñÚ","aeiounU"))
        rows=LOWER.get(key,FONT.get(key))
        assert rows,ch
        bits=[(i,j) for j,row in enumerate(rows) for i in range(5) if row & (16>>i)]
        left=min(i for i,j in bits)
        width=(max(i for i,j in bits)-left+1)*2
        for i,j in bits:
            if ch!="í" or j:
                box(a,x+(i-left)*2,2+2*j,2,2,8)
        if ch in "áéíóú":
            box(a,x+width//2-1,3,2,2,8)
            box(a,x+width//2+1,1,2,2,8)
        if ch=="Ú":
            box(a,x+5,0,3,1,8)
        if ch=="ñ":
            line(a,[(x,4),(x+3,2),(x+6,4),(x+9,2)],8,2)
        x+=width+2
    return a.crop((0,0,x-2,20))

def caption(a,i,f):
    era,*lines=SCRIPT[i]
    w=len(era)*6+20
    box(a,0,0,w,19,0)
    box(a,0,0,3,19,27)
    text(a,10,7,era,27,1,False)
    box(a,0,205,480,65,0)
    box(a,0,205,480,1,11)
    for j,s in enumerate(lines):
        glyphs=subtitle(s)
        assert glyphs.width<=462,(i,s,glyphs.width)
        a.alpha_composite(glyphs,((480-glyphs.width)//2,209+j*20))
    if i in (0,1,6,8,10,14,15,19) and f<4:
        wipe(a,1-f/4)
    if i in (0,5,7,9,13,14,18,19) and f>54:
        wipe(a,(f-54)/5)
    return a

def water(a,t):
    # Kitchen tap against tile. The last drop refracts the rim of the glass.
    for x in range(-18,480,54):
        for y in range(-15,220,54):
            trim(a,x,y,54,54,0,16 if 105<x<325 else 1,11,1)
    for x,y,w,h in [(0,35,234,26),(214,35,29,46),(210,69,37,15)]:
        trim(a,x,y,w,h,0,11,13,1)
        box(a,x+4,y+3,w-10,3,12)
    box(a,0,40,226,3,14)
    pipe(a,74,-2,68,24)
    valve(a,87,49)
    box(a,0,197,480,22,2)
    oval(a,249,202,84,9,0)
    poly(a,[(180,124),(280,124),(270,205),(190,205)],1)
    for dx,c in [(0,12),(2,14),(6,11),(9,13)]:
        line(a,[(180+dx,124),(190+dx,203),(269-dx,203),(280-dx,124)],c,2)
    oval(a,230,124,50,7,14,False)
    oval(a,230,124,47,5,12,False)
    box(a,192,190,76,10,29)
    oval(a,230,190,36,4,30)
    oval(a,230,190,31,2,31,False)
    f=t%30
    if f<22:
        y=85+max(0,f-13)**2*8//5
        oval(a,228,y,min(4,1+f//4),min(6,1+f//3),30)
        box(a,227,y-1,2,2,31)
    else:
        oval(a,228,189,(f-21)*4,2,14,False)
        for d in (-1,1):
            box(a,228+d*(f-21)*2,189-round(10*sin((f-21)*pi/8)),2,2,31)
    return a

def paper(a,f,head,rows,stamp):
    off=round(222*max(0,1-f/8)**2)
    x=103
    y=28+off
    trim(a,x+6,y+6,272,184,0,2,0,0)
    trim(a,x,y,272,184,2,8,7,5)
    for yy in range(y+10,y+181,17):
        oval(a,x+9,yy,2,2,3)
    box(a,x+16,y+3,1,178,6)
    text(a,242,y+13,head,2,2)
    box(a,x+23,y+34,238,2,3)
    for j,s in enumerate(rows):
        text(a,x+26,y+46+j*18,s,2,1,False)
    for i in range(4):
        box(a,x+26,y+108+5*i,208-i%2*54,2,5)
    if f>=29:
        trim(a,165,y+133,154,39,20,8,20,20)
        text(a,242,y+145,stamp,20,2)
    if 23<=f<=34:
        sy=y+143-round((f-29)**2*12)
        trim(a,161,sy-36,161,55,2,3,5,0)
        trim(a,164,sy+10,155,11,0,20,21,2)
        trim(a,219,sy-89,44,55,2,4,6,3)
        oval(a,240,sy-89,37,24,2)
        oval(a,237,sy-92,33,20,4)
        oval(a,226,sy-100,15,6,6)
    return a

def servers(f):
    a=canvas(c=0)
    for i in range(5):
        x=i*99-4
        trim(a,x,0,94,225,0,11,12,1)
        for j in range(9):
            y=24+j*22
            trim(a,x+4,y,86,20,0,1,12,0)
            for n in range(11):
                box(a,x+9+n*4,y+5,2,9,0)
            for n in range(3):
                box(a,x+60+n*8,y+6,4,4,0 if f>60+i*8+j else [18,19,27,17][(n*j+i+f//3)%4])
    for x in (78,385):
        pipe(a,x,-30,260,22)
        valve(a,x+10,166)
    trim(a,176,79,129,55,0,2,4,0)
    text(a,240,89,'IA / 04',8,2)
    text(a,240,113,'ACTIVA' if f<76 else 'DESCONECTADA',19 if f<76 else 21)
    return a

def district(f,lit):
    a=bands((Y-22)/44,[11,12,5,6,8])
    oval(a,232,85,51,51,8)
    skyline(a,173,71,12,11,27)
    for x in (98,240,385):
        oval(a,x,145,69,66,29)
        oval(a,x-1,143,66,63,30)
        oval(a,x,145,45,64,31,False)
        oval(a,x,145,22,64,31,False)
        line(a,[(x-55,113),(x-40,97),(x-25,91)],15,3)
        trim(a,x-73,141,146,44,0,11,14,1)
        for j in range(x-65,x+70,8):
            box(a,j,149,4,18,27)
    box(a,0,179,480,50,1)
    for i in range(3):
        cloud(a,(i*190+f)%580-60,166+i*12,118,12)
    for x in range(-4,500,32):
        box(a,x,120,4,108,0)
        for dy in (0,20,40,60,80):
            line(a,[(x,120+dy),(x+32,140+dy)],1)
            line(a,[(x,140+dy),(x+32,120+dy)],1)
    if lit:
        trim(a,172,130,137,58,0,2,6,3)
        text(a,240,141,'ACCESO',8,2)
        text(a,240,165,'PRIVADO',27,2)
    return a

def street(a,f):
    for j in range(94):
        x=(73*j-f*2)%480
        y=(j*47+f*7)%218
        line(a,[(x,y),(x-2,y+6)],12)
    return a

def home(f):
    a=canvas(c=1)
    trim(a,103,16,277,146,0,11,12,0)
    view=street(layer("city").copy(),f).crop((114,0,368,122))
    a.paste(view,(114,26))
    for x in (175,240,301):
        box(a,x,26,6,123,0)
    box(a,112,80,261,5,0)
    box(a,0,145,480,80,2)
    for x in (0,395):
        for j in range(6):
            box(a,x+j*14,0,14,156+j%3*9,3 if j%2 else 2)
    trim(a,30,124,131,35,0,3,5,2)
    trim(a,25,155,421,63,0,3,5,2)
    # Empty inhaler on the sill and a dwindling stack of credits.
    trim(a,127,104,25,33,0,13,14,12)
    trim(a,122,124,36,65,0,29,30,1)
    trim(a,143,166,46,23,0,29,30,1)
    trim(a,178,165,12,25,0,13,14,11)
    text(a,140,133,'00',8)
    for i in range(6):
        x=292+((i*43)%101)
        y=186-(i%3)*6

        oval(a,x,y,15,6,2)
        oval(a,x,y-3,14,5,27)
        oval(a,x,y-3,10,3,4,False)
    return a

PLATES=[s['sprite_path'].removeprefix('res://assets/sprites/')[:-4]
        for s in json.loads((ROOT/'data/prologue.json').read_text('utf8'))['scenes']]
@lru_cache(None)
def layer(name):
    rng.seed(2094)
    if name=="dam":
        return crisis(basin_only=True)
    if name=="stacks":
        return archive(empty=True)
    return offer(name)

def ease(t):
    t=max(0,min(1,t))
    return t*t*(3-2*t)

def drought(f):
    a=layer("dam").copy()
    # The basin retreats behind the near bank. No truck or queue in this layer.
    level=ease(f/54)
    for y in range(123,205):
        dy=y-123
        if dy<round(29*level) or dy>round(82-53*level):
            continue
        half=round((118+dy*1.5)*(1-level**2)+4*sin(y*.6))
        if half<3:
            continue
        x=171-half+round(6*sin(y*.24))
        box(a,x,y,half*2,1,30 if dy<29*level+3 else 29)
        for k in range(5):
            u=(k*61+y*97+f//2)%(half*2)
            box(a,x+u,y,min(2+y%11,2*half-u),1,12 if k else 30)
        if y%3 and half>88:
            box(a,85+round(8*sin(y+f*.2)),y,8+y%27,1,27 if y%4 else 8)
    # Depth gauge and rusted rails in silhouette.
    trim(a,369,72,21,140,2,4,6,3)
    for y in range(78,201,6):
        box(a,371,y,12 if y%18==0 else 6,2,7)
    wire(a,383,98,488,135,25,2,3)
    for j in range(6):
        x=222+j*17+f
        y=36+j%3*6+round(3*sin(f*.12+j))
        d=round(3*sin(f*.55+j))
        line(a,[(x-4,y+d),(x,y+1),(x+4,y+d)],3)
    return a

def queue(f):
    a=layer("dam").copy()
    for x in range(285,486,27):
        box(a,x,106,3,61,2)
        for y in range(112,158,9):
            line(a,[(x,y),(x+27,y+8)],3)
            line(a,[(x,y+8),(x+27,y)],3)
    for x in (354,421):
        trim(a,x,71,11,103,0,2,5,0)
    for y in (107,135):
        line(a,[(358,y),(428,y+31)],2,4)
        line(a,[(358,y+31),(428,y)],2,4)
    trim(a,344,53,99,45,0,3,6,2)
    trim(a,340,49,107,7,2,4,6,2)
    for x in range(349,439,18):
        trim(a,x,59,17,18,2,1,5,0)
    oval(a,392,65,4,5,0)
    box(a,386,70,13,6,0)
    box(a,389,46,2,4,2)
    box(a,389,26,1,21,2)
    wire(a,391,34,482,6,18,2)
    trim(a,325,124,135,37,2,6,8,3)
    text(a,392,133,"PUESTO 03",2,2)
    ration_line(a)
    # A controlled trickle between nozzle and can only.
    trim(a,109,186,13,11,2,6,8,4)
    box(a,112,185,6,2,2)
    box(a,111,181,8,2,11)
    if f<44:
        box(a,114,183,2,3,30)
        box(a,114,183+f%3,1,1,31)
    line(a,[(126,170),(123,177),(119,184)],1,3)
    for j in range(45):
        x=(j*73+f*2)%480
        y=22+(j*59)%101
        if x<274:
            box(a,x,y,1+j%4,1,6)
    # A ration tally on the truck.
    for j in range(8):
        box(a,25+j*6,170,4,3,27 if j>=f//8 else 1)
    return a

def square(f):
    a=load(PLATES[1]).copy()
    for y,w in [(165,71),(131,45),(102,24)]:
        for x in range(240-w+3,240+w,5):
            box(a,x,y+4+(x+f*2)%11,1,3,15)
    for j in range(5):
        t=(f+j*6)*.19
        x=240+(j-2)*29+round(22*sin(t))
        y=58+(j%2)*22+round(22*math.cos(t))
        line(a,[(x-3,y),(x+3,y)],15)
        line(a,[(x,y-3),(x,y+3)],15)
    return a

def stacks(f):
    a=layer("stacks").copy()
    # Reframe the floor so boots and shadow stay above the captions.
    a=a.crop((0,26,480,270))
    b=canvas(c=0)
    b.paste(a)
    a=b
    for j in range(19):
        x=193+(j*43+f//2)%90
        y=(j*73+f)%146
        d=round(2*sin(.2*f+j))
        poly(a,[(x,y),(x+5,y+d),(x+4,y+d+2),(x-1,y+2)],8 if j%3 else 3)
    phase=f*pi/6
    x=240+round(sin(phase))
    y=199-f//4
    h=y-40+round(abs(sin(phase)))
    poly(a,[(x-6,y),(x+6,y),(279,238),(202,238)],0)
    for side in (-1,1):
        step=round(side*4*sin(phase))
        foot=x+side*4
        line(a,[(foot,h+23),(foot+step//2,y-7),(foot,y-max(0,step))],0,5)
        box(a,foot-3,y-max(0,step),6,2,0)
        line(a,[(x+side*7,h+5),(x+side*11,h+20+step//2)],0,4)
    oval(a,x,h-3,5,6,0)
    poly(a,[(x-9,h+4),(x-4,h),(x+5,h),(x+9,h+4),(x+8,h+26),(x-8,h+26)],0)
    line(a,[(x-11,h+15),(x-8,h+4),(x-4,h)],7)
    line(a,[(x-7,h+24),(x-3,h+8),(x-4,h+24)],11)
    trim(a,x+6,h+19+round(2*sin(phase)),14,10,0,2,6,0)
    return a

def filters(f):
    a=canvas(c=1)
    for x in (11,65,102,319,377,424):
        pipe(a,x,-42,266,36)
    for y in (69,136):
        trim(a,0,y,480,37,0,11,13,1)
        box(a,0,y+5,480,2,12)
    trim(a,323,78,87,18,0,1,12,0)
    n=round(81*ease((f-8)/18))
    box(a,326,81,n,12,30)
    for j in range(0,n,9):
        box(a,326+j,81,1,12,1)
    for r,c in [(64,0),(61,20),(55,9),(52,1)]:
        oval(a,216,107,r,r,c)
    for j in range(6):
        t=pi*j/3+ease(f/25)*2.6
        dx,dy=round(54*sin(t)),round(54*math.cos(t))
        line(a,[(216,107),(216+dx,107+dy)],20,9)
        line(a,[(215,106),(215+dx,106+dy)],9,2)
    oval(a,216,107,15,15,0)
    oval(a,215,106,11,11,12)
    trim(a,331,38,71,26,0,1,12,0)
    text(a,367,44,"B2",8,2)
    for j,(name,title) in enumerate([("LA GACETA DE LAS ZONAS CLARAS","SABOTAJE"),("EL PULSO DE LOS MÓDULOS","AGUA PARA LOS NIÑOS")]):
        x=4+j*237
        y=round(112+100*(1-ease((f-24-j*10)/7)))
        trim(a,x,y,235,100,2,8 if not j else 7,6,4)
        text(a,x+117,y+8,name,2)
        box(a,x+6,y+20,223,2,3)
        text(a,x+117,y+30,title,20 if not j else 1,2)
        for col in range(3):
            for k in range(9):
                box(a,x+8+col*74,y+53+k*5,67-(k*17+col*23)%13,2,5)
    return a

def exchange(f):
    a=street(layer("city").copy(),f)
    for j in range(11):
        x=202+(j*47)%131
        y=162+(j*23)%41
        oval(a,x,y,1+(f+j*3)%9,1,12,False)
    a.alpha_composite(layer("letter"),(round(-295*(1-ease((f-3)/24))),-36))
    a.alpha_composite(layer("hand"),(0,round(150*(1-ease((f-21)/18)))-36))
    return a

def budget(f):
    a=home(f)
    y=round(26+189*(1-ease(f/9)))
    trim(a,190,y,227,188,2,8,7,4)
    for j in range(10):
        oval(a,199,y+9+18*j,3,3,2)
        box(a,190,y+8+18*j,10,2,12)
    text(a,306,y+10,"CUENTA SEMANAL",2,2)
    for j,(s,v) in enumerate([("SUELDO","40"),("ALQUILER","-20"),("COMIDA","-12"),("CALEFACCIÓN","-8"),("SALDO","0")]):
        yy=y+37+j*26
        box(a,213,yy+17,193,1,6)
        text(a,215,yy,s,2,2,False)
        if f>=11+j*7:
            text(a,384,yy,v,20 if j==4 else 29,2)
    return a

def desk(i,f):
    a=load("desk/desk_pov_bg").copy()
    a.alpha_composite(lamp((f//5)%4),(168,0))
    put(a,"props/notebook_open",45,84)
    for j,s in enumerate(["MANUAL","2062","FIN DE IA","2068","PACTO MH"]):
        text(a,82,95+j*18,s,2)
    rings(a,151,121,29,5)
    text(a,151,145,"RESERVA",2)
    # Separate practice sheets, one decision per sheet.
    idx=(f>=30) if i==16 else 2
    t=f%30 if i==16 else f
    y=45+round(165*(1-ease(t/6))) if i!=18 else 45
    if i==16:
        y+=round(166*ease((t-24)/5))
    put(a,"props/document_open",225,y)
    text(a,286,y+13,["MUESTRA 1","MUESTRA 2","MUESTRA 3"][idx],2)
    for j in range(10):
        box(a,241,y+33+j*5,91-j*13%36,2,5)
    rings(a,286,y+94,29,4)
    actions=("exhibit","destroy","reserve")
    for j,action in enumerate(actions):
        active=idx==j and i!=18
        u=ease(1-abs(t-16)/8) if active else 0
        if (active and t>=16) or (i==18 and j==2):
            put(a,"props/ink_"+action,254,y+116)
        if not u:
            put(a,"props/stamp_"+action,399,58+j*49)
    if i==18:
        put(a,"props/bribe",round(480-195*ease((f-5)/25)),121)
    else:
        u=ease(1-abs(t-16)/8)
        if u:
            x=round(399-129*u)
            sy=round((58+idx*49)*(1-u)+144*u-34*sin(pi*u))
            put(a,"props/stamp_"+actions[idx]+("_pressed" if t==16 else ""),x,sy)
    return a

def render(i,f):
    rng.seed(2094)
    if i==0:
        a=water(canvas(c=0),f)
        a.paste(a.crop((0,10,480,220)))
    elif i==1:
        a=drought(f)
    elif i==2:
        a=queue(f)
    elif i in (3,4):
        a=servers(f+60*(i-3))
        if i==4 and f>18:
            paper(a,f-19,"TRATADO DE 2062",["21 DE OCTUBRE","DESCONEXIÓN TOTAL","DESMANTELAR LOS CENTROS DE IA"],"APROBADO")
    elif i==5:
        a=district(f,f>=18)
    elif i in (6,7):
        a=square(f)
        if i==6:
            for x in range(0,240-round(240*ease(f/15)),8):
                for left in (x,472-x):
                    box(a,left,0,8,220,20)
                    box(a,left,0,3,220,2)
        else:
            x=480-round(480*ease((f-9)/38))
            city=street(layer("city").copy(),f)
            a.paste(city.crop((x,0,480,205)),(x,0))
            box(a,x-1,0,2,205,0)
    elif i==8:
        a=stacks(f)
    elif i==9:
        a=filters(f)
    elif i in (10,11):
        a=home(f+60*(i-10))
        if i==11:
            # Elena's sewing table.
            oval(a,324,190,110,9,2)
            for j in range(3):
                trim(a,225+j*6,174-j*14,191,18,0,11,13,1)
            for x in range(242,400,6):
                box(a,x,153,3,1,14)
            trim(a,275,98,41,47,2,4,6,3)
            for j in range(16):
                box(a,270,105+2*j,51,2,20 if j%4 else 9)
            line(a,[(313,136),(332,157),(358,177),(390,181),(420,173)],21)
            line(a,[(394,172),(438,157)],14,2)
    elif i==12:
        a=exchange(f)
    elif i==13:
        a=budget(f)
    elif i==14:
        n=min(47,f*48//60)
        x,y=n%6*480,n//6*270
        a=load("transitions/descent").crop((x,y,x+480,y+270))
    elif i==15:
        a=load(PLATES[4]).copy()
        if f in (0,1,4,5,8):
            wipe(a,.82)
        for j in range(30):
            box(a,182+(j*19+f//3)%91,85+(j*73+f//2)%80,1,1,8)
        x=round(199+290*(1-ease((f-20)/19)))
        y=147
        oval(a,x+43,y+44,50,5,2)
        trim(a,x,y,80,43,2,4,6,3)
        trim(a,x-3,y-2,86,12,2,5,8,3)
        trim(a,x+17,y+15,46,21,2,8,6,4)
        text(a,x+40,y+22,"AU-01",2)
    elif i in (16,17,18):
        a=desk(i,f)
    else:
        a=stacks(f)
        if f>=17:
            trim(a,121,41,238,59,0,1,6,2)
            text(a,240,53,"SUBSUELO B",8,3)
            text(a,240,83,"ARCHIVO ÚNICO   /   2094",27)
    return caption(a,i,f)

def soundtrack():
    sr=24000
    audio=np.zeros(120*sr)
    noise=np.random.default_rng(2068)
    def note(start,dur,hz,gain,attack=.03,decay=2,kind='tone'):
        lo=round(start*sr)
        n=min(round(dur*sr),len(audio)-lo)
        t=np.arange(n)/sr
        if kind=='tone':
            sig=np.sin(2*pi*hz*t)+.22*np.sin(2*pi*hz*2.003*t)+.09*np.sin(2*pi*hz*3*t)
        elif kind=='thump':
            sig=np.sin(2*pi*(hz*t+2*(1-np.exp(-34*t))))+.3*noise.normal(size=n)
        elif kind=='drop':
            sig=np.sin(2*pi*(hz*t+1024*t*t))
        else:
            sig=noise.normal(size=n)
        env=np.minimum(t/attack,1)*np.minimum((dur-t)*8,1)*np.exp(-decay*t/dur)
        audio[lo:lo+n]+=gain*sig*env
    # Original minor motif, reharmonized for the public newsreel.
    chords=[(38,45,53,64),(34,41,50,60),(31,38,46,57),(33,40,48,58)]
    for i in range(20):
        start=i*6
        chord=chords[i%4]
        if i in (6,7):
            chord=(41,48,57,60) if i==6 else (36,43,52,55)
        for j,m in enumerate(chord):
            note(start+.11*j,5.9,440*2**((m-69)/12),.068,.7,.8)
        for j in range(8 if i in (6,7) else 0 if i in (0,4,10,11,14,18,19) else 4):
            m=chord[[2,3,1,2][j%4]]+12
            note(start+j*(.7 if i in (6,7) else 1.4),2.3,440*2**((m-69)/12),.075,.012,4)
    # Let the opening water and final chord breathe. Echo the motif in the home.
    for when,midi in [(3.2,69),(4.1,65),(5.3,64),(60.4,69),(61.3,65),(62.5,64),
                      (64,62),(69,60),(70.4,57),(114.1,69),(115,65),(116.2,64),(117.5,62)]:
        hz=440*2**((midi-69)/12)
        note(when,2.5,hz,.108,.013,3)
        note(when+.22,1.9,hz*.999,.032,.07,3)
    for t in (2.2,5.2):
        note(t,.24,720,.14,.003,5,'drop')
    for t in (16.4,26.1,28.8,31.8,55.9,93.9,97.6,100.6,103.6,115.7):
        note(t,.43,53,.41,.002,7,'thump')
    for t in range(10):
        note(84+t*.5,.34,65,.24,.006,5,'thump')
    for t in (26,56.4,57.4,73.6,78,96,99,102,109):
        note(t,.61,0,.05,.11,3,'paper')
    note(18,8,60,.045,.25,0)
    note(18,8,0,.017,.25,0,'steam')
    note(54.6,3,0,.019,1,1,'steam')
    note(60,18,0,.015,.4,.1,'rain')
    for t in (79.1,79.8,80.5,81.2,81.9):
        note(t,.08,155,.1,.002,6,'thump')
    for t in (54.3,54.9,55.5,56.1):
        note(t,.19,134,.12,.008,4,'thump')
    # Short room reflections on the acoustic and mechanical transients.
    for delay,gain in [(.073,.13),(.137,.08),(.211,.04)]:
        n=round(sr*delay)
        audio[n:]+=audio[:-n]*gain
    audio[-sr*2:]*=np.linspace(1,0,sr*2)
    return (np.tanh(audio*1.6)*30000).astype('<i2')

def export():
    pcm=soundtrack()
    with wave.open(str(CINE/'prologue.wav'),'wb') as w:
        w.setparams((1,2,24000,0,'NONE','not compressed'))
        w.writeframes(pcm.tobytes())
    timeline=[]
    for i,script in enumerate(SCRIPT):
        frames=[render(i,f) for f in range(60)]
        name=f'shot_{i+1:02}.png'
        plate=sheet(frames,6)
        colors=plate.getcolors(32)
        assert colors and all(c in P for _,c in colors)
        plate.save(CINE/name,compress_level=3)
        timeline.append(dict(start=i*6,file=name,dateline=script[0],lines=script[1:]))
        print(name,flush=True)
    (CINE/'timeline.json').write_text(json.dumps(dict(fps=10,frame_size=[480,270],
        columns=6,rows=10,seconds=120,audio='prologue.wav',shots=timeline),
        indent=2,ensure_ascii=False),encoding='utf8')
    if sys.platform=='win32':
        encode(pcm)

def encode(pcm):
    from win_mp4 import Writer
    # Exact 2x replication. NV12 chroma samples align with individual logical pixels.
    yuv=np.zeros((256,3),np.uint8)
    rgb=np.array(P,dtype=float)[:,:3]
    yuv[:len(P)]=np.rint(rgb @ np.array([[.257,-.148,.439],[.504,-.291,-.368],
                                       [.098,.439,-.071]])+[16,128,128]).clip(0,255)
    pal=Image.new('P',(1,1))
    pal.putpalette(rgb.astype(np.uint8).tobytes())
    pcm=np.repeat(pcm,4)
    w=Writer(PRE/(STEM+'.mp4'),960,540)
    try:
        for i in range(20):
            with Image.open(CINE/f'shot_{i+1:02}.png') as atlas:
                paletted=atlas.convert('RGB').quantize(palette=pal,dither=Image.Dither.NONE)
                assert paletted.convert('RGB').tobytes()==atlas.convert('RGB').tobytes()
                grid=np.asarray(paletted)
                for f in range(60):
                    n=60*i+f
                    x,y=f%6*480,f//6*270
                    pixels=yuv[grid[y:y+270,x:x+480]]
                    luma=pixels[:,:,0].repeat(2,0).repeat(2,1)
                    w.write(w.v,n,luma.tobytes()+pixels[:,:,1:].tobytes())
                    w.write(w.a,n,pcm[9600*n:9600*(n+1)].tobytes())
    finally:
        w.close()

if __name__=='__main__':
    export()
