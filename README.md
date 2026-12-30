# AFTERMATH — Последний посёлок

A third-person survival-horror prototype set in a fictional Russian rural settlement after a catastrophic outbreak.

## Current prototype

- Godot 4.x / GDScript, desktop-first.
- Third-person movement, mouse orbit camera, sprint, jump.
- Melee attack and basic infected chase/attack AI.
- Health and stamina HUD, death/restart loop.
- Blockout settlement: Soviet apartment blocks, private houses and yards, school, two shops, clinic, bus stop, damaged buildings, road, abandoned cars, utility poles and trees.
- Atmospheric lighting, sky and fog.

All current geometry is generated procedurally at runtime. It is a gameplay blockout, not final production art.

## Run

1. Install Godot 4.4 or newer (4.x).
2. Import the project.godot file.
3. Press F5 / Run Project.

## Controls

| Action | Input |
|---|---|
| Move | WASD |
| Sprint | Shift |
| Jump | Space |
| Look | Mouse |
| Melee | Left mouse / F |
| Interact | E |
| Release/capture mouse | Esc |
| Restart after death | R |

## Roadmap

1. Replace blockout geometry with licensed modular Russian/Soviet environment assets.
2. Add real character rigs, locomotion/attack/death animations and audio.
3. Add navigation-based infected AI, perception, groups, indoor traversal and hit reactions.
4. Add loot, inventory, weapons, crafting, doors, searchable interiors and safehouse.
5. Add save/load, quests, weather, day/night, optimization and automated project validation.

## Reuse and licensing

Potential reference implementations to audit before integration:
- GDQuest Godot 4 third-person controller — MIT code; CC-BY 4.0 assets: https://github.com/gdquest-demos/godot-4-3d-third-person-controller
- Zombie Zone — MIT, Godot 4.7; useful for zombie director and combat architecture, but its co-op shooter structure is not a drop-in open-world survival framework: https://github.com/zees-games/game-zombie-zone

No third-party source or asset has been copied into this first commit. Integrations should be pinned to a commit and credited in THIRD_PARTY_NOTICES.md after compatibility and license review.