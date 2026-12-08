# Zone-C · Frost Dark

![Zone-C](docs/assets/banner.jpg)

Desktop shell cho Hyprland, viết bằng Quickshell, của **NgocVinh-Black**.

Giao diện theo phong cách **Frost**: kính mờ, xanh băng, bo tròn, có cả nền tối và nền sáng, kèm các ứng dụng riêng.

## Ảnh chụp

| | |
|---|---|
| ![Desktop](docs/assets/screenshots/desktop.jpg) | ![Launcher](docs/assets/screenshots/launcher.jpg) |
| Desktop · widget đồng hồ, thời tiết, tài nguyên | Launcher (`Super + D`) |
| ![Lịch](docs/assets/screenshots/calendar.jpg) | ![Nhạc](docs/assets/screenshots/music.jpg) |
| Lịch & thời tiết (`Super + S`) | Trình phát nhạc (`Super + M`) |
| ![Hệ thống](docs/assets/screenshots/system.jpg) | ![Hình nền](docs/assets/screenshots/wallpaper.jpg) |
| Bảng điều khiển nhanh & thông báo (`Super + B`) | Chọn hình nền (`Super + Shift + W`) |

Video demo: [docs/assets/demo.mp4](docs/assets/demo.mp4)

## Tính năng

- **Giao diện Frost** cho mọi thành phần: bar, launcher, thông báo, lịch, nhạc, mạng, âm lượng, màn hình khóa, OSD, menu nguồn.
- **Nền tối / sáng** và **6 màu nhấn** (Băng giá, Bầu trời, Bạc hà, Cát, Oải hương, Hồng phấn), đổi tức thì.
  Vẫn chọn được các bộ màu có sẵn (Zone ZC, Zone Frost, Zone Thunder, Zone Crystal, Nord, Tokyo Storm, Mocha, Rose Pine, Gruvbox…)
  hoặc lấy màu từ hình nền (Matugen).
- **Tiếng Việt / tiếng Anh**: toàn bộ giao diện shell đổi ngôn ngữ trong Cài đặt → Ngôn ngữ.
- **Ứng dụng Cài đặt** mới với 27 trang: Wi-Fi, Bluetooth, màn hình, âm thanh, pin & nguồn, chuột & touchpad, bàn phím,
  bar, launcher, widget, thông báo, OSD, giao diện, ngôn ngữ, ngày giờ, người dùng, máy in, bộ nhớ, cập nhật,
  quyền riêng tư, trợ năng, sức khỏe số…
- **Ba ứng dụng riêng** viết bằng Quickshell, cùng giao diện Frost:
  - **Tệp**: trình quản lý file, kiêm hộp chọn file cho các ứng dụng khác (qua xdg-desktop-portal).
  - **Giám sát hệ thống**: tiến trình, CPU, RAM, ổ đĩa, mạng theo từng tiến trình.
  - **Cửa hàng ứng dụng**: tìm và cài từ pacman, AUR (yay / paru) và Flathub, có đánh giá sao, cập nhật một chỗ.
- **Tổng quan cửa sổ** (`Super + Tab`), **bảng emoji & ký tự** (`Super + .`), **quick actions** thu gọn ở cạnh màn hình.
- **Widget desktop** kéo thả được: đồng hồ (nhiều kiểu), thời tiết, nhạc, lịch hôm nay, pin, tài nguyên máy, khung ảnh,
  visualizer. Bấm chế độ sửa để thêm, xoá, đổi chỗ.
- **Bar** ngang (trên / dưới) hoặc dọc (trái / phải), chọn mô-đun hiển thị: workspace, nhạc, đồng hồ, thời tiết,
  CPU / RAM / nhiệt độ, mạng, Bluetooth, âm lượng, pin (có báo đang sạc), khay hệ thống, hẹn giờ, tiêu đề cửa sổ.
- **Viền cửa sổ đang dùng**: tĩnh, tia điện chạy quanh viền, hoặc tắt.
- **Chụp màn hình** kiểu Frost (`Super + Shift + Alt + S`), **bộ chọn chia sẻ màn hình** riêng khi gọi video / quay màn hình.
- **Màn hình khóa** và **màn đăng nhập SDDM** (`zone-frost`) cùng phong cách. Vẫn chọn lại được `zone-thunder`
  trong Cài đặt → Người dùng.
- **Trợ năng**: tương phản cao, cỡ chữ, phóng to màn hình (`Super + Alt + =` / `Super + Alt + −`).
- **Terminal foot** đổi sang bảng màu Frost.
- **Màn chào** lần đầu chạy để chọn ngôn ngữ, theme, chế độ tối / sáng và kiểu bar.
- `Super + H` mở Cài đặt.

