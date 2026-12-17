from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import random,json,shutil
R=Path(__file__).resolve().parents[1]; OLD=R.parent; GAME=R.parents[3]
P=['#101827','#20375D','#486DE4','#7795EE','#748CA3','#93A8B6','#CAD2CD','#F1EEE0','#F2CB65','#B88A43','#384452','#596675','#242B35','#15191F','#50788C','#8DCCD2','#D84745','#FF7045','#23744D','#54B95C','#A4D976','#76543D','#392E30','#BAB09A']
ink=P[0]; A={};M=[]
def new(w,h):return Image.new('RGBA',(w,h))
def box(d,b,c,o=ink):d.rectangle(b,fill=c,outline=o)
def save(n,a,p,k='objetos'):
 (R/k).mkdir(parents=True,exist_ok=True);a.save(R/k/(n+'.png'));A[n]=a;M.append(dict(id=n,arquivo=k+'/'+n+'.png',tamanho=list(a.size),prompt=p,veredito='PARA APROVACAO',motivo='Grade nativa, contorno de 1px, camera 90 graus; avaliacao humana pendente.'))
def make(n,w,h,p,fn,k='objetos'):
 a=new(w,h);fn(ImageDraw.Draw(a));save(n,a,p,k)
# Font 3x5, manually specified pixel glyphs. No raster rescaling or AA.
G={}
raw='A:010101111101101 B:110101110101110 C:011100100100011 D:110101101101110 E:111100110100111 F:111100110100100 G:011100101101011 H:101101111101101 I:111010010010111 J:001001001101010 K:101101110101101 L:100100100100111 M:101111111101101 N:101111111111101 O:010101101101010 P:110101110100100 Q:010101101111011 R:110101110101101 S:011100010001110 T:111010010010010 U:101101101101111 V:101101101101010 W:101101111111101 X:101101010101101 Y:101101010010010 Z:111001010100111 0:111101101101111 1:010110010010111 2:110001010100111 3:110001010001110 4:101101111001001 5:111100110001110 6:011100111101111 7:111001010010010 8:111101111101111 9:111101111001110'
for part in raw.split():c,b=part.split(':');G[c]=b
def txt(d,x,y,s,c):
 for ch in s:
  for i,b in enumerate(G.get(ch,'0'*15)):
   if b=='1':d.point((x+i%3,y+i//3),fill=c)
  x+=4
for name in ['granilite','calcada','asfalto']:
 a=Image.new('RGBA',(16,16),P[4 if name=='granilite' else 6 if name=='calcada' else 12]);d=ImageDraw.Draw(a);rng=random.Random(34)
 for i in range(25 if name=='granilite' else 24):
  x,y=rng.randrange(1,16),rng.randrange(1,16);d.point((x,y),fill=P[rng.choice([4,4,5,5,23]) if name=='granilite' else rng.choice([10,11,12]) if name=='asfalto' else rng.choice([5,6,23])])
 if name!='asfalto':d.line((0,0,15,0),fill=P[5]);d.line((0,0,0,15),fill=P[5])
 save(name,a,'Piso '+name+' 16x16 ladrilhavel, campo periodico de graos de 1px; sem borda dupla.','pisos')
def wall(d):
 box(d,(0,0,31,7),P[1]);d.line((1,1,30,1),fill=P[3]);d.line((1,2,30,2),fill=P[2]);d.line((1,5,30,5),fill=P[2]);d.point((15,3),fill=P[11])
make('parede-h',32,8,'Parede marinho com faixa azul forte, topo 8px.',wall,'paredes');save('parede-v',A['parede-h'].transpose(Image.Transpose.ROTATE_90),'Parede 8x32, faixa azul.','paredes')
make('porta-vidro',32,8,'Porta 32px em vista de teto, vidro ciano e aro azul.',lambda d:(box(d,(0,0,31,7),P[14]),d.line((2,2,29,2),fill=P[15]),d.line((15,1,15,6),fill=ink)),'paredes')
def counter(d):
 box(d,(0,0,31,15),P[6]);d.line((1,1,30,1),fill=P[7]);d.rectangle((1,11,30,13),fill=P[2]);d.point((6,4),fill=P[23]);d.line((21,7,25,7),fill=P[5])
make('balcao-modulo',32,16,'Tampo claro de atendimento 32x16; cinco modulos fazem 160x16.',counter)
a=new(160,16)
for x in range(0,160,32):a.alpha_composite(A['balcao-modulo'],(x,0))
da=ImageDraw.Draw(a)
for xx in range(32,160,32):
 da.rectangle((xx-1,1,xx,10),fill=P[6]);da.line((xx-1,0,xx,0),fill=ink);da.rectangle((xx-1,11,xx,13),fill=P[2]);da.rectangle((xx-1,14,xx,14),fill=P[6])
save('balcao-comprido',a,'Balcao 160x16 modular, visto diretamente do teto.')
def sofa(d):
 box(d,(0,0,47,15),P[1]);box(d,(2,2,45,5),P[2]);
 for x in (6,19,32):box(d,(x,6,x+11,13),P[3],P[2]);d.line((x+2,7,x+8,7),fill=P[5])
 box(d,(1,2,4,13),P[2]);box(d,(43,2,46,13),P[2])
make('sofa',48,16,'Sofa de espera azul 48x16, encosto e assentos vistos do teto.',sofa)
make('cadeira-espera',16,16,'Cadeira plastica azul, encosto estreito, assento quadrado, teto 90 graus.',lambda d:(box(d,(2,2,13,5),P[2]),box(d,(3,6,12,13),P[3]),d.line((4,7,11,7),fill=P[5])))
def machine(d):
 box(d,(1,1,14,14),P[8]);box(d,(3,3,12,9),P[1]);d.line((5,5,10,5),fill=P[16]);box(d,(5,10,10,14),P[7]);d.line((7,11,9,11),fill=P[10])
make('maquina-senhas',16,16,'Maquina de senhas amarela; topo com botao vermelho, papel saindo.',machine)
make('fila-fita',16,4,'Divisor de fila 16x4; dois postes circulares vistos de cima e fita vermelha.',lambda d:(d.line((1,1,14,1),fill=P[16],width=2),d.ellipse((0,0,3,3),fill=P[11],outline=ink),d.ellipse((12,0,15,3),fill=P[11],outline=ink)))
make('painel-senha-001',48,12,'Painel horizontal deitado visivel do teto: SENHA 001, fonte pixel 3x5 ciano e vermelha.',lambda d:(box(d,(0,0,47,11),P[13]),txt(d,2,3,'SENHA',P[15]),txt(d,26,3,'001',P[16])))
for n,s1,s2 in [('cartaz-hackeada','MINHA CONTA','FOI HACKEADA'),('cartaz-suporte','SUPORTE 24H','AGUARDE'),('cartaz-reclamacao','HACKEARAM','MINHA CONTA')]:
 def poster(d):
  box(d,(0,0,63,15),P[8]);txt(d,3,2,s1,ink);txt(d,3,9,s2,ink);d.point((1,1),fill=P[7]);d.point((61,14),fill=P[9])
 make(n,64,16,'Cartaz deitado 64x16; texto pixel legivel: '+s1+' / '+s2+'.',poster)
make('copo',5,5,'Copo descartavel 5x5 circular visto de cima; cafe marrom.',lambda d:(d.ellipse((0,0,4,4),fill=P[7],outline=ink),d.point((2,2),fill=P[21])))
make('papel-amassado',6,6,'Papel amassado 6x6 contorno irregular e dobras duras.',lambda d:(d.polygon([(1,0),(4,1),(5,4),(3,5),(0,3)],fill=P[7],outline=P[11]),d.line((1,2,3,3,4,1),fill=P[23])))
make('senha-pisada',8,5,'Senha amarela 8x5; marcas de pisada em cinza.',lambda d:(box(d,(0,0,7,4),P[8],P[9]),d.line((2,2,5,2),fill=P[11])))
make('celular',6,10,'Celular caido 6x10, tela ciano quebrada.',lambda d:(box(d,(0,0,5,9),P[13]),box(d,(1,1,4,7),P[14]),d.line((3,2,2,4,4,6),fill=P[15]),d.point((2,8),fill=P[6])))
make('campainha',6,6,'Campainha 6x6 circular metal e pino central; vista de teto.',lambda d:(d.ellipse((0,0,5,5),fill=P[11],outline=ink),d.ellipse((1,1,4,4),fill=P[6]),d.point((2,2),fill=P[7])))
def plant(d):
 d.ellipse((3,3,13,13),fill=P[21],outline=ink)
 for x,y in [(7,1),(2,4),(9,4),(0,9),(6,10),(11,9)]:
  d.polygon([(8,8),(x,y),(x+3,y),(x+3,y+3)],fill=P[18],outline=ink);d.line((8,8,x+2,y+1),fill=P[19])
 d.point((8,7),fill=P[20])
make('planta',16,16,'Planta 16x16, copa radial verde saturada, vaso visto do teto.',plant)
make('bebedouro',16,16,'Bebedouro 16x16; topo com galao circular ciano, sem desenhar fachada.',lambda d:(box(d,(1,1,14,14),P[6]),d.ellipse((3,2,12,11),fill=P[14],outline=ink),d.arc((4,3,11,10),180,300,fill=P[15]),d.point((5,13),fill=P[16]),d.point((10,13),fill=P[2])))
make('lixeira',12,12,'Lixeira circular aberta vista de cima, papeis amarelos dentro.',lambda d:(d.ellipse((0,0,11,11),fill=P[11],outline=ink),d.ellipse((2,2,9,9),fill=P[13]),d.line((4,3,6,5,4,7),fill=P[8]),d.point((8,6),fill=P[7])))
# Original car rebuilt on native grid, 48x32 as plan (length along X).
def car(d):
 for x in (9,34):
  box(d,(x,1,x+6,5),P[13]);box(d,(x,26,x+6,30),P[13])
 d.polygon([(3,6),(9,3),(40,3),(46,7),(47,23),(40,28),(8,28),(2,24),(1,10)],fill=P[13],outline=ink)
 d.line((7,5,40,5,45,8),fill=P[11]);d.line((6,26,40,26,45,23),fill=P[10]);box(d,(15,5,33,26),P[12]);d.polygon([(34,6),(39,8),(39,23),(34,25)],fill=P[14],outline=ink);box(d,(10,7,14,24),P[14]);box(d,(17,7,31,24),P[13]);d.line((19,8,30,8),fill=P[10]);d.line((35,8,38,11),fill=P[15]);d.line((4,8,4,12),fill=P[16]);d.line((4,20,4,23),fill=P[16]);d.line((44,8,45,12),fill=P[7]);d.line((44,20,45,23),fill=P[7]);d.rectangle((34,1,37,2),fill=P[10]);d.rectangle((34,29,37,30),fill=P[10])
make('onix-hatch-preto',48,32,'Onix hatch preto original sem logotipo; vista ortogonal do teto; traseira curta a esquerda, vidro traseiro largo, capô a direita, 48x32.',car)
make('mesa-servico',48,24,'Mesa de apoio 48x24; tampo cinza claro gasto, organizador amarelo e teclado pixel; vista de teto.',lambda d:(box(d,(0,0,47,23),P[6]),d.line((2,2,44,2),fill=P[7]),box(d,(3,4,16,16),P[8]),box(d,(23,5,42,10),P[12]),d.line((25,7,40,7),fill=P[11]),d.line((25,9,40,9),fill=P[11]),box(d,(24,15,37,21),P[7])))
make('pasta-documentos',12,9,'Pasta amarela 12x9 com documentos creme vistos de cima.',lambda d:(box(d,(0,0,11,8),P[8]),box(d,(2,1,9,6),P[7]),d.line((3,3,7,3),fill=P[11])))
make('risco-piso',16,8,'Decal transparente: arranhoes irregulares discretos de 1px.',lambda d:(d.line((1,5,7,3),fill=P[11]),d.line((5,7,14,4),fill=P[5])))
# Scene is framing study 480x270; full plan room would need scrolling.
s=Image.new('RGBA',(480,270),ink)
def tile(n,b):
 for y in range(b[1],b[3],16):
  for x in range(b[0],b[2],16):s.alpha_composite(A[n],(x,y))
def put(n,x,y,rot=0):
 a=A[n];a=a.rotate(rot,expand=True,resample=Image.Resampling.NEAREST) if rot else a;s.alpha_composite(a,(x,y))
tile('asfalto',(0,224,480,270));tile('calcada',(0,192,480,224));tile('granilite',(16,8,464,192))
for x in range(8,456,32):put('parede-h',x,0)
for y in range(0,192,32):put('parede-v',8,y);put('parede-v',464,y)
for x in list(range(8,216,32))+list(range(256,456,32)):put('parede-h',x,192)
# Close wall joins on native grid, retaining 8px thickness.
d=ImageDraw.Draw(s)
for xx in range(40,456,32):
 d.rectangle((xx-1,1,xx,6),fill=P[1]);d.line((xx-1,2,xx,2),fill=P[2])
for yy in range(32,192,32):
 for xx in [8,464]:d.rectangle((xx+1,yy-1,xx+6,yy),fill=P[1]);d.line((xx+2,yy-1,xx+2,yy),fill=P[2])
put('mesa-servico',135,22);put('mesa-servico',268,25);put('cadeira-espera',151,46,180);put('cadeira-espera',285,49,180)
put('pasta-documentos',184,53,90);put('pasta-documentos',302,82,0)
for xx,yy in [(57,150),(360,155),(221,85),(80,53),(318,44)]:put('risco-piso',xx,yy)
put('porta-vidro',224,192);put('balcao-comprido',160,64);put('painel-senha-001',216,18)
put('cartaz-hackeada',163,65);put('campainha',247,70);put('cartaz-suporte',328,17);put('cartaz-reclamacao',320,166,0)
put('planta',25,14);put('planta',438,16);put('bebedouro',439,155);put('lixeira',421,169)
put('sofa',32,80,90);put('sofa',365,31);put('sofa',400,112,90)
for x,y,r in [(88,145,0),(110,148,0),(364,122,90),(364,145,90),(340,34,180)]:put('cadeira-espera',x,y,r)
put('maquina-senhas',119,88)
for y in (112,144):
 for x in range(146,210,16):put('fila-fita',x,y)
put('fila-fita',204,124,90);put('fila-fita',146,148,90)
rng=random.Random(11)
for i in range(18):put(rng.choice(['senha-pisada','papel-amassado']),rng.randrange(107,143),rng.randrange(105,132),rng.choice([0,90,180]))
for n,x,y,r in [('celular',94,128,90),('celular',344,149,0),('copo',230,66,0),('copo',413,143,0),('papel-amassado',325,85,0),('senha-pisada',312,111,90),('papel-amassado',388,174,0),('copo',90,167,0)]:put(n,x,y,r)
put('onix-hatch-preto',44,229)
d=ImageDraw.Draw(s)
for x in range(115,480,64):d.rectangle((x,250,x+31,251),fill=P[8])
for x in range(0,480,32):d.line((x,220,x+15,220),fill=P[7])
sources=[]
for who,fn,x,y,r in [('degustador','parado_pistola.png',251,147,0),('capanga','parado_pistola.png',322,99,180),('gado','parado_sem.png',74,94,90),('capanga','parado_taco.png',47,31,0)]:
 p=GAME/'arte/sprites/claude'/who/fn
 if not p.exists():p=GAME/'arte/sprites/claude'/who/'parado_pistola.png'
 a=Image.open(p).convert('RGBA');s.alpha_composite(a.rotate(r,expand=True,resample=Image.Resampling.NEAREST),(x,y));sources.append(str(p))
s.save(R/'cena-nativa.png');s.resize((1920,1080),Image.Resampling.NEAREST).save(R/'cena-teste.png')
# board shelf packing, all pieces including long counter shown entirely at 4x
board=Image.new('RGB',(1536,1600),P[0]);bd=ImageDraw.Draw(board);font=ImageFont.load_default(size=16);bd.fontmode='1';bd.text((24,20),'ANDAR 1 / CONTAS HACKEADAS / ESTUDO PARA APROVACAO',font=font,fill=P[8]);x=24;y=70;row=0
for m in M:
 a=A[m['id']];w=max(a.width*4+24,230);h=a.height*4+62
 if x+w>1536:x=24;y+=row;row=0
 bd.text((x,y),m['id'],font=font,fill=P[7]);bd.text((x,y+20),str(a.width)+' x '+str(a.height)+' px',font=font,fill=P[5]);b=a.resize((a.width*4,a.height*4),Image.Resampling.NEAREST);board.paste(b,(x,y+46),b);x+=w;row=max(row,h)
board.crop((0,0,1536,y+row+24)).save(R/'prancha.png')
manifest=dict(versao='andar1-v02',escala='1px=1 unidade; tile16; ator32; parede8; porta32',paleta=P,assets=M,personagens_na_cena=sources,nota='Cena de enquadramento 480x270; planta 640x416 do plano exige rolagem. Sem integracao.')
(R/'manifesto.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding='utf8')
lines=['# Andar 1 — Contas hackeadas','','Proposta para aprovação do Henrique. Sem integração, sem personagens novos. Fonte procedural: `_fontes/produzir.py`.','','Leitura: capas e páginas disponíveis dos caps. 1–10 e Ítalo 1O1, em 22 folhas temporárias. Plano completo e refs 025/030 consultados.','','| Imagem | Prompt / especificação | Veredito e motivo |','|---|---|---|']
for m in M:lines.append('| '+m['arquivo']+' | '+m['prompt']+' | '+m['veredito']+' — '+m['motivo']+' |')
lines+=['','## Composições','- prancha.png: todas as peças inteiras a 4x nearest; etiquetas externas.','- cena-teste.png: 1920x1080; cena-nativa.png 480x270 ampliada exatamente 4x nearest; quatro sprites existentes por cima.','- Cena é enquadramento compacto para avaliar escala, não mapa exportado: sala 640x416 exige câmera com rolagem. Centro sul livre e flancos largos ao balcão.','','## Comparação com ref-025 e ref-030','Azul vivo, amarelo de papel, vermelho de fila e verde das plantas quebram a monocromia. Detalhes ficam concentrados perto da máquina e cadeiras. Referências usadas apenas para acabamento, sem recortes.','Ainda abaixo: menor variedade de desgaste e objetos inclinados; iluminação plana; granilite mais regular; carro ainda simplificado. Colisão e navegação não testadas no Godot. Painel e cartazes são peças deitadas para manter câmera de teto.','V01 rejeitada e preservada em _rejeitadas/v01: granilite repetitivo, emendas abertas e atendimento vazio. V02 suaviza o granilite, fecha emendas e acrescenta mesas de apoio. Aprovação artística humana pendente.']
(R/'ENTREGA.md').write_text('\n'.join(lines),encoding='utf8');print('assets',len(M),'GAME',GAME)
