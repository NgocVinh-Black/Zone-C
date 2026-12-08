# AGENTS.md – hướng dẫn cho AI agent làm việc trên Zone-C

Zone-C là desktop shell cho **Hyprland 0.57 (cấu hình bằng Lua)** viết bằng **Quickshell / QML**, giao diện "Frost".
Chạy trên Arch Linux, Wayland. Người dùng nói tiếng Việt: trả lời, comment và chuỗi giao diện viết tiếng Việt
(chuỗi tiếng Anh nằm trong `src/quickshell/frost/En.js`).

## Repo ↔ máy

Repo là nguồn gốc; file thật trên máy được chép ra từ đây. Sửa trên máy để thử nhanh được, nhưng phải đưa về repo
(`zone-c-sync collect` / `zone-c-sync push "mô tả"`), không thì máy khác không có.

| Trong repo | Trên máy |
|---|---|
| `src/` | `~/.local/share/zone-c/src/` |
| `bin/` (`zone-c`, `zone-cd`) | `~/.local/share/zone-c/bin/`, link vào `~/.local/bin/` |
| `compositors/hyprland/` | `~/.config/hypr/` |
| `config/local-bin/` | `~/.local/bin/` (`zone-c-sync`, `ram-guard`, `flameshot-gui`, wrapper `code` / `google-chrome-stable`…) |
| `config/systemd/user/` | `~/.config/systemd/user/` (`ram-guard.service`, `app-*.slice` giới hạn RAM, `zv1-notify.service`) |
| `config/{kitty,cava,fcitx5,qt6ct,ram-guard}` | `~/.config/<tên>/` |
| `config/float-cat/` | `~/.local/share/float-cat/` |
| `install/` | Trình cài đặt cho máy mới (`install/install.sh`, các module trong `install/modules/`) |

- `zone-c-sync`: kéo repo rồi chép ra máy (có backup ở `~/.local/state/zone-c-sync/`); `check` để xem máy khác repo chỗ nào.
- Người dùng có **nhiều máy Arch dùng chung bộ này**. Sau khi đẩy thay đổi, nhắc họ chạy `zone-c-sync` ở máy còn lại;
  máy chưa có lệnh thì làm theo mục "Máy khác đang dùng Zone-C" trong `README.md`. Nếu thay đổi cần gói mới hoặc sửa `/etc`,
  nói rõ vì `zone-c-sync` không làm hai việc đó.
- `install.sh` khi chạy lại ở chế độ update **chỉ** cập nhật `src/` và `bin/`; đồng bộ đầy đủ thì dùng `zone-c-sync`.
- `config/foot`, `config/fastfetch` bị `src/scripts/term_sync.sh` sinh lại theo theme: không đồng bộ, không sửa tay trên máy.
- `src/assets/wallpapers/*.logo.json` trong repo ghi `@ZONEC@`; installer / `zone-c-sync` thay bằng đường dẫn thật. Đừng commit bản đã thay.

## Dữ liệu cá nhân – không bao giờ đưa vào repo

Repo **công khai**. Không commit: `~/.local/state/zone-c/` (ghi chú `notes.json`, lịch `calendar/events.json`…),
`~/.config/zone-c/settings.json` của máy, khoá API (`~/.config/zone-c/notion.env`), mật khẩu, email.
Ngoại lệ duy nhất: `config/zone-c/notion.env.gpg` là khoá Notion đã mã hoá bằng mật khẩu (tạo bằng `zone-c-notion setup`), giữ nguyên.
Ghi chú và lịch đồng bộ giữa các máy qua Notion (trang "Zone-C", 2 database "Ghi chú" và "Lịch"), không qua git:
- `config/local-bin/zone-c-notion` + `config/systemd/user/zone-c-notion.service`: chạy nền, đồng bộ hai chiều giữa
  `notes.json` / `calendar/events.json` và Notion (so 3 bên: file máy, Notion, lần đồng bộ trước ở `notion-sync.json`).
  Shell vẫn chỉ đọc/ghi file trên máy; `NoteState` và `Agenda` theo dõi file (`watchChanges`) nên tự nhận bản kéo về.
- Đổi định dạng `notes.json` / `events.json` thì sửa cả `zone-c-notion` (hàm `ev_fields`, `ev_from_page`, `ev_props`).
- Thử: `zone-c-notion check`, `zone-c-notion sync`, log: `journalctl --user -u zone-c-notion -f`.

## Hyprland (Lua, không phải hyprland.conf)

```
compositors/hyprland/hyprland.lua          # require các file dưới
compositors/hyprland/config/settings.lua   # hl.config({...}), window_rule, animation
compositors/hyprland/config/keybinds.lua   # hl.bind(...), mainMod = "SUPER"
compositors/hyprland/config/autostart.lua  # hl.on("hyprland.start", ...)
/usr/share/hypr/stubs/hl.meta.lua          # API chuẩn: tra tên option/dispatcher ở đây trước khi thêm
```

