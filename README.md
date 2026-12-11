# SimpleKey

Bộ gõ tiếng Việt (Telex / VNI) tối giản cho macOS (InputMethodKit, Swift, không cần Xcode).

## Cài đặt

### 1. Tải về

**[⬇ Tải SimpleKey.dmg](https://github.com/hoanghaisol/SimpleKey/releases/latest/download/SimpleKey.dmg)** (macOS 13 trở lên, chip Apple và Intel)

### 2. Cài

1. Mở file `SimpleKey.dmg` vừa tải.
2. **Chuột phải** vào `Install.command` → **Open** → **Open**.
   - Nếu macOS báo *"cannot be opened"* hoặc *"Apple could not verify…"*: bấm **Done**, vào
     **System Settings → Privacy & Security**, kéo xuống, bấm **Open Anyway** rồi mở lại `Install.command`.
     (SimpleKey miễn phí, chưa đăng ký với Apple nên macOS hỏi lần đầu.)
3. Cửa sổ Terminal hiện **Done** là xong, đóng nó lại.

### 3. Bật bộ gõ

**System Settings → Keyboard → Input Sources → Edit… → +** → **Vietnamese** → **SimpleKey** → **Add**.

Chưa thấy SimpleKey trong danh sách? Log out rồi log in lại một lần.
Đang dùng OpenKey / EVKey / Unikey thì tắt chúng đi trước.

## Dùng

- Menu bar hiện **V** (tiếng Việt) / **E** (English). Click để đổi phím tắt, kiểu đặt dấu.
- Phím tắt bật/tắt: nhấn rồi thả **⇧+⌘** hoặc **⇧+⌃** (chọn trong menu).
- Kiểu gõ chọn trong menu:
  - Telex: `aa â`, `aw ă`, `ee ê`, `oo ô`, `ow ơ`, `uw ư`, `dd đ`, `s f r x j` dấu, `z` xoá dấu.
  - VNI: `1-5` sắc huyền hỏi ngã nặng, `6` â ê ô, `7` ơ ư, `8` ă, `9` đ, `0` xoá dấu.
  Gõ lặp để huỷ (`ass` → `as`, `xooong` → `xoong`).
- Dấu đặt tự động đúng chỗ dù gõ lúc nào: `khusyeen` → `khuyến`.
- Từ không phải tiếng Việt giữ nguyên: `class`, `windows`, `facebook`.

## Gỡ cài đặt

Xoá SimpleKey khỏi **Input Sources** (chọn rồi bấm **−**), sau đó chạy trong Terminal:

```bash
pkill -x SimpleKey; rm -rf ~/Library/Input\ Methods/SimpleKey.app
```

## Vì sao không lỗi như OpenKey

- **Ô password / KeePass**: OpenKey dùng CGEventTap, bị macOS chặn toàn hệ thống khi bất kỳ app nào bật
  Secure Input. SimpleKey là input method chính danh, nhận phím qua hệ thống nên không bị ảnh hưởng
  (chỉ riêng ô password mới bị macOS ép về ABC — đúng ý).
- **Mất dấu, phải xoá gõ lại**: OpenKey giữ buffer riêng và giả lập Backspace, dễ lệch khi click/di chuyển
  con trỏ. SimpleKey dùng marked text (chữ gạch chân khi đang gõ) do hệ thống quản lý; click chỗ khác thì
  từ được chốt, không bao giờ lệch.

## Build từ source

Chỉ cần Command Line Tools (`xcode-select --install`), không cần Xcode.

```bash
./install.sh          # build + test + copy vào ~/Library/Input Methods + đăng ký
./release.sh          # đóng gói dist/SimpleKey.dmg (universal arm64 + x86_64)
```

Phát hành: `gh release create v1.0 dist/SimpleKey.dmg --title "SimpleKey 1.0" --notes "…"`

## Cấu trúc

- `Sources/TelexEngine.swift` — engine Telex/VNI + luật chính tả, đặt dấu (thuần logic, có test)
- `Sources/InputController.swift` — nối engine với IMK
- `Sources/AppState.swift` — trạng thái V/E, hotkey, menu bar
- `Tests/main.swift` — test engine (`./build.sh` tự chạy)
