# Dữ liệu Age of Empires (1997) + Rise of Rome — dùng cho Cursor

Gói này **không phải file cài game**. Đây là bảng chỉ số (máu, công, giáp, tầm bắn, tốc độ, giá, thời gian luyện, công nghệ…) đã trích từ `empires.dat` của bản Rise of Rome, kèm tên tiếng Anh lấy từ `language.dll` / `languagex.dll`.

Dùng các file CSV/JSON này để làm game mới (lối chơi giống bản cũ). **Không đưa hình, âm thanh, file .dat/.dll/.exe gốc vào game mới** — những thứ đó thuộc bản quyền Microsoft / Ensemble Studios.

## File nén gốc bạn gửi là gì?

File RAR 45 MB là bản cài **Age of Empires 1 + Rise of Rome** (gói AOEHD.net), gồm khoảng 432 file, giải nén khoảng 135 MB:

- `data/Empires.dat` — dữ liệu bản AoE 1 gốc (1997), 12 phe + Gaia
- `data2/empires.dat` — dữ liệu **Rise of Rome** (1998), 16 phe + Gaia — **đã dùng file này để lập bảng**
- `language.dll`, `languagex.dll` — chuỗi tên quân, nhà, công nghệ, giao diện (tiếng Anh)
- Ngoài ra còn `Empires.exe`, `graphics.drs`, nhạc, tiếng, chiến dịch, bản đồ, bản vá (cửa sổ, miễn CD…) — **không đưa vào gói này** (bản quyền + không cần cho Cursor)

## Các file trong gói

Thư mục `data/`:

| File | Nội dung |
| --- | --- |
| `game_data.json` | File chính cho Cursor: 16 phe, 4 đời, quân, nhà, công nghệ (đã gắn tên) |
| `units.csv` | 98 đơn vị luyện được (dân, lính, tàu…). Có HP, công, giáp cận/tầm, tầm bắn, tốc độ, LOS, giá F/W/S/G, thời gian luyện, nhà luyện |
| `buildings.csv` | 34 nhà (kể cả bản nâng đời, ví dụ Town Center / Barracks xuất hiện hơn một ID) |
| `techs.csv` | 127 công nghệ (kể cả 4 đời và công nghệ ẩn dùng nội bộ) |
| `civs.csv` | 16 phe + Gaia. Trong dat, chỉ số quân **giống nhau ở mọi phe** |
| `units_and_buildings_all.csv` | Đủ mọi đối tượng, gồm cây, mỏ, thú, đạn, xác (Gaia) |
| `effects.json` | Hiệu ứng khi nghiên cứu (nâng cấp quân A thành B, cộng chỉ số…) |
| `language_strings.json` | 2522 chuỗi giao diện / tên (id → text) |
| `resources.csv` | Mã tài nguyên: 0 thức ăn, 1 gỗ, 2 đá, 3 vàng, 4 dân số, 30 ô nhà |
| `unit_classes.csv` | Nhóm quân (bộ binh, kỵ, tàu…) |
| `armor_classes.csv` | Nhóm giáp/công — ghi chú là ước lượng, nên đối chiếu nếu số liệu lạ |

## Số liệu tóm tắt (Rise of Rome)

- Phiên bản file dat: `VER 3.7`
- 16 phe chơi được: Egyptian, Greek, Babylonian, Assyrian, Minoan, Hittite, Phoenician, Sumerian, Persian, Shang, Yamato, Choson, Roman, Carthage, Palmyra, Macedonian (tên trong dat; đây là tên nền văn minh lịch sử, không dính bản quyền như tên “Age of Empires”)
- 4 đời: Stone Age (id 100), Tool Age (101, 120 giây), Bronze Age (102, 140 giây), Iron Age (103, 160 giây)
- 98 quân luyện được, 34 nhà, 127 công nghệ, 218 nhóm hiệu ứng

Ví dụ (đúng với bản gốc):

- Villager: 25 HP, công 3, tốc độ 1.1, 50 thức ăn, 20 giây, luyện ở Town Center
- Clubman: 40 HP, công 3, 50 thức ăn, 26 giây, Barracks
- Bowman: 35 HP, công 3, tầm 5, 40 thức ăn + 20 gỗ, 30 giây, Archery Range
- Hoplite: 120 HP, công 17, giáp cận 5, tốc độ 0.9, 60 thức ăn + 40 vàng, 36 giây, Academy
- War Elephant: 600 HP, công 15, tốc độ 0.9, 170 thức ăn + 40 vàng, 50 giây, Stable
- Town Center: 600 HP, 200 gỗ, 60 giây
- Priest: 25 HP, tầm 10, 125 vàng, 50 giây, Temple

## Lưu ý quan trọng

1. **Bản quyền:** Hình (`.drs`, `.slp`, `.bmp`), âm thanh (`.wav`, `.mid`), file chạy (`.exe`, `.dll`), chiến dịch và `empires.dat` gốc là tài sản của Microsoft / Ensemble. Chỉ dùng bảng chỉ số làm tham chiếu. Game mới phải **vẽ lại, thu âm lại, tự viết code**. Không dùng tên “Age of Empires” và logo gốc.
2. **Điểm mạnh/yếu từng phe** (ví dụ Ai Cập nông nghiệp nhanh, Choson lính kiếm rẻ…) **gần như không nằm trong `empires.dat`**. Trong file này chỉ số quân của 16 phe giống hệt nhau. Phần bonus phe nằm chủ yếu trong code `Empires.exe` (hoặc tài liệu/wiki). Khi làm game mới, cần bổ sung bonus phe từ wiki hoặc chơi thử, không chỉ từ các CSV này.
3. Thời gian luyện/xây lấy đúng số trong dat, đơn vị là giây. Wonder có thời gian xây 8000 giây (rất lâu, đúng kiểu bản gốc).
4. Một số nhà có nhiều ID (Town Center 71 và 109, Barracks 12 và 132…) — đây là phiên bản theo đời / đồ họa, chỉ số thường giống nhau.
5. Bản AoE 1 không có Rise of Rome cũng có trong file của bạn (`data/Empires.dat`: 12 phe, 118 công nghệ, chưa có Roman/Carthage/Palmyra/Macedonian, chưa có Slinger, Camel Rider, Fire Galley…). Gói này dùng bản **Rise of Rome** cho đủ.

## Gợi ý cho Cursor

Bắt đầu từ `data/game_data.json` hoặc `units.csv` + `buildings.csv` + `techs.csv`. Giữ nguyên chỉ số, tự vẽ sprite. Không import file gốc từ bản cài AOEHD.
