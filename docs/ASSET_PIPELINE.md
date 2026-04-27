# SOLO DECK: RISE Asset Pipeline

This project now has a fixed place for art and audio assets. Add files to these folders and keep the names stable so code and scenes can pick them up without extra wiring.

## Folder Layout

`assets/art/backgrounds/`
Full-screen backgrounds for menu, shelter, map, biomes, reward, and end screens.

`assets/art/cards/`
Future replacement card faces and backs. The current playable deck still uses `res://cards/`.

`assets/art/icons/`
Small UI icons for resources, seals, room types, and buttons.

`assets/art/ui/`
Panels, button skins, progress bars, frames, and other reusable UI textures.

`assets/art/vfx/`
Spritesheets or simple textures for visual effects: fog pulse, consonance glow, reveal flash.

`assets/music/`
Looping music tracks.

`assets/sfx/`
Short one-shot sound effects.

`assets/source/`
Source files that should not be loaded by the game: layered PSD/Krita files, original renders, DAW project exports, prompts, references.

## Required Music Filenames

Use `.ogg` for looping tracks. Keep intros out of the loop file unless the track is designed to loop cleanly with the intro.

- `assets/music/menu.ogg`
- `assets/music/shelter.ogg`
- `assets/music/map.ogg`
- `assets/music/biome_garden.ogg`
- `assets/music/biome_archive.ogg`
- `assets/music/biome_throne.ogg`
- `assets/music/reward.ogg`
- `assets/music/end.ogg`

## Required SFX Filenames

Use `.wav` for short UI and card sounds. Keep these quiet and soft; solitaire should stay readable and not become noisy.

- `assets/sfx/button.wav`
- `assets/sfx/card_move.wav`
- `assets/sfx/card_draw.wav`
- `assets/sfx/card_reveal.wav`
- `assets/sfx/foundation.wav`
- `assets/sfx/ability.wav`
- `assets/sfx/room_goal.wav`
- `assets/sfx/room_complete.wav`
- `assets/sfx/room_fail.wav`
- `assets/sfx/reward.wav`
- `assets/sfx/map_select.wav`

## Required Background Filenames

Use `.png` for now. Recommended base size: `1080x1920`, with important visual information kept away from the top HUD and bottom ability panel.

- `assets/art/backgrounds/menu.png`
- `assets/art/backgrounds/shelter.png`
- `assets/art/backgrounds/map.png`
- `assets/art/backgrounds/biome_garden.png`
- `assets/art/backgrounds/biome_archive.png`
- `assets/art/backgrounds/biome_throne.png`
- `assets/art/backgrounds/reward.png`
- `assets/art/backgrounds/end.png`

### Main Menu Background

For `assets/art/backgrounds/menu.png`, use a wide master image instead of making separate files for every screen size.

Recommended master: `2560x1920`.

Keep the important composition inside the central portrait safe area: `1080x1920`, centered horizontally. On phones, the game will mostly show this central area. On desktop browser windows, the extra left and right art will be visible instead of stretching the portrait image.

Useful guide:

- Full file: `2560x1920`
- Central safe area: x `740..1820`, y `0..1920`
- Menu panel occupies roughly the center: x `540..2020`, y `380..1280` in the full master
- Footer/version area: keep y `1770..1920` calm and readable

Do not put important text, faces, symbols, or sharp landmarks near the far left/right edges. Those areas are desktop-only padding.

## Visual Direction

The tone should stay mystical and ceremonial, not combat-heavy.

- Garden: green glass, dawn light, soft card-table ritual, quiet recovery.
- Archive: mirrors, paper, moonlit shelves, hidden information, restrained strangeness.
- Throne: gold, night sky, solemn symmetry, high stakes, final ascent.
- UI: readable first. Use ornament as framing, not as clutter over cards.
- Cards: preserve suit/rank readability at mobile portrait scale.

## How The Game Uses Assets

Audio is routed through `AudioDirector.gd`, registered as an autoload singleton in `project.godot`.

Graphics paths are centralized in `VisualCatalog.gd`. It is safe to add files later: missing paths return `null` and should not break the project.

Current card gameplay still loads from `res://cards/card-{suit}-{rank}.png` and `res://cards/card-back1.png`. Replace those only when the full new deck is ready, or update `Card.gd` deliberately to use the new `assets/art/cards/` naming scheme.
