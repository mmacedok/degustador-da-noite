# Degustador da Noite | Plano visual

Versão 03 · 17/12/2026 · Henrique autorizou iniciar a geração. Valores de combate ainda em teste de conceito.

**A senha 001 nunca anda.** No térreo parece descaso. No segundo andar a gente descobre onde está todo mundo. No terceiro vê quem manda na comunidade. No quarto descobre quanto custa ser atendido. Na cobertura até o vilão precisa pagar para terminar a própria frase.

## A1 · Prédio do Discord

### Ponto de partida

Os cinco prints mostram piso quadriculado amplo, paredes roxas, iluminação localizada, pontuação e combo no alto à direita, arma embaixo à esquerda e manchas vermelhas extensas. Preservar nitidez, HUD e luz. A prancha e a cena-teste já resolvem mobiliário visto do teto, vidro fino, Onix e monitores. Esperar a revisão colorida em andamento antes de pedir duplicatas. Nas sete referências de jogo, observar a troca de material entre salas, os papéis tortos perto de móveis e o contraste entre interiores e rua. Aplicar esses princípios com desenhos próprios.

Base de leitura em scripts/mapas.gd · SHA-256 59C4352215CCBD90A048C2BDD5D92374FCD582F431662C2036409972D6CD003F. Origem superior esquerda, x para direita, y para baixo. Hoje há Portaria, Moderação, Máquina do Ódio e Cobertura. Proposta de reaproveitamento abaixo. Nenhuma mudança aplicada. Manter as opções das demais áreas da versão 01 ao final.

- Câmera a 90°, quadro 480×270, ladrilho 16×16, contorno 1 px. **I** indica imagem estática pelo Codex em tamanho de jogo. **C** indica desenho e comportamento por código. Medidas propostas em px, inclusive para encaixar peças da prancha. Sem texto fixo nas texturas.
- Separar chão, manchas decorativas, obstáculos, atores e efeitos. # parede com topo de 8 px e base visível em toda a colisão, v vidro 16×4, D porta 16×4, T mesa, R rack, K carro, @ entrada e X saída. Conservar faixa azul nas paredes. Usar no máximo três pequenos grupos de objetos por sala antes da revisão. Deixar tiros, armas, sangue e avisos livres de padrões fortes.
- A1-J **C** Degustador 32×32, único jogável, capacete verde com folha, capa escura, arma laranja, pernas independentes da mira. A1-E1 **C** capangas 32×32 com balaclava e ombros roxos, patrulha de quatro poses, levantam pistola, doze ou MP5K ou recuam o taco. A1-E2 **C** Gado 32×32, camisa creme, coração rosa e corrida de punhos à frente. A1-E4 **C** armas 24×24, corpos comuns 64×64, clarão 8×8 por dois quadros. Exceto os corporativos do Nitro, NPCs propostos fora do combo e da contagem de inimigos, sem arma nem alerta.
- A1-K **I** Onix hatch preto 48×32 com vidro traseiro largo e traseira curta. **C** porta 12×4 em três poses, reflexo, faróis e movimento. Proposta de uma fase por prédio. Entra de ré na vaga sul, freia em 0,7 s, motorista contorna o capô. X internos ligam andares. Depois da cobertura, corte à mesma vaga, vidro ainda quebrado, senha ainda em 001. Sai pela direita em 0,8 s. Pular apresentação ao reiniciar.

### A1-P · 1 · Contas hackeadas | Portaria 640×416

**I** Granilite azul claro #748CA3 com juntas frias, parede marinho #20375D, faixa azul #486DE4 e amarelo de papel #F2CB65. Balcão 160×16 em módulos 32×16, sofá 48×16, dispensador 16×16, divisores 16×4, cartazes 64×16 deitados sobre o tampo, amassados 6×6 e copos 5×5. Concentrar senhas pisadas no pé da máquina. Usar uma ala para a fila em S. Do acesso sul se vê a campainha no centro e os dois desvios de 80 px nas pontas do balcão.

**C** Seis clientes 32×32 em roupas variadas. Um sacode o celular, outro estica a senha 987, uma terceira bate as duas mãos no tampo. Alternar dois a quatro quadros fora de sincronia. Dois atendentes de polo azul e fone branco 32×32 de costas. Um empurra a campainha 6×6 para longe sem virar. Capangas de pistola e taco nas laterais, separados da fila. Painel 48×12 SENHA 001 e cartazes HACKEARAM MINHA CONTA e SUPORTE 24H. A impressora continua cuspindo papel. O painel só pisca.

