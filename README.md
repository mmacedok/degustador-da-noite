# Degustador da Noite

Jogo de ação top-down com o Degustador da Noite, dos gibis do Enzo Games. Feito no Godot 4.7.

## Rodar

Abra a pasta no Godot 4.7.2 e rode `main.tscn`, ou:

```
Godot_v4.7.2-stable_win64.exe --path . --windowed
```

Controles: WASD anda, mouse mira, clique ataca, botão direito pega ou arremessa arma, Espaço executa, R recomeça, F11 tela cheia.

## Teste

Um robô invencível joga todos os andares com sementes fixas:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://test/robo.gd -- --teste
```

## Pastas

- `scripts/`: jogo (`jogo.gd`), HUD, cenário, sangue, armas, mapas, personagens, som.
- `shaders/`: fundo animado e tratamento da tela.
- `tools/sprites/`: geradores dos sprites em Python (Pillow).
- `arte/sprites/`: sprites gerados; `arte/cenario/`: pisos, paredes e objetos; `arte/_planejamento/`: plano visual.
