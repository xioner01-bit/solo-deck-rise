# SOLO DECK: RISE Agent Guide

This file is the operating guide for Codex, OMX, and any child agents working in this repository.
It applies to the whole project.

## Project Summary

SOLO DECK: RISE is a Godot 4.6 mobile-first portrait solitaire roguelite.
The player moves through a tower map, clears solitaire rooms, drafts run abilities, gains rewards, and banks meta-progression between runs.

The project is intentionally small and script-driven:

- Engine: Godot 4.x, `config/features` currently includes `4.6` and `Mobile`.
- Main scene: `Game.tscn`, referenced from `project.godot`.
- Viewport target: `1080x1920`, portrait, `canvas_items` stretch with `expand` aspect.
- Language: GDScript.
- Persistent save: `MetaProgress.gd` writes `user://meta_progress.json`.
- Autoload singleton: `AudioDirector.gd` registered as `AudioDirector` in `project.godot`.

## Repository Layout

- `project.godot` - Godot project settings, main scene, autoloads, viewport, rendering.
- `Game.tscn` / `Game.gd` - top-level scene and state orchestration for menu, shelter, draft, map, gameplay, rewards, pause, and end screens.
- `DeckManager.gd` - core solitaire board, drag/drop, piles, stock/waste, room completion, ability execution, snapshots/history, UI refresh.
- `RunState.gd` - run data model, ability definitions, boons, relics, modifiers, serialization.
- `RunController.gd` - tower map generation, room selection, reward generation/application.
- `RoomController.gd` - per-room consonance/fog objectives and progress tracking.
- `RoomDefinition.gd` - room type definitions, titles, modifiers, and flavor.
- `SolitaireRules.gd` - solitaire move legality rules.
- `Card.gd` / `Card.tscn` - card visuals and card interaction helpers.
- `Pile.gd` - pile data structure, layout, hitboxes, highlights.
- `MapOverlay.gd` / `MapOverlay.tscn` - tower map UI and room selection signal.
- `MetaProgress.gd` - long-term memory shard progression and upgrades.
- `RewardController.gd` - reward text formatting.
- `AudioDirector.gd` - music/SFX routing and audio bus setup.
- `VisualCatalog.gd` - centralized lookup for optional art/UI/icon textures.
- `*.tscn` overlays - HUD, menu, shelter, draft, reward, pause, end, and map presentation.
- `cards/` - current playable card deck textures loaded by `Card.gd`.
- `assets/` - new art/audio asset pipeline.
- `docs/ASSET_PIPELINE.md` - canonical asset naming and visual/audio direction.
- `.omx/` - OMX runtime state, logs, plans, metrics, and setup data. Do not hand-edit runtime state unless repairing OMX itself.

## Gameplay Architecture

High-level flow:

1. `Game.gd` starts in main menu and loads `MetaProgress`.
2. Player opens shelter, selects starting loadout in draft, then `RunController.start_run()` creates the tower map.
3. `MapOverlay` emits `room_selected(node_id)`.
4. `RunController.take_selected_room_definition()` builds a room and applies it to `DeckManager.run_state`.
5. `DeckManager.start_next_room()` deals solitaire and owns active board interaction.
6. `RoomController` tracks room goals while `DeckManager` reports foundation, reveal, move, draw, and recycle events.
7. On win/loss, `DeckManager` emits `round_won(summary)` or `round_lost(summary)`.
8. `Game.gd` handles rewards, meta currency, end state, or the next map choice.

Main ownership boundaries:

- Keep run-level rules, abilities, boons, relics, and serializable run data in `RunState.gd`.
- Keep map/path/reward-offer generation in `RunController.gd`.
- Keep active card manipulation and solitaire interactions in `DeckManager.gd`.
- Keep room objective math in `RoomController.gd`.
- Keep pure move legality in `SolitaireRules.gd`.
- Keep UI layer switching and scene-level flow in `Game.gd`.

## Asset Rules

Use `docs/ASSET_PIPELINE.md` as the source of truth for asset names and visual direction.

