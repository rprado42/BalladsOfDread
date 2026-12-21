# Steam release checklist (project owner executes)

Code and builds are prepared here; Steamworks account steps and payments are the owner's.

## Before Steamworks
- [ ] Replace blockout with real art/audio; fill `ASSETS.md` with verified commercial licenses.
- [ ] Full playthrough QA against the Review Focus list in `docs/plan.md` (death/respawn, out-of-order clues, wrong trap items, minion pathing, keyboard/gamepad switch) on a real GPU, not headless.
- [ ] PT-BR and EN proofread by a native speaker.
- [ ] Install Godot 4.3 export templates; export Windows and Linux with `export_presets.cfg`; test the builds on clean machines.

## Steamworks (owner)
- [ ] Create Steamworks partner account and pay the app fee.
- [ ] Complete tax and bank forms.
- [ ] Create the app; set up depots and upload builds with SteamPipe.
- [ ] Store page: description, tags, screenshots, system requirements, languages (English, Brazilian Portuguese).
- [ ] Capsule images (header, small, main, vertical) and trailer.
- [ ] Age rating questionnaire (horror/violence content descriptors).
- [ ] Set price, release date (store page live early for wishlists), review period.
- [ ] Optional: Steam Input/Deck check, achievements, cloud saves (`user://save.json`).

## Legal
- [ ] Confirm nothing resembles Fears to Fathom names, scenes or assets.
- [ ] Credits screen listing Godot, GUT and every third-party asset.
