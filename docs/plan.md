# Piloto Strigoi Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Capítulo piloto jogável (~30 min) de terror medieval em primeira pessoa: vila, Strigoi, minions, 3 puzzles e armadilha final (combate apenas defensivo contra minions, desde a v0.6).

**Architecture:** Godot 4 com lógica de jogo em classes GDScript puras (`RefCounted`), testáveis sem cena, e cenas finas que só ligam a lógica ao mundo 3D. Estado do capítulo concentrado em um autoload `ChapterState`.

**Tech Stack:** Godot 4.x (GDScript), GUT (testes), export Windows/Linux para Steam.

**Spec:** `/home/claude/design-jogo-terror-medieval.md`

## Global Constraints

- Combate defensivo (v0.6-B): o jogador pode ferir e matar minions com custo alto; o Strigoi só cai na armadilha.
- Estilo low-poly PS1, iluminação por tocha e névoa.
- Strings em inglês (base) com tradução PT-BR via arquivo CSV de localização.
- Assets só com licença comercial verificada, listados em `ASSETS.md`.
- Nada copiado de Fears to Fathom (nomes, cenas, personagens, assets).
- Teclado/mouse e gamepad.
- Criatura do piloto: Strigoi; materiais: `silver`, `fire`, `salt`, `iron`.

## Review Focus

- Jogador morre durante a preparação: reinicia no último checkpoint sem perder pistas já coletadas.
- Jogador coleta pistas fora de ordem ou todas de uma vez: a dedução continua coerente.
- Jogador chega à armadilha sem a fraqueza correta: o jogo avisa pelo Bardo e permite voltar, sem travar.
- Minion perde o jogador de vista e volta à patrulha sem ficar preso em parede.
- Troca de teclado para gamepad no meio do jogo mantém os controles funcionando.

## Estrutura de arquivos

- `project.godot`, `scenes/`, `scripts/core/` (lógica pura), `scripts/world/` (cenas), `tests/`, `locale/strings.csv`, `ASSETS.md`

---

### Task 1: Projeto e jogador em primeira pessoa

**Files:** Create `project.godot`, `scenes/player.tscn`, `scripts/world/player.gd`, `tests/test_player_input.gd`

**Interfaces:**
- Produces: `Player` (CharacterBody3D) com `signal interacted(target: Node)` e `func set_input_device(kind: StringName) -> void`.

- [ ] **Step 1:** Rodar `godot --headless --version` para confirmar a engine; instalar GUT em `addons/gut`; `git init`.
- [ ] **Step 2:** Teste `test_gamepad_switch_keeps_actions`: após `set_input_device(&"gamepad")` e `&"keyboard"`, as ações `move_*`, `interact`, `crouch` continuam mapeadas.
- [ ] **Step 3:** Implementar `Player` com movimento, mouse look, agachar e lanterna de tocha (OmniLight3D com oscilação).
- [ ] **Step 4:** Rodar `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests` e esperar PASS. Commit.

### Task 2: Pistas e deduções

**Files:** Create `scripts/core/clue_registry.gd`, `tests/test_clue_registry.gd`

**Interfaces:**
- Produces: `ClueRegistry` com `add(id: StringName) -> bool`, `has(id) -> bool`, `deduced_weaknesses() -> Array[StringName]`, `signal clue_added(id)`.

- [ ] **Step 1:** Testes: `add` repetido retorna `false`; pistas em qualquer ordem dão o mesmo `deduced_weaknesses()`; `silver_pistol_mark` + `salt_circle_door` deduzem `[silver, salt]`; sem pistas retorna `[]`.
- [ ] **Step 2:** Implementar com tabela clue→weakness em `scripts/core/strigoi_data.gd` (constante).
- [ ] **Step 3:** Rodar GUT, PASS. Commit.

### Task 3: Criação de itens

**Files:** Create `scripts/core/crafting.gd`, `tests/test_crafting.gd`

**Interfaces:**
- Consumes: `ClueRegistry.deduced_weaknesses()`.
- Produces: `Crafting.can_craft(recipe: StringName, inventory: Dictionary) -> bool`, `Crafting.craft(recipe, inventory) -> Dictionary`.

- [ ] **Step 1:** Testes: receita sem ingredientes falha; receita válida consome materiais e adiciona item; item só é marcado `effective` se o material estiver nas fraquezas deduzidas.
- [ ] **Step 2:** Implementar receitas: `silver_stake`, `salt_ring`, `fire_flask`, `iron_nails`.
- [ ] **Step 3:** GUT PASS. Commit.

### Task 4: IA dos minions

**Files:** Create `scripts/core/minion_brain.gd`, `scripts/world/minion.gd`, `scenes/minion.tscn`, `tests/test_minion_brain.gd`

