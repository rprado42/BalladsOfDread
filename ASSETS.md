# Assets

Every third-party asset in the project is listed here with author, license, source and the files actually used.
Only free licenses are used (all CC0 / MIT). Nothing copied from Fears to Fathom.
Audio is listed in section "Audio" below (generated with lostwave; no Kenney audio is used).

## Licensing table

| Asset | Author | License | Source URL | Commercial use | Credit required |
|-------|--------|---------|------------|----------------|-----------------|
| Medieval Village MegaKit (free version), 24 models + 7 base-colour textures | Quaternius | CC0 1.0 | https://quaternius.com (itch.io: https://quaternius.itch.io/medieval-village-megakit; glTF mirror used: https://github.com/J-Ponzo/gltf-medieval-village-megakit, license file `LICENSE` in that repo) | Yes (CC0) | No (credited anyway in the title screen and here) |
| Kenney UI Pack: Adventure (panels, buttons, bars, icons) | Kenney (Kenney Vleugels) | CC0 1.0 | https://kenney.nl/assets/ui-pack-adventure | Yes (CC0) | No |
| Font **Alegreya** (variable, `assets/fonts/Alegreya.ttf`): body, UI, subtitles, journal, notes | Juan Pablo del Peral / Huerta Tipografica (The Alegreya Project Authors) | SIL OFL 1.1 (`assets/fonts/OFL-Alegreya.txt`) | https://github.com/google/fonts/tree/main/ofl/alegreya (upstream https://github.com/huertatipografica/Alegreya) | Yes | Keep OFL.txt; do not sell the font alone |
| Font **Cinzel** (variable, `assets/fonts/Cinzel.ttf`): title / display | Natanael Gama (The Cinzel Project Authors) | SIL OFL 1.1 (`assets/fonts/OFL-Cinzel.txt`) | https://github.com/google/fonts/tree/main/ofl/cinzel (upstream https://github.com/NDISCOVER/Cinzel) | Yes | Keep OFL.txt; do not sell the font alone |
| Bard portrait `assets/ui/bard_portrait.png`, Bard model (feathered cap, patched doublet, travel cloak, lute), campfire / flame FX | Generated for this project (`scripts/world/bard_model.gd`, `flame_fx.gd`, `tools/render_portrait.gd`) | Project-original | n/a | Yes | No |
| Hand-made props (pickups, puzzle objects, story props, crypt furniture, barrels, torch stand, lantern, thrall minion) and their 64-128 px textures: `scripts/world/prop_mesh.gd`, `prop_textures.gd`, `prop_models.gd`, baked by `tools/build_props.gd` into `assets/models/props/` | Generated for this project | Project-original | n/a | Yes | No |
| Inventory / item icons `assets/ui/icons/icon_<id>.png` (64x64, rendered from those models by `tools/render_icons.gd`) | Generated for this project | Project-original | n/a | Yes | No |
| Lute cues `assets/audio/sfx/lute_pluck_1..3.ogg` (single plucked notes D3 / A3 / F3) and `lute_strum.ogg` (D-minor chord), synthesised with numpy Karplus-Strong plucked strings and encoded with ffmpeg/libvorbis: `tools/make_lute_sfx.py` (lostwave has no lute preset) | Generated for this project | Project-original | n/a | Yes | No |
| Menu sounds `assets/audio/sfx/ui_move|ui_confirm|ui_back|ui_denied.ogg` (synthesised with numpy, encoded with ffmpeg/libvorbis: `tools/make_ui_sfx.py`), bandage icon `assets/ui/icons/icon_bandage.png` (`tools/make_icon_bandage.py`), menu glyphs / frame ornaments (vector drawing in `scripts/ui/zui.gd`, no art files) | Generated for this project | Project-original | n/a | Yes | No |
| Procedural textures (dirt, cobble, road, thatch, wood, crypt stone, blood) | Generated for this project by `tools/prep_assets.py` | Project-original | n/a | Yes | No |
| Retro post-process shader `assets/shaders/post_retro.gdshader` | Written for this project | Project-original | n/a | Yes | No |
| GUT test framework (`addons/gut`, excluded from exports) | Tom "Butch" Wesley | MIT | https://github.com/bitwes/Gut | Yes | Keep license file |
| Godot Engine | Godot contributors | MIT | https://godotengine.org | Yes | Include engine notice in releases |

Kenney's CC0 license text is in `assets/ui/KENNEY_LICENSE.md`. The Quaternius pack ships under CC0 1.0 (copy at the source repo above).

## 1. Quaternius Medieval Village MegaKit (CC0)

