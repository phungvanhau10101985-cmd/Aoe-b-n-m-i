# Đế Chế Việt — Godot Prototype (Bước 1 / Deliverable B)

Playable **Godot 4.3** isometric prototype: one map, one civ (**Văn Lang** ↔ Shang).  
Original placeholder art only (colored polygons). Stats/costs/times load from JSON copied into `data/`.

## Requirements

- [Godot 4.3+](https://godotengine.org/download) (developed / verified with **4.3.stable**)
- Desktop mouse + keyboard (mobile UI stubbed for later)

## Open & run

1. Install Godot 4.3+ (standard build, not .NET required).
2. Open Godot → **Import** → select this folder’s `project.godot`.
3. Press **F5** (or Play). Main scene: `scenes/main.tscn`.

Headless sanity check:

```bash
godot --path . --headless --quit-after 2
```

On Linux VMs without Vulkan, prefer OpenGL:

```bash
godot --path . --rendering-driver opengl3
```

Optional demo / screenshot flags (after `--`):

```bash
godot --path . --rendering-driver opengl3 -- --demo --capture --quit
```

## How to play

| Action | Control |
|--------|---------|
| Select | Left-click or drag box |
| Move / gather / attack / continue build | Right-click |
| Select all villagers | `.` |
| Build House | Select villager → `H` → left-click map |
| Build Barracks | `B` |
| Build Granary | `G` |
| Build Storage Pit (kho chứa) | `S` |
| Train (Villager at TC / Clubman at Barracks) | Select building → `Q` or HUD button |
| Camera | Arrow keys / `A``D` + `W``E` · mouse wheel zoom |
| Cancel build | `Esc` |

### Prototype loop

1. Start with **Town Center** + **3 villagers**, resources **200 food / 200 wood / 150 stone / 0 gold**.
2. Right-click trees / berries / stone / gold to gather; villagers drop off at **TC**, **Granary** (food), or **Storage Pit** (wood/stone/gold).
3. Build **House** (30 wood, 20s), **Barracks** (125 wood, 30s), **Granary** / **Storage Pit** (120 wood, 30s) from data tables.
4. Train **Clubman** (50 food, 27s) at Barracks; **Villager** cost uses Văn Lang/Shang **−30%** food (35).
5. Attack the red enemy clubmen to the east — combat uses HP / attack / armor / range / reload / speed from `data/units.json`.

## Data

Runtime JSON (copied from Project Context tables, not loaded from the store):

- `data/units.json`
- `data/buildings.json`
- `data/technologies.json`
- `data/civ-mapping.json`
- `data/economy.json` (starting resources, gather rates, Văn Lang cost multiplier)

## Notes

- No Age of Empires assets — placeholders only.
- Mobile landscape layout is out of scope for this prototype (desktop first).
- Population: House/TC provide +4; training respects pop cap.
