# Tales of Aurora — The Game

**Tales of Aurora** é um RPG 2D desenvolvido no **Godot 4.7**, com estética de pixel art e duas partes principais de gameplay:

- **Exploração em mapa**, com movimentação livre, colisões, NPCs, diálogos e inimigos;
- **Combate tático em grade**, com movimentação por casas, turnos, ataque, defesa, dano, vitória e derrota.

O projeto também possui uma configuração de **exportação para Web**, permitindo que o jogo seja executado posteriormente como uma demo no site de Tales of Aurora.

---

# 🎮 Visão geral do jogo

O jogo atualmente funciona através de um fluxo principal:

```text
Exploração
    │
    ├── movimentação do Forácio
    ├── interação com NPCs
    ├── diálogos
    └── contato com inimigo
             │
             ▼
       Preparação do encontro
             │
             ▼
       Cena de combate
             │
             ├── movimentação na grade
             ├── ataque
             ├── defesa
             └── turnos dos inimigos
                    │
             ┌──────┴──────┐
             ▼             ▼
          Vitória        Derrota
             │
             ▼
       Retorno ao mapa
```

O estado do encontro é mantido pelo `GerenciadorJogo`, permitindo que o mundo saiba qual inimigo iniciou a batalha e qual inimigo já foi derrotado.

---

# 🧰 Tecnologias

- **Godot 4.7**
- **GDScript**
- **Godot Compatibility / GL Compatibility**
- **Pixel Art**
- **TileMapLayer**
- **CharacterBody2D**
- **AnimatedSprite2D**
- **Sprite2D**
- **CanvasLayer**
- **Resources `.tres`**
- **Exportação Web / WebAssembly**

---

# ⚙️ Configuração do projeto

As principais configurações estão em:

```text
project.godot
```

## Motor

O projeto está configurado para:

```text
Godot 4.7
Renderer: GL Compatibility
```

A cena principal é definida pelo próprio `project.godot`.

---

# 🖥️ Resolução e pixel art

A resolução lógica utilizada pelo jogo é:

```text
640 × 360
```

com proporção:

```text
16:9
```

O projeto utiliza:

```text
Stretch Mode: viewport
Scale Mode: integer
```

A escala inteira ajuda a preservar a aparência do pixel art quando o jogo é ampliado.

Os sprites utilizados pelo projeto também são configurados com filtro:

```text
Nearest
```

para evitar interpolação e borrões.

---

# 📁 Estrutura do projeto

```text
Tales of Aurora/
│
├── assets/
│   ├── cenarios/
│   │   ├── cidade-combate.png
│   │   ├── tilemap_packed.png
│   │   └── tileset_principal.tres
│   │
│   └── personagens/
│       ├── foracio/
│       ├── lin-vin/
│       ├── robersvaldo/
│       ├── ursula/
│       ├── inimigos/
│       ├── combate/
│       ├── retratos/
│       ├── Hayate/
│       ├── Sota/
│       └── Sr. Pu Terrier/
│
├── cenas/
│   ├── combate/
│   ├── exploracao/
│   ├── inimigos/
│   ├── interface/
│   ├── personagens/
│   └── sistemas/
│
├── dados/
│   ├── foracio.tres
│   ├── linvin.tres
│   ├── robersvaldo.tres
│   └── ursula.tres
│
├── documentacao/
│   └── versoes_anteriores/
│
├── scripts/
│   ├── combate/
│   ├── exploracao/
│   └── sistemas/
│
├── export_presets.cfg
├── project.godot
├── icon.svg
└── README.md
```

A pasta `.godot/`, quando criada pelo editor, é apenas cache local do Godot e não precisa ser distribuída ou versionada.

---

# 🌎 Sistema de exploração

A cena principal de exploração é:

```text
cenas/exploracao/mundo.tscn
```

Ela contém:

- terreno baseado em `TileMapLayer`;
- objetos do cenário;
- Forácio;
- NPCs;
- inimigos;
- sistema de retorno ao mundo;
- câmera do jogador.

O mapa atualmente possui três inimigos reutilizando a mesma cena:

```text
cenas/inimigos/inimigo_mapa.tscn
```

---

# 🐱 Forácio

A cena do jogador é:

