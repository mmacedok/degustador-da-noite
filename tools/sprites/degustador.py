"""Degustador da Noite | Python 3 + Pillow 13.0.0
Direção de arte e prompts por tira em PROMPTS. Desenho original em grade inteira.
Eixo +X à frente, +Y à direita do personagem. O jogo controla giro e deslocamento.
"""
from pathlib import Path
import json
from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parents[2]/'arte/sprites/degustador'
PROMPTS = {
    'andar_mp5k':'Quatro passos a leste, botas alternadas, ombros oscilam, arma laranja firme.',
    'parado_mp5k':'Guarda compacta com as duas mãos na arma laranja com fita preta.',
    'atirar_mp5k':'Recuo de um pixel e estrela de fogo amarela e laranja.',
    'clarao':'Estrela isolada na posição do disparo da MP5K.',
    'punhos':'Guarda curta, dois punhos fechados junto ao capacete.',
    'soco':'Puxar o cotovelo direito e depois estender o punho até a frente.',
    'andar':'Quatro passos livres, braços em oposição às botas.',
    'taco':'Taco de madeira atrás, arco à frente e fim cruzado à esquerda.',
    'escopeta':'Coronha de madeira e dois canos paralelos longos.',
    'atirar_escopeta':'Recuo forte e clarão largo nos dois canos.',
    'arremesso':'Erguer uma bomba redonda e soltar com a mão aberta.',
    'execucao':'Ajoelhar, erguer a luva e descer o punho ao chão.',
    'costas':'De barriga para cima, braços em cruz e rosto à vista.',
    'brucos':'De barriga para baixo, pernas dobradas e nuca à vista.',
    'arremessado':'Corpo lançado para trás em diagonal, sangue arrastado para leste.',
    'lado':'Perfil deitado, botas sobrepostas e capa aberta no piso.',
    'previa':'Tiras a 8x sobre piso quadriculado e amostras a 1x com oito rumos.'
}
P = dict(zip('kdnvsglhtbwyrGamoOfiueRXzq', (
    '#090a10','#13192c','#242d47','#414e68','#263238','#526071','#858d9a',
    '#b2b7bd','#eed1a0','#693828','#b97843','#edaa32','#a23430','#2E7D32',
    '#639539','#abd955','#FF6D00','#ffab39','#fff48a','#d8faff','#7394a7',
    '#ef142a','#970f26','#ff5340','#ffd095','#ffffff'
), strict=True))

def canvas(w=32):
    global im, d
    im=Image.new('RGBA',(w,32))
    d=ImageDraw.Draw(im)

def box(x,y,X,Y,c):
    d.rectangle((x,y,X,Y),P[c])

def oval(x,y,a,b,c,edge='k'):
    d.ellipse((x-a,y-b,x+a,y+b),P[c],P.get(edge))

def poly(c,*pts):
    d.polygon(pts,P[c])

def line(c,*pts):
    d.line(pts,P[c])

def rod(a,b,r,c,light=None):
    # Sweep a disk along a digital segment, including both end caps.
    x,y=a
    u,v=b
    n=max(abs(x-u),abs(y-v),1)
    pts=[(x+round((u-x)*i/n),y+round((v-y)*i/n)) for i in range(n+1)]
    for radius,col in [(r+1,'k'),(r,c)]:
        for X,Y in pts:
            oval(X,Y,radius,radius,col,None)
    if light:
        line(light,(x,y-r+1),(u,v-r+1))

def stamp(x,y,rows):
    for j,row in enumerate(rows):
        for i,c in enumerate(row):
            if c!='.':
                d.point((x+i,y+j),P[c])

