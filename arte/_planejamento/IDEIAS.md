# Ideias para aplicar

## Personagens jogáveis
- Principais: Degustador, Superkid, Enzo Games, Italolol e Hatsune Neves.
- Seletor de personagem com as cabeças deles, como no Hotline Miami 2.
- Cada um tem uma habilidade especial, usada com a tecla F. A execução continua no espaço.

## Habilidades

### Degustador: vírgularangue
- Batarangue em formato de vírgula.
- Vai a uma distância curta e volta.
- Causa 0,5 de dano: precisa acertar na ida e na volta para matar de uma vez só.
- Se bater na parede, fica preso, e o Degustador tem que ir buscar.
- Não conta como arma normal do jogo.

### Superkid: onda de aura
- Derruba todos os inimigos dentro de uma área em volta dele.
- Recarga de 20 s entre ondas.

### Italolol: spywatch
- Fica invisível por um tempo.
- A carga volta aos poucos.
- Se drenar 100%, só dá para usar de novo quando recarregar 100%.

### Hatsune Neves: bomba de música
- Lança uma bolinha que vira uma versão holográfica dançando, que distrai os inimigos.
- Só 3 por fase.

### Enzo Games: 3 de vida
- Aguenta 3 de dano; os outros personagens têm 1. Sem habilidade no F.

## História e fases

Regra de todas as fases: o personagem da fase é obrigatório. Só dá para trocar ao rejogar, depois de vencer.

### Prólogo: casa do Degustador
- Degustador em casa, só de cueca, capacete e capa.
- Recebe uma ligação sobre a emergência no prédio do Discord.
- O jogador clica para equipar a armadura, pegar o vírgularangue etc., como no Hotline Miami.
- Depois vai para a fase 1.

### Fase 1: prédio do Discord
- A fase e as subfases já estão planejadas.
- Termina com o boss derrotado e uma ligação do Italolol: a Toradolândia foi invadida.

### Fase 2: Toradolândia invadida
- 6 ou 7 levels, jogando com o Italolol, que chega numa moto Pop 100.
- Objetivo: invadir a base e derrotar todos os cultistas.
- Inimigos: cultistas secretos do PlayStation, de túnicas azuis e brancas.
- Motivo da invasão: notaram o grande acúmulo de parafernálias do Xbox na Toradolândia e vieram fazer um ritual de limpeza.
- Visual: tema Toradolândia, com runas em forma dos botões do PlayStation.
- Perto do final, os cultistas fazem um ritual para invocar o boss.

### Fase 3: show do Hatsune Neves
- Prólogo: Neves no palco, dançando e cantando como a Hatsune Miku para milhares de fãs. No fim do show tentam sequestrá-lo, e ele escapa com o holograma. Serve de tutorial.
- Subfases 1 a 3: do palco ao backstage.
- Subfases 4 e 5: área dos fãs, gift shops etc.
- Transição da fase 2: "Enquanto isso, no show da Hatsune Neves".
- Inimigos: padrão, de capuz e balaclava preta, alguns com camisa comprada no show. 4% têm o cabelo da Miku (easter egg).
- Boss: Homem Brinquedo. Moreno, laterais raspadas, topete, adora ser super popular. Henrique vai mandar fotos de inspiração.

### Boss da fase 2: ataques pelos botões
- △ atira em três direções, ○ abre um anel que se expande, ✕ marca o chão antes de explodir, □ levanta paredes.
- A invisibilidade do Italolol serve para chegar nele sem ser visto.

### Boss da fase 3: Homem Brinquedo
- Ele não é atacado diretamente: a vida dele são os fãs, e o jogador ataca só os fãs.
- Os ataques dele usam os fãs como descartáveis, inclusive como projéteis.
- Quando os fãs acabam, ele foge de helicóptero.

## Em aberto
- Fases 4 em diante (Henrique vai pensar).
- Fase 3: se o holograma atrai os fãs na luta do boss.
- Fase 2: quem é o boss (Henrique vai decidir).
- Superkid: raio da onda e tempo que os inimigos ficam caídos.
- Italolol: duração da carga cheia, tempo de recarga e se atacar tira a invisibilidade.
- Hatsune Neves: quanto tempo o holograma dura.

## Coop online
Obrigatoriamente pela internet e simples: **Coop → Criar sala** mostra um código curto com botão Copiar; o amigo usa **Coop → Entrar** e cola o código. Sem roteador, conta ou outro programa.

Passos, em ordem:
1. Definir as regras: personagem do segundo jogador e o que acontece quando um morre.
2. Separar o jogo para dois jogadores (hoje `jogo.gd` supõe um só), antes dos especiais.
3. Host manda no jogo; o convidado move o próprio personagem na hora e o host confere. Testar com atraso simulado.
4. Conexão WebRTC (extensão do Godot) com serviço de código de sala na Cloudflare e TURN de reserva.
5. Telas de Coop e erros claros ("Código errado", "Sala cheia").
6. Exportar o jogo e testar em dois PCs em redes diferentes.

### Regras do coop (aprovadas)
- Fogo amigo sempre ligado. Cada um tem sua arma; arma arremessada no parceiro não faz nada.
- Se um morrer, o outro tem 30 s para chegar à próxima subfase (no boss, para matá-lo), e o amigo revive. A tela avermelha e ganha veias aos poucos; se o tempo acabar, o vivo tem um ataque cardíaco.
- P1 e P2 escolhem entre os personagens já liberados, iguais ou diferentes.
- Assumido: morte dos dois ou ataque cardíaco reinicia a subfase; arma do chão é de quem pegar primeiro; pontos e combo são da dupla; inimigos e boss iguais aos do solo.
- Bateria completa de testes e versão Windows: quando o Henrique estiver em casa.

## Desempenho (obrigatório)
- O jogo final roda a 60 FPS, sem perder qualidade. A cada grande atualização, otimizar mais.
