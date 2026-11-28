# Lego For Life

> **First-person 3D LEGO-inspired unboxing, brick-by-brick building, shop collecting, and custom museum studio — built with Godot 4.7 & Blender 5.3.**

[![Engine: Godot 4.7](https://img.shields.io/badge/Godot-4.7.2-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Language: GDScript](https://img.shields.io/badge/Language-GDScript-355570)](#architecture)
[![3D Assets: Blender 5.3](https://img.shields.io/badge/3D%20Models-Blender%205.3-e87d0d?logo=blender&logoColor=white)](https://www.blender.org/)
[![Catalog: 224 Sets](https://img.shields.io/badge/Catalog-224%20Playable%20Sets-f0a228)](#set-catalog)
[![Web: HTML5 WebGL2](https://img.shields.io/badge/Export-HTML5%20WebGL2-45cc8e)](#play-in-browser--self-hosting)

**Lego For Life** recreates the tactile joy of collecting, unboxing, and building LEGO sets in a sunlit architectural studio. Buy or roll from **224 collectible sets** across **14 themes**, slice open numbered polybags, scan the printed Guide Map into **Brick Guide OS**, assemble models brick-by-brick with realistic free-placement physics (mistakes allowed!), roll build quality finishes up to **Mythic Iridescent**, and curate your own live-renamable **Grand Museum Gallery**.

---

## Play in Browser / Self-Hosting

The compiled **HTML5 (WebGL2, single-threaded — zero COOP/COEP headers needed)** build is included in [`docs/`](./docs/) and ready to deploy directly to **GitHub Pages**, **Vercel**, **Netlify**, **Cloudflare Pages**, or **itch.io**.

- **Live GitHub Pages URL:** `https://goateddhleminh.github.io/lego-for-life/`
- **Run HTML5 locally:**
  ```bash
  # Using Python
  python -m http.server 8080 --directory docs
  # Then open http://localhost:8080 in Chrome, Edge, or Firefox
  ```
  > **Note:** Browsers block WebAssembly fetches over `file://` URLs — always serve `docs/` over `http://` or host it on a static website.

---

## Screenshots

| Cozy Studio Room & Grand Gallery Entrance | Brick Shop 3D Shelves & Counter Displays |
| :---: | :---: |
| ![Studio Room](screenshots/studio_room.png) | ![Brick Shop 3D](screenshots/brick_shop_3d.png) |

| Visual 4-Column Box Art Storefront (224 Sets) | Live-Renamable Grand Museum Gallery |
| :---: | :---: |
| ![Brick Shop UI](screenshots/brick_shop_ui.png) | ![Museum Gallery](screenshots/museum_gallery.png) |

---

## Key Features

### Realistic Unboxing & Hold-and-Drop Building
- **Physical Sealed Boxes & Multi-Pack Unboxing:** Open sealed boxes with real 3D-rendered LEGO Box Art covers, slice red tear strips on 1–4 numbered plastic polybags, pour bricks onto the organizer tray, and scan the folded Guide Map into the desk tablet.
- **Tactile Hold-and-Drop Assembly:** Hold **Left-Click** to grab bricks from the tray, hover and snap onto any studs on the 15×9 self-healing cutting mat, press **R** or **Right-Click** while holding to rotate 90°, and release to click into place.
- **No Auto-Guide — Real Problem Solving:** You can place bricks anywhere on the mat, even in the wrong spot, and pull misplaced bricks right back off to fix mistakes just like real life.
- **OLED Brick Guide OS:** Interactive 3D tablet manual rendered live via `SubViewport` with per-step parts lists, rotatable 3D model view (`Q` / `E`), step flipping (`Z` / `C`), and cyan outlines on each step's pieces.

### Set Catalog & Economy
- **224 Playable Sets across 14 Themes & 6 Rarity Tiers:**
  - **20 Master Complex Collector Sets** (67–86 bricks, up to 15 steps — Orient Express, London Tower Bridge, Ninjago City Markets, Sagrada Família, Grand Piano, Titanic, Colosseum, and more).
  - **Supercars & Technic** (37 sets — Lamborghini Sián FKP 37, Bugatti Chiron, Ferrari Daytona SP3, McLaren P1, bikes, F1).
  - **Minecraft** (30 sets), **Ninjago** (18 sets), **Star Wars** (19 sets), **Castles & Fantasy** (19 sets), **Botanicals & Art** (13 sets), **Architecture** (12 sets), **Gaming** (12 sets), **Pirates & Adventure** (10 sets), **Jurassic & Creatures** (10 sets), **Trains & City** (10 sets), **Space & Icons** (10 sets), and **Studio Originals** (4 sets).
- **Real 3D Box Art Previews:** All 224 sets include dedicated studio-rendered `320×240` LEGO-style packaging art used across UI cards, physical shop boxes, pedestal plaques, and gallery wall posters.
- **Quality Finish Roulette:** Completed builds roll across **Common**, **Uncommon**, **Rare**, **Epic**, **Legendary (24K Gold)**, and **Mythic (Iridescent Pearl)** finishes for bonus instant coins and higher museum passive income.
- **Brick Shop & Lucky Brick Roller:** Browse, filter, and search all 224 sets in the 4-column visual shop or spin themed mystery capsules for 45 coins.

### Cozy Studio Life & Custom Museum
- **Live-Renamable Museum Gallery:** Rename your museum anytime at the marble **Curator Podium** (or via **Builder Profile**), updating the entrance archway sign, rear gallery wall sign, and podium plaque live. Exhibit up to **12 builds** inside sparkling glass vitrines to earn passive coins/sec.
- **Usable Room Furniture:**
  - **Oak Platform Bed & Bedside Lamp:** Zoom smoothly onto the pillow to sleep through **Golden Morning**, **Bright Studio**, **Cozy Sunset**, or **Warm Night** lighting while collecting rested museum coins — or simply lie down and relax.
  - **Builder's Library Bookshelf:** Flip through an illustrated 4-chapter studio encyclopedia with real Box Art plates and paper page-flip SFX.
  - **Retro Studio Radio:** Toggle a seamless procedural warm Rhodes lounge music loop.
- **100% Procedural Audio & Custom Shaders:** Tactile ABS plastic snap ASMR, boutique shop brass doorbell, cash-register cha-ching, arcade crank, gallery harp chime, and custom GLSL shaders (ABS clearcoat plastic, hardwood oak planks, Calacatta marble veins, woven rug, velvet runner, cutting mat).

---

## Controls

| Context | Input | Action |
| :--- | :--- | :--- |
| **Studio Walking** | `W A S D` / `Shift` | Move / Sprint |
| **Studio Walking** | `Mouse` / `Left-Click` | Look around (click canvas in browser to lock pointer) |
| **Studio Walking** | `E` or `Left-Click` | Interact (Build Desk, Brick Shop, Lucky Roller, Bed, Bookshelf, Radio, Curator Podium, Pedestals) |
| **Anywhere** | `Tab` | Open Builder Profile & Stats Dashboard |
| **Build Desk** | `Hold Left-Click` | Grab & drag brick onto cutting mat (or reposition placed bricks) |
| **Build Desk** | `R` or `Right-Click` | Rotate held brick 90° |
| **Build Desk** | `Q` / `E` | Rotate 3D Brick Guide OS manual |
| **Build Desk** | `Z` / `C` | Previous / Next manual step |
| **Build Desk / Menus** | `Esc` | Close menu / Stand up from desk |

---

## Architecture

```text
Lego For Life/
├── assets/
│   ├── bricks/         # 39 custom beveled Blender 5.3 LEGO brick .glb meshes
│   ├── props/          # 12 Blender 5.3 studio/museum props (tray, iPad, bed, bookshelf, radio, podium, boxes...)
│   ├── previews/       # 224 studio-rendered 3D LEGO box art PNGs (320x240)
│   ├── shaders/        # 11 custom spatial GLSL shaders (Forward+ & WebGL2 compatible)
│   └── fonts/          # Bundled OFL fonts (Instrument Sans & JetBrains Mono)
├── data/sets/          # 224 declarative JSON set blueprints (7,161 bricks total)
├── scripts/
│   ├── autoload/       # GameState, BrickCatalog, AudioManager
│   ├── builder/        # BuildStation (unboxing + hold-and-drop), IPadGuide
│   ├── ui/             # StudioTheme, GameHUD, ModalMenus
│   └── world/          # WorldBuilder, PlayerFP, MuseumPedestalNode
├── docs/               # Compiled HTML5 WebGL2 build (ready for GitHub Pages / static web hosting)
├── tools/              # Blender asset generator, set generators, batch box-art renderer
└── project.godot       # Godot 4.7.2 project (Forward+ desktop, GL Compatibility WebGL2 web)
```

---

## Developing & Exporting Locally

1. Open `project.godot` in **Godot 4.7.2** (Standard build for HTML5 Web export, or Mono/Standard for desktop).
2. Press **F5** to play in native **1920×1080 Full HD**.
3. To re-export the HTML5 build:
   ```bash
   godot --headless --export-release "Web" "docs/index.html"
   ```

---

## License & Credits

- Typography uses open-source **Instrument Sans** and **JetBrains Mono** (SIL Open Font License).
- Original fan-made creative studio game inspired by brick-building toys; not affiliated with or endorsed by the LEGO Group.