**Interfaces:**
- Produces: `MinionBrain.tick(delta, sees_player: bool, heard_noise: Vector3, has_noise: bool) -> StringName` retornando `patrol`, `investigate`, `chase` ou `search`.

- [ ] **Step 1:** Testes: vê jogador → `chase`; ouve ruído → `investigate`; perde visão por 5 s → `search`; 8 s sem sinal → `patrol`.
- [ ] **Step 2:** Implementar a máquina de estados; `minion.gd` usa NavigationAgent3D, cone de visão por raycast e escuta por sinal de ruído.
- [ ] **Step 3:** Teste de cena: minion preso (sem caminho) volta a `patrol` após timeout. GUT PASS. Commit.

### Task 5: Esconderijos e distrações

**Files:** Create `scripts/world/hiding_spot.gd`, `scripts/world/noise_emitter.gd`, `tests/test_hiding.gd`

**Interfaces:**
- Consumes: `Player.interacted`, `MinionBrain`.
- Produces: `HidingSpot.enter(player)`, `HidingSpot.exit(player)`; `NoiseEmitter.emit_at(pos: Vector3, loudness: float)`.

- [ ] **Step 1:** Testes: dentro do esconderijo `sees_player` é falso para minion a mais de 1,5 m; objeto lançado gera ruído na posição de impacto.
- [ ] **Step 2:** Implementar; GUT PASS. Commit.

### Task 6: Vila, pistas e 3 puzzles

**Files:** Create `scenes/village.tscn`, `scripts/world/puzzle_*.gd`, `tests/test_puzzles.gd`

**Interfaces:**
- Consumes: `ClueRegistry`, `HidingSpot`.
- Produces: `Puzzle` base com `signal solved`; três puzzles: `puzzle_cellar_key`, `puzzle_church_bell`, `puzzle_mill_gears`, cada um liberando uma pista.

- [ ] **Step 1:** Testes: cada puzzle emite `solved` só com a sequência correta e adiciona sua pista ao `ClueRegistry`.
- [ ] **Step 2:** Montar a vila (low-poly, blockout primeiro) com 3 áreas perigosas, minions em patrulha e checkpoints.
- [ ] **Step 3:** Teste de caminho: do início, cada pista é alcançável sem passar por parede intransponível (checagem de navmesh). GUT PASS. Commit.

### Task 7: Armadilha final

**Files:** Create `scripts/core/trap_sequence.gd`, `scenes/crypt.tscn`, `tests/test_trap.gd`

**Interfaces:**
- Consumes: `Crafting` (itens `effective`).
- Produces: `TrapSequence.resolve(items: Array[Dictionary]) -> StringName` retornando `win`, `partial` ou `fail`.

- [ ] **Step 1:** Testes: itens efetivos de `silver` e `salt` → `win`; um efetivo → `partial` (a cena dá segunda chance); nenhum → `fail`; itens não efetivos não contam.
- [ ] **Step 2:** Implementar a sequência de tempo na cripta (atrair, ativar, fechar). Sem fraqueza correta, o Bardo avisa e o jogador pode voltar à vila.
- [ ] **Step 3:** GUT PASS. Commit.

### Task 8: Bardo narrador, menus, save e idiomas

**Files:** Create `scripts/core/chapter_state.gd`, `scripts/world/narrator.gd`, `scenes/main_menu.tscn`, `locale/strings.csv`, `tests/test_save.gd`

**Interfaces:**
- Produces: autoload `ChapterState` com `save() -> void`, `load_game() -> bool`, `checkpoint: StringName`.

- [ ] **Step 1:** Testes: salvar e carregar preserva pistas, inventário e checkpoint; arquivo corrompido retorna `false` sem travar.
- [ ] **Step 2:** Implementar narração por legendas e áudio (abertura do Bardo, fala de dica, balada final do Bardo como gancho do capítulo 2) com chaves em `strings.csv` (EN/PT-BR).
- [ ] **Step 3:** Menu principal, pausa, opções (idioma, volume, controles). GUT PASS. Commit.

### Task 9: QA e exportação Steam

**Files:** Create `ASSETS.md`, `export_presets.cfg`, `STEAM_CHECKLIST.md`

- [ ] **Step 1:** Partida completa seguindo cada item do Review Focus; registrar bugs e corrigir.
- [ ] **Step 2:** Conferir `ASSETS.md` (licença comercial de cada asset) e exportar builds Windows e Linux.
- [ ] **Step 3:** `STEAM_CHECKLIST.md`: Steamworks (taxa, página da loja, cápsulas, trailer, classificação etária); dono do projeto executa.