def capacete(x,y,view='top'):
    stamp(x-5,y-6,[
        '..kk........',
        '..ktwkkk....',
        '..kwbaarkk..',
        '.kmaaaarkik.',
        'kkmaaGkruik.',
        'kmmkGGGkrkkb',
        '.kamkGGkrkkb',
        '.kGGGGkruik.',
        '.kGGGGGrkik.',
        '..kwbaGrkk..',
        '..ktwkkk....',
        '..kk........'] if view=='top' else [
        '...kk..kk...',
        '..ktwkkwtk..',
        '.kaaaGGGGGk.',
        'kmaamkGGGGGk',
        'kGmmkGGGGGGk',
        'kaGGGGGGGGGk',
        'krrrrrrrrrrk',
        '.kkkkkkkkkk.'])
    if view=='top':
        stamp(x-4,y-7,['kkk.', 'ktwk','kwbk'])
        stamp(x-4,y+4,['kwbk','ktwk','kkk.'])
        stamp(x-6,y-2,['kkk...','kmmkk.','kammmk','.kaak.','..kk..'])
        # Dark rim on the beard.
        line('k',(x+7,y-1),(x+7,y))
    elif view=='face':
        stamp(x-5,y,[
            '.kkuikkuiik.', '.krrkrrkrrk.', '.kbzzzzzzbk.',
            '..bkkzzkkb..','..kbzttzbk..','...kbbbbk...','....kkkk....'])
    elif view=='side':
        stamp(x-5,y,['.krrrkuiik..','.kbbzzkkk...', '..kbzzzzzk..','...kbbzzk...','....kkkk....'])
    else:
        oval(x,y+2,5,3,'n')
        line('v',(x-3,y+1),(x+2,y+2))

def capa(j=0):
    poly('k',(16,10),(5,7+j),(6,11+j),(2,10+j),(4,15+j),(2,19+j),
         (6,18+j),(4,24+j),(9,22+j),(9,24+j),(17,21))
    poly('n',(14,11),(6,8+j),(8,13+j),(4,12+j),(5,15+j),(4,18+j),
         (8,16+j),(6,22+j),(14,19))
    poly('v',(7,9+j),(14,11),(11,13))
    poly('d',(5,17+j),(12,14),(9,17))
    line('v',(8,20+j),(12,17))

def ombros(j):
    oval(15,16+j,5,8,'s')
    oval(16,16+j,4,7,'l',None)
    box(11,11+j,12,20+j,'y')
    line('b',(11,15+j),(12,15+j))

def pernas(i,kneel):
    for side in (-1,1):
        y=16+side*4
        if kneel:
            rod((11,y),(22,y),2,'g','l')
            oval(22,y,3,3,'l')
            line('t',(21,y),(23,y-1))
        elif i is not None:
            x=16+side*[-11,-6,11,6][i]
            y=16+side*5
            rod((16,y),(x,y),1,'s','g')
            oval(x,y,3,2,'s')
            box(x-1,y-1,x+1,y,'l')
            line('h',(x+1,y-1),(x+2,y))
        else:
            oval(18,y,2,1,'g')

def braco(start,elbow,hand,big=False):
    rod(start,elbow,2,'g','l')
    rod(elbow,hand,1,'s','g')
    x,y=start
    line('t',(x-1,y-1),(x+1,y))
    line('t',(x-1,y),(x+1,y+1))
    luva(*hand,3 if big else 2)

def luva(x,y,r=2):
    oval(x,y,r,r,'s')
    box(x-r+1,y-1,x,y,'g')
    line('l',(x-1,y-1),(x,y-1))

def arma(x,shot):
    if shot:
        poly('k',(x-5,17),(x+1,16),(x+3,19),(x-5,21))
        poly('k',(x-4,20),(x+4,17),(x+4,20),(x-3,23))
        poly('w',(x-3,20),(x+3,18),(x+3,19),(x-3,22))
        line('t',(x-2,20),(x+2,18))
        line('t',(x-3,18),(x,18))
        box(x,14,x+10,18,'k')
        box(x+1,15,x+9,15,'h')
        box(x+1,17,x+9,17,'g')
        box(x+2,14,x+3,18,'b')
        box(x+2,14,x+2,17,'w')
    else:
        stamp(x,14,['.kkkkkkk..','kOOOOOOk..','koffkofkkk','koookooook',
                    '.kkkokkkkk','....kok...','....kkk...'])

def clarao(wide=False):
    if wide:
        poly('o',(26,16),(28,11),(29,14),(31,13),(30,16),(31,19),(29,18),(28,21))
    stamp(26,13,['..o...','.of.o.','.offo.','ofqffo','.offo.','.of.o.','..o...'])