Ngoài ra: gõ tiếng Việt bằng fcitx5 + Unikey, clipboard, lịch & thời tiết, trình phát nhạc có cava,
hình nền video, polkit, hộp xác nhận khi đóng cửa sổ, banner Zone-C + fastfetch khi mở terminal, gợi ý lệnh bằng ble.sh.

## Phím tắt chính

Xem đầy đủ bằng `Super + /`.

| Phím | Chức năng |
|---|---|
| `Super` (nhấn rồi thả) / `Super + D` | Launcher tìm ứng dụng, gõ `>` để chạy lệnh |
| `Super + /` | Bảng phím tắt |
| `Super + T` | Terminal (foot) |
| `Super + W` | Trình duyệt |
| `Super + E` | Trình quản lý file |
| `Super + I` / `Super + H` | Cài đặt |
| `Super + Tab` | Tổng quan cửa sổ |
| `Alt + Tab` | Chuyển sang cửa sổ kế tiếp |
| `Super + .` | Emoji & ký tự |
| `Super + V` | Lịch sử clipboard |
| `Super + M` / `Super + B` | Nhạc / bảng hệ thống |
| `Super + S` / `Super + N` | Lịch / mạng |
| `Super + Shift + W` | Chọn hình nền |
| `Super + Q` | Đóng cửa sổ (có hỏi xác nhận) |
| `Super + Shift + Q` | Đóng cửa sổ ngay |
| `Super + F` | Toàn màn hình |
| `Super + ←/→/↑/↓` | Chuyển cửa sổ |
| `Super + 1…0` | Sang workspace 1–10 |
| `Super + Page Up/Down` | Workspace trước / sau |
| `Super + L` | Khoá màn hình |
| `Print` | Chụp màn hình |
| `Super + Shift + S` | Chụp vùng (Flameshot) |
| `Super + Shift + Alt + S` | Chụp vùng (Zone-C) |
| `Super + Alt + R` | Quay màn hình |
| `Super + Alt + =` / `Super + Alt + −` | Phóng to / thu nhỏ màn hình |
| `Super + Shift + K` / phím Copilot | Bật / tắt bot AI float-cat |
| `Super + K` | Rồi kéo bot bằng chuột để dời chỗ |

Vuốt 3 ngón sang ngang trên touchpad để chuyển workspace. Vuốt 3 ngón lên để mở launcher hoặc tổng quan
thì bật trong Cài đặt → Chuột & touchpad.

## Bot AI float-cat (Claude Code)

Bot AI nổi ở góc màn hình, hiện trên mọi workspace, không chặn chuột: một người que chibi mặc vest,
tóc mái che một mắt, hai chân luôn bốc lửa địa ngục. Rảnh thì đứng đút tay túi quần, thở và thỉnh thoảng
gõ chân hất tóc; rảnh lâu thì ngồi ngủ gật. Lửa, cà vạt và viền sáng lấy màu theo theme Frost (sáng / tối, màu nhấn).

