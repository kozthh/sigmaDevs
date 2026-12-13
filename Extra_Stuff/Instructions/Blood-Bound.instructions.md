# Blood Bound Demo Instructions

- **Game project root:** `sigmaDevs-main/` is the folder where the game is
  developed. Put all Godot scenes, scripts, project settings, imported game
  assets, and other implementation changes inside that folder, following its
  existing structure.
- The parent workspace contains reference material such as `Notes/`,
  `Instructions/`, and `Outside_Assets/`; these are not the game project root.
  Read from those folders as needed, but do not create or move game
  implementation files into them.
- Before running the game, importing assets, or changing project settings,
  locate and use `sigmaDevs-main/project.godot` as the project entry point.
- **Check the game notes before starting work.** Read
  `Notes/Blood-Bound-is-a-top-down-1.pdf` and treat it as the source of truth for
  the game concept, characters, levels, enemies, bosses, and visual direction.
- **This is a demo game, not a promise of the full production scope.** Focus on
  a small, polished, playable vertical slice that demonstrates the core loop:
  enter a room, fight infected enemies, collect DNA, buy or consume items,
  mutate abilities, defeat a boss, and progress to the next floor or a clear
  end state.
- **Do not invent lore or major systems that conflict with the notes.** When a
  detail is missing or unclear, state the assumption clearly and implement the
  smallest useful behavior needed for the demo.
- Prefer content, systems, and mechanics that can be seen and played in a short
  session. Defer endless content, broad post-launch features, and large
  meta-progression systems unless they are required to demonstrate the demo.

## Trello Project Plan