### A1-V · 2 · Chamada de voz | Antiga Moderação 704×400

**I** Carpete índigo #302650, divisórias azul-violeta #5958A6, vidro ciano #77DDE5 e estofados magenta #AF5087. Mesas 32×16, cadeiras gamer 16×16, cabos 32×16, pizza aberta 16×16 e latas 4×7. Oito lugares em duas equipes de mesas com um corredor central. No tampo superior de 224×32, reservar o trecho central e propor extensão de 16 px ao norte para alojar moldura de 96×48. Conferir espaço antes de mudar a mesa. Alternativa de monitor independente em área livre. Tela inclinada para cima, inteira abaixo do HUD.

**C** Oito jogadores sentados 32×32, camisetas diferentes e arcos de headset, pulsos no teclado, um inclina a cabeça e outro bebe. Ícones de voz 8×8 acendem alternados. Capangas de doze e MP5K circulam pelos flancos. Monitores 18×8 repetem a cor da partida. No telão, campo útil 92×44 com três rotas, rio diagonal, bases azul e vermelha, torres, cinco pontos por time, moldura dourada e minimapa no canto. Letreiro LOL na entrada, queda da última torre, explosão do Nexus e DERROTA. Desenho original sem capturar a interface do jogo. Testar reconhecimento sem o letreiro.

**C** Cada jogador xinga na call. Balões serrilhados 32×12 com $%&*#, #@!% e &*#$ em letras claras de contorno preto. Alternar acima dos oito fones em ondas, com dois ou três visíveis por vez. Na derrota todos xingam juntos por meio segundo. Deslocar os balões para fora do telão e do corredor de tiro. Tiro e vidro quebrado não interrompem ninguém. Só a derrota faz todos recuarem 2 px de uma vez, mãos no fone. Em 1,2 s já entraram em outra fila. Ritmo inspirado no cap. 7 p. 1 e em Ítalo 1O1 pp. 1–3, registrados na leitura da v01.

### A1-M · 3 · Moderadores | Antiga Máquina do Ódio 704×352

**I** Carpete petróleo encardido #244347, grade #25344A, parede de aço #192A3D e manchas oliva #808343. Racks 16×32 nas bordas, estação dupla 64×32, cadeira larga 24×24, caixas de pizza 16×16, embalagens 10×8 e montes 32×16. Deixar uma cadeira vazia com marca no carpete. A trilha de latas leva dela até o primeiro grandalhão. Remover fileiras internas na proposta de layout para abrir dois caminhos de 48 px conectados. Reservar frestas de 16 px apenas como detalhe inacessível ao grandalhão.