Khi dùng [Claude Code](https://claude.com/claude-code), bot cho biết Claude đang làm gì:
dậm chân bùng lửa rồi chạy và tung các đòn đá khi đang chạy; trượt dừng, cúi chào kiểu quý ông và dấu ✓ khi xong;
vẫy tay và "Cần bạn nè!" khi chờ bạn duyệt.

Script cài đặt chép bot vào `~/.local/share/float-cat` và lệnh `float-cat` vào `~/.local/bin`.
Để bot đi theo Claude Code, thêm các hook sau vào `~/.claude/settings.json` (gộp với `hooks` đang có):

```json
{
  "hooks": {
    "SessionStart":     [{ "hooks": [{ "type": "command", "command": "~/.local/bin/float-cat start" }] }],
    "SessionEnd":       [{ "hooks": [{ "type": "command", "command": "~/.local/bin/float-cat stop" }] }],
    "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "~/.local/bin/float-cat say thinking" }] }],
    "PostToolUse":      [{ "hooks": [{ "type": "command", "command": "~/.local/bin/float-cat say thinking" }] }],
    "Notification":     [{ "hooks": [{ "type": "command", "command": "~/.local/bin/float-cat say ask" }] }],
    "Stop":             [{ "hooks": [{ "type": "command", "command": "~/.local/bin/float-cat say done" }] }]
  }
}
```

Không dùng Claude Code thì vẫn bật / tắt tay được: `float-cat toggle` hoặc `Super + Shift + K`.
Xoá `~/.local/state/float-cat/pos.json` để đưa bot về góc phải dưới.

## Cài đặt (Arch Linux và các bản dựa trên Arch)

Lệnh một dòng:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/NgocVinh-Black/Zone-C/main/install/install.sh)"
```

Hoặc clone về rồi chạy:

```bash
git clone https://github.com/NgocVinh-Black/Zone-C.git
cd Zone-C
./install/install.sh
```

Để cập nhật, chạy lại script và chọn "update". Cài đặt riêng của bạn trong `~/.config/zone-c/settings.json` được giữ lại.

Cấu hình mẫu cho các compositor khác (niri, sway) nằm trong thư mục [compositors](compositors).

## Giấy phép

Zone-C là tác phẩm phái sinh của [Serpantinum](https://github.com/ilyamiro/serpantinum) © ilyamiro,
phân phối theo [GNU AGPL-3.0](LICENSE.md).
Mọi bản phân phối lại hoặc chỉnh sửa tiếp theo cũng phải giữ giấy phép AGPL-3.0 và ghi công các tác giả.

## Đồng bộ nhiều máy

`zone-c-sync` giữ mọi máy giống hệt repo (shell, Hyprland, script trong `~/.local/bin`, systemd user, ram-guard…):

| Lệnh | Việc |
|---|---|
| `zone-c-sync` | Kéo repo mới nhất rồi chép ra máy, file cũ bị thay được backup ở `~/.local/state/zone-c-sync/` |
| `zone-c-sync check` | Xem máy khác repo chỗ nào, không đổi gì |
| `zone-c-sync push "mô tả"` | Gom thay đổi trên máy vào repo, commit và push |

### Máy khác đang dùng Zone-C: làm gì để cập nhật

**Lần đầu** (máy cài trước khi có `zone-c-sync`):

```bash
git clone https://github.com/NgocVinh-Black/Zone-C ~/Zone-C
~/Zone-C/config/local-bin/zone-c-sync
```

Lệnh trên kéo repo về `~/Zone-C`, chép shell, Hyprland, script `~/.local/bin`, systemd user ra máy,
cài luôn `zone-c-sync` vào `~/.local/bin`, reload Hyprland và bật các service (`ram-guard`, `zv1-notify`).

**Các lần sau**, mỗi khi máy kia đã đẩy thay đổi lên:

```bash
zone-c-sync check   # (tuỳ chọn) xem sẽ đổi những gì
zone-c-sync         # kéo về và áp dụng
```

**Sửa trên máy nào thì đẩy từ máy đó**: `zone-c-sync push "mô tả"`. Nên chạy `zone-c-sync` (kéo về) trước khi sửa,
để hai máy không lệch nhau. Muốn push từ máy mới thì repo phải trỏ SSH và máy đã có SSH key trên GitHub:
`git -C ~/Zone-C remote set-url origin git@github.com:NgocVinh-Black/Zone-C.git`.

Lưu ý:
- Nếu `zone-c-sync` báo "Không kéo được", repo trên máy đó đang có sửa chưa đẩy: chạy `zone-c-sync push "mô tả"`
  trước, hoặc xem `git -C ~/Zone-C status`.
- Không đồng bộ: chỉnh trong `/etc` (zram, sysctl), config `foot`/`fastfetch` (theme tự sinh), cài đặt riêng của máy
  (`~/.config/zone-c/settings.json`). Ghi chú và lịch đồng bộ qua Notion, không qua repo.
- Repo thêm gói mới (pacman/AUR) thì `zone-c-sync` không tự cài; chạy lại `install.sh` hoặc cài tay.
- File đang sửa trên máy mà chưa đẩy thì `zone-c-sync` giữ lại và báo `! giữ ...`; muốn bỏ sửa, lấy bản repo: `zone-c-sync --force`.

### Ghi chú và lịch qua Notion

Ghi chú (icon cạnh đồng hồ) và lịch đồng bộ với Notion bằng service `zone-c-notion`, nên xem/sửa được trên mọi máy,
cả web và điện thoại.

- **Máy đầu tiên**: `zone-c-notion setup`, dán khoá integration (notion.so/my-integrations), chọn `y` để mã hoá khoá
  bằng một mật khẩu, rồi `zone-c-sync push "Notion key (encrypted)"`. Repo chỉ chứa bản mã hoá
  `config/zone-c/notion.env.gpg`, bản thường `~/.config/zone-c/notion.env` không bao giờ vào repo.
- **Máy khác**: `zone-c-sync` thấy máy chưa có khoá sẽ hỏi mật khẩu, giải mã và bật đồng bộ.
- Kiểm tra: `zone-c-notion check` · log: `journalctl --user -u zone-c-notion -f`.