```text
cenas/personagens/jogador.tscn
```

e seu comportamento está em:

```text
scripts/exploracao/jogador.gd
```

O Forácio é um `CharacterBody2D`.

## Movimentação

A velocidade atual é configurada no script:

```gdscript
@export var velocidade: float = 90.0
```

A movimentação utiliza:

```gdscript
Input.get_vector()
```

e:

```gdscript
move_and_slide()
```

Isso permite movimentação nos eixos horizontal e vertical respeitando as colisões físicas.

## Animações

O jogador utiliza:

```text
AnimatedSprite2D
```

com animações para:

```text
andar_cima
andar_baixo
andar_esquerda
andar_direita
```

A direção da animação é escolhida de acordo com a direção predominante do movimento.

Quando o jogador para:

- a animação é interrompida;
- o frame inicial da direção atual é mantido.

---

# 🚧 Colisões do mapa

Um dos sistemas importantes do projeto está em:

```text
scripts/exploracao/mundo.gd
```

Esse script cria **colisões de fallback** para os objetos da camada:

```text
Objetos
```

A lógica verifica cada célula utilizada pelo `TileMapLayer`.

Se o tile já possui uma colisão configurada no `TileSet`, nenhuma colisão extra é criada.

Caso contrário, o sistema cria automaticamente:

```text
StaticBody2D
└── CollisionShape2D
```

com um:

```text
RectangleShape2D
```

do tamanho do tile.

Isso evita que objetos colocados no mapa fiquem atravessáveis apenas porque não possuem uma forma de colisão manual no TileSet.

---

# 👾 Inimigos do mapa

A cena reutilizável dos inimigos é:

```text
cenas/inimigos/inimigo_mapa.tscn
```

Seu script:

```text
scripts/exploracao/inimigo_mapa.gd
```

Cada inimigo possui:

- `CharacterBody2D`;
- sprite;
- colisão física;
- `Area2D` de contato.

## Patrulha

O inimigo realiza uma patrulha horizontal.

As principais configurações são:

```gdscript
@export var velocidade: float = 25.0
@export var distancia_patrulha: float = 32.0
```

A posição inicial é armazenada e o inimigo alterna entre direita e esquerda quando chega aos limites da patrulha.

## Encontro

Quando a área de contato detecta o jogador:

1. O encontro é marcado como ativado;
2. O inimigo para;
3. A posição do Forácio é armazenada;
4. O ID do inimigo é enviado ao `GerenciadorJogo`;
5. A cena de combate é carregada.

O combate é iniciado usando:

```gdscript
get_tree().call_deferred(
    "change_scene_to_file",
    caminho_cena_combate
)
```

O uso de `call_deferred()` evita realizar a troca de cena diretamente durante o processamento do sinal de colisão.

---

# 🐧 Pinguins inimigos

Os inimigos do jogo atualmente utilizam sprites de **pinguim**.

## Mapa

Sprites:

```text
assets/personagens/inimigos/pinguim_mapa_3x4_96px.png
```

O spritesheet possui:

```text
3 colunas × 4 linhas
```

As linhas são utilizadas para representar as direções da movimentação.

O sistema utiliza sprites próprios para direita e esquerda em vez de depender de `flip_h`.

## Combate

Sprite:

```text
assets/personagens/inimigos/pinguim_combate.png
```

O spritesheet utilizado no combate possui:

```text
4 × 4 frames
```

A implementação atual utiliza os quatro primeiros frames para uma animação de idle e mantém os demais frames disponíveis para os estados de combate.

Os sprites são configurados com:

```gdscript
sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
```

e recebem escala específica para se encaixar visualmente na grade.

---

# 💬 Sistema de NPCs

A cena-base dos NPCs é:

```text
cenas/personagens/npc_base.tscn
```

Script:

```text
scripts/exploracao/npc_base.gd
```

A cena-base possui:

```text
StaticBody2D
├── Sprite2D
├── CollisionShape2D
├── AreaInteracao
│   └── CollisionShape2D
└── TextoInteracao
```

Isso permite reutilizar a mesma estrutura para diferentes NPCs.

---

# 🗣️ Sistema de diálogo

O sistema de diálogo está em:

```text
scripts/sistemas/dialogo.gd
```

