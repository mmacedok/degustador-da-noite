from PIL import Image, ImageDraw, ImageFont, ImageFilter
from pathlib import Path
import random, json, math, hashlib

ROOT=Path(__file__).resolve().parents[1]
GAME=ROOT.parents[2]
P=['#080d18','#14213a','#20375d','#2c4675','#365ce0','#5378ed','#819bb2','#b9d9f4','#e2e8dc','#192b43','#496686','#648aff','#234558','#174b46','#397458','#57936f','#77c3d3','#d2b579','#76543d','#a87e59','#3b2b59','#514079','#73549b','#373d4d','#515e72','#6c7c91','#414c67','#283245','#617188','#3e8e41','#ff6d00','#c04753']
INK=P[0]; A={}; prompts={}; meta=[]
pal=Image.new('P',(1,1)); pal.putpalette([v for c in P for v in tuple(bytes.fromhex(c[1:]))]+[0]*(768-len(P)*3))
def img(w,h):return Image.new('RGBA',(w,h))
def quant(a):
    alpha=a.getchannel('A').point(lambda p:255 if p>=128 else 0)
    q=a.convert('RGB').quantize(palette=pal,dither=Image.Dither.NONE).convert('RGBA');q.putalpha(alpha);return q
def save(name,a,prompt,kind='objetos'):
    a=quant(a); p=ROOT/kind/(name+'.png');p.parent.mkdir(exist_ok=True,parents=True);a.save(p);A[name]=a
    prompts[name]=prompt
    meta.append(dict(id=name,arquivo=str(p.relative_to(ROOT)).replace('\\','/'),largura=a.width,altura=a.height,cores=len(a.getcolors(999999)),prompt=prompt,veredito='APTO PARA APROVACAO',motivo='Grade nativa; camera superior; paleta fixa e alpha binario. Aceitacao artistica pendente.'))
    return a
def rect(d,b,c,o=INK):d.rectangle(b,fill=c,outline=o)
def emblem(d,x,y):
    d.rounded_rectangle((x,y,x+15,y+8),radius=3,fill=P[4]);d.polygon([(x+3,y+7),(x+3,y+11),(x+7,y+7)],fill=P[4])
    d.line((x+4,y+4,x+6,y+5,x+7,y+4),fill=P[7]);d.line((x+10,y+4,x+11,y+5,x+13,y+4),fill=P[7])