**C** Moderadores sentados 32×32, barriga saindo da camiseta, barba pontilhada nas laterais do queixo, cabelo ralo, fone torto. Coçam a barriga e apertam BAN num teclado 12×6. Duas linhas de cheiro 6×12 sobem em três poses e somem. Gados correm pelas laterais. A1-E3 reaproveita a ideia do antigo Gigante Roxo como **RIAN** 48×48, moderador pesado de pele mais morena (base #975B39, luz #C78756), barba irregular e cabelo escuro curto, ombros de 26 px, camiseta roxa esticada, fone grosso e marreta de BAN. Passos lentos com balanço de ombro, para, ergue os braços por 0,45 s, golpeia em arco e fica preso por um instante. O fedor denuncia a aproximação antes da porta.

Proposta para preservar a letalidade do Degustador e dar resistência ao pesado. Dois impactos soltam uma placa de teclado e uma tampa de gabinete do colete. O primeiro tiro desprotegido derruba. Velocidade inicial de teste de metade da de um capanga. Alternativa a decidir com Henrique é resistência direta de três tiros.

### A1-N · 4 · Nitro | Novo mapa proposto 704×400

**I** Mármore creme #D8C9AF de veios discretos, parede de nogueira #503344, carpete vinho #662A50 e acabamento dourado #D9A94A. Mesa oval 160×64 no centro com passagem de 48 px atrás das poltronas 24×24. Quadros inclinados 64×32, jarra 8×12, contratos 16×12, etiquetas 12×8 e maços de recibos 16×16. Duas rotas em torno da mesa. Na primeira metade tudo está alinhado. Na outra os recibos transbordam até a porta.

**C** Seis senhores 32×32 de terno, coroas calvas, costeletas brancas e óculos. Um aponta com caneta, quatro erguem a mão em sequência e o último carimba. **Corporativos vulneráveis**. O Degustador pode matar cada um com um tiro. Sem escolta. A única defesa é jogar notas 8×4 ou tentar comprar o jogador. Um abre a maleta, outro estica um maço e outro oferece cargo. Falas curtas EU TE DOU DINHEIRO / QUER SER ADM? / TE DOU DONO DO SERVIDOR. As notas giram e pousam sem dano, colisão, empurrão, recompensa ou bloqueio de visão. As ofertas nunca pausam a ação nem alteram cargos ou saldo. Ao cair, preservar terno, cabelo e óculos no corpo 64×64. Gráfico 56×24 encolhe a fatia GRÁTIS até virar um risco. Etiquetas aparecem na água, na cadeira e no botão de saída. Na mesa, visor 112×16 alterna SUPORTE 001 — PAGO e GRÁTIS SÓ PAGAR. A placa da saída é piada visual, sem cobrança jogável.

### A1-C · Cobertura | 640×368

**I** Laje azul-noite #384C69, platibanda #182D4D, recorte de luar #91B5D4, cidade 480×270 só além da borda. H gasto 64×64, púlpito 32×16, antenas 16×32, maleta 16×12 e duas pilhas de decretos 16×16 junto à escada. Reservar o centro para a revelação e manter duas rotas de fuga. O chefe substitui o antigo Gigante. Proposta de retirar os capangas durante o duelo.

**A1-B1 · Disfarce.** **I** Peça estática de fachada do robô. Caricatura satírica de Lula em pixel art 32×32, terno escuro, faixa verde e amarela, cabelo e barba brancos recortados ao redor da cabeça. Pose de discurso atrás do púlpito. A fala fictícia surge em tiras de até duas linhas nas pausas. JÁ BANI AS TRANSMISSÕES NO BRASIL / AGORA VOU BANIR O DISCORD / TAXA DE 999% NOS GAMES / VOU ACABAR COM OS GAMES NO BRASIL. **C** carimbos de imposto 24×24 marcam o piso antes do impacto. O alvo é a máquina atrás da fachada estática. Som metálico e faísca 8×8 por impacto. A máquina perde parafusos, tampa lateral, alto-falante e moldura. A barba de encaixe cai junto com o alto-falante que continua repetindo PICANHA. Sem lesão ou sangue humano.

**A1-B2 · Revelação do robô.** A 50% a placa frontal se desprende. Sugestão visual opcional. As luzes comuns apagam por um instante e o contorno da laje acende em ciano #69F4FC e rosa #FA47AD, do púlpito até o robô. **C** Autômato original 48×48 de aço #64788A, mandíbula de grade e dois ombros de impressora. A faixa vira bobina de recibos. Trocar carimbos por feixes de leitura com aviso tracejado e investidas retas. O neon fica nas bordas para distinguir o chão seguro dos ataques. Sem estrobo.

**Desmontagem nas duas fases.** Proposta inicial de 40 acertos de pistola, 20 por fase, barra contínua. A cada 10% perdidos soltar uma peça diferente de 4×4 a 16×12. No segundo estágio soltar bobina, ombreiras e grade. Aos 10% finais o núcleo exposto ainda exige quatro acertos. Ao zerar, só a máquina desmonta. Cada peça gira, quica e fica onde caiu até o fim da luta, sem colisão, abaixo dos personagens e dos avisos. Remover a mesma peça do sprite. Conferir munição e tempo com cada arma antes de fixar a vida. O último recibo é a senha 002. Corte ao térreo ainda em 001.

**Falas de paródia.** Neon pesquisa os memes para MEMES-CHEFE.md. Até a revisão, referências do Henrique adaptadas para a fase 2. Ao disparar o feixe, CY... BER... PICANHA. Quando uma ombreira cai, ASSISTÊNCIA... MEU ROBOZÃO MINHA VIDA. Sugestão original para o último fio de vida, COMPANHEIRO... CONECTE O CARREGADOR. Há [menções públicas ao meme CyberLula](https://nitter.gq/tupinikeebs) e [registros de outubro](https://teapawt.org/_neggata_). Não foi possível confirmar as falas exatas dos vídeos.

## Ordem de produção após aprovação

1. A1-K e base comum **I**. Conferir a segunda leva de pisos, paredes, vidro, portas, Onix, mobiliário e objetos. Completar lacunas. **C** conferir A1-J, E1, E2 e E4 sobre cada piso.
2. A1-P **I** fila, balcão e papelada. **C** clientes, atendentes, senhas e chegada de carro.
3. A1-V **I** estações e moldura. **C** testar primeiro o telão a 96×48, depois monitores, voz e reação coletiva.
4. A1-M **I** racks e lixo. **C** testar A1-E3, passagem, armadura, golpe e leitura das linhas de cheiro antes de distribuir NPCs.
5. A1-N **I** sala e mesa. **C** diretores, votação, gráfico, etiquetas, notas arremessadas, ofertas e corpos.
6. A1-C **I** laje e púlpito. **I** A1-B1 como fachada fixa destacável. **C** falas, ricochetes, revelação mecânica, A1-B2, ataques e retorno ao Onix.

## Critérios de revisão futura

Revisar por andar no jogo a 480×270 sem zoom e em movimento. A 118 px/s, atravessar 32 px leva 0,27 s. Com raio de 5,5 px sobram 5 px num vão de 16. Não ocupar portas com móveis. Conferir a colisão real do pesado nas curvas e a leitura do aviso antes do golpe. Verificar saída, HUD, silhueta armada e piada sem som, inclusive após combate. Registrar ID, versão, prompt ou especificação, captura nativa, veredito e motivo. Separar rejeitadas e preservar a aprovada. Não criar cartão. Nenhum mapa ou asset produzido nesta revisão.

## Decisões abertas

- Um prédio corresponde a uma fase com uma chegada e uma saída de Onix?
- Clientes e funcionários desarmados ficam imunes, sem bloquear passagem nem contar no combo?
- O pesado perde duas placas antes do tiro fatal ou aguenta três tiros diretamente?

## Áreas 2 a 5 · Escolhas independentes

As referências indicam a origem visual. As missões são invenções para o jogo. Mesma escala de atores, portas e piso da A1. Cada linha propõe uma peça de cenário exclusiva e uma ação pequena que dá vida ao lugar.

| Área | Opção e referência | Paleta | Cena e produção |
|---|---|---|---|
| 2A | Sabor Caseiro · caps. 1–2 | `#793C30` `#D99854` `#F5DBAA` | Restaurante em plena quarta-feira. **I** toalha xadrez 64×32. **C** prato 14×14 com carta encharcada de molho, esteira de pratos 96×16 |
| 2B | Estacionamento abandonado · cap. 3 | `#192631` `#41625D` `#D6C48C` | Faixas apagadas e poças que refletem a lua. **I** asfalto rachado 64×64. **C** cancela 48×4 que só abre depois que todo mundo passou |
| 3A | Toradolândia · caps. 6 e 8 | `#142D35` `#32837C` `#C48B4F` | A base secreta em São João do Butico recebe uma visita. **I** esqueleto em exposição 80×48. **C** alçapão de mola 32×32 e console 64×16 inundado de convites |
| 3B | Baile do agente 1O1 · spin-off pp. 12–17 | `#103B35` `#8A273B` `#E0B65E` | Salão de gala com rota de serviço atrás do luxo. **I** mosaico de mármore 96×96. **C** passadeira 32×16 modular e convite 16×8 carimbado na entrada |
| 4A | Fábrica Mundial de Macarronada · cap. 9 pp. 10–19 | `#422C28` `#B75128` `#E8B960` | Produção industrial que alimenta o mundo. **I** caldeirão 80×80. **C** correia 16×16 e almôndegas 8×8 perfeitamente espaçadas até aparecer uma quadrada |
| 4B | Laboratório da descoberta · cap. 10 pp. 21–28 | `#18263D` `#528F98` `#EBBB67` | Do microscópio ao cosmos, tudo vira massa. **I** projeção orbital 112×80. **C** lâmina 24×16 e hélice 32×32 que se enrola num garfo |
| 5A | Mansão do Inominável · caps. 4 e 10, spin-off pp. 28–34 | `#21192F` `#673780` `#BF9256` | Pedra, biblioteca e a mesa de investigação. **I** mural de recortes 96×64 deitado sobre a mesa. **C** notebook 20×12 com o mesmo aviso do Discord da A1 |
| 5B | Quarta-feira de cinzas · cap. 10 pp. 29–37 | `#19253B` `#554640` `#D67938` | Ruína silenciosa na borda da cratera. **I** desfiladeiro 480×128 além do limite jogável. **C** cinzas 1×2 e estojo de munição 8×3. O Onix espera no trecho intacto da estrada |

**Minha sequência para discutir** é 2A → 3B → 4A → 5A. O jogador encontra a macarronada no prato antes de descobrir a escala da fábrica. No fim, uma única notificação na mansão traz de volta o prédio inteiro do Discord.