def pe(name,i):
    canvas()
    if name=='clarao':
        clarao()
        return im
    walk=name.startswith('andar')
    j=[-1,0,1,0][i] if walk else 0
    kneel=name=='execucao'
    pernas(i if walk else None,kneel)
    capa(-j)
    ombros(j)
    left,right=(16,10+j),(16,22+j)
    a,b=(19,9),(22,11)
    c,e=(19,23),(22,21)
    shot='escopeta' in name
    gun=shot or 'mp5k' in name
    firing='atirar' in name
    if gun:
        a,b=(20,8+j),(23,14)
        c,e=(20,24+j),(22,19)
    elif name=='andar':
        swing=[-1,0,1,0][i]
        a,b=(16+swing*4,9+j),(19+swing*6,8+j)
        c,e=(16-swing*4,23+j),(19-swing*6,24+j)
    elif name=='soco':
        c,e=[((12,24),(16,25)),((22,21),(29,19))][i]
    elif name=='taco':
        c,e,end=[((13,24),(11,25),(3,27)),((21,23),(24,19),(29,9)),
                 ((22,20),(23,12),(14,4))][i]
    elif name=='arremesso':
        c,e=[((11,23),(13,26)),((21,22),(27,20))][i]
    elif kneel:
        a,b=(20,8),(26,11)
        c,e=[((12,24),(17,27)),((23,23),(26,17))][i]
    braco(left,a,b)
    braco(right,c,e,kneel and not i)
    if name=='taco':
        mid=tuple(round((p+q)/2) for p,q in zip(e,end))
        rod(e,end,1,'w','t')
        rod(mid,end,2,'w','t')
        luva(*e)
    if name=='arremesso':
        if i:
            stamp(28,18,['.kkk','kggk','kgk.','kggk','.kkk'])
        else:
            oval(9,26,3,3,'n')
            line('t',(7,25),(10,28))
            line('o',(8,23),(7,21))
    if gun:
        arma((20-2*firing) if shot else (21-firing),shot)
    capacete(15 if kneel else 16,16+j)
    if firing:
        clarao(shot)
    return im

def sangue(i):
    x=[25,39,20,30][i]
    oval(x,16,16,9,'X',None)
    oval(x-4,15,11,7,'R',None)
    for dx,dy,r in [(-17,1,3),(12,-5,4),(-11,-7,3),(7,8,2),(16,4,2),
                    (-17,-7,1),(19,-4,1),(-6,11,1),(1,-12,1),(-20,6,1)]:
        oval(x+dx,16+dy,r,r,'R',None)
    for dx,dy in [(-19,-4),(15,-10),(18,8),(-13,12),(4,-14),(-9,-12),(21,2)]:
        d.point((x+dx,16+dy),P['R'])
    if i==2:
        for y,end in [(10,55),(13,46),(17,61),(21,54),(25,44)]:
            poly('X',(18,y-3),(end,y),(19,y+2))
            box(end+1,y,end+2,y,'R')

def perna_caida(hip,knee,foot,tip):
    rod(hip,knee,3,'g','l')
    rod(knee,foot,2,'s','g')
    rod(foot,tip,2,'s','g')
    x,y=knee
    line('t',(x-2,y-1),(x,y))

def corpo(x,y):
    oval(x,y,9,6,'g')
    oval(x-1,y-1,7,4,'l',None)
    box(x+4,y-5,x+6,y+5,'k')
    for dy in (-4,-1,2):
        box(x+4,y+dy,x+5,y+dy+1,'y')
    line('t',(x-3,y-2),(x,y-1))

def pano(points,folds,patch):
    d.polygon(points,P['n'],P['k'])
    for tri in folds:
        poly('v',*tri)
    x,y=patch
    poly('t',(x,y),(x+2,y-2),(x+4,y),(x+2,y+2))