def minimap(d,x,y,w=18,h=8):
    d.rectangle((x,y,x+w-1,y+h-1),fill=P[13])
    for k in range(16):
        xx=x+(k*7)%w; yy=y+(k*3)%h;d.point((xx,yy),fill=P[14])
    d.line((x,y+h-2,x+w-2,y+1),fill=P[17]);d.line((x,y+1,x+w-2,y+1,x+w-2,y+h-2),fill=P[15]);d.line((x,y+1,x,y+h-2,x+w-2,y+h-2),fill=P[15])
    d.line((x+w//2-2,y,x+w//2,y+3,x+w//2+3,y+h-1),fill=P[16])
    d.point((x+1,y+h-2),fill=P[7]);d.point((x+w-2,y+1),fill=P[31]);d.rectangle((x+w-5,y+h-3,x+w-2,y+h-1),fill=P[2])

# All texture coordinates wrap modulo 64: no antialiased sampling or imported patterns.
floors=[('carpete-azul',3),('vinil-escritorio',10),('carpete-roxo',21),('grade-servidores',9),('azulejo-copa',6),('laje-cobertura',25),('asfalto',27),('calcada',28)]
for num,(name,col) in enumerate(floors):
    a=Image.new('RGBA',(64,64),P[col]);d=ImageDraw.Draw(a);rng=random.Random(340+num)
    if 'carpete' in name:
        cs=[2,3,10,26] if col==3 else [20,21,22,26]
        for y in range(64):
            for x in range(64):
                c=cs[(int(rng.random()*12)+(x//16+y//16)%2)%len(cs)]
                if rng.random()<.61:d.point((x,y),fill=P[c])
        for y in range(0,64,16):d.line((0,y,63,y),fill=P[2 if col==3 else 20])
        for x in range(0,64,16):d.line((x,0,x,63),fill=P[2 if col==3 else 20])
        # Woven diagonal blue stitch confined to individual carpet squares.
        for y in range(0,64,16):
            for x in range(0,64,16):
                d.line((x+3,y+11,x+11,y+3),fill=P[3 if col==3 else 21]);d.point((x+12,y+12),fill=P[10 if col==3 else 22])
    elif name=='vinil-escritorio':
        for y in range(0,64,8):
            for x in range(-16,64,32):
                xx=x+(16 if (y//8)%2 else 0);d.rectangle((xx,y,xx+31,y+7),fill=P[10 if (y//8)%3 else 24],outline=P[9]);d.line((xx+1,y+1,xx+30,y+1),fill=P[6])
        for k in range(450):
            x=rng.randrange(64);y=rng.randrange(64)
            if y%8 not in (0,1,7):d.line((x,y,min(x+rng.randrange(1,5),63),y),fill=P[10 if k%2 else 24])
    elif name=='grade-servidores':
        for y in range(64):
            for x in range(64):
                c=P[1] if x%4 in [1,2] and y%4 in [1,2] else P[10 if (x+y)%4==0 else 9];d.point((x,y),fill=c)
        for y in (0,32):d.line((0,y,63,y),fill=P[6])
        for x in (0,32):d.line((x,0,x,63),fill=P[6])
        for x in (2,30,34,62):
            for y in (2,30,34,62):d.point((x,y),fill=P[7])
    elif name=='azulejo-copa':
        for y in range(0,64,16):
            for x in range(0,64,16):
                d.rectangle((x,y,x+15,y+15),fill=P[6 if (x+y)%32 else 10],outline=P[9]);d.line((x+1,y+1,x+14,y+1),fill=P[7]);d.line((x+1,y+1,x+1,y+14),fill=P[7]);d.point((x+12,y+12),fill=P[24])
        for k in range(100):
            x=rng.randrange(64);y=rng.randrange(64)
            if x%16 not in [0,1] and y%16 not in [0,1]:d.point((x,y),fill=P[6])
    else:
        cs=[23,24,25,28] if name=='laje-cobertura' else ([23,26,27] if name=='asfalto' else [24,25,28,6])
        for k in range(1850):d.point((rng.randrange(64),rng.randrange(64)),fill=P[rng.choice(cs)])
        if name!='asfalto':
            step=32 if name=='laje-cobertura' else 16
            for y in range(0,64,step):d.line((0,y,63,y),fill=P[23]);d.line((0,y+1,63,y+1),fill=P[25])
            for x in range(0,64,step):d.line((x,0,x,63),fill=P[23])
        # A crack snakes across the toroidal tile, so both edges share its connection.
        if name=='asfalto':
            pts=[(0,38),(8,36),(13,40),(24,41),(30,37),(38,37),(46,40),(55,38),(63,38)];d.line(pts,fill=P[1]);d.line((24,41,24,47,29,51),fill=P[1])
    # Texture border is the same field as internal grain, not a solid framed tile.
    save(name,a,f'Piso original {name}; 64x64; repeticao toroidal; textura de 1px; azuis saturados e escala de modulos 16px.','pisos')

def wall(w=32,h=8):
    a=img(w,h);d=ImageDraw.Draw(a);rect(d,(0,0,w-1,h-1),P[6]);d.line((0,1,w-1,1),fill=P[8]);d.line((0,2,w-1,2),fill=P[7]);d.line((0,5,w-1,5),fill=P[10]);d.line((0,6,w-1,6),fill=P[4])
    for x in range(0,w,16):d.line((x,1,x,6),fill=P[24]);d.point((x+2,3),fill=P[8])
    return a
save('parede-horizontal',wall(),'Parede clara de aluminio pintado; 32x8; junta cada16; faixa azul de identificacao.','paredes')
save('parede-vertical',wall().transpose(Image.Transpose.ROTATE_90),'Parede clara 8x32; topo perpendicular com juntas; mesma faixa azul.','paredes')
a=img(16,16);a.alpha_composite(wall(16,8));a.alpha_composite(wall(16,8).transpose(Image.Transpose.ROTATE_90),(0,0));save('parede-canto',a,'Canto em L 16x16; bracos de8px; contorno escuro e quina clara.','paredes')
a=img(8,8);d=ImageDraw.Draw(a);rect(d,(0,0,7,7),P[6]);rect(d,(2,2,5,5),P[7],P[24]);d.point((2,2),P[8]);save('parede-junta-pilar',a,'Junta pilar 8x8; cabeca metalica quadrada com encaixe central.','paredes')
a=wall(8,8);ImageDraw.Draw(a).line((6,1,6,6),fill=P[8]);save('parede-ponta',a,'Ponta 8x8; tampa metalica clara termina a parede.','paredes')
for broken in [False,True]:
    a=img(32,8);d=ImageDraw.Draw(a)
    rect(d,(0,1,31,6),P[12]);d.line((0,2,31,2),fill=P[7]);d.line((0,5,31,5),fill=P[16]);d.line((4,4,7,3),fill=P[7]);d.line((21,4,24,3),fill=P[7]);d.rectangle((0,0,1,7),fill=INK);d.rectangle((30,0,31,7),fill=INK)
    if broken:
        d.polygon([(10,1),(24,1),(21,3),(24,6),(10,6),(13,3)],fill=(0,0,0,0));d.line((6,2,9,4,7,6),fill=P[8]);d.polygon([(15,7),(18,6),(19,7)],fill=P[7])
    save('vidro-quebrado' if broken else 'vidro-inteiro',a,'Vidro horizontal 32x8; '+('abertura irregular e fragmentos; alpha binario.' if broken else 'reflexos duros e estrutura superior de8px.'),'paredes')
for glass in [False,True]:
    a=img(32,8);d=ImageDraw.Draw(a);rect(d,(0,0,31,7),P[12 if glass else 18]);d.line((1,1,30,1),fill=P[7 if glass else 19]);d.line((1,6,30,6),fill=P[10 if glass else 17])
    for x in (2,29):d.line((x,1,x,6),fill=P[6]);
    if glass:d.line((7,5,12,2),fill=P[16]);d.line((18,5,23,2),fill=P[7])
    else:d.line((6,3,16,3),fill=P[19]);d.line((15,4,26,4),fill=P[19])
    rect(d,(24,3,27,4),P[8],P[6]);save('porta-vidro' if glass else 'porta-madeira',a,'Porta '+('de vidro' if glass else 'de madeira')+' 32x8; vista so da aresta superior; sem frente vertical.','paredes')

def desk():
    a=img(32,32);d=ImageDraw.Draw(a)
    d.polygon([(1,3),(29,3),(31,5),(31,24),(20,24),(18,22),(10,22),(8,24),(0,24),(0,5)],fill=INK)
    d.rectangle((1,5,30,21),fill=P[10]);d.line((2,4,29,4),fill=P[7]);d.line((2,20,29,20),fill=P[6]);d.rectangle((3,6,28,18),fill=P[9])
    # Reclined screen follows the approved plan: its luminous surface is visible from above.
    rect(d,(5,5,26,15),P[23]);minimap(d,7,6,18,8);d.line((6,5,25,5),fill=P[7]);d.line((12,16,20,16),fill=P[6])
    rect(d,(6,17,21,21),P[1]);
    for y in (18,20):
        for x in range(7,21,2):d.point((x,y),fill=P[[22,5,16,15][(x//4)%4]])
    rect(d,(25,17,27,20),P[6]);d.point((26,17),fill=P[7]);d.rectangle((2,23,6,24),fill=P[4]);d.rectangle((25,23,29,24),fill=P[4]);return a
save('mesa-atendente',desk(),'Mesa32x32; tampo azul escuro; monitor reclinado20x10 com tres rotas e rio; teclado RGB e mouse; vista90 graus.')
a=img(64,32);a.alpha_composite(A['mesa-atendente']);a.alpha_composite(A['mesa-atendente'],(32,0));ImageDraw.Draw(a).line((31,4,31,23),fill=P[7]);save('estacao-dupla',a,'Estacao64x32; dois postos32px lado a lado; divisor claro central e telas independentes.')
a=img(16,16);d=ImageDraw.Draw(a);d.line((8,7,8,15),fill=INK,width=3);d.line((1,12,14,12),fill=INK);d.line((4,15,12,3),fill=INK);d.ellipse((3,3,12,12),fill=P[9],outline=INK);d.rectangle((4,4,11,9),fill=P[23]);d.line((5,4,10,4),fill=P[6]);rect(d,(2,1,13,4),P[4]);d.line((4,2,11,2),fill=P[11]);rect(d,(0,5,2,9),P[10]);rect(d,(13,5,15,9),P[10]);save('cadeira-gamer',a,'Cadeira16x16 totalmente vista do teto; topo estreito do encosto; assento, bracos e rodas; sem face frontal.')
def rack():
    a=img(16,32);d=ImageDraw.Draw(a);rect(d,(0,0,15,31),P[23]);rect(d,(2,2,13,29),P[1]);d.line((1,1,14,1),fill=P[7]);d.line((1,2,1,29),fill=P[6]);d.line((14,2,14,29),fill=P[10]);
    for y in (9,22):
        d.ellipse((4,y-5,11,y+2),fill=P[10],outline=INK);d.line((6,y-4,9,y+1),fill=P[24]);d.line((5,y,10,y-2),fill=P[6]);d.rectangle((7,y-2,8,y-1),fill=INK)
    for y in (3,28):
        for x in (3,12):d.point((x,y),fill=P[7])
    d.line((4,30,11,30),fill=P[16]);d.line((12,6,12,25),fill=P[4]);return a
save('servidor-rack',rack(),'Rack16x32 visto do teto; tampa com duas ventoinhas, parafusos, cabo lateral e LEDs na borda superior; nenhuma gaveta frontal.')
a=img(64,32)
for x in range(0,64,16):a.alpha_composite(A['servidor-rack'],(x,0))
save('fileira-servidores',a,'Fileira64x32; quatro tampas de racks16x32; ventoinhas vistas verticalmente.')

# Keep only connected opaque artwork from the generated source before exact nearest reduction.
src=Image.open(ROOT/'_fontes/atlas-gerado-v01.png').convert('RGBA')
def extract(col,row,w,h):
    unit=src.width/4;a=src.crop((round(col*unit),round(row*unit),round((col+1)*unit),round((row+1)*unit)))
    al=a.getchannel('A').point(lambda z:255 if z>210 else 0);a.putalpha(al)
    # Exclude isolated generated alpha speckles; retain components of at least40pixels.
    pix=al.load();visited=set();keep=Image.new('L',a.size);kp=keep.load()
    for yy in range(a.height):
        for xx in range(a.width):
            if not pix[xx,yy] or (xx,yy) in visited:continue
            st=[(xx,yy)];visited.add((xx,yy));comp=[]
            while st:
                x,y=st.pop();comp.append((x,y))
                for X,Y in ((x-1,y),(x+1,y),(x,y-1),(x,y+1)):
                    if 0<=X<a.width and 0<=Y<a.height and pix[X,Y] and (X,Y) not in visited:visited.add((X,Y));st.append((X,Y))
            if len(comp)>=40:
                for x,y in comp:kp[x,y]=255
    a.putalpha(keep);a=a.crop(keep.getbbox());a=a.resize((w-2,h-2),Image.Resampling.NEAREST);b=img(w,h);b.alpha_composite(a,(1,1));return b
save('planta',extract(3,0,16,16),'Planta16x16; extracao celula4 da linha1 do atlas v01; folhas vistas de cima; nearest e paleta32; alpha binario.')
save('onix-hatch-preto',extract(3,3,32,64),'Hatch preto32x64; extracao celula4 linha4; nariz ao norte, vidro traseiro junto da tampa curta; sem logo; nearest e paleta32.')

a=img(48,16);d=ImageDraw.Draw(a);d.rounded_rectangle((0,0,47,15),radius=3,fill=P[9],outline=INK);rect(d,(3,1,44,4),P[4]);d.line((4,2,43,2),fill=P[11]);
for x in (4,17,30):
    rect(d,(x,5,x+12,13),P[3]);d.line((x+1,6,x+10,6),fill=P[5]);d.point((x+6,9),fill=P[10]);d.line((x+2,12,x+10,12),fill=P[2])
rect(d,(0,4,3,13),P[10]);rect(d,(44,4,47,13),P[10]);save('sofa-recepcao',a,'Sofa48x16 visto do teto; tres almofadas azuis costuradas; encosto estreito4px; bracos laterais.')
a=img(64,16);d=ImageDraw.Draw(a);rect(d,(0,0,63,15),P[10]);rect(d,(2,2,61,12),P[6]);d.line((2,2,61,2),fill=P[8]);d.line((2,13,61,13),fill=P[4]);emblem(d,24,3);d.ellipse((6,4,12,10),fill=P[17],outline=INK);d.point((8,4),fill=P[8]);rect(d,(48,4,57,9),P[9]);d.line((49,5,55,5),fill=P[7]);d.line((49,8,55,8),fill=INK);save('balcao-recepcao',a,'Balcao64x16 visto perpendicularmente; topo claro, faixa azul e emblema parodia de controle sonolento no balao; campainha e telefone.')
a=img(16,16);d=ImageDraw.Draw(a);rect(d,(1,1,14,14),P[6]);d.line((2,2,13,2),fill=P[8]);d.ellipse((3,3,12,12),fill=P[12],outline=INK);d.ellipse((4,3,11,10),fill=P[16],outline=P[7]);d.rectangle((7,5,9,7),fill=P[7]);d.point((2,13),fill=P[16]);save('bebedouro',a,'Bebedouro16x16 em vista superior; galao circular e tampa azul; corpo quadrado sem frente visivel.')
a=img(16,24);d=ImageDraw.Draw(a);rect(d,(0,0,15,23),P[4]);rect(d,(2,2,13,21),P[3]);d.line((1,1,14,1),fill=P[7]);
for y in (4,6,8):d.line((4,y,11,y),fill=INK)
rect(d,(3,13,12,19),P[9]);d.line((4,14,11,14),fill=P[16]);d.point((12,22),fill=P[7]);save('maquina-energetico',a,'Maquina de energetico16x24; somente tampa azul com grelha e acesso superior; contorno1px; sem frente vertical.')
a=img(12,12);d=ImageDraw.Draw(a);d.ellipse((0,0,11,11),fill=P[24],outline=INK);d.ellipse((2,2,9,9),fill=P[1],outline=P[6]);d.polygon([(3,3),(6,2),(8,5),(5,7),(3,6)],fill=P[8]);d.line((5,3,6,5,4,5),fill=P[6]);save('lixeira',a,'Lixeira12x12; boca circular vista do teto e papel amassado; aro cinza e interior escuro.')
a=img(16,16);d=ImageDraw.Draw(a);rect(d,(0,0,15,15),P[19]);rect(d,(2,2,13,13),P[17]);d.ellipse((3,3,12,12),fill=P[30],outline=P[18]);d.line((7,4,7,11),fill=P[17]);d.line((4,7,11,7),fill=P[17]);d.point((5,5),fill=P[31]);d.point((9,9),fill=P[31]);save('caixa-pizza',a,'Pizza16x16; caixa aberta vista de cima, borda de papelao, pizza circular com fatias e cobertura.')
a=img(16,16);d=ImageDraw.Draw(a);rect(d,(1,1,14,14),P[19]);d.line((2,2,13,2),fill=P[17]);emblem(d,1,3);save('caixa-pizza-fechada',a,'Caixa de pizza16x16 fechada com logotipo parodia; complemento de variacao no chao.')
a=img(8,8);d=ImageDraw.Draw(a);d.ellipse((1,1,6,6),fill=P[6],outline=INK);d.ellipse((2,2,5,5),fill=P[24]);d.rectangle((3,3,4,4),fill=P[1]);d.point((2,2),fill=P[8]);save('lata-energetico',a,'Lata8x8 vista de cima; aro aluminio e anel de abertura; no chao.')
a=img(12,8);d=ImageDraw.Draw(a);d.polygon([(1,2),(4,1),(10,3),(11,5),(8,6),(2,5)],fill=P[4],outline=INK);d.line((3,2,8,4),fill=P[7]);d.line((5,3,7,3),fill=P[16]);d.point((9,5),fill=P[6]);save('lata-amassada',a,'Lata amassada12x8 azul; cilindro deitado em silhueta irregular; highlight duro.')
a=img(32,16);d=ImageDraw.Draw(a);pts=[(0,6),(7,6),(7,3),(20,3),(23,6),(23,11),(12,11),(10,9),(10,6),(16,6),(16,8),(29,8)];d.line(pts,fill=INK,width=3);d.line(pts,fill=P[10]);d.rectangle((28,6,31,10),fill=P[6]);d.point((30,7),fill=P[7]);save('cabos-chao',a,'Cabos32x16; trajetoria ortogonal com laco e plugue; preto com linha azul; decoracao plana.')
a=img(64,8);d=ImageDraw.Draw(a);rect(d,(0,0,63,7),P[23]);d.line((2,1,61,1),fill=P[6]);d.line((2,5,61,5),fill=P[16]);
for x in range(5,60,8):d.line((x,4,x+3,2),fill=P[7])
save('painel-tv',a,'Painel TV64x8 montado verticalmente; camera90 graus mostra a aresta superior fina; reflexos pontuais. Conteudo so e legivel em monitor reclinado.')
a=img(16,12);d=ImageDraw.Draw(a);rect(d,(0,0,15,11),P[23]);minimap(d,2,1,12,5);rect(d,(2,7,13,10),P[1]);
for x in range(3,13,2):d.point((x,8),fill=P[16]);d.point((x,10),fill=P[6])
save('notebook',a,'Notebook16x12; tela reclinada com mapa de tres rotas e teclado; caixa fina vista do teto.')
# Useful small clutter accompanies the requested set and never changes the protected sprites.
for name in ['telefone','caneca','papel','tomada','capacho']:
    w,h={'telefone':(8,8),'caneca':(8,8),'papel':(8,8),'tomada':(8,8),'capacho':(64,24)}[name];a=img(w,h);d=ImageDraw.Draw(a)
    if name=='telefone':
        rect(d,(0,0,7,7),P[10]);rect(d,(1,1,2,6),P[1]);d.line((4,2,6,2),fill=P[16]);d.point((4,4),fill=P[7]);d.point((6,4),fill=P[7])
    elif name=='caneca':
        d.ellipse((4,2,7,5),fill=P[6],outline=INK);d.ellipse((0,0,6,6),fill=P[7],outline=INK);d.ellipse((1,1,4,4),fill=P[18]);d.point((2,2),fill=P[19])
    elif name=='papel':
        d.polygon([(1,0),(6,1),(7,6),(0,7)],fill=P[8],outline=P[24]);d.line((2,2,5,2),fill=P[6]);d.line((2,4,4,4),fill=P[6])
    elif name=='tomada':
        rect(d,(0,0,7,7),P[6]);d.point((2,2),fill=INK);d.point((5,2),fill=INK);d.point((3,4),fill=INK)
    else:
        rect(d,(0,0,63,23),P[2]);d.rectangle((2,2,61,21),outline=P[5]);emblem(d,24,5)
        for x in range(4,61,3):d.point((x,19),fill=P[10])
    save(name,a,f'Complemento {name} {w}x{h}; plano superior90 graus; paleta compartilhada; contorno pixel1px.')

# Native test room. Text is raster bitmap, kept independent of all sprites.
scene=Image.new('RGBA',(480,270),P[1]);sd=ImageDraw.Draw(scene)
def tile(name,box):
    x0,y0,x1,y1=box;t=A[name];layer=Image.new('RGBA',(x1-x0,y1-y0))
    for y in range(0,layer.height,t.height):
        for x in range(0,layer.width,t.width):layer.alpha_composite(t,(x,y))
    scene.alpha_composite(layer,(x0,y0))
tile('asfalto',(0,0,480,270));tile('calcada',(0,208,480,232))
tile('vinil-escritorio',(16,16,128,200));tile('carpete-azul',(136,16,360,200));tile('grade-servidores',(368,16,464,112));tile('azulejo-copa',(368,120,464,200))
def put(n,x,y,rot=0,shadow=True):
    a=A[n]
    if rot:a=a.rotate(rot,expand=True,resample=Image.Resampling.NEAREST)
    if shadow:
        sh=Image.new('RGBA',a.size,INK);sh.putalpha(a.getchannel('A'));scene.alpha_composite(sh,(x+2,y+2))
    scene.alpha_composite(a,(x,y))
def wh(x0,x1,y,glass=False):
    n='vidro-inteiro' if glass else 'parede-horizontal'
    for x in range(x0,x1,32):
        a=A[n].crop((0,0,min(32,x1-x),8));scene.alpha_composite(a,(x,y))
    for x in range(x0,x1,64):scene.alpha_composite(A['parede-junta-pilar'],(x,y))
def wv(x,y0,y1,glass=False):
    for y in range(y0,y1,32):
        a=(A['vidro-inteiro'].rotate(90,expand=True) if glass else A['parede-vertical']).crop((0,0,8,min(32,y1-y)));scene.alpha_composite(a,(x,y))
    for y in range(y0,y1,64):scene.alpha_composite(A['parede-junta-pilar'],(x,y))
# White perimeter, blue identity stripe, generous doorway at the reception.
wh(8,472,8);wh(8,72,200);wh(104,472,200);wv(8,8,208);wv(464,8,208)
wv(128,16,120,True);wv(128,152,200,True);put('porta-vidro',128,120,90,False)
wv(360,16,80);wv(360,112,160);wv(360,192,200);put('porta-vidro',360,80,90,False);put('porta-madeira',360,160,90,False);wh(368,464,112)
put('porta-vidro',72,200,0,False)
# Reception is lived in but leaves a route along its eastern edge.
put('sofa-recepcao',32,32);put('sofa-recepcao',32,88);put('planta',100,28);put('planta',20,171);put('capacho',32,169,0,False)
put('balcao-recepcao',36,128);put('cadeira-gamer',44,108);put('cadeira-gamer',76,108);put('notebook',42,130);put('telefone',84,132)
put('bebedouro',100,57);put('lixeira',105,92);put('papel',24,68,90,False);put('caneca',85,44)
# Twelve MOBA stations in two bands, six chairs each. Middle and south aisles stay readable.
for yy in (28,112):
    for xx in (148,220,292):
        put('estacao-dupla',xx,yy)
        for dx in (8,40):put('cadeira-gamer',xx+dx,yy+26)
        put('caneca',xx+26,yy+16);put('lata-energetico',xx+54,yy+24)
        put('cabos-chao',xx+5,yy+44,0,False)
for xx,yy in [(185,78),(252,76),(314,167),(158,178)]:put('papel',xx,yy,90,False)
put('caixa-pizza',236,164);put('caixa-pizza-fechada',252,168);put('lata-amassada',275,178);put('planta',338,178);put('lixeira',140,177)
put('painel-tv',225,18);put('planta',140,17);put('planta',339,18)
# Technical room: two banks of roof fans, distinct grating, loose maintenance coils.
put('fileira-servidores',384,24);put('fileira-servidores',384,72);put('cabos-chao',386,59,0,False);put('tomada',452,23,0,False)
put('maquina-energetico',441,129);put('bebedouro',374,128);put('sofa-recepcao',384,177);put('caixa-pizza',401,143);put('lata-energetico',420,154);put('lixeira',448,180);put('planta',373,178)
# Street, parked black hatch viewed from above, no imported background scene.
put('onix-hatch-preto',25,203,90);sd=ImageDraw.Draw(scene)
for x in range(100,480,64):sd.rectangle((x,250,x+31,251),fill=P[6])
for x in range(0,480,32):sd.line((x,229,x+15,229),fill=P[8])
# Two top-down support workers are scene details, no changes to protected character assets.
def worker(x,y,hair):
    d=ImageDraw.Draw(scene);d.ellipse((x+1,y+4,x+17,y+13),fill=P[10],outline=INK);d.ellipse((x+5,y+2,x+13,y+10),fill=P[19],outline=INK);d.arc((x+4,y+1,x+14,y+11),180,360,fill=P[7]);d.rectangle((x+7,y+2,x+12,y+5),fill=P[hair]);d.line((x+2,y+6,x+2,y+1),fill=P[19],width=2);d.line((x+16,y+6,x+16,y+1),fill=P[19],width=2)
worker(154,47,18);worker(258,131,1)
# Exact existing frames, including their black contour and original colors.
sprite_sources=[]
for who,action,x,y,rot in [('degustador','parado_pistola.png',153,158,0),('capanga','parado_pistola.png',292,77,180),('gado','parado_sem.png',94,158,90)]:
    p=GAME/'arte/sprites/claude'/who/action;s=Image.open(p).convert('RGBA')
    if rot:s=s.rotate(rot,expand=True,resample=Image.Resampling.NEAREST)
    scene.alpha_composite(s,(x,y));sprite_sources.append(str(p))
scene.save(ROOT/'cena-nativa.png');scene.resize((1920,1080),Image.Resampling.NEAREST).save(ROOT/'cena-teste.png')
# Board: native assets enlarged exactly4x, labels drawn using bitmap font without AA.
font=ImageFont.load_default(size=14);titlefont=ImageFont.load_default(size=24)
board=Image.new('RGB',(1600,1900),P[1]);bd=ImageDraw.Draw(board);bd.fontmode='1'
bd.text((32,22),'DEGUSTADOR DA NOITE / DISCORD / V01',font=titlefont,fill=P[7]);bd.text((32,58),'ESTUDO PARA APROVACAO   -   CAMERA 90 GRAUS   -   TODOS OS ASSETS 4X NEAREST',font=font,fill=P[6])
positions=[]
for k,m in enumerate(meta):
    name=m['id'];a=A[name];xx=32+(k%5)*312;yy=110+(k//5)*194
    bd.text((xx,yy),name.upper(),font=font,fill=P[7]);bd.text((xx,yy+20),f'{a.width} x {a.height} px',font=font,fill=P[6]);positions.append((name,xx,yy))
    # Tall car has its own additional height, displayed at4x in a bottom panel.
    if name=='onix-hatch-preto':
        bd.text((xx,yy+45),'VER PAINEL INFERIOR',font=font,fill=P[11]);continue
    for Y in range(yy+44,yy+44+min(a.height*4,128),16):
        for X in range(xx,xx+min(a.width*4,256),16):bd.rectangle((X,Y,X+15,Y+15),fill=P[9 if ((X-xx)//16+(Y-yy-44)//16)%2 else 1])
    board.paste(a.resize((a.width*4,a.height*4),Image.Resampling.NEAREST),(xx,yy+44),a.resize((a.width*4,a.height*4),Image.Resampling.NEAREST))
bd.text((32,1695),'HATCH PRETO / 32 x 64 / 4X',font=font,fill=P[7]);car=A['onix-hatch-preto'].resize((128,256),Image.Resampling.NEAREST);board.paste(car,(40,1720),car)
bd.text((220,1730),'1 PIXEL = 1 UNIDADE   |   LADRILHO 16   |   PAREDE 8   |   PORTA 32',font=font,fill=P[7]);bd.text((220,1760),'Paleta dos assets: 32 cores. Transparencia: apenas 0 ou 255.',font=font,fill=P[6]);bd.text((220,1790),'CENA-TESTE.PNG: sala nativa 480 x 270, ampliada 4x para 1920 x 1080.',font=font,fill=P[6]);bd.text((220,1820),'Aprovacao humana pendente. Sem integracao no jogo.',font=font,fill=P[11])
# Extend before pasting the lower car to keep all256pixels visible.
extended=Image.new('RGB',(1600,2016),P[1]);extended.paste(board,(0,0));extended.paste(car,(40,1720),car);extended.save(ROOT/'prancha.png')
# Physical 8x view and a3x3 tiling witness for each floor.
review=Image.new('RGB',(2048,1024),P[1])
for i,n in enumerate(['mesa-atendente','cadeira-gamer','servidor-rack','planta','onix-hatch-preto','balcao-recepcao','maquina-energetico','notebook']):
    a=A[n].resize((A[n].width*8,A[n].height*8),Image.Resampling.NEAREST);x=(i%4)*512;y=(i//4)*512;review.paste(a,(x,y),a)
review.save(ROOT/'revisao-8x.png')
seams=Image.new('RGB',(1536,768),P[1]);ds=ImageDraw.Draw(seams);ds.fontmode='1'
for i,(n,_) in enumerate(floors):
    field=Image.new('RGBA',(192,192))
    for y in (0,64,128):
        for x in (0,64,128):field.alpha_composite(A[n],(x,y))
    seams.paste(field.resize((384,384),Image.Resampling.NEAREST),((i%4)*384,(i//4)*384))
seams.save(ROOT/'revisao-pisos-3x3.png')
manifest={'versao':'v01','escala':'1px=1unidade; tile16; atores32; paredes8; portas32','paleta':P,'assets':meta,'personagens_na_cena':sprite_sources,'gerador':'_fontes/produzir.py','observacao':'Sem integracao. Apto tecnicamente para revisao humana; nao aprovado pelo usuario.'}
(ROOT/'manifesto.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding='utf8')
lines=['# Discord - lote V01 para aprovacao','','Especificacoes/prompts por arquivo e vereditos individuais. Sem aprovacao artistica automatica.','','| Arquivo | Tamanho | Prompt / especificacao | Veredito e motivo |','|---|---|---|---|']
for m in meta:lines.append(f"| {m['arquivo']} | {m['largura']}x{m['altura']} | {m['prompt']} | {m['veredito']}: {m['motivo']} |")
lines+=['','## Composicoes','- prancha.png: 1600x2016, assets4x e etiquetas.','- cena-teste.png: 1920x1080; montagem exata de cena-nativa.png 480x270 via nearest4x.','- revisao-8x.png: 2048x1024; ampliacao8x de oito assets.','- revisao-pisos-3x3.png:1536x768; cada piso repetido3x3 e ampliado2x.','','## Origem e revisao','Consulta visual: capas e todas as paginas disponiveis dos capitulos1-10 e Italo1O1, por28 folhas de leitura temporarias. Consultados PLANO-VISUAL.md, captura-jogo.png, comparacao.png e ref-030.png.','Prompt gerativo completo: _fontes/prompt-atlas-v01.txt. Fonte preservada em _fontes/atlas-gerado-v01.png.','Atlas v01 REJEITADO PARA USO DIRETO: camera em3/4 em cadeiras/racks/maquina e resolucao diferente da solicitada. Somente planta e hatch aproveitados apos recorte, reducao nearest e quantizacao. Restante reconstruido na grade nativa conforme especificacoes acima.','Nenhuma referencia externa foi recortada ou usada como textura. A ref-030 orientou apenas densidade e acabamento.','','## Ainda abaixo da referencia','A cena e um estudo de sala com distribuicao deliberadamente organizada; a referencia tem mais assimetria e variedade de pecas de desgaste. O inventario ainda nao inclui banheiros completos, diferentes estantes ou variacoes de mesas gastas.','Telas de32px permitem ler mapa/rotas, mas nao personagens individuais de LoL. O painel64x8 fica quase invisivel do teto, como exige a camera90graus.','O hatch e a planta preservam um pouco mais de ruido de clusters da origem gerativa que os objetos desenhados na grade. Verificacao de jogabilidade/colisao nao realizada: entrega somente PNG para aprovacao.']
(ROOT/'ENTREGA.md').write_text('\n'.join(lines),encoding='utf8')
print(json.dumps({'assets':len(meta),'root':str(ROOT),'scene':scene.size,'board':extended.size},ensure_ascii=False))
