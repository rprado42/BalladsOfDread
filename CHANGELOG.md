# Changelog

## v0.4-part1 (no more placeholder cubes; interaction prompt)
- Every textureless primitive that stood in for an object is gone. New procedural low-poly model generator (`PropMesh` lathe / sweep / extrude builder, `PropTextures`, `PropModels`, baked by `tools/build_props.gd` into `assets/models/props/*.res`; flat shading, nearest-filtered 64-128 px textures). Models: silver candlestick + ingots, salt sack, horseshoe + nails, oil flask, firewood bundle, cloth roll, silver-scarred standing stone (clue), wine / ale / oil casks (cellar puzzle), small / great / cracked bells on frames (church puzzle), iron / wood / stone gears on stands (mill puzzle), supper table, torn wool strip, toy horse, scratched board, chalk tally board, lectern with ledger (the six notes), stone altar with carved sigil, lure bell, glowing sigil pedestal, winch (close the gate), arched crypt exit door, double crypt gate with stone lintel. Colliders are fitted to the models, pickup / lever / note logic unchanged.
- The "standing cylinder" was the Minion's placeholder capsule body: replaced by a hunched, ragged thrall with sunken glowing eyes. Barrels are proper staved barrels with iron hoops; hiding spots are big barrels with a hatch; torches are poles with iron rings, a pitch-wrapped head and packed stones; the guidance lantern is an iron cage lantern instead of a glowing cube.
- Interaction prompt: key cap "E" + localized verb and object ("Pick up Salt", "Hide", "Read the ledger", "Turn the ale cask", "Ring the great bell", "Open the crypt gate" ...) on the dark plate with Alegreya, above the subtitle box, EN + PT-BR (`prompt_*`, `item_*` keys). Shown only when close to and looking at an interactable (line-of-sight checked); the focused object gets a pulsing glow overlay and pickups carry a faint idle glint so they stay findable in the dark. E / click activates exactly the focused object.
- Logic lives in unit-tested classes: `InteractFocus` (distance + view-angle ranking, nearest point on rotated boxes), `InteractInfo` (prompt text), `InteractionSensor` (child of the Player), `InteractPrompt` (HUD).
- Icons: `assets/ui/icons/icon_<id>.png`, 64x64, rendered from the models (silver, salt, iron, oil, wood, cloth, clue_stone, scroll, silver_stake, salt_ring, fire_flask, iron_nails), ready for the inventory screen.
- Tools: `tools/build_props.gd`, `tools/render_icons.gd` (icons and contact sheets), `tools/shot_cam.gd` (screenshot from any player pose, also through the Game HUD).
- Tests: 151 -> 178 (focus selection, prompt text / keys / font / placement, live sensor, glow, every model textured and non-primitive, icons present, no bare primitive on any item node or CSGBox3D).

## v0.3 (player feedback pass)
- Fonts: Kenney pixel fonts replaced by Alegreya (body/UI/subtitles/journal) and Cinzel (title), both SIL OFL, PT-BR accents verified. Bigger text (subtitles 30 px, body 24+), dark outlines, dark semi-opaque plates behind subtitles and the HUD objective. New "Text size" option (Normal / Large), persisted in settings.cfg.
- Mouse: main menu buttons highlight on hover and click; intro advances a beat on left click (keys still skip, first 0.4 s ignored) and has a visible Skip button; journal / notes have a Close button; left click is also bound to Interact in game; mouse stays captured for look in game.
- The Sage rebuilt as a proper procedural model (pointed hat, white beard, long folding robe, cloak, gnarled staff with glowing orb), smooth normals, rim light, breathing/sway. New 3D fireside intro scene; HUD subtitles show a rendered Sage portrait.
- Campfire rebuilt: layered additive billboard flames (outer, mid, core, tongues), embers, sparks, smoke, stone ring, logs, glowing coals, flickering coloured light. Village torches reuse the flame.
- Tests: text-size persistence, mouse handling (intro, menu hover/click, close button), Sage/flame/campfire structure.
- Tools: `tools/shot.gd` (screenshots under xvfb), `tools/render_portrait.gd`.

## v0.2
Village art pass, Kenney UI theme, audio system.
