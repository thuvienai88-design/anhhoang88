# Chặn Đầu Số (CallPrefixBlocker) — Ứng dụng chặn cuộc gọi theo đầu số cho iPhone

Ứng dụng iOS (SwiftUI + CallKit `CXCallDirectoryExtension`) giúp chặn cuộc gọi đến trên iPhone theo **đầu số** (ví dụ: `028710**`, `024710**`, `098765**`) hoặc **số điện thoại cụ thể**.

---

## Hướng dẫn cài lên iPhone CHỈ DÙNG MÁY TÍNH WINDOWS (Không cần máy Mac)

### Bước 1: Đẩy mã nguồn lên GitHub để tự động build file `.ipa` (miễn phí)
1. Đăng nhập [github.com](https://github.com) → nhấn **New repository** → đặt tên ví dụ `CallPrefixBlocker` → chọn **Public** (hoặc Private) → nhấn **Create repository** (không cần tích thêm README).
2. Mở PowerShell tại thư mục `C:\Users\PC\.gemini\antigravity\scratch\CallPrefixBlocker` và chạy 2 lệnh sau (thay `<TEN_GITHUB>` bằng tên tài khoản GitHub của bạn):
   ```powershell
   git remote add origin https://github.com/<TEN_GITHUB>/CallPrefixBlocker.git
   git push -u origin main
   ```
3. Vào tab **Actions** trên trang GitHub của bạn:
   - Workflow **Build iPhone IPA** sẽ tự động chạy trên máy ảo macOS của GitHub (mất ~2–3 phút).
   - Nếu muốn tùy chỉnh thêm nhiều đầu số khác (ví dụ `028710**, 024710**, 028999**`), nhấn vào **Build iPhone IPA** → nhấn nút **Run workflow** → nhập danh sách đầu số cách nhau bằng dấu phẩy → nhấn **Run workflow**.
4. Khi chạy xong (dấu tích xanh), cuộn xuống mục **Artifacts** và tải file **`CallPrefixBlocker-IPA.zip`** về Windows, giải nén ra bạn sẽ thấy 2 file:
   - **`CallPrefixBlocker-FreeAppleID.ipa`**: Dùng cho **Apple ID miễn phí** (đã tắt App Groups để Sideloadly/AltStore không báo lỗi, chặn sẵn `028710**` và mọi đầu số bạn nhập).
   - **`CallPrefixBlocker-WithAppGroups.ipa`**: Dùng cho **tài khoản Apple Developer trả phí (\$99/năm)** (hỗ trợ thêm/xóa trực tiếp ngay trong app).

### Bước 2: Cài file `.ipa` từ Windows lên iPhone bằng Sideloadly
1. Trên máy Windows, cài 3 phần mềm miễn phí sau:
   - **iTunes (bản 64-bit tải trực tiếp từ trang Apple, KHÔNG dùng bản Microsoft Store)**
   - **iCloud for Windows (bản tải trực tiếp từ Apple, KHÔNG dùng Microsoft Store)**
   - **Sideloadly**: tải tại [sideloadly.io](https://sideloadly.io/)
2. Cắm cáp USB nối iPhone với máy tính Windows, bấm **Tin cậy máy tính này (Trust)** trên màn hình iPhone.
3. Mở **Sideloadly**:
   - Mục **iDevice**: kiểm tra đã hiện tên iPhone của bạn.
   - Mục **IPA**: kéo thả file `CallPrefixBlocker-FreeAppleID.ipa` vào.
   - Mục **Apple ID**: nhập email Apple ID của bạn → nhấn **Start** → nhập mật khẩu Apple ID và mã xác thực 2 bước (nếu hỏi).
4. Đợi Sideloadly báo **Done** là app đã xuất hiện trên màn hình chính iPhone!

### Bước 3: Bật quyền chặn cuộc gọi trên iPhone (Bắt buộc)
1. **Bật Chế độ nhà phát triển (nếu iPhone yêu cầu)**:
   - Vào **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển (Developer Mode)** → Bật và khởi động lại máy.
2. **Tin cậy ứng dụng**:
   - Vào **Cài đặt → Cài đặt chung → Quản lý VPN & Thiết bị** → chọn email Apple ID của bạn → nhấn **Tin cậy (Trust)**.
3. **Bật chặn cuộc gọi CallKit**:
   - iOS 18+: **Cài đặt → Ứng dụng → Điện thoại → Chặn cuộc gọi & ID**
   - iOS 16–17: **Cài đặt → Điện thoại → Chặn cuộc gọi & ID**
   - Gạt bật công tắc **Chặn Đầu Số** sang màu xanh lá.
4. Mở ứng dụng **Chặn Đầu Số** trên iPhone, thử nhập `02871099888` vào mục **Kiểm tra nhanh** để xác nhận. Từ giờ mọi cuộc gọi đầu số `028710...` sẽ bị iPhone tự động chặn!

> **Lưu ý với Apple ID miễn phí**: Apple giới hạn app tự cài ngoài App Store có hiệu lực **7 ngày**. Hết 7 ngày, bạn chỉ cần mở Sideloadly cắm cáp (hoặc bật Wi-Fi Refresh trong Sideloadly) để gia hạn lại là dùng tiếp.

---

## Cơ chế hoạt động với đầu số `028710**`

- `028710**` được bộ phân tích trong `Shared/BlockRule.swift` nhận diện là đầu số máy bàn VN (`02x`, 11 chữ số) và mở rộng thành khoảng E.164: `842871000000` → `842871099999` (**100.000 số**).
- `CallBlockerExtension/CallDirectoryHandler.swift` stream trực tiếp từng số `Int64` tăng dần nghiêm ngặt vào iOS CallKit với bộ nhớ `O(số quy tắc)`, giúp không bao giờ bị tràn RAM Extension.
- `Shared/AppConfig.swift` tự động đọc đúng `CFBundleIdentifier` của `CallBlockerExtension.appex` ngay trong bundle, nên hoạt động ổn định dù Sideloadly/AltStore có đổi Bundle ID khi ký app.