def morto(i):
    canvas(64)
    sangue(i)
    if i in (0,2):
        fly=i==2
        x,y=(21,15) if fly else (27,16)
        pano([(x-7,y-5),(x+12,4),(x+9,9),(x+18,10),(x+13,16),
              (x+17,26),(x+9,24),(x+10,28),(x-8,y+5)],
             [[(x,13),(x+10,6),(x+6,12)]],(x+5,23))
        if fly:
            perna_caida((26,14),(33,10),(40,8),(41,5))
            perna_caida((26,18),(33,22),(38,23),(39,26))
            braco((18,11),(23,6),(28,4))
            braco((17,19),(12,25),(7,26))
        else:
            for s in (-1,1):
                perna_caida((33,16+s*3),(43,16+s*5),(51,16+s*6),(52,16+s*9))
                braco((23,16+s*4),(22,16+s*9),(18,16+s*12))
        corpo(x,y)
        capacete(x-11,y+fly*3,'top' if fly else 'face')
    elif i==1:
        perna_caida((29,13),(20,10),(14,16),(11,15))
        perna_caida((29,18),(24,24),(16,25),(14,28))
        corpo(34,16)
        braco((39,12),(41,6),(48,5))
        braco((38,20),(42,25),(48,23))
        pano([(42,12),(33,8),(18,6),(21,10),(14,12),(20,16),(16,21),
              (24,20),(23,24),(39,21)], [[(38,13),(20,8),(26,12)],
              [(39,16),(21,20),(28,16)]],(27,14))
        capacete(46,15,'back')
    else:
        pano([(20,17),(23,6),(34,2),(32,6),(46,3),(43,8),(55,10),
              (48,13),(54,17),(36,21)], [[(24,13),(42,5),(36,10)],
              [(30,15),(50,10),(42,14)]],(30,8))
        perna_caida((33,19),(43,18),(51,17),(53,20))
        perna_caida((33,21),(43,23),(51,22),(52,25))
        braco((23,20),(20,25),(13,25))
        corpo(27,19)
        braco((23,16),(30,21),(25,25))
        capacete(15,18,'side')
    return im


def previa(groups):
    board=Image.new('RGB',(2048,1360))
    draw=ImageDraw.Draw(board)
    draw.fontmode='1'
    for y in range(0,1360,32):
        for x in range(0,2048,32):
            draw.rectangle((x,y,x+31,y+31),['#343945','#3d4350'][((x+y)//32)%2])
    def label(x,y,s,size=18):
        draw.text((x,y),s,fill=P['i'],font=ImageFont.load_default(size=size))
    for row,keys in enumerate([[0,1,2,3,4],[6,5,8,9],[7,10,11],[12,13,14,15]]):
        x,y=0,row*304
        draw.rectangle((0,y+256,2047,y+303),P['d'])
        for key in keys:
            name,frames=list(groups.items())[key]
            start=x
            for frame in frames:
                big=frame.resize((frame.width*8,256),Image.Resampling.NEAREST)
                board.paste(big,(x,y),big)
                x+=big.width
            label(start+12,y+268,name)
            draw.line((x-1,y,x-1,y+303),P['g'])
    label(24,1230,'1x   /   TODOS OS QUADROS')
    x=24
    for frames in groups.values():
        for f in frames:
            board.paste(f,(x,1274),f)
            x+=f.width+12
        x+=8
    label(1560,1230,'1x   /   OITO DIRECOES')
    for i in range(8):
        f=groups['parado_mp5k'][0].rotate(-45*i,expand=True,resample=Image.Resampling.NEAREST)
        board.paste(f,(1580+i*59-f.width//2,1290-f.height//2),f)
    board.save(OUT/'previa.png')

def main():
    OUT.mkdir(parents=True,exist_ok=True)
    groups={}
    manifest={}
    colors=set()
    for idx,(name,(count,fps)) in enumerate(zip(list(PROMPTS)[:-1],
            [(4,10),(1,1),(1,18),(1,18),(1,1),(2,12),(4,10),(3,12),
             (1,1),(1,12),(2,10),(2,8)]+[(1,1)]*4,strict=True)):
        frames=[pe(name,i) if idx<12 else morto(idx-12) for i in range(count)]
        groups[name]=frames
        w,h=frames[0].size
        strip=Image.new('RGBA',(w*count,h))
        for i,f in enumerate(frames):
            strip.paste(f,(i*w,0))
            colors.update(f.get_flattened_data())
        strip.save(OUT/(name+'.png'))
        manifest[name]=dict(name=name,file=name+'.png',frame_size=[w,h],frames=count,
                            fps=fps,origin=[w//2,h//2],loop=name.startswith('andar'))
    assert len(colors)<=32 and {c[3] for c in colors}=={0,255}
    (OUT/'degustador.json').write_text(json.dumps(dict(animations=manifest),indent=2)+'\n',
                                       encoding='utf8',newline='\n')
    previa(groups)

if __name__=='__main__':
    main()