e sua interface em:

```text
cenas/interface/dialogo.tscn
```

O sistema é registrado como **Autoload**:

```text
DialogoUI
```

Isso permite que diferentes personagens acessem o mesmo sistema global de diálogo.

## Recursos do diálogo

O sistema possui:

- nome do personagem;
- retrato;
- texto;
- efeito de digitação;
- avanço de fala;
- escolhas;
- navegação entre etapas;
- estado global de diálogo.

Durante um diálogo, o jogador fica impedido de se movimentar.

Isso é controlado através de:

```gdscript
DialogoUI.em_dialogo
```

---

# 🐶 Sr. Pu Terrier

O Sr. Pu Terrier possui uma implementação própria:

```text
cenas/personagens/sr__pu_terrier.tscn
scripts/exploracao/sr__pu_terrier.gd
```

Além da interação padrão de NPC, ele possui:

- retrato próprio;
- retrato do Forácio;
- diálogo específico;
- roteiro próprio.

Ele é atualmente um dos principais exemplos de utilização do sistema de diálogo.

---

# 👥 Hayate e Sota

O mapa também possui:

```text
Hayate
Sota
```

Ambos utilizam a cena-base de NPC:

```text
cenas/personagens/npc_base.tscn
```

e substituem o sprite padrão pelo sprite correspondente.

Isso demonstra a reutilização da arquitetura de NPCs.

---

# 🧑‍🤝‍🧑 Sistema de Party

O gerenciamento do grupo está em:

```text
scripts/sistemas/gerenciador_party.gd
```

com a cena:

```text
cenas/sistemas/gerenciador_party.tscn
```

Ele é registrado como Autoload:

```text
Party
```

A party atualmente possui dados para:

- Forácio;
- Lin Vin;
- Robersvaldo;
- Ursula.

O gerenciador é responsável por:

- obter atributos;
- obter vida;
- causar dano;
- curar;
- restaurar a equipe;
- verificar se um membro está vivo;
- reagir à alteração de vida;
- registrar derrotas.

---

# 📊 Dados dos personagens

Os atributos são separados da lógica através de `Resource`.

Os recursos estão em:

```text
dados/
```

e utilizam:

```text
scripts/sistemas/dados_personagem.gd
```

Isso permite separar:

```text
Dados do personagem
        ↓
Resource .tres
        ↓
Gerenciador da Party
        ↓
Sistema de combate
```

Os valores podem ser alterados diretamente nos recursos `.tres` sem precisar modificar a lógica principal do combate.

---

# ⚔️ Sistema de combate tático

A batalha principal está em:

```text
cenas/combate/combate.tscn
```

Script principal:

```text
scripts/combate/combate.gd
```

A cena é organizada aproximadamente assim:

```text
Combate
├── Fundo
├── Campo
│   ├── Grade
│   ├── Aliados
│   │   ├── Foracio
│   │   ├── LinVin
│   │   ├── Robersvaldo
│   │   └── Ursula
│   ├── Inimigos
│   ├── EfeitosCombate
│   └── AnimacoesCombate
├── Camera2D
└── InterfaceCombate
```

Essa separação permite manter:

- lógica;
- personagens;
- grade;
- efeitos;
- animações;
- interface

em componentes diferentes.

---

# 🟦 Grade tática

A grade é controlada por:

```text
scripts/combate/grade.gd
```

Ela possui:

```text
8 colunas
6 linhas
```

Cada casa utiliza:

```text
largura: 48 px
altura: 24 px
inclinação: 10 px
```

A grade é desenhada manualmente no `_draw()`.

As casas possuem formato de paralelogramo para produzir a aparência oblíqua.

A função:

```gdscript
centro_casa()
```

calcula o centro visual de cada casa e é utilizada por outros sistemas para posicionar os personagens.

---

# 🧭 Movimentação na batalha

O script:

```text
scripts/combate/aliados.gd
```

controla a movimentação dos personagens aliados.

O sistema:

1. Seleciona um personagem;
2. Obtém seu atributo de movimento;
3. Calcula as casas alcançáveis;
4. Destaca essas casas;
5. Permite selecionar um destino;
6. Constrói o caminho;
7. Anima a movimentação;
8. Marca o movimento como realizado.

