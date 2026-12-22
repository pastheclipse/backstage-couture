# Backstage Couture (Кутюр за кулисами)

Модный Roblox-опыт в стиле editorial haute couture (placeId `109168746538519`, universeId `10791886407`, snapshot **v98**).

## Особенности / Features
- **4 уникальных подиума и рассадки зрителей:**
  - `TOKYO · ARASAKA` — неоновые сумерки, прямая дорожка и 2-рядные VIP-трибуны.
  - `PARIS · ATELIER` — золотой час, мраморный медальон, люстры и изогнутый амфитеатр-подкова.
  - `MILAN · BRUTAL` — стальной монолит, узкая дорожка и асимметричные бетонные ярусы с цианом.
  - `CATHEDRAL · NOIR` — свечной нуар, крестообразный трансепт, окно-роза и повёрнутые готические скамьи.
- **360° гримёрка (`BackstageStudio`):** светлое ателье с мебелью (зеркало-трельяж, стеллажи с подсветкой, манекен, кресло Art Deco, рейл, монстеры) и автоподстройкой палитры под город показа.
- **Гардероб и `СЛУЧАЙНЫЙ`:** поиск по каталогу Roblox, **14 проверенных силуэтов R15** с не повторяющейся колодой Shuffle-Bag и кешированием бандлов.
- **Соло и Онлайн-режим (до 12 игроков):** 18 тем, твисты, живое голосование, оценки жюри (`S+` – `C`), фото-режим с обложками журналов, ранги, квесты и бутик `Stitch`.
- **3-зонная адаптивная музыка:** отдельные плейлисты для `MENU`, `STUDIO` и `RUNWAY` (включая фирменный трек *Alkitran 132 BPM* — скрипт синтеза в `audio/synth_alkitran.ps1`).

## Структура проекта
```text
backstage-couture/
├── default.project.json       # Конфигурация Rojo 7
├── .gitignore
├── README.md
├── src/
│   ├── shared/Modules/        # ReplicatedStorage.Modules
│   │   ├── GameConfig.luau
│   │   ├── CameraPresets.luau
│   │   └── ScoringRules.luau
│   ├── server/                # ServerScriptService
│   │   ├── DataService.server.luau
│   │   ├── RewardService.server.luau
│   │   ├── WardrobeService.server.luau
│   │   └── RoundManager.server.luau
│   └── client/                # StarterPlayer.StarterPlayerScripts
│       ├── CameraController.client.luau
│       ├── RunwayController.client.luau
│       └── BackstageUIController.client.luau
├── audio/
│   └── synth_alkitran.ps1     # Генератор лупа Alkitran 132 BPM (.wav игнорируется в git)
└── docs/
    └── scene-hierarchy.json   # Снимок иерархии сцены, remotes, VenueKits и Lighting (v98)
```

## Запуск через Rojo
1. Установите [Rojo 7](https://rojo.space/) и плагин Rojo в Roblox Studio.
2. В корне репозитория выполните:
   ```bash
   rojo serve default.project.json
   ```
3. В Roblox Studio подключитесь к локальному серверу Rojo.

> **Примечание о 3D-карте:** код синхронизируется через Rojo. Чтобы также сохранить 3D-модели (`BackstageStudio`, `RunwayZone`, `VenueKits`, NPC), экспортируйте плейс из Studio через **File → Save to File As…** (`.rbxl`).

## Как загрузить на GitHub
```bash
git remote add origin https://github.com/<username>/<repo-name>.git
git push -u origin main
```