- The project task board is [Sigma Squad](https://trello.com/b/DPIRbYUW/sigma-squad).
  Consult it for the current task descriptions, labels, attachments, comments,
  and status when it is accessible. The board is private and may require the
  user to provide access.
- The PDF notes remain the design authority. Trello organizes work; it does not
  override the notes or expand the demo into full production scope.
- If the board cannot be opened, ask the user for a Trello export or the
  relevant card details. Do not request or handle the user's credentials, and
  do not guess at missing card requirements.
- A card with only a title, label, or attachment is not a full specification.
  Inspect available references, then implement only the smallest demo-relevant
  interpretation. Ask for clarification when different interpretations would
  materially change the feature.
- Treat the list names below as workflow states, not as permission to edit or
  move Trello cards. Do not change board data unless explicitly asked.

### Project task snapshot

This is the board state reviewed on 2026-12-13; check Trello for current status
before choosing work.

- **For Discussion:** Small-Feature; Damage Formulas; Get Map Ideas.
- **Task:** Loading Screen Guides; Add items that are limited-slot with passive
  modifiers that offer minor stat boosts or unique abilities; Boss System with
  multiple phases and reactive attack patterns; Create Enemy System and AI;
  Create the skills and attacks of the characters.
- **In-progress:** Level's Path; Damage System Design; Movement functions; Map
  generation code and randomization; SFX - Dustin; OST Music - Dustin; Create
  the story.
- **For review:** Create the artworks, backgrounds and models; Character Sprite;
  Combat System Design; Loading Screen and UI.
- **Complete:** Making Continuous Integration; REPO creation.

### Design details from Trello cards

- Separate combat damage into:
  - **Direct damage:** player attacks such as projectiles or melee, using a
    static damage formula affected by the player's loadout.
  - **Indirect damage:** environmental effects that can help or hinder based
    on the player's build; effects can add to direct damage and may backfire.
- Use environmental interactions only when they are readable and appropriate
  to the demo. Do not invent numerical damage formulas or a large simulation
  system; the Damage Formulas card has no written formula.
- Levels should teach mechanics or imply lore, maintain a coherent theme for
  each section, guide subtly without hand-holding, and leave room for
  experimentation.
- Favor horizontal ability choices (new ways to play) over a progression made
  only of increasingly large stat bonuses.
- Give environments a gameplay function. They may be useful or hazardous to
  the player, and should fit the room's theme.
- Trello's art notes mention a plain black background with animated slime in
  the lower-left and a possible small character-shirt adjustment. Review the
  associated card attachments before applying those references; do not treat
  them as a replacement for the notes' overall visual direction.
- The OST card contains a draft main-menu music reference. The SFX task has no
  written specification; inspect available references and preserve clear
  combat telegraphs.
- The continuous-integration card calls for checking code before it reaches
  `main`. Reuse the repository's existing checks and inspect the actual project
  setup before adding or changing CI.

## Outside Assets

- Check the workspace-root `Outside_Assets/` folder before implementing or
  changing loading screens, menus, music, or related visuals/audio. It contains
  external project references that may not yet be integrated into the Godot
  project.
- Current files observed:
  - `Outside_Assets/BloodBound_Loading.html` — standalone Blood Bound loading
    screen reference/prototype.
  - `Outside_Assets/OST Music/Menu-1 BB.mp3` — draft main-menu music.
- Inspect the relevant asset before use. Treat prototypes as references to
  adapt to the existing Godot UI and art direction, not as proof that the
  feature is already implemented or as a replacement for the notes.
- When a file needs to be used by the game, import or copy it deliberately into
  `sigmaDevs-main/` using the Godot project's existing asset structure and
  update references there. Keep the original in `Outside_Assets/` unchanged
  unless explicitly asked to modify it.
- The folder contents can change; re-list it when a task depends on an asset
  that is not listed here rather than assuming it exists.

### How to turn a Trello card into a demo change

1. Check the card's current list, labels, description, comments, and attached
   references. Confirm whether it is still active and relevant to the demo.
2. Check `Outside_Assets/` for relevant references, then compare the request
   with the PDF notes and the existing Godot project in `sigmaDevs-main/`. If
   they conflict, keep the notes and demo scope authoritative and call out the
   conflict.
3. Make game implementation changes only inside `sigmaDevs-main/`. Break the
   task into the smallest playable result that demonstrates the intended
   mechanic. Reuse existing scenes and scripts; avoid implementing unspecified
   production-scale systems.
4. Verify the behavior by opening `sigmaDevs-main/project.godot` in Godot and
   running the relevant existing checks. For map or progression work, verify a
   valid route and no soft locks.
5. Report what was implemented, what was tested, and any card details or
   attachments that remain unclear. Do not mark Trello work complete unless
   explicitly asked and the work has actually been verified.

## Core Game Identity

- Build and preserve the top-down twin-stick shooter controls and feel.
- The setting is a gore-filled, infection-driven, hell-like dungeon crawler.
- The player consumes enemies to collect DNA and use infection as an advantage.
- DNA is both trade currency and a mutation resource.
- Rooms should feel deliberate and readable: use hand-designed layouts, not
  random scenery assembled from disconnected pieces.
- Procedural generation is a demo feature. Each run may select a sequence of
  custom-built rooms using a seed; it must not generate broken, unreachable, or
  impossible-to-clear maps.
- Keep combat fast enough for a twin-stick shooter, with strong hit reactions,
  clear enemy telegraphs, readable projectiles, and accessible visual feedback.
- Match the dark, grotesque, hell-themed art direction. Keep gore, infection,
  mutations, and bosses impactful without making gameplay states unreadable.

## Demo Scope

- Create one focused floor or a short sequence of rooms, rather than the entire
  dungeon and final story encounter.
- Include:
  - A starting character and one alternate starting character when feasible.
  - At least one ranged combat style and one melee combat style.
  - Several infected enemy behaviors instead of many cosmetic variants.
  - A rewarding room-cleared state.
  - DNA collection and at least one meaningful purchase or mutation choice.
  - One floor boss or one polished boss encounter.
- The starting player state must be immediately understandable.
- The run should have a clear start, progression, ending, and restart/return
  flow.
- A short, stable demo is better than an incomplete implementation of every
  planned character, floor, enemy, item, and boss.

## Character Notes

- **The Fused:** Main player personality and balanced starting character.
  - 3 hearts.
  - Starts with **Tears of Blood**.
- **The Ripper:** Insane/aggressive personality.
  - 2 hearts.
  - Starts with **Spine Sword Chainsaw**.
  - Deals more damage.
  - Moves slower.
- **The Voyager:** Greedy unlockable personality.
  - 3 hearts.
  - Faster movement.
  - Gold coins act as ammunition for their gun.
  - Starts with 15 gold.
  - Uses melee when no gold coins remain.
  - Thrown coins should despawn when not picked up.
- Add or change character stats only with an in-game reason. Do not silently alter
  the notes' intended strengths and weaknesses.

## Maps and Generation

- Prefer manually designed room scenes arranged through seedable generation
  logic.
- Every room should have:
  - A valid player spawn.
  - A clear first objective.
  - Valid enemy spawn positions.
  - Working exits and/or a boss trigger.
  - A readable reward or mutation state after completion.
- A shared seed must reproduce the same demo map order and layout.
- Random generation must remain deterministic for a given seed.
- Validate the generated result before allowing the player into it.
- Use a small room pool for the demo unless expanding it does not create extra
  QA or performance risk.

## Enemies and Bosses

- Enemy behavior should be distinct and easy to read:
  - Movement pattern.
  - Attack telegraph.
  - Damage and recovery windows.
  - Interaction with player abilities and room boundaries.
- Boss fights need a clear theme, predictable phases, visible attack warnings,
  and a victory condition.
- The boss should be capable of showing why the player wants to reach the next
  floor or story revelation, but avoid writing a full ending or lore sequence
  that is outside the demo.

## Implementation Rules

- Inspect the existing project structure before changing code or assets.
- Reuse existing Godot scenes, scripts, resources, naming patterns, input maps,
  shaders, and project settings. Do not introduce a parallel architecture.
- Keep gameplay logic data-driven where the project already supports resources,
  exports, or data tables.
- Separate reusable gameplay systems from demo-specific content.
- Use typed GDScript when consistent with the project.
- Keep scene, script, and resource names consistent and descriptive.
- Add or update the relevant input mapping instead of hardcoding keys.
- Add safe null/state checks instead of relying on uninitialized references.
- Prevent soft locks: rooms must close/open correctly, enemies must not leave
  progression blocked, bosses must be reachable, and exits must lead somewhere.
- Clean up temporary nodes, projectiles, enemies, timers, tweens, and visual
  effects appropriately.
- Avoid unbounded spawning, procedural loops without limits, or expensive work
  in frame-by-frame scene setup.

## Art, Audio, and UI

- Match the source art direction while keeping silhouettes and gameplay
  indicators readable.
- UI should communicate health, active weapon/ability, DNA/gold, objective,
  room state, seed, and boss health as needed.
- Use accessible contrast and avoid communicating danger through color alone.
- Audio should support actions and enemy telegraphs; it must not hide essential
  gameplay signals.
- Prefer placeholder effects only when they are clearly temporary and do not
  block validation of the actual mechanic.

## Workflow

- Before editing, identify the relevant Godot scenes, scripts, resources, and
  the notes that justify the change.
- Make the smallest complete implementation for the requested feature.
- Add or update demo-focused tests, scene checks, or manual verification steps
  when tooling is available.
- Verify:
  - The project opens and the demo scene starts without errors.
  - Movement and both attack inputs work.
  - DNA/gold pickup and mutation/purchase behavior work.
  - Room completion and boss/gate progression work.
  - The chosen seed can reproduce the same demo layout.
  - Save, menu, restart, or return-to-menu behavior is not left broken.
- If a task is not achievable as a small demo, stop before adding broad
  infrastructure and clearly describe the missing dependency or decision.
- Do not change unrelated project areas, remove existing work, or reset scene
  edits that you did not create.