Author: Quaternius. License: CC0 1.0. Source: https://quaternius.com
Files live in `assets/models/quaternius_medieval/` (`.gltf` + `.bin`). Only the models below were copied.

Modifications (allowed by CC0, listed for transparency): normal / roughness / ORM maps removed and base-colour textures
downscaled from 2048 px to 256 px with nearest-neighbour sampling, for the low-poly PS1 look and a small repo.
`tools/prep_assets.py` redoes this from the original pack.

Models used (each `<name>.gltf` + `<name>.bin`):

- `Corner_Exterior_Wood`
- `Door_1_Round`
- `Prop_Brick1`
- `Prop_Brick2`
- `Prop_Brick3`
- `Prop_Brick4`
- `Prop_Chimney`
- `Prop_Crate`
- `Prop_Wagon`
- `Prop_WoodenFence_Single`
- `Roof_Front_Brick8`
- `Roof_RoundTiles_4x6`
- `Roof_RoundTiles_6x10`
- `Roof_RoundTiles_8x14`
- `Roof_RoundTiles_8x8`
- `Roof_Tower_RoundTiles`
- `Roof_Wooden_2x1`
- `Wall_Arch`
- `Wall_Plaster_Door_Round`
- `Wall_Plaster_Straight`
- `Wall_Plaster_Window_Wide_Round`
- `Wall_UnevenBrick_Door_Round`
- `Wall_UnevenBrick_Straight`
- `Wall_UnevenBrick_Window_Wide_Round`

Textures used (256 px base colour, shared by the models): `T_Brick_BaseColor.png`, `T_MetalOrnaments_BaseColor.png`, `T_Plaster_BaseColor.png`, `T_RockTrim_BaseColor.png`, `T_RoundTiles_BaseColor.png`, `T_UnevenBrick_BaseColor.png`, `T_WoodTrim_BaseColor.png`

## 2. Kenney UI (CC0) and fonts (OFL)

Author: Kenney. License: CC0 1.0. Source: https://kenney.nl (UI Pack - Adventure).
Used to build `assets/ui/theme.tres` (via `tools/build_theme.gd`), applied project-wide as the default theme.

UI files used (`assets/ui/kenney/`): `arrowBeige_left.png`, `arrowBeige_left.png.import`, `arrowBeige_right.png`, `arrowBeige_right.png.import`, `barBack_horizontalLeft.png`, `barBack_horizontalLeft.png.import`, `barBack_horizontalMid.png`, `barBack_horizontalMid.png.import`, `barBack_horizontalRight.png`, `barBack_horizontalRight.png.import`, `barRed_horizontalLeft.png`, `barRed_horizontalLeft.png.import`, `barRed_horizontalMid.png`, `barRed_horizontalMid.png.import`, `barRed_horizontalRight.png`, `barRed_horizontalRight.png.import`, `buttonLong_beige.png`, `buttonLong_beige.png.import`, `buttonLong_beige_pressed.png`, `buttonLong_beige_pressed.png.import`, `buttonLong_brown.png`, `buttonLong_brown.png.import`, `buttonLong_brown_pressed.png`, `buttonLong_brown_pressed.png.import`, `buttonSquare_brown.png`, `buttonSquare_brown.png.import`, `buttonSquare_brown_pressed.png`, `buttonSquare_brown_pressed.png.import`, `cursorSword_silver.png`, `cursorSword_silver.png.import`, `iconCheck_beige.png`, `iconCheck_beige.png.import`, `iconCircle_beige.png`, `iconCircle_beige.png.import`, `iconCross_beige.png`, `iconCross_beige.png.import`, `panelInset_beige.png`, `panelInset_beige.png.import`, `panelInset_brown.png`, `panelInset_brown.png.import`, `panel_beige.png`, `panel_beige.png.import`, `panel_brown.png`, `panel_brown.png.import`

The Kenney pixel fonts were removed in v0.3 (hard to read).

### Fonts (v0.3), both SIL Open Font License 1.1, full PT-BR accent coverage
- `assets/fonts/Alegreya.ttf` (+ `OFL-Alegreya.txt`): Alegreya, Juan Pablo del Peral / Huerta Tipografica. Source: https://github.com/google/fonts/tree/main/ofl/alegreya . Body, UI, subtitles, journal and notes (regular and wght 700 via FontVariation).
- `assets/fonts/Cinzel.ttf` (+ `OFL-Cinzel.txt`): Cinzel, Natanael Gama. Source: https://github.com/google/fonts/tree/main/ofl/cinzel . Game title (wght 700).
The OFL permits bundling and commercial use; the fonts may not be sold on their own and the licence text must travel with them (kept in `assets/fonts/`).

