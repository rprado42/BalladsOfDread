# Design: Jogo de terror medieval em capítulos (capítulo piloto)

Data: 2026-12-20

## Intenção
Terror em primeira pessoa, episódico, para vender na Steam. Cada capítulo é um jogo curto sobre uma criatura do folclore global adaptada à era medieval. Inspirado no formato de Fears to Fathom, com história, personagens e assets 100% originais.

## Quem joga e por quê
Fãs de terror indie curto e atmosférico. Cada capítulo vende como episódio fechado; o piloto serve para medir a reação antes de produzir os próximos.

## Objetivos
- Piloto jogável de ~30 min: vila, 1 criatura, minions, 3 puzzles, armadilha final.
- Tensão por fuga, esconderijo e investigação; combate apenas defensivo (v0.6): curto, caro e pior que fugir ou se esconder.
- Dedução com consequência: as pistas decidem o que o jogador pode criar e se a armadilha funciona.
- Moldura narrativa: o Bardo (menestrel viajante de meia-idade, com chapéu de pena, capa de viagem e alaúde) narra a lenda junto à fogueira, em voz de contador de histórias, com notas de alaúde entre as falas; ao vencer, ele mesmo encerra com a balada, que serve de gancho para o próximo capítulo.

## Não-objetivos
- Combate ofensivo/épico, mundo aberto, multiplayer, sistema de alquimia complexo. (Combate defensivo contra os minions existe desde a v0.6; o confronto com o Strigoi continua sendo a armadilha.)
- Mais de uma criatura no piloto.

## Anti-objetivos (falha mesmo que funcione)
- Parecer cópia de Fears to Fathom (nomes, cenas, personagens, assets).
- Minions que o jogador resolve "no soco" sem custo (quebra o medo): por isso cada luta gasta estamina, durabilidade e vida, e fazer barulho atrai os vizinhos.
- Dedução cosmética: se qualquer material derrota o chefe, a investigação não importa.

## Restrições
- Desenvolvedor solo; arte e áudio finais não são produzidos por mim. Usar assets de licença comercial verificada ou arte low-poly simples.
- Respeito cultural na adaptação das criaturas.
- Publicação (taxa Steamworks, página da loja) é feita pelo dono do projeto.

## Abordagens consideradas
1. **Godot 4** (escolhida): grátis, sem royalties, leve, projeto em texto, ideal para eu escrever código (GDScript). Estética low-poly funciona bem com tochas e escuridão.
2. Unity: mais assets prontos, mas montagem manual no editor e política de cobrança.
3. Unreal 5: visual realista, mas pesado e difícil de automatizar para um dev solo.

Confronto final: **armadilha** (puzzle de tempo, sem combate contra o Strigoi), escolhida entre armadilha, combate roteirizado curto e combate livre. O Strigoi nunca recebe dano das armas do jogador: só a armadilha o derrota.

## Decisões
- Protagonista: camponês comum, primeira pessoa.
- Ciclo do capítulo: investigação, fuga dos minions, dedução, preparação (armas rústicas e poções simples), armadilha final, canção dos bardos.
- Minions: patrulha, visão e audição; o jogador se esconde, distrai ou foge. Desde a v0.6 também pode se defender (ver "Atualização v0.6-B"); minions têm animações de golpe, stagger, queimadura e morte.
- Pistas ficam em locais perigosos e liberam materiais de criação (prata, fogo, sal, ferro). A armadilha só funciona com a fraqueza correta.

## Atualização v0.4 (vitais e mochila)
- Sem combate, mas com consequência: o contato de um minion causa dano (25-35, telegrafado por 0,55 s, recarga 1,2 s); 4 golpes derrubam. Vida não regenera sozinha; a bandagem (2 panos) cura 40. Correr (Shift) gasta estamina e faz barulho, o que mantém a tensão de furtividade.
- Mochila em grade 8x5 (estilo RE4): criar armas é uma decisão do jogador (arrastar um material sobre outro). Se o jogador chegar ao altar com os materiais certos sem ter criado nada, o altar oferece criar na hora (sem softlock).

## Atualização v0.6-B (combate defensivo e equipar itens)
Substitui a nota anterior de "sem combate direto contra minions": **combate defensivo; o confronto com o Strigoi continua sendo o puzzle da armadilha.** O jogador segue sendo um camponês fraco: lutar é a última opção, curta e cara; furtividade e esconderijo continuam melhores. Todos os números ficam em `scripts/core/weapon_rules.gd`.
- **Equipar**: o item criado (estaca de prata, anel de sal, frasco de fogo, pregos de ferro, bandagem) vai para uma barra rápida de 4 slots (HUD, embaixo no centro; ícone, quantidade, número da tecla, slot selecionado em destaque). Na mochila: botão/tecla **Equipar** (F, R3, duplo clique, ou "Usar"); teclas 1-4, roda do mouse e LB/RB escolhem; um slot vazio = mãos livres. O item na mão aparece em primeira pessoa (modelo procedural com balanço). A barra rápida só referencia a mochila: se o item acaba (arremessado, quebrado, bandagem usada) o slot esvazia. Salva no `ChapterState`.
- **Atacar**: botão esquerdo / RT usa o item (E continua interagindo; com as mãos livres o clique esquerdo ainda interage). Botão direito / F / X: **empurrão** sem dano (knockback, quebra o golpe do minion), estamina 15, recarga 0,6 s.
- **Estaca de prata** (corpo a corpo): preparo 0,35 s, recuperação 0,65 s, arco de 100 graus a 2,3 m, 35 de dano, estamina 20 (sem golpes exausto), atordoa 0,25 s e interrompe o golpe do minion, quebra após 12 acertos. **Frasco de fogo**: arremesso em arco; fogo no chão por 5 s que queima (10/s) e assusta os minions; gasto. **Anel de sal**: círculo de 2,5 m onde minions não entram por 12 s (parede só para minions); gasto. **Pregos de ferro**: espalhados, ferem (12, uma vez) e retardam (x0,45) quem cruzar; gasto. **Bandagem**: segurar 1,2 s (soltar ou ser atingido cancela), cura 40.
- **Minions**: vida 60 (agricultor) / 75 (moleiro) / 90 (acólito): 2-3 golpes de estaca. Reagem (flinch, stagger, knockback), pegam fogo, morrem (colapso, saem da patrulha, sem respawn, sem drop). Ainda atingem por 25-35 com preparo de 0,55 s e o jogador tem 100 de vida: um minion é vencível (cerca de 30-60 de dano), dois seguidos sem bandagem não. Barulho de combate é alto (NoiseEmitter 1,0): vizinhos vêm investigar.
- **HUD**: mira em ponto, marcador de acerto, anel de progresso (golpe/bandagem), barrinha de vida do minion só por 3 s depois de ferido (nunca permanente). Sem números de dano.
- **Risco consciente**: a estaca e o anel de sal são também as peças certas da armadilha; gastá-las contra servos pode custar o final. A mochila avisa ao equipá-los. (Recomendação aberta: espalhar prata/sal reserva na vila.)

## Minhas escolhas (confira)
- Criatura do piloto: **Strigoi** (vampiro do folclore romeno), por combinar com camponês e vila.
- Estilo visual: low-poly estilo PS1, com iluminação por tocha e névoa.
- Idiomas: inglês como base (alcance na Steam), com PT-BR.
- Controles: teclado/mouse e gamepad.

## Fica para o construtor
Layout da vila, lista exata de pistas e puzzles, balanceamento da IA dos minions, trilha e efeitos sonoros, texto das canções dos bardos.
