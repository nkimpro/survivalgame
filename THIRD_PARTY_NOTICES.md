# Third-party notices

## Zombie Zone / GameSpice

- Game: https://github.com/zees-games/game-zombie-zone
- Bootstrap: https://github.com/gamespice-platform/bootstrap
- Player controller: https://github.com/gamespice-platform/player-controller
- Camera: https://github.com/gamespice-platform/camera
- License: MIT. The respective upstream repositories contain the complete license texts.

The game source, zombie AI, survivor controller, camera modes, weapons, animations, combat, inventory, HUD, audio and wave systems are upstream components. This repository configures and assembles them; it does not claim authorship of those systems.

Zombie Zone's art is not all under one licence. Its upstream README and `licence.json` identify individual sources, including Quaternius Zombie Apocalypse Kit (CC0), Male City Zombie (CC0), and several modified zombie character assets under CC BY 4.0. The upstream repository's credit files and per-asset licence records must be retained with any redistributed build:
- https://github.com/zees-games/game-zombie-zone/blob/main/README.md
- https://github.com/zees-games/game-zombie-zone/blob/main/licence.json
- https://github.com/zees-games/game-zombie-zone/tree/main/sounds
- https://github.com/zees-games/game-zombie-zone/tree/main/assets/surfaces

## Kenney 3D asset kits

- Author: Kenney — https://kenney.nl
- Assets repository: https://github.com/shorepine/kenney
- Kits used: City Kit Suburban, City Kit Commercial, City Kit Industrial, City Kit Roads, Modular Buildings.
- License: CC0 1.0 Universal. See the upstream `LICENSE.txt` and https://creativecommons.org/publicdomain/zero/1.0/.

## Map assembly

The `zz_sosnovka.json` map uses the existing Zombie Zone map-document format and existing game props. Its building, vehicle, road, vegetation and street-furniture models are imported from the sources above or the Zombie Zone CC0 catalogue. No custom 3D mesh assets are authored in this repository.

## Zombie Zone Maps format

- Source: https://github.com/zees-games/zombie-zone-maps (schema reference commit `7e48cf33cba33958b70bd84f7d5b9f2dbe131fc7`)
- License: MIT.
- This build uses the upstream map-document format only. The setup script does not download the upstream community map pack. It installs only the original `zz_sosnovka.json` map authored for this repository. This avoids bundling maps whose source licences are missing or non-commercial.
