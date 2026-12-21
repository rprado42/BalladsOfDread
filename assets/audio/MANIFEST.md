# Audio MANIFEST (medieval horror game)

Generated with `lostwave` 0.5.0 (https://github.com/pul1otbabuli/lostwave, by pul1otbabuli). lostwave code: MIT. **Generated audio: CC0** (no attribution required; credit appreciated).

All files: 48 kHz OGG Vorbis (ffmpeg libvorbis -q:a 4), converted from 48 kHz WAV. Deterministic: `./gen.sh` + ffmpeg regenerates everything (design specs in `design/`). Command log: `commands.log`. Music is loudness-normalized to -20 LUFS.

Loop = verified sample-level seamless (wrap-around jump smaller than normal sample-to-sample step): music/*(except bard_song), ambience/wind_loop, ambience/night_insects. Enable loop in Godot import for these.

| File | Duration (s) | Command (WAV stage) | License |
|---|---|---|---|
| ambience/bell_toll.ogg | 10.9 | `lostwave render bell --seed 64 --set f0=130 --set dur=9 --set dull=0.5 -o ambience/bell_toll.wav` | CC0 |
| ambience/crow_distant.ogg | 2.2 | `lostwave design design/crow.json --seed 63 -o ambience/crow_distant.wav` | CC0 |
| ambience/night_insects.ogg | 20.0 | `lostwave design design/night_insects.json --seed 62 -o ambience/night_insects.wav` | CC0 |
| ambience/wind_loop.ogg | 24.0 | `lostwave render wind --seed 61 --set dur=24 --set strength=0.45 --set loop=True -o ambience/wind_loop.wav` | CC0 |
| music/bard_song.ogg | 20.0 | `lostwave song ballad --seed 4 --bars 6 --vocal male --vocal-style folk -o music/bard_song` | CC0 |
| music/chase.ogg | 41.1 | `lostwave song tension_chase --seed 3 --bars 24 -o music/chase` | CC0 |
| music/crypt_tension.ogg | 60.0 | `lostwave song dark_ambient --seed 5 --bars 12 --bpm 48 --scale locrian --key F -o music/crypt_tension` | CC0 |
| music/menu_theme.ogg | 68.6 | `lostwave song dark_ambient --seed 11  -o music/menu_theme` | CC0 |
| music/village_ambient.ogg | 57.6 | `lostwave song dark_ambient --seed 23 --bars 12 --bpm 50 --scale dorian --key D -o music/village_ambient` | CC0 |
| sfx/craft.ogg | 2.8 | `lostwave render scrape --seed 51 --set surface=stone --set dur=1.2 --set pressure=0.4 -o sfx/craft.wav` | CC0 |
| sfx/creak.ogg | 5.4 | `lostwave render rope --seed 43 --set material=wood --set dur=4 --set pitch=240 --set rough=0.8 --set style=sway -o sfx/creak.wav` | CC0 |
| sfx/door_close.ogg | 2.4 | `lostwave render impact --seed 42 --set size=1.0 --set metal=0.0 --set dur=2.0 -o sfx/door_close.wav` | CC0 |
| sfx/door_open.ogg | 6.4 | `lostwave render rope --seed 41 --set material=wood --set dur=5 --set pitch=180 --set style=sway -o sfx/door_open.wav` | CC0 |
| sfx/footstep_dirt_1.ogg | 0.4 | `lostwave render footstep --seed 101 --set surface=gravel --set weight=0.8 -o sfx/footstep_dirt_1.wav` | CC0 |
| sfx/footstep_dirt_2.ogg | 0.4 | `lostwave render footstep --seed 102 --set surface=gravel --set weight=0.8 -o sfx/footstep_dirt_2.wav` | CC0 |
| sfx/footstep_dirt_3.ogg | 0.4 | `lostwave render footstep --seed 103 --set surface=gravel --set weight=0.8 -o sfx/footstep_dirt_3.wav` | CC0 |
| sfx/footstep_stone_1.ogg | 0.6 | `lostwave render footstep --seed 201 --set surface=concrete --set room=0.3 -o sfx/footstep_stone_1.wav` | CC0 |
| sfx/footstep_stone_2.ogg | 0.6 | `lostwave render footstep --seed 202 --set surface=concrete --set room=0.3 -o sfx/footstep_stone_2.wav` | CC0 |
| sfx/footstep_stone_3.ogg | 0.6 | `lostwave render footstep --seed 203 --set surface=concrete --set room=0.3 -o sfx/footstep_stone_3.wav` | CC0 |
| sfx/footstep_wood_1.ogg | 0.5 | `lostwave render footstep --seed 301 --set surface=wood --set creak=0.7 -o sfx/footstep_wood_1.wav` | CC0 |
| sfx/footstep_wood_2.ogg | 0.3 | `lostwave render footstep --seed 302 --set surface=wood --set creak=0.7 -o sfx/footstep_wood_2.wav` | CC0 |
| sfx/footstep_wood_3.ogg | 0.5 | `lostwave render footstep --seed 303 --set surface=wood --set creak=0.7 -o sfx/footstep_wood_3.wav` | CC0 |
| sfx/heartbeat.ogg | 8.0 | `lostwave render heartbeat --seed 44 --set dur=8 --set bpm=70 --set intensity=0.8 --set muffled=0.5 -o sfx/heartbeat.wav` | CC0 |
| sfx/hide_barrel.ogg | 0.6 | `lostwave render whoosh --seed 48 --set size=0.8 --set dur=0.6 -o sfx/hide_barrel.wav` | CC0 |
| sfx/hide_barrel_thud.ogg | 1.9 | `lostwave render impact --seed 49 --set size=0.5 --set dur=1.2 -o sfx/hide_barrel_thud.wav` | CC0 |
| sfx/impact.ogg | 3.3 | `lostwave render impact --seed 46 --set size=1.5 --set dur=3 -o sfx/impact.wav` | CC0 |
| sfx/minion_alert.ogg | 4.3 | `lostwave render stinger --seed 54 --set pitch=700 --set dur=2.0 --set pre=0.2 -o sfx/minion_alert.wav` | CC0 |
| sfx/minion_chase_screech.ogg | 3.4 | `lostwave render scrape --seed 55 --set pitch=900 --set pressure=0.9 --set surface=metal --set dur=1.8 -o sfx/minion_chase_screech.wav` | CC0 |
| sfx/minion_growl.ogg | 2.4 | derived from `minion_alert.ogg` with ffmpeg: `asetrate=48000*0.5,aresample=48000,lowpass=f=700,highpass=f=70,tremolo=f=9:d=0.5,volume=2.2` (an octave down, rumbling) | CC0 |
| sfx/minion_hiss.ogg | 1.6 | derived from `whisper.ogg` with ffmpeg: `atrim=0.3:1.9,highpass=f=1800,tremolo=f=11:d=0.8` (dry sniffing / hissing breath) | CC0 |
| sfx/pickup.ogg | 1.7 | `lostwave render coin --seed 50 --set style=chime -o sfx/pickup.wav` | CC0 |
| sfx/stinger.ogg | 6.2 | `lostwave render stinger --seed 47 --set dur=4 -o sfx/stinger.wav` | CC0 |
| sfx/torch_ignite.ogg | 3.0 | `lostwave render fire --seed 52 --set size=candle --set dur=3 --set loop=False -o sfx/torch_ignite.wav` | CC0 |
| sfx/trap_trigger.ogg | 0.9 | `lostwave render relay --seed 53 --set style=classic --set size=2.5 --set clicks=2 -o sfx/trap_trigger.wav` | CC0 |
| sfx/whisper.ogg | 6.9 | `lostwave render whisper --seed 45 --set dur=4 --set voices=3 --set intensity=0.8 -o sfx/whisper.wav` | CC0 |

## Notes / approximations
- footstep dirt = `gravel` surface; stone = `concrete` (room 0.3); wood = `wood` (creak 0.7).
- door_open / creak: `rope style=sway` (wood) as closest preset; docs say rope is not a true hinge model. door_close: `impact`.
- hide_barrel = whoosh + hollow thud (`hide_barrel_thud.ogg`), play together.
- crow_distant and night_insects: no native preset; built with `lostwave design` (see design/*.json). Crow is a rough synthetic caw x3; insects are filtered crackle trains (cricket-like).
- bard_song: `ballad` with male folk vocal in an invented language (no real lyrics), 20 s, not a loop.
- minion_alert / minion_chase_screech: `stinger` (high pitch, short) and `scrape` metal (high pressure).
- Loops are seamless as WAV; OGG encoder padding may add a tiny gap on some engines.
