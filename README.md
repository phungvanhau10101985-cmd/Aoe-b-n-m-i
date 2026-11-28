# Đế Chế Việt — Godot Prototype (Bước 1 / Deliverable B)

Playable **Godot 4.3** isometric prototype: one map, one civ (**Văn Lang** ↔ Shang).  
Original placeholder art only (colored polygons). Stats/costs/times load from JSON in `data/`.

HTML5 export lives in `export/web/` for phone playtest.

## Requirements

- [Godot 4.3+](https://godotengine.org/download) (verified with **4.3.stable**)
- Desktop: mouse + keyboard
- Phone: landscape browser (HTML5) with touch UI

## Open & run (desktop editor)

1. Install Godot 4.3+ (standard build, not .NET).
2. Open Godot → **Import** → select this folder’s `project.godot`.
3. Press **F5**. Main scene: `scenes/main.tscn`.

```bash
godot --path . --rendering-driver opengl3
# Force mobile chrome on desktop:
godot --path . --resolution 844x390 --rendering-driver opengl3 -- --mobile
```

## Cách chơi trên điện thoại

1. Mở bản HTML5 (URL public từ Cursor publish / host `export/web/`, hoặc GitHub Pages trỏ vào `export/web`).
2. Xoay máy **ngang (landscape)**.
3. Layout:
   - **Trái:** nút lệnh (chọn dân, xây Nhà / Barracks / Granary / Kho, luyện, hủy)
   - **Phải:** bản đồ chơi + thanh tài nguyên trên
   - **Góc dưới phải:** minimap hình thoi (chạm để nhảy camera)
4. Cảm ứng:
   - **Chạm** đơn vị / nhà = chọn
   - **Chạm lại** bản đồ / tài nguyên / địch = lệnh (đi / gom / đánh / xây tiếp)
   - **Ngón thứ hai** = lệnh tại vị trí ngón 2
   - **Kéo một ngón** trên bản đồ = pan camera
5. Nếu UI desktop hiện trên phone: thu nhỏ cửa sổ ngang hoặc thêm `--mobile` khi chạy editor.

Serve local:

```bash
cd export/web && python3 -m http.server 8080 --bind 127.0.0.1
# mở http://127.0.0.1:8080/
```

Re-export after code changes (cần export templates 4.3.stable + `import_etc2_astc=true`):

```bash
godot --headless --path . --export-release "Web" export/web/index.html
```

### GitHub Pages (tuỳ chọn)

Settings → Pages → Deploy from branch → folder `/export/web` (hoặc copy vào `/docs`).  
URL dạng: `https://<user>.github.io/<repo>/` (sau khi bật Pages).

## How to play (desktop)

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
2. Gather wood / food / stone / gold; drop off at **TC**, **Granary** (food), or **Storage Pit** (wood/stone/gold).
3. Build **House** (30 wood, 20s), **Barracks** (125 wood, 30s), **Granary** / **Storage Pit** (120 wood, 30s).
4. Train **Clubman** (50 food, 27s); **Villager** food cost uses Văn Lang/Shang **−30%** (35).
5. Combat uses HP / attack / armor / range / reload / speed from `data/units.json`.

## Data

- `data/units.json`, `buildings.json`, `technologies.json`, `civ-mapping.json`, `economy.json` — bảng game đang chạy
- `aoe-data/` — chỉ số tham chiếu đầy đủ (Rise of Rome): quân, nhà, công nghệ, hiệu ứng. Game chưa đọc thư mục này. Chi tiết trong `aoe-data/README.md`.

## Notes

- Đồ họa là nét vẽ gốc (nón lá, nhà sàn, ruộng), xếp sheet giống thư mục tham khảo: cột = khung, hàng = hướng (nam, đông nam, đông, đông bắc, bắc), hotspot ở chân. Không dùng sprite Age of Empires. Sprite gốc không có trong repo này; phải tự vẽ trước khi phát hành.
- Web export uses **no threads** (works without COOP/COEP headers).
- Population: House/TC +4; training respects pop cap.
