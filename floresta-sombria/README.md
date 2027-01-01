# Floresta Sombria - Etapa 1

Terror de sobrevivência em 3D para Android, feito no Godot 4.3.

## O que esta etapa tem

- Floresta com névoa, 260 árvores e luar fraco
- Cabana abandonada, lago, cemitério e mina abandonada
- Câmera em primeira pessoa
- Controles de toque: metade esquerda anda, metade direita olha
- Lanterna com bateria (botão LANTERNA na tela)
- Barra de bateria na tela

Ainda não tem: lobisomem, inventário, missões, salvamento e Bluetooth. Essas partes vêm nas próximas etapas.

## Como abrir no computador (para testar)

1. Instale o **Godot 4.3** (versão padrão, não precisa ser a de Android).
2. Abra o Godot, clique em **Importar** e escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5** (ou o botão de play). A cena principal é `scenes/main.tscn`.

Controles no computador:
- **WASD**: andar
- **Clique** na tela: prende o mouse para olhar
- **Mouse**: olhar
- **F**: liga e desliga a lanterna
- **ESC**: solta o mouse

## Como gerar o APK para Android

1. No Godot, vá em **Editor → Configurações do editor → Exportar → Android** e preencha o caminho do **Android SDK** e do **JDK 17**.
2. Vá em **Projeto → Instalar Android Build Template**.
3. Vá em **Projeto → Exportar**, clique em **Adicionar… → Android**.
4. Em **Exportar projeto**, escolha onde salvar o APK e clique em **Exportar projeto**.
5. Copie o APK para o celular e instale (ative "instalar apps desconhecidos").

## Estrutura

- `project.godot`: configuração do projeto (tela na horizontal, renderizador mobile)
- `scenes/main.tscn`: cena principal
- `scripts/main.gd`: gera o mundo (terreno, árvores, locais)
- `scripts/player.gd`: movimento, olhar, toque e lanterna
- `scripts/hud.gd`: interface (bateria e botão da lanterna)

## Ajustes fáceis

- Duração da bateria: `BATTERY_USE_PER_SEC` em `scripts/player.gd`
- Número de árvores: `TREE_COUNT` em `scripts/main.gd`
- Velocidade do jogador: `WALK_SPEED` em `scripts/player.gd`
- Sensibilidade do olhar: `TOUCH_LOOK_SENS` e `MOUSE_SENS` em `scripts/player.gd`

## Desempenho

O projeto usa o renderizador mobile, sem sombras (inclusive na lanterna) e com árvores em MultiMesh, para rodar bem em celulares intermediários. Se o aparelho travar, reduza `TREE_COUNT` ou `GRID`.