A movimentação utiliza quatro direções:

```text
cima
baixo
esquerda
direita
```

O sistema também verifica:

- limites da grade;
- aliados vivos;
- inimigos vivos;
- casas ocupadas.

Aliados derrotados não bloqueiam a movimentação.

---

# 🗺️ Caminho de movimentação

O sistema de aliados mantém um dicionário de casas anteriores:

```gdscript
anteriores
```

Isso permite reconstruir o caminho escolhido.

A implementação atual foi projetada para movimentação em linha, sem realizar curvas durante o cálculo do alcance.

---

# 🗡️ Ataque

O combate possui um modo específico de ataque.

O fluxo é:

```text
Selecionar aliado
      ↓
Atacar
      ↓
Selecionar inimigo válido
      ↓
Verificar alcance
      ↓
Calcular dano
      ↓
Aplicar dano
      ↓
Executar animação/efeito
```

O script principal do combate controla:

```text
modo_ataque
```

e utiliza funções como:

```text
tentar_atacar_no_clique()
atacar_aliado()
causar_dano()
```

---

# 🛡️ Defesa

Os aliados possuem uma ação de defesa.

O estado da defesa é armazenado no sistema de combate:

```gdscript
defesas_ativas
```

A defesa influencia a resolução dos ataques recebidos durante o turno dos inimigos.

---

# 🔄 Sistema de turnos

O combate controla:

```gdscript
rodada
```

e diferencia:

```text
Turno dos aliados
Turno dos inimigos
```

Durante o turno dos aliados, os personagens podem realizar suas ações.

Ao finalizar a rodada:

1. O jogo verifica condições de vitória/derrota;
2. Os inimigos executam seus turnos;
3. Os inimigos escolhem alvos;
4. Os inimigos podem se movimentar;
5. Os inimigos podem atacar;
6. O controle retorna aos aliados.

O botão principal da interface é:

```text
Fim do turno
```

---

# 🤖 IA dos inimigos

O comportamento dos inimigos é implementado em:

```text
scripts/combate/combate.gd
```

A função principal é:

```text
executar_turno_dos_inimigos()
```

O sistema procura aliados válidos e escolhe alvos dentro das possibilidades de ataque.

Entre as funções utilizadas estão:

```text
escolher_alvo_em_alcance()
distancia_aliado_mais_proximo()
```

Isso fornece aos inimigos um comportamento automático durante seus turnos.

---

# ❤️ Vida e dano

O sistema de atributos de combate está em:

```text
scripts/sistemas/atributos_combate.gd
```

e o gerenciamento geral da party em:

```text
scripts/sistemas/gerenciador_party.gd
```

O fluxo básico é:

```text
Ataque
  ↓
Ataque bruto
  ↓
Defesa do alvo
  ↓
Dano aplicado
  ↓
Atualização da vida
  ↓
Verificação de derrota
```

O `GerenciadorParty` possui funções para:

```text
obter_vida()
causar_dano()
curar_membro()
restaurar_vida()
membro_esta_vivo()
```

---

# 💥 Efeitos de combate

Os efeitos estão separados em:

```text
scripts/combate/efeitos_combate.gd
```

Entre os efeitos existentes estão:

- números de dano;
- animação de desaparecimento do número;
- piscar do personagem ao receber impacto.

O efeito de impacto preserva a cor original do alvo e aplica temporariamente uma tonalidade avermelhada.

Isso permite reutilizar o mesmo sistema em diferentes personagens.

---

# 🗡️ Animações de ataque

As animações específicas dos ataques dos aliados são controladas por:

```text
scripts/combate/animacoes_combate.gd
```

Atualmente existem folhas específicas para:

- Forácio;
- Lin Vin.

O sistema cria `SpriteFrames` automaticamente a partir de spritesheets em uma grade:

```text
3 colunas × 4 linhas
```

As quatro linhas representam:

```text
baixo
esquerda
direita
cima
```

Cada ataque possui três frames.

Em vez de substituir permanentemente o sprite original, o sistema cria um:

```text
AnimatedSprite2D
```

temporário sobre o personagem.

Depois que a animação termina:

1. O sprite original volta a aparecer;
2. A animação temporária é removida.