## 3. Procedural textures (project-original)

`assets/textures/*.png`: 256 px seamless tiles generated with numpy/Pillow in `tools/prep_assets.py` and posterised.
Rendered with nearest-neighbour filtering (world-triplanar) in `scripts/world/kit_builder.gd`.

## Audio (generated, CC0)

33 OGG files in `assets/audio/{music,sfx,ambience}`: 5 music tracks, 24 SFX (footsteps by surface, doors, heartbeat, whisper, pickup, craft,
torch, trap, barrel, minion alert/screech, stinger, impact), 4 ambience sounds. Full per-file command list in `assets/audio/MANIFEST.md`.

Generated with `lostwave` 0.5.0 (https://github.com/pul1otbabuli/lostwave, by pul1otbabuli). The lostwave code is MIT; the generated output
is released as CC0 (no attribution required, credit appreciated). Synthesised from seeds, so no third-party recordings or samples are included.
Loop flags are set at runtime in `scripts/core/audio_catalog.gd` (loop tracks: menu_theme, village_ambient, crypt_tension, chase, wind_loop, night_insects, heartbeat).

## Other content

- The Bard is a procedural 3D model (`scripts/world/bard_model.gd`); the subtitle portrait is rendered from it (`tools/render_portrait.gd`). No sprite files.
- All text (Bard lines, clues, hints, the bard song, menus) and its PT-BR translation was written for this project.

## Still needed before a paid release
Final bespoke creature/character models (the minions and the strigoi are still primitives), creature voices (current creature sounds are synthetic placeholders), and a Steam capsule art set.
The free MegaKit has no barrels, wells, carts with goods, gravestones or interior furniture: the PRO version (paid, https://quaternius.itch.io/medieval-village-megakit)
or a gothic graveyard/dungeon pack would complete the crypt and interiors.

## 4. Hand-made props and icons (project-original)

No third-party art. Everything is built in code (flat-shaded low poly, nearest-filtered procedural textures of 128 px or less):

- Generator: `scripts/world/prop_mesh.gd` (lathe / sweep / extrude / box builder), `scripts/world/prop_textures.gd` (textures), `scripts/world/prop_models.gd` (the models).
- Baked output: `assets/models/props/<id>.res` plus shared materials in `assets/models/props/materials/`. Rebuild with `godot --headless -s tools/build_props.gd`, then `tools/build_village.gd`.
- Icons: `godot --rendering-driver opengl3 -s tools/render_icons.gd -- mode=icons` writes `assets/ui/icons/icon_<id>.png` (needs a display, e.g. xvfb); `mode=sheet` makes contact sheets for review.

Models (id: what it is / where it is used):

- `silver`: silver candlestick and two ingots (pickup, item `silver`)
- `salt`: tied burlap sack with spilled salt (pickup, item `salt`)
- `iron`: horseshoe and a bundle of nails (pickup, item `iron`)
- `oil`: amber glass flask with cork (pickup, item `oil`)
- `wood`: bound bundle of firewood logs (pickup, item `wood`)
- `cloth`: bolt of blue wool, loose end unrolled (pickup, item `cloth`)
- `clue_stone`: old standing stone with silver scars (clue pickup `silver_pistol_mark`)
- `cask_wine`, `cask_ale`, `cask_oil`: casks of the cellar puzzle
- `bell_small`, `bell_great`, `bell_cracked`: bells on timber frames (church puzzle; `bell_small` is also the crypt lure bell)
- `gear_iron`, `gear_wood`, `gear_stone`: gear on a stand with crank (mill puzzle)
- `bell_frame_small`, `bell_frame_great`, `bell_frame_cracked` + `bell_swing_small`, `bell_swing_great`, `bell_swing_cracked` (v0.6-A): the church bell split into the fixed timber frame and the bell with its yoke (origin on the crossbeam, so it swings around x when rung); `gear_stand`, `gear_wheel_iron`, `gear_wheel_wood`, `gear_wheel_stone`: the mill gear split into stand and the spinning wheel (origin on the axle)
- `furn_table`, `furn_bed`, `furn_chest`, `furn_shelf`, `furn_cupboard`, `furn_stool`, `furn_crate` (v0.6-A): house furniture (`scripts/world/prop_furniture.gd`, procedural, baked by `tools/build_props.gd`); table, bed, chest, shelf, cupboard and crate are searchable containers (`scripts/world/searchable.gd`)
- `barrel`: scenery barrel with staves and iron hoops; `barrel_hide`: large hiding barrel with hatch
- `torch_stand`: standing torch pole with iron rings and a wrapped head, packed in stones (all village torches)
- `note_table`, `note_wool`, `note_horse`, `board_scratch`, `board_tally`, `lectern_book`: the six readable story props
- `altar`, `sigil_pedestal`, `winch`, `crypt_door`: crypt furniture; `crypt_gate`: the village crypt gate (double doors in a stone lintel)
- `lantern`: guidance lantern
- `silver_stake`, `salt_ring`, `fire_flask`, `iron_nails`, `scroll`: icon-only models (crafted results and notes)
- `held_arm`, `held_bandage` (v0.6-B): first-person right forearm + fist (linen sleeve, leather cuff strap, skin) and the bandage roll. The first-person view (`scripts/world/held_item_view.gd`) shows the crafted items with their icon models above (`silver_stake`, `fire_flask`, `salt_ring`, `iron_nails`) plus these two; it renders in a small own-world SubViewport under the retro post layer so it never clips walls.

Combat sounds (v0.6-B) reuse existing generated sounds as PLACEHOLDERS (no new audio tools): stake swing = `creak` (pitched up, quiet), flesh hit = `impact` (pitched down), pain = `minion_hiss`, death = `minion_growl` + `hide_barrel_thud` (pitched down), flask shatter = `impact` (pitched up) + `torch_ignite` (fire), salt pour = `craft` (pitched up), nails scatter = `pickup` (pitched up), stake snap = `impact` (pitched down), bandage = `pickup`. A dedicated stake-thrust whoosh, a glass-break and a body-fall sound would be better.

Creatures (v0.5-A, articulated: one mesh per body part with its origin at the joint, posed by `CreatureRig` / `CreatureAnim`; geometry `scripts/world/creature_models.gd`, textures `creature_textures.gd`, 64-256 px nearest-filtered, painted procedurally: veins, grave dirt, old blood, cloth weave, tears, brocade):
- Thrall variants (`farmer`, `miller`, `acolyte`): `thrall_farmer_torso`, `thrall_farmer_head`, `thrall_farmer_uarm_l`, `thrall_farmer_uarm_r`, `thrall_miller_torso`, `thrall_miller_head`, `thrall_miller_uarm_l`, `thrall_miller_uarm_r`, `thrall_acolyte_torso`, `thrall_acolyte_head`, `thrall_acolyte_uarm_l`, `thrall_acolyte_uarm_r`
- Thrall shared parts: `thrall_jaw`, `thrall_farm_l`, `thrall_farm_r`, `thrall_thigh_l`, `thrall_thigh_r`, `thrall_shin_l`, `thrall_shin_r`
- The Strigoi (crypt boss, tall decayed nobleman with a ragged cloak): `strigoi_torso`, `strigoi_head`, `strigoi_jaw`, `strigoi_uarm_l`, `strigoi_uarm_r`, `strigoi_farm_l`, `strigoi_farm_r`, `strigoi_thigh_l`, `strigoi_thigh_r`, `strigoi_shin_l`, `strigoi_shin_r`, `strigoi_cloak`
- Voice: `minion_growl`, `minion_hiss` (derived from the existing generated sounds, see `assets/audio/MANIFEST.md`).
- Lineup screenshots: `tools/shot_creatures.gd`.

Icons produced (64x64 PNG): `icon_silver`, `icon_salt`, `icon_iron`, `icon_oil`, `icon_wood`, `icon_cloth`, `icon_clue_stone`, `icon_scroll`, `icon_silver_stake`, `icon_salt_ring`, `icon_fire_flask`, `icon_iron_nails`.

## 5. Menu art (v0.4)

Options, pause and backpack share one look defined in code (`scripts/ui/zui.gd`: palette, parchment grain, gold double border with corner brackets, glyphs for audio / video / controls / language / accessibility / bag / clues / heart / bolt ...). Fonts are Cinzel (titles) and Alegreya (text). Item icons come from section 4 plus `icon_bandage.png`. The four menu sounds are synthesised (sine / noise bursts), CC0 like the rest of the generated audio.

## v0.6-A sounds (synthesised with `tools/make_v06_sfx.py`, numpy + ffmpeg; project-original, CC0)
`assets/audio/sfx/rummage.ogg` (searching a container), `puzzle_wrong.ogg` (dull clank, wrong order), `door_bar.ogg` (plank dropped across a door), `door_creak.ogg` (0.6 s hinge creak). Bells reuse `bell_toll` (pitched per bell), casks `creak` + `hide_barrel_thud`, gears `craft` + `creak`, minion door thumps `hide_barrel_thud`.
