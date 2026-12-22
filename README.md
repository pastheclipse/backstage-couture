# Backstage Couture

An editorial haute couture fashion and runway game built for **Roblox** in **Luau**, structured as a **Rojo 7** project.

- **Place ID:** `109168746538519`
- **Universe ID:** `10791886407`
- **Snapshot:** `v98`

---

## Features

- **4 Runway Venues & Custom Audience Layouts** — each venue comes with bespoke architecture, lighting/post-processing profiles, and physical NPC seating:
  - **`TOKYO · ARASAKA`** — neon twilight skyline, straight catwalk, and 2-tier VIP bleachers.
  - **`PARIS · ATELIER`** — golden-hour marble hall, central medallion, chandeliers, and a curved horseshoe amphitheater.
  - **`MILAN · BRUTAL`** — brutalist steel monolith, narrow catwalk, and staggered concrete tiers with cyan accents.
  - **`CATHEDRAL · NOIR`** — candlelit gothic noir, cruciform transept, rose window, and angled pews.
- **360° Backstage Atelier (`BackstageStudio`)** — fully furnished dressing studio featuring a triple vanity mirror, lit couture alcoves, mannequin, Art Deco seating, clothing racks, botanical props, and automatic palette/shader synchronization with the active runway venue.
- **Avatar Catalog Wardrobe & Smart Randomizer** — real-time Roblox catalog search across hair, 3D faces, outfits, accessories, skin tones, and proportions, paired with **14 verified R15 body presets** served via a non-repeating Fisher-Yates shuffle-bag and async bundle cache.
- **Solo & Online Show Modes (up to 12 Players)** — 18 editorial themes, runway twists, live audience voting, multi-criteria jury grades (`S+` to `C`), magazine-cover Photo Mode, stylist progression ranks, daily quests, and the **Stitch Boutique** (poses, auras, studio backdrops, camera filters).
- **3-Zone Adaptive Soundtrack** — dedicated playlists for `MENU`, `STUDIO`, and `RUNWAY` with smooth equal-power crossfades, load-timeout watchdog, and a custom synthesized *Alkitran 132 BPM* runway loop (generator script in `audio/synth_alkitran.ps1`).

## Project Structure

```text
backstage-couture/
├── default.project.json                # Rojo 7 project mapping
├── .gitignore
├── README.md
├── src/
│   ├── shared/Modules/                 # ReplicatedStorage.Modules
│   │   ├── GameConfig.luau             # Themes, venues, shop catalog, audio playlists, tuning
│   │   ├── CameraPresets.luau          # Menu, studio, runway, and photo-mode camera rigs
│   │   └── ScoringRules.luau           # Multi-criteria jury grading & reward formulas
│   ├── server/                         # ServerScriptService
│   │   ├── DataService.server.luau     # Player profiles, currency, ranks, unlocks, quests
│   │   ├── RewardService.server.luau   # Daily rewards, quest progression, VIP perks
│   │   ├── WardrobeService.server.luau # Catalog search, outfit application, 14 R15 shuffle-bag
│   │   └── RoundManager.server.luau    # Solo & multiplayer show loop, voting, venue switching
│   └── client/                         # StarterPlayer.StarterPlayerScripts
│       ├── CameraController.client.luau
│       ├── RunwayController.client.luau
│       └── BackstageUIController.client.luau
├── audio/
│   └── synth_alkitran.ps1              # Procedural synth script for the Alkitran 132 BPM loop
└── docs/
    └── scene-hierarchy.json            # Exported scene hierarchy, remotes, VenueKits & Lighting (v98)
```

## Tech Stack

- **Language:** Roblox Luau (client / server / shared module architecture)
- **Tooling:** [Rojo 7](https://rojo.space/) for filesystem-to-Studio synchronization
- **Roblox APIs:** `AvatarEditorService` / Catalog Search, `HumanoidDescription`, `DataStoreService`, `Lighting` & Post-Processing (`Atmosphere`, `BloomEffect`, `ColorCorrectionEffect`, `SunRaysEffect`), `TweenService`
- **Audio Tooling:** PowerShell procedural WAV synthesis (`audio/synth_alkitran.ps1`)

## Local Development (Rojo)

1. Install [Rojo 7](https://rojo.space/) and the Rojo plugin in **Roblox Studio**.
2. Clone the repository and start the sync server:
   ```bash
   git clone https://github.com/pastheclipse/backstage-couture.git
   cd backstage-couture
   rojo serve default.project.json
   ```
3. Open your place in **Roblox Studio** and connect using the Rojo plugin.

> **Note on 3D Scene Assets:** Rojo synchronizes all Luau source code (`ReplicatedStorage.Modules`, `ServerScriptService`, `StarterPlayerScripts`). The 3D environment (`BackstageStudio`, `RunwayZone`, `VenueKits`, and audience NPCs) lives inside the Roblox Studio place file (`.rbxl`); its full structural snapshot is documented in `docs/scene-hierarchy.json`.