Isso mantém a movimentação normal do personagem separada da animação de ataque.

---

# 🏆 Vitória e derrota

O sistema de combate verifica continuamente as condições da batalha.

A vitória ocorre quando:

```text
todos os inimigos foram derrotados
```

A derrota ocorre quando:

```text
todos os aliados foram derrotados
```

O `GerenciadorJogo` registra as vitórias e mantém o estado dos inimigos derrotados.

---

# 🔁 Retorno ao mundo

O sistema responsável pelo estado entre as cenas é:

```text
scripts/sistemas/gerenciador_jogo.gd
```

Ele armazena informações como:

```text
posicao_retorno_mundo
id_inimigo_encontro
batalha_iniciada_por_encontro
inimigos_derrotados
```

Quando o jogador vence uma batalha iniciada por um inimigo do mapa, o sistema consegue:

1. registrar a vitória;
2. guardar o inimigo derrotado;
3. retornar ao mundo;
4. restaurar a posição do jogador;
5. impedir que o mesmo inimigo seja tratado como um novo encontro.

Esse sistema é importante para conectar as duas partes principais do jogo:

```text
Exploração ↔ Combate
```

---

# 🧠 Autoloads

O projeto utiliza quatro sistemas globais:

| Autoload | Função |
|---|---|
| `DialogoUI` | Sistema global de diálogos |
| `Party` | Gerenciamento dos personagens da equipe |
| `MenuParty` | Interface da party |
| `GerenciadorJogo` | Estado global entre exploração e combate |

Eles estão definidos em:

```text
project.godot
```

---

# 👥 Menu da Party

A interface da party está em:

```text
cenas/interface/interface_party.tscn
```

e:

```text
scripts/sistemas/interface_party.gd
```

O menu apresenta os personagens da equipe em cartões.

Ele utiliza informações do `Party` para atualizar:

- nome;
- classe;
- vida;
- estado do personagem.

A abertura pode ser realizada pela ação:

```text
abrir_party
```

---

# 🎮 Controles

Os comandos são definidos no `project.godot`.

## Exploração

| Ação | Tecla |
|---|---|
| Mover para cima | `W` / `↑` |
| Mover para baixo | `S` / `↓` |
| Mover para esquerda | `A` / `←` |
| Mover para direita | `D` / `→` |
| Interagir | `E` |
| Confirmar | `Enter` / `Espaço` |
| Cancelar | `Esc` |
| Abrir Party | `M` / `Page Up` |

## Combate

A batalha utiliza principalmente o **mouse** para:

- selecionar aliados;
- selecionar casas;
- selecionar inimigos;
- escolher ações.

A interface possui ações como:

```text
Atacar
Defender
Fim do turno
```

---

# 🌐 Exportação para Web

O projeto possui um preset Web em:

```text
export_presets.cfg
```

O preset se chama:

```text
Web
```

e gera:

```text
export_web/index.html
```

## Configuração atual

O preset utiliza:

```text
Renderer: Compatibility
Thread support: desativado
Canvas resize policy: 2
Focus canvas on start: ativado
```

O projeto também está preparado para exportar todos os recursos necessários.

---

# 🖥️ Como exportar para Web

No Godot:

```text
Projeto
   ↓
Exportar
   ↓
Web
   ↓
Exportar Projeto
```

O resultado será criado em:

```text
export_web/
```

O arquivo principal será:

```text
export_web/index.html
```

Para integrar a demo ao site de Tales of Aurora, deve-se utilizar **o conteúdo da exportação Web**, e não o projeto Godot inteiro.

---

# 🌍 Integração com o site

A exportação Web deste projeto é utilizada pelo site de Tales of Aurora.

No site, a demo é carregada em um `iframe` apontando para:

```text
demo/index.html
```

O site também possui:

- abertura da demo em modal;
- tela cheia;
- abertura em nova aba;
- carregamento sob demanda;
- descarregamento da demo ao fechar.

Portanto, o fluxo é:

```text
Projeto Godot
      ↓
Exportação Web
      ↓
demo/
      ↓
Site Tales of Aurora
      ↓
iframe
      ↓
Jogo no navegador
```

---

# 🧪 Testando o projeto

## Executar no Godot

