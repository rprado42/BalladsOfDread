# Design: Jogo de terror medieval em capítulos (capítulo piloto)

Data: 2026-12-20

## Intenção
Terror em primeira pessoa, episódico, para vender na Steam. Cada capítulo é um jogo curto sobre uma criatura do folclore global adaptada à era medieval. Inspirado no formato de Fears to Fathom, com história, personagens e assets 100% originais.

## Quem joga e por quê
Fãs de terror indie curto e atmosférico. Cada capítulo vende como episódio fechado; o piloto serve para medir a reação antes de produzir os próximos.

## Objetivos
- Piloto jogável de ~30 min: vila, 1 criatura, minions, 3 puzzles, armadilha final.
- Tensão por fuga, esconderijo e investigação, sem combate.
- Dedução com consequência: as pistas decidem o que o jogador pode criar e se a armadilha funciona.
- Moldura narrativa: o Bardo (menestrel viajante de meia-idade, com chapéu de pena, capa de viagem e alaúde) narra a lenda junto à fogueira, em voz de contador de histórias, com notas de alaúde entre as falas; ao vencer, ele mesmo encerra com a balada, que serve de gancho para o próximo capítulo.

## Não-objetivos
- Combate direto, mundo aberto, multiplayer, sistema de alquimia complexo.
- Mais de uma criatura no piloto.

## Anti-objetivos (falha mesmo que funcione)
- Parecer cópia de Fears to Fathom (nomes, cenas, personagens, assets).
- Minions que o jogador resolve "no soco" (quebra o medo).
- Dedução cosmética: se qualquer material derrota o chefe, a investigação não importa.

## Restrições
- Desenvolvedor solo; arte e áudio finais não são produzidos por mim. Usar assets de licença comercial verificada ou arte low-poly simples.
- Respeito cultural na adaptação das criaturas.
- Publicação (taxa Steamworks, página da loja) é feita pelo dono do projeto.

## Abordagens consideradas
1. **Godot 4** (escolhida): grátis, sem royalties, leve, projeto em texto, ideal para eu escrever código (GDScript). Estética low-poly funciona bem com tochas e escuridão.
2. Unity: mais assets prontos, mas montagem manual no editor e política de cobrança.
3. Unreal 5: visual realista, mas pesado e difícil de automatizar para um dev solo.

Confronto final: **armadilha** (puzzle de tempo, sem combate), escolhida entre armadilha, combate roteirizado curto e combate livre.

## Decisões
- Protagonista: camponês comum, primeira pessoa.
- Ciclo do capítulo: investigação, fuga dos minions, dedução, preparação (armas rústicas e poções simples), armadilha final, canção dos bardos.
- Minions: patrulha, visão e audição; o jogador se esconde, distrai ou foge. Sem animações de combate.
- Pistas ficam em locais perigosos e liberam materiais de criação (prata, fogo, sal, ferro). A armadilha só funciona com a fraqueza correta.

## Atualização v0.4 (vitais e mochila)
- Sem combate, mas com consequência: o contato de um minion causa dano (25-35, telegrafado por 0,55 s, recarga 1,2 s); 4 golpes derrubam. Vida não regenera sozinha; a bandagem (2 panos) cura 40. Correr (Shift) gasta estamina e faz barulho, o que mantém a tensão de furtividade.
- Mochila em grade 8x5 (estilo RE4): criar armas é uma decisão do jogador (arrastar um material sobre outro). Se o jogador chegar ao altar com os materiais certos sem ter criado nada, o altar oferece criar na hora (sem softlock).

## Minhas escolhas (confira)
- Criatura do piloto: **Strigoi** (vampiro do folclore romeno), por combinar com camponês e vila.
- Estilo visual: low-poly estilo PS1, com iluminação por tocha e névoa.
- Idiomas: inglês como base (alcance na Steam), com PT-BR.
- Controles: teclado/mouse e gamepad.

## Fica para o construtor
Layout da vila, lista exata de pistas e puzzles, balanceamento da IA dos minions, trilha e efeitos sonoros, texto das canções dos bardos.
