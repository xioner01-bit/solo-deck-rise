# SOLO DECK: RISE Asset Pipeline

This project now has a fixed place for art and audio assets. Add files to these folders and keep the names stable so code and scenes can pick them up without extra wiring.

## Folder Layout

`assets/art/backgrounds/`
Full-screen backgrounds for menu, shelter, map, biomes, reward, and end screens.

`assets/art/cards/`
Future replacement card faces and backs. The current playable deck still uses `res://cards/`.

`assets/art/icons/`
Small UI icons for resources, paths, room types, and buttons.

`assets/art/ui/`
Panels, button skins, progress bars, frames, and other reusable UI textures.

`assets/art/vfx/`
Spritesheets or simple textures for visual effects: fog pulse, consonance glow, reveal flash.

`assets/fonts/`
Runtime fonts for all UI text.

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

## Required Icon Filenames

Use transparent `.png` icons. Map status icons are small and should stay readable at mobile scale.

- `assets/art/icons/room_open.png` - open door icon for rooms that can be entered.
- `assets/art/icons/room_locked.png` - lock icon for rooms that are not available yet.

Recommended map status icon size: `64x64`. The game renders them inside a `26x26` slot on each tower-map room.

Optional ability icons use this naming:

- `assets/art/icons/ability_peek_hidden.png`
- `assets/art/icons/ability_rewind.png`
- `assets/art/icons/ability_golden_rush.png`
- `assets/art/icons/ability_double_bottom.png`
- `assets/art/icons/ability_shuffle_hidden.png`
- `assets/art/icons/ability_magnetic_storm.png`
- `assets/art/icons/ability_shadow_pocket.png`
- `assets/art/icons/ability_royal_decree.png`
- `assets/art/icons/ability_mimicry.png`
- `assets/art/icons/ability_sacrifice.png`
- `assets/art/icons/ability_echo_luck.png`
- `assets/art/icons/ability_sight_through_time.png`

Recommended ability icon size: `96x96`, transparent PNG. The HUD renders them as small collected-ability buttons near the bottom panel.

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

## Main Menu UI Art

The main menu supports a custom panel image and custom button images. Put them in `assets/art/ui/`.

### Menu Panel

Filename: `assets/art/ui/menu_panel.png`

Size: `780x920`.

This is the full central menu plate. It should be a decorative background plate. The built-in `TitleLabel` and `SubtitleLabel` stay visible above it, so do not bake required text into the image unless it is intentionally decorative or exactly matches the live text.

When this file exists, the default gray Godot panel background is removed automatically.

Panel placement on the base `1080x1920` canvas:

- X: `150..930`
- Y: `386..1306`
- Width: `780`
- Height: `920`

Suggested content zones inside `menu_panel.png`:

- Title/logo zone: x `56..724`, y `72..194`
- Subtitle/lore line zone: x `78..702`, y `216..344`
- Button block zone: x `140..640`, y `492..770`
- Bottom decorative breathing room: y `800..920`

Do not draw the game title into `menu_panel.png` if you are using the separate logo asset below.

### Main Menu Logo

Filename: `assets/art/ui/menu_logo.png`

Recommended size: `668x122`, transparent PNG.

The logo is drawn in the old title slot inside `menu_panel.png`:

- X: `56..724`
- Y: `72..194`
- Width: `668`
- Height: `122`

If this file exists, the text label `SOLO DECK: RISE` is hidden and the logo is shown instead. The subtitle remains live text.

### Main Menu Buttons

Required normal state:

- `assets/art/ui/menu_button_normal.png`

Optional states:

- `assets/art/ui/menu_button_hover.png`
- `assets/art/ui/menu_button_pressed.png`
- `assets/art/ui/menu_button_disabled.png`

Button image size: `500x120`.

The button text is still rendered by Godot, so make the button images as frames/plates without baked text unless you deliberately want to later hide the text in scene code.

If the button file has transparent padding, the game crops the visible alpha area and stretches it to the full `500x120` button slot. For the cleanest result, export the plate so the visible frame fills most of the `500x120` canvas height.

Button positions inside `menu_panel.png`:

- Start button: x `140..640`, y `492..612`
- Exit button: x `140..640`, y `650..770`

Current button labels:

- `Войти в убежище`
- `Выйти из игры`

Keep the center of each button calm enough for readable text. Put ornaments at the edges and corners.

## Required Font Filenames

Put fonts in `assets/fonts/`. The game supports `.ttf` and `.otf`; use one extension per font.

Main text font:

- `assets/fonts/main.ttf`
- or `assets/fonts/main.otf`

Title font:

- `assets/fonts/title.ttf`
- or `assets/fonts/title.otf`

`main` is used for normal labels and buttons. `title` is used for large headings such as the game title, overlay titles, and the current room label.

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