1. Abra o **Godot 4.7**.
2. Importe o projeto através do `project.godot`.
3. Aguarde o carregamento dos recursos.
4. Execute com:

```text
F5
```

## Testar a exportação Web

A versão Web deve ser executada através de um servidor HTTP.

Não é recomendado abrir diretamente:

```text
file:///.../index.html
```

Use um servidor local para testar a exportação.

---

# 🛠️ Onde alterar cada sistema

| Necessidade | Arquivo principal |
|---|---|
| Movimentação do Forácio | `scripts/exploracao/jogador.gd` |
| Mapa | `cenas/exploracao/mundo.tscn` |
| Colisões automáticas dos objetos | `scripts/exploracao/mundo.gd` |
| Inimigos do mapa | `scripts/exploracao/inimigo_mapa.gd` |
| Cena dos inimigos | `cenas/inimigos/inimigo_mapa.tscn` |
| NPCs | `scripts/exploracao/npc_base.gd` |
| Sr. Pu Terrier | `scripts/exploracao/sr__pu_terrier.gd` |
| Diálogos | `scripts/sistemas/dialogo.gd` |
| Party | `scripts/sistemas/gerenciador_party.gd` |
| Dados dos personagens | `dados/*.tres` |
| Estado entre cenas | `scripts/sistemas/gerenciador_jogo.gd` |
| Grade | `scripts/combate/grade.gd` |
| Aliados no combate | `scripts/combate/aliados.gd` |
| Lógica da batalha | `scripts/combate/combate.gd` |
| Inimigos da batalha | `scripts/combate/inimigos.gd` |
| Efeitos | `scripts/combate/efeitos_combate.gd` |
| Ataques animados | `scripts/combate/animacoes_combate.gd` |
| Interface da Party | `scripts/sistemas/interface_party.gd` |
| Configuração do projeto | `project.godot` |
| Exportação Web | `export_presets.cfg` |

---

# ➕ Como adicionar um novo inimigo no mapa

A cena dos inimigos é reutilizável:

```text
cenas/inimigos/inimigo_mapa.tscn
```

Para adicionar outro inimigo ao mapa:

1. Abra `cenas/exploracao/mundo.tscn`;
2. Instancie `inimigo_mapa.tscn`;
3. Defina sua posição;
4. Defina um `id_inimigo` diferente;
5. Configure a cena de combate;
6. Salve.

O script já adiciona automaticamente o inimigo ao grupo:

```text
inimigos_mapa
```

---

# ➕ Como adicionar um NPC

Utilize:

```text
cenas/personagens/npc_base.tscn
```

Depois:

1. Instancie a cena;
2. Defina o sprite;
3. Configure `nome_npc`;
4. Configure `retrato`;
5. Configure `falas`;
6. Posicione o NPC no mundo.

O sistema de interação por proximidade já está presente na cena-base.

---

# ➕ Como alterar atributos dos personagens

Os atributos ficam nos arquivos:

```text
dados/
```

Exemplo:

```text
dados/foracio.tres
dados/linvin.tres
dados/robersvaldo.tres
dados/ursula.tres
```

Esses recursos controlam informações como:

- vida máxima;
- ataque;
- defesa;
- movimento tático;
- alcance de ataque.

Alterar os recursos `.tres` é preferível a colocar esses valores diretamente na lógica do combate, porque mantém os dados separados do comportamento.

---

# 🎨 Organização dos assets

Os assets são separados principalmente entre:

```text
assets/cenarios/
assets/personagens/
```

Dentro de personagens existem pastas específicas para cada personagem e para recursos de combate.

Exemplos:

```text
assets/personagens/foracio/
assets/personagens/lin-vin/
assets/personagens/ursula/
assets/personagens/robersvaldo/
assets/personagens/inimigos/
assets/personagens/combate/
assets/personagens/retratos/
```

Essa organização facilita localizar sprites e separar imagens de exploração, combate e retratos.

---

# ⚠️ Cuidados importantes

## Pixel art

Não alterar o filtro das texturas para bilinear/linear sem necessidade.

O projeto utiliza:

```text
Nearest
```

para preservar os pixels.

## Grade

A grade de combate possui uma geometria própria. Alterações em:

```text
largura_casa
altura_casa
inclinacao
origem
```