- Current playable cards are loaded from `res://cards/card-{suit}-{rank}.png` and `res://cards/card-back1.png`.
- Future replacement card art belongs under `assets/art/cards/`, but do not switch runtime loading there without a deliberate `Card.gd` change.
- Full-screen backgrounds belong under `assets/art/backgrounds/` and are looked up by `VisualCatalog.gd`.
- Music keys and SFX keys are centralized in `AudioDirector.gd`.
- Missing optional art/audio should fail softly. Preserve the existing `ResourceLoader.exists()` pattern.

## Development Commands

Use these from the repository root.

```sh
'/Applications/Godot.app/Contents/MacOS/Godot' --headless --path /Users/rishat/solo-deck-rise --quit
```

This is the primary lightweight project-load verification command available in this workspace.
If Godot is installed elsewhere, discover the local binary before changing project files.

Useful read-only inspection:

```sh
rg -n "class_name|func|signal|const" *.gd
rg --files
```

There is no dedicated automated test suite in the repository yet. For behavior-sensitive logic, prefer adding small Godot-compatible checks or a narrow temporary verification scene/script only when the change justifies it.

## Coding Conventions

- Preserve existing GDScript style: tabs for indentation in `.gd` files, typed variables where the surrounding code uses them, and small helper methods near related logic.
- Keep changes scoped and reversible.
- Prefer editing existing systems over adding new abstraction layers.
- Do not introduce new dependencies unless the user explicitly asks.
- Do not rewrite `.tscn` files by hand unless the scene change is small and the text format is already clear; prefer Godot editor-generated structure when possible.
- Do not edit `.uid`, `.import`, `.godot/`, or generated import/cache files unless required by the change.
- Respect current Russian in-game copy and terminology. New player-facing text should match the existing tone.
- Maintain mobile portrait readability. Avoid UI changes that assume landscape or desktop-only layout.
- For cleanup/refactor work, first identify existing behavior, then lock or verify it before simplifying.

## Git And Worktree Safety

- The worktree may contain user changes. Never reset, checkout, or revert changes you did not make unless explicitly asked.
- Before editing, check relevant files and `git status --short`.
- If a file already has unrelated user edits, work around them and keep your diff minimal.
- Commit messages, when requested, must follow the Lore Commit Protocol from the workspace instructions.

## OMX Guidance

This project has OMX state under `.omx/`, but Codex App sessions may not have an attached OMX tmux runtime.

- Use direct solo execution for ordinary scoped code changes.
- Use Codex native subagents only for independent bounded subtasks when that materially improves throughput.
- Use OMX skills/modes only when they are explicitly available in the current surface or the user asks to launch the OMX CLI runtime.
- Do not treat `.omx/state/*` as source code. Runtime hooks own normal state writes.
- Store durable project knowledge in this `AGENTS.md`, docs, or `.omx` wiki/memory only when asked or when it clearly helps future sessions.

## Verification Expectations

Before claiming completion:

- Run the Godot headless project-load command for changes that touch scripts, scenes, assets, autoloads, or project settings.
- For pure documentation changes, inspect the rendered/created file and confirm the diff is limited to the intended docs.
- Report verification honestly, including commands that could not be run.

## Current Known Gaps

- No committed automated test harness is present.
- `DeckManager.gd` is large and owns several responsibilities; refactors should be incremental and behavior-locked.
- Optional asset paths are being introduced gradually, so missing art/audio files are normal and should not break gameplay.


## Vision

**Vision**  
**Solitare Hero** это рогалик про восхождение через мистические расклады. Игрок не сражается и не убивает, а восстанавливает **Великий Узор** мира, возвращая хаосу порядок. Каждый забег это путь по сакральным залам Колоды к **Трону Солитера**, где пребывает **Бог Солитера**: хранитель памяти, ритма и равновесия мастей.

Солитер остаётся главным:

- основной скилл игрока это чтение расклада;
- способности лишь мягко меняют правила и дают новые линии решений;
- прогресс строится вокруг качества игры в пасьянс, а не вокруг боёвки.

**Мир**  
Когда-то мир держался на **Четырёх Домах Мастей**. Каждый Дом хранил свой аспект порядка:

- Черви: память, интуиция, сострадание, скрытое знание.
- Бубны: свет, изобилие, мастерство, благодать.
- Трефы: рост, терпение, устойчивость, созидание.
- Пики: закон, судьба, завершённость, восхождение.

Но Великий Расклад был нарушен. Карты потеряли место, закрытые карты стали Забытыми, а между Домами возник разлад. Игрок это **Хранитель Расклада**, которому поручено пройти Путь Колоды, восстановить созвучие мастей и пробудить Бога Солитера.

**Главные ресурсы**

- Созвучие: главный прогресс комнаты. Получается за карты в foundation, открытие скрытых карт, чистые комбо, эффективную игру.
- Туман: мера беспорядка. Растёт от лишних пролистываний stock, тупиковых циклов, затянутой игры, проклятий комнаты.
- Благодать: валюта забега. Тратится в святилищах, мастерских, на редкие благословения и очищение Тумана.
- Заряды: топливо для трёх способностей слева/в центре/справа.
- Память: мета-валюта между забегами для постоянной прокачки Хранителя.

**Условия комнаты**  
В комнате игрок не “убивает босса”, а должен:

- набрать нужный уровень Созвучия;
- не переполнить шкалу Тумана;
- по возможности закончить комнату с высоким качеством расклада.

Результат комнаты:

- Чистый расклад: максимум наград.
- Завершённый ритуал: стандартная награда.
- Срыв ритуала: поражение комнаты/конец забега или сильный штраф.

**Три биома**

1. **Сад Первой Раздачи**  
    Тема: обучение миру, мягкий порядок, зелёные и светлые палаты.  
    Особенности:
    - больше reveal-механик;
    - безопасные комнаты;
    - common и normal blessings;
    - учит строить foundation и сохранять темп.

Финал биома:

- Испытание Первого Узора  
    Нужно собрать foundation равномерно и удержать низкий Туман.

2. **Архив Перемешанных Судеб**  
    Тема: библиотека, зеркала, скрытая информация, странные правила.  
    Особенности:
    - комнаты с искажением draw;
    - карты, меняющие цвет или значение;
    - редкие и unique blessings;
    - проверка на планирование и адаптацию.

Финал биома:

- Зеркальный Расклад  
    Часть правил инверсирована, но за точные цепочки даётся много Созвучия.

3. **Лестница Трона**  
    Тема: торжественные залы, золото, ночное небо, закон мастей.  
    Особенности:
    - мало ресурсов, высокие ставки;
    - легендарные палаты;
    - комнаты на чистоту исполнения;
    - финальная сборка билда.

Финал:

- Трон Солитера  
    Не бой, а высшее испытание расклада. Идея: несколько фаз одной сакральной партии с особыми условиями гармонии.

**Типы комнат**

- Зелёная палата: безопасный расклад, common blessing или небольшая Благодать.
- Красная палата: рискованный расклад, больше Тумана, но rare/unique blessing.
- Легендарная палата: особое правило мира, relic или сильный boon.
- Святилище: выбрать 1 из 3 благословений одного Дома масти.
- Мастерская: улучшить одну из 3 способностей.
- Сад Тишины: снизить Туман, восстановить стабильность.
- Сокровищница: короткая жадная партия на Благодать.
- Архив: открыть знания о будущих картах, получить эффекты предвидения.
- Перекрёсток: выбор следующего маршрута с видимыми рисками.

**Три постоянных слота способностей**  
Это ядро билда. Не раздувать панель выше трёх.

- Левый слот: Печать Взора.  
    Про reveal, peek, знание, информацию.
- Центральный слот: Печать Порядка.  
    Про перестройку стола, foundation, колонны, структуру.
- Правый слот: Печать Воли.  
    Про спасение от тупиков, большие вмешательства, редкие сильные эффекты.

Во время забега:

- способности не плодятся бесконечно;
- они заменяются, усиливаются или получают модификаторы;
- каждые 5 карт в foundation дают заряд;
- в конце комнаты даётся boon, который либо улучшает слот, либо меняет его.

**20 благословений**

1. Шёпот Червей  
    Показывает одну скрытую карту на 5 секунд.
    