- Option dạng bảng Lua: `hl.config({ dwindle = { preserve_split = true } })`; đọc lại: `hyprctl getoption dwindle:preserve_split`.
- Dispatcher là hàm: `hl.dsp.exec_cmd(cmd)`, `hl.dsp.focus({...})`, `hl.dsp.layout("togglesplit")`.
- Không viết cứng `/home/<user>`: dùng `os.getenv("HOME") .. "/..."` (repo dùng trên nhiều máy, tên user khác nhau).
- Blur đang tắt (4K trên iGPU Intel); nền kính vì thế đục (`Fz.glass` alpha 1.0), riêng thẻ desktop dùng `Fz.glassDesk`.
- Kiểm tra: `hyprctl reload; hyprctl configerrors` (rỗng = OK).

## Quickshell / QML

Điểm vào `src/quickshell/Shell.qml`. Tên type → file khai trong `src/quickshell/qmldir`.
Giao diện đang dùng là các file `Frost*`; file không tiền tố Frost phần lớn là giao diện cũ, kiểm tra `qmldir` + `Shell.qml`
xem còn được nạp không trước khi sửa.

| Thứ | File |
|---|---|
| Bar trên / bên | `bar/FrostTopBar.qml`, `bar/FrostSideBar.qml` |
| Bảng hệ thống (`Super+B`) | `syspanel/FrostSystemPanel.qml` |
| Mạng / Bluetooth | `network/FrostNetwork.qml` |
| Launcher | `launcher/FrostLauncher.qml` |
| Lịch | `calendar/FrostCalendar.qml`, dữ liệu sự kiện ở singleton `frost/Agenda.qml` |
| Ghi chú | `notes/FrostNotes.qml` + singleton `singletons/system/NoteState.qml` |
| Widget desktop | `desktop/FrostDesktop.qml`, `desktop/faces/*.qml` |
| Cài đặt | `settings/pages/*.qml` |
| Màu / theme | `frost/Fz.qml` (`Fz`), `ThemeBackend` |
| Icon | `frost/FIcon.qml` + `frost/Icons.js` |
| Cấu hình người dùng | `Config.getSetting("section", default)` / `Config.setSetting` |

Quy tắc:
- **Thêm type mới: khai trong `qmldir` TRƯỚC khi file khác dùng nó.** Quickshell tự reload khi file đổi; cấu hình lỗi lúc máy
  đang khoá sẽ huỷ màn hình khoá ("lockscreen app died"). Gỡ thì làm ngược lại: bỏ chỗ dùng → bỏ dòng `qmldir` → xoá file.
- **Trạng thái lấy từ một singleton chung**, không tự viết `Process { nmcli ... }` trong component:
  âm thanh/mic `Audio`, Bluetooth `Bluetooth.defaultAdapter`, Wi-Fi `Networking.wifiEnabled`,
  Ethernet + VPN `NetState` (`singletons/system/NetState.qml`). Singleton mới: `pragma Singleton` + dòng `singleton Tên 1.0 đường/dẫn.qml`.
- Nút bật/tắt đổi cả icon theo trạng thái (vd `micOn ? "q-mic" : "t-micoff"`).
- Icon: phần `icons = {...}` trong `Icons.js` sinh tự động, đừng sửa. Icon mới thêm vào `var extra = {...}`, tên `x-...`,
  SVG 24×24 kiểu lucide, chỉ stroke.
- Lỗi hay gặp: `Property value set multiple times` = khai trùng handler/property, gộp lại. Inline `component X` không thấy id
  của file ngoài: phát signal ra delegate rồi xử lý ở đó.

## Kiểm chứng sau khi sửa

- Shell: `zone-c reload`, đợi ~3s, rồi `quickshell log -p ~/.local/share/zone-c/src/quickshell/Shell.qml | tail -80`
  (log lẫn dòng của lần chạy trước: tìm `Configuration Loaded` mới nhất).
- Nhìn tận mắt: `zone-c msg toggle {launcher|system|network|volume|clipboard|calendar|music}`, chụp `grim -s 0.5 out.png`, rồi đóng popup lại.
- Hyprland: `hyprctl configerrors`. Shell script: `bash -n file`.
- Không gõ phím / di chuột thay người dùng (`wtype`, `cursor.move`) khi chưa hỏi.
- Không tự sửa `/etc` hay chạy `sudo`: viết script ra rồi để người dùng tự chạy.
- Báo rõ cái gì đã kiểm chứng, cái gì chưa.

## Git

- Commit **không** thêm dòng `Co-Authored-By` hay "Generated with …".
- Message tiếng Anh, một dòng tóm các thay đổi chính (xem `git log`).
- Giữ `LICENSE.md` (AGPL-3.0): Zone-C được phát triển tiếp từ dự án của ilyamiro.