podem exigir ajustes nos personagens e nos sistemas que convertem casas para posições na tela.

## Sprites de combate

As animações de ataque dependem da organização dos spritesheets.

Para as animações atuais dos aliados:

```text
3 colunas × 4 linhas
```

A ordem das linhas é:

```text
baixo
esquerda
direita
cima
```

Alterar essa ordem exige alterar também o script de animação.

## Inimigos do mapa

O encontro depende de:

```text
AreaContato
```

e do nome:

```text
Jogador
```

O script verifica especificamente esse nome para iniciar a batalha.

## GerenciadorJogo

O `GerenciadorJogo` é importante para o fluxo exploração → combate → exploração.

Alterações nele devem ser feitas com cuidado para não perder:

- posição de retorno;
- ID do encontro;
- lista de inimigos derrotados.

---

# 🧪 Checklist de teste

Antes de considerar uma versão estável, testar:

### Exploração

- [ ] O jogo inicia com F5.
- [ ] Forácio se movimenta com WASD.
- [ ] Setas também movimentam o personagem.
- [ ] As animações mudam conforme a direção.
- [ ] Forácio não atravessa objetos com colisão.
- [ ] Objetos sem colisão configurada recebem o fallback automático.
- [ ] O Sr. Pu Terrier pode ser abordado.
- [ ] O diálogo funciona.
- [ ] As escolhas do diálogo funcionam.
- [ ] Hayate está presente.
- [ ] Sota está presente.
- [ ] Os três inimigos aparecem no mapa.
- [ ] Os inimigos patrulham.
- [ ] O contato com o inimigo inicia o combate.

### Combate

- [ ] A grade aparece corretamente.
- [ ] Os aliados aparecem nas posições corretas.
- [ ] Os pinguins aparecem corretamente.
- [ ] A movimentação dos aliados funciona.
- [ ] As casas alcançáveis são destacadas.
- [ ] Casas ocupadas bloqueiam o caminho.
- [ ] Ataques podem ser realizados.
- [ ] O dano é aplicado.
- [ ] O efeito de impacto aparece.
- [ ] Números de dano aparecem.
- [ ] Defesa funciona.
- [ ] O fim do turno funciona.
- [ ] Os inimigos executam seus turnos.
- [ ] Inimigos podem ser derrotados.
- [ ] Aliados podem ser derrotados.
- [ ] A vitória é reconhecida.
- [ ] A derrota é reconhecida.
- [ ] O jogo retorna ao mapa após a batalha.
- [ ] O inimigo derrotado não inicia novamente o mesmo encontro.

### Web

- [ ] A exportação Web é criada.
- [ ] `index.html` abre através de servidor HTTP.
- [ ] O jogo carrega no navegador.
- [ ] O teclado funciona.
- [ ] O mouse funciona no combate.
- [ ] A proporção 16:9 é preservada.
- [ ] A demo funciona dentro do site.
- [ ] Tela cheia funciona.
- [ ] Abrir em nova aba funciona.

---

# 📌 Estado atual do projeto

A versão documentada neste README corresponde ao projeto que contém:

- exploração do mundo;
- Forácio como personagem jogável;
- movimentação e animações;
- colisões de cenário;
- NPCs;
- sistema de diálogo;
- Sr. Pu Terrier;
- Hayate;
- Sota;
- três inimigos no mapa;
- pinguins como inimigos;
- batalha tática em grade;
- quatro aliados configurados;
- seis inimigos na batalha;
- sistema de ataque;
- defesa;
- turnos;
- IA simples dos inimigos;
- dano e vida;
- efeitos de combate;
- animações de ataque;
- vitória e derrota;
- gerenciamento de estado entre cenas;
- retorno ao mapa;
- menu da party;
- exportação Web.

O projeto permanece estruturado para receber novos personagens, inimigos, diálogos, mapas e sistemas de combate.

---

# 👨‍💻 Desenvolvimento

**Tales of Aurora**

Projeto de RPG 2D desenvolvido com **Godot 4.7**.

Principais tecnologias:

- Godot Engine
- GDScript
- Pixel Art
- TileMapLayer
- Resources
- Autoloads
- Web Export

© 2026 — Tales of Aurora
