# Degustador da Noite

Jogo de ação top-down com o Degustador da Noite, dos gibis do Enzo Games. Feito no Godot 4.7.

## Rodar

Abra a pasta no Godot 4.7.2 e rode `main.tscn`, ou:

```
Godot_v4.7.2-stable_win64.exe --path . --windowed
```

Controles: WASD anda, mouse mira, clique ataca, botão direito pega ou arremessa arma, Espaço executa, R recomeça, F11 tela cheia.

## Coop online

No título, **COOP ONLINE** (ou C): um cria a sala e manda o código de 5 letras (botão Copiar); o
outro escolhe **Entrar na sala** e cola. A partida vai direto entre os dois por WebRTC (extensão
`addons/webrtc_native`, Windows e Linux de 64 bits); o código da sala e a conversa inicial passam pelo
Worker `degustador-salas` da Cloudflare (`servidor/salas`, publicado com `wrangler deploy`).

- O anfitrião (P1) simula tudo; o convidado move o próprio personagem na hora e o anfitrião confere.
- Fogo amigo sempre ligado (bala e golpe com arma; arma arremessada e soco não ferem o parceiro).
- Se um cai, o outro tem 30 s para chegar à saída da subfase (no chefe, para matá-lo) e o parceiro
  volta; a tela avermelha e ganha veias. Acabou o tempo: ataque cardíaco. Os dois caídos: recomeça.
- TURN de reserva (para redes que bloqueiam conexão direta): crie uma chave TURN no painel da
  Cloudflare (Realtime > TURN) e, em `servidor/salas`, rode `wrangler secret put TURN_ID` e
  `wrangler secret put TURN_TOKEN`. Sem isso o Worker entrega só STUN.

## Teste

Um robô invencível joga todos os andares com sementes fixas:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://test/robo.gd -- --teste
```

Regras do coop, sem rede:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://test/regras_coop.gd
```

Coop de verdade, com duas instâncias na mesma máquina (o anfitrião grava o código no arquivo):

```
godot --headless --path . --script res://test/coop.gd -- --anfitriao=/tmp/codigo.txt
godot --headless --path . --script res://test/coop.gd -- --convidado=/tmp/codigo.txt
```

## Pastas

- `scripts/`: jogo (`jogo.gd`), HUD, cenário, sangue, armas, mapas, personagens, som; coop
  (`coop.gd` sincronia, `rede.gd` conexão, `menu_coop.gd` telas).
- `servidor/salas/`: Worker da Cloudflare que cria as salas do coop.
- `shaders/`: fundo animado e tratamento da tela.
- `tools/sprites/`: geradores dos sprites em Python (Pillow).
- `arte/sprites/`: sprites gerados; `arte/cenario/`: pisos, paredes e objetos; `arte/_planejamento/`: plano visual.