2. Мягкая Память  
    Первое раскрытие скрытой карты в комнате даёт двойное Созвучие.
    
3. Сердечный Ритм  
    Если 3 хода подряд без draw, снижается Туман.
    
4. Алый След  
    После открытия скрытой карты следующая карта в foundation даёт +1 заряд Созвучия.
    
5. Свет Бубен  
    Следующие 5 карт в foundation дают больше Благодати.
    
6. Золотая Нить  
    Один раз за комнату можно купить boon со скидкой.
    
7. Рука Мастера  
    Следующий draw открывает 1 карту вместо 3.
    
8. Сокровенная Чеканка  
    За чистое завершение комнаты даёт бонусную Память.
    
9. Корни Треф  
    Первая пустая колонка в комнате даёт сильный бонус к Созвучию.
    

10. Терпение Листьев  
    Каждый ход без recycle stock снижает рост Тумана.
    
11. Садовник Узора  
    Можно один раз перетасовать только скрытые карты tableau.
    
12. Живая Колонна  
    Если освободил колонку, следующая перестройка tableau бесплатна по Туману.
    
13. Закон Пик  
    Автоотправка доступных карт в foundation даёт больше Созвучия.
    
14. Вертикаль Судьбы  
    Каждая 4-я карта в foundation даёт бонус к счёту и Благодати.
    
15. Строгий Порядок  
    Foundation, собранные без лишних draw, повышают качество комнаты.
    
16. Лестница Королей  
    Короли в пустые колонны приносят бонусный темп.
    
17. Теневой Карман  
    Открывает резервную ячейку на одну карту.
    
18. Королевский Указ  
    Превращает открытую карту в короля той же масти.
    
19. Мимикрия Архива  
    Меняет цвет выбранной карты.
    
20. Взгляд Сквозь Время  
    На 15 секунд показывает все скрытые карты стола.
    

**Legendary blessings**

- Эхо Узора  
    Повторяет последнюю использованную способность бесплатно.
- Печать Безмолвной Колоды  
    Первый recycle stock в комнате не повышает Туман.
- Зов Трона  
    Каждая 5-я foundation-карта даёт не только заряд, но и выбор из 2 усилений.
- Совершенный Расклад  
    Если завершил комнату без срыва и с низким Туманом, получаешь двойную награду.

**Мета-прогрессия Хранителя**  
Между забегами игрок вкладывает Память в древо порядка.

Ветки:

- Память  
    Больше информации, лучшие reveal-эффекты, шанс редких благословений.
- Мастерство  
    Стартовый бонус к Благодати, скидки, усиление reward room.
- Ритм  
    Меньше роста Тумана, бонус за чистые комбо, мягче штрафы stock.
- Печати  
    Открытие новых стартовых способностей и улучшенных версий 3 слотов.

Примеры постоянных апгрейдов:

- +1 стартовый заряд.
- +1 выбор blessing в святилище.
- Первый undo в комнате дешевле.
- Один раз за биом можно снизить Туман.
- Редкие комнаты встречаются чаще.
- Легендарные палаты становятся доступны раньше.

**Как должен ощущаться run**  
Начало:

- мало контроля;
- простые печати;
- осторожная игра.

Середина:

- появляются синергии;
- игрок выбирает маршрут осознанно;
- солитер начинает “петь”, если билд собран правильно.

Финал:

- высокая сложность раскладов;
- очень много значения у точности;
- победа ощущается как ритуал завершения, а не как добивание босса.

**Что реализовывать первым**

1. Комнатную структуру забега.
2. Созвучие и Туман как основные шкалы комнаты.
3. Нормальную выдачу boon-ов после комнаты.
4. Маршрут по комнатам.
5. Мета-валюту Память.
6. Затем биомы и Великие Узоры.

**Короткий питч**  
Solitare Hero — это мистический рогалик, где пасьянс остаётся главной механикой, а каждый расклад становится ритуалом восстановления порядка. Игрок проходит через палаты Колоды, получает благословения Домов Мастей, сдерживает Туман и собирает Созвучие, чтобы однажды достичь Трона Солитера и пробудить Бога Порядка.