# Changelog

## v0.3 (player feedback pass)
- Fonts: Kenney pixel fonts replaced by Alegreya (body/UI/subtitles/journal) and Cinzel (title), both SIL OFL, PT-BR accents verified. Bigger text (subtitles 30 px, body 24+), dark outlines, dark semi-opaque plates behind subtitles and the HUD objective. New "Text size" option (Normal / Large), persisted in settings.cfg.
- Mouse: main menu buttons highlight on hover and click; intro advances a beat on left click (keys still skip, first 0.4 s ignored) and has a visible Skip button; journal / notes have a Close button; left click is also bound to Interact in game; mouse stays captured for look in game.
- The Sage rebuilt as a proper procedural model (pointed hat, white beard, long folding robe, cloak, gnarled staff with glowing orb), smooth normals, rim light, breathing/sway. New 3D fireside intro scene; HUD subtitles show a rendered Sage portrait.
- Campfire rebuilt: layered additive billboard flames (outer, mid, core, tongues), embers, sparks, smoke, stone ring, logs, glowing coals, flickering coloured light. Village torches reuse the flame.
- Tests: text-size persistence, mouse handling (intro, menu hover/click, close button), Sage/flame/campfire structure.
- Tools: `tools/shot.gd` (screenshots under xvfb), `tools/render_portrait.gd`.

## v0.2
Village art pass, Kenney UI theme, audio system.
