# HƯỚNG DẪN CÀI "CHẶN ĐẦU SỐ" LÊN IPHONE — TỪ MÁY WINDOWS

> App chặn cuộc gọi đến theo **đầu số** (ví dụ `028710**`, `024710**`, `098765**`) hoặc theo **số điện thoại cụ thể**, dùng CallKit của iOS.

---

## ⚠️ ĐỌC TRƯỚC: Tại sao phải đi qua GitHub?

Nguyên lý kỹ thuật: **iOS app chỉ có thể được build trên macOS** (cần Xcode). Máy bạn đang chạy Windows nên không thể build trực tiếp.

Giải pháp miễn phí: **GitHub Actions** cấp cho bạn một máy macOS ảo để build `.ipa` tự động. Toàn bộ quy trình dưới đây mất khoảng **15 phút**, không tốn đồng nào.

---

# PHẦN A — Chuẩn bị (mất ~3 phút)

## A1. Tạo tài khoản GitHub (nếu chưa có)

1. Mở <https://github.com/signup>
2. Nhập email, mật khẩu, tên người dùng (username — **ghi nhớ**, sẽ dùng ở bước B1).
3. Xác minh email qua hộp thư.
4. Xong.

## A2. Tạo Personal Access Token (để được phép `push` code)

> GitHub **không cho phép** push bằng mật khẩu tài khoản. Bắt buộc phải có token.

1. Đăng nhập GitHub → click ảnh đại diện góc trên → **Settings**
2. Cột bên trái → **Developer settings**
3. Cuộn xuống → **Personal access tokens** → **Tokens (classic)**
4. Click **Generate new token (classic)**
5. Điền:
   - **Note**: `CallPrefixBlocker IPA`
   - **Expiration**: `90 days`
   - **Scopes**: tick ✅ **`repo`**
6. Click **Generate token**
7. **Copy token ngay** (chỉ hiện 1 lần) — dạng `ghp_xxxxxxxxxxxxxxxxxxxx`

## A3. Tạo repo trống trên GitHub

1. Vào <https://github.com/new>
2. **Repository name**: `CallPrefixBlocker`
3. **Public** (hoặc Private — đều được, nhưng Public thì Actions miễn phí không giới hạn)
4. **KHÔNG** tick vào ô "Add a README file" / `.gitignore` / license
5. Click **Create repository**

---

# PHẦN B — Đẩy code lên GitHub (tự động)

## B1. Chạy script push

Mở **File Explorer** → đi đến:
```
C:\Users\PC\.gemini\antigravity\scratch\CallPrefixBlocker
```
Double-click file **`push-to-github.bat`**.

> Nếu Windows hiện cảnh báo, chọn **Run anyway**.

## B2. Nhập username GitHub của bạn

Script sẽ hỏi:
```
Ten tai khoan GitHub cua ban:
```
Nhập username bạn vừa đặt ở A1 (ví dụ `nguyenvana`) → Enter.

## B3. Đăng nhập khi GitHub hỏi

| GitHub hỏi | Bạn nhập |
|---|---|
| **Username** | Tên tài khoản GitHub của bạn |
| **Password** | **Dán Personal Access Token** đã copy ở A2 (dạng `ghp_...`), KHÔNG phải mật khẩu tài khoản |

Sau đó GitHub có thể hỏi tên branch → gõ `main` → Enter.

Thấy `PUSH THANH CONG!` là được.

---

# PHẦN C — Chờ build .ipa (tự động, ~3 phút)

1. Mở trang: <https://github.com>`/`<username-cua-ban>`/CallPrefixBlocker/actions
2. Workflow **"Build iPhone IPA"** tự chạy.
3. Đợi đến khi có dấu ✅ **màu xanh** (khoảng 2–3 phút).

> 💡 Nếu workflow báo đỏ (lỗi), mở log để xem. Nhưng với mã nguồn này đã được kiểm tra kỹ nên rất hiếm khi lỗi.

4. Cuộn xuống trang đó → mục **Artifacts** ở cuối → click **CallPrefixBlocker-IPA**
5. Trình duyệt tự tải file `CallPrefixBlocker-IPA.zip` về thư mục **Downloads**.
6. Giải nén (Extract All) → bạn sẽ có 2 file:

| File | Dùng khi |
|---|---|
| **`CallPrefixBlocker-FreeAppleID.ipa`** | ✅ **Dùng file này** (Apple ID miễn phí) |
| `CallPrefixBlocker-WithAppGroups.ipa` | Chỉ dành cho tài khoản **Apple Developer trả phí $99/năm** |

---

# PHẦN D — Cài vào iPhone (Windows)

## D1. Cài 3 phần mềm miễn phí

| Phần mềm | Link chính thức | Lưu ý |
|---|---|---|
| **iTunes** (64-bit) | <https://www.apple.com/itunes/download/> | ⚠️ Chọn bản **Windows** (không phải Microsoft Store). Bản Microsoft Store **không** hỗ trợ cài app iOS. |
| **iCloud for Windows** | <https://www.apple.com/icloud/icloud-for-windows/> | ⚠️ Tải trực tiếp từ Apple, không dùng Microsoft Store. |
| **Sideloadly** | <https://sideloadly.io/> | Chọn "Download for Windows". |

> Cài iTunes **trước**, cài iCloud **sau** (iCloud cần iTunes có sẵn).

## D2. Cắm iPhone vào máy tính

1. Cắm **cáp USB** (khuyến nghị cáp gốc hoặc cáp có sạc, cáp "sạc-only" sẽ không nhận).
2. Trên iPhone hiện thông báo **"Tin cậy máy tính này?"** → nhấn **Tin cậy** → nhập mật khẩu iPhone.
3. Mở iTunes → icon 📱 (iPhone) xuất hiện góc trên = kết nối thành công.

## D3. Sideloadly

1. Mở **Sideloadly**.
2. Mục **iDevice**: kiểm tra đã hiện tên iPhone của bạn. (Không hiện → kiểm tra cáp, đóng mở iTunes.)
3. Mục **IPA**: kéo thả `CallPrefixBlocker-FreeAppleID.ipa` vào ô.
4. Mục **Apple ID**: nhập **email Apple ID của bạn** (email iCloud của iPhone).
5. Nhấn **Start**.
6. Nếu hỏi mật khẩu Apple ID → nhập. Nếu hỏi **mã 2 bước** → lấy mã 6 chữ số từ iPhone (Cài đặt → Tên người dùng → Mật khẩu & bảo mật) hoặc từ `appleid.apple.com`.
7. Đợi tới khi hiện **Done**.

🎉 App **"Chặn Đầu Số"** sẽ xuất hiện trên màn hình chính iPhone.

> ⚠️ **Không mở app ngay.** Bạn **phải** làm Phần E trước, nếu không app sẽ không chặn cuộc gọi.

---

# PHẦN E — BẬT CHẶN CUỘC GỌI (bắt buộc!)

Đây là bước **quan trọng nhất**. Không làm thì app không chặn gì cả.

## E1. Tin cậy ứng dụng

**Cài đặt → Cài đặt chung → Quản lý VPN & Thiết bị** (hoặc **Cài đặt chung → Tin cậy** tùy iOS version) → chọn email Apple ID của bạn → **Tin cậy**.

## E2. Bật Chế độ nhà phát triển (nếu iPhone yêu cầu)

**Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển** → Bật → **khởi động lại máy**.

*(Bản iOS 16+ thường không cần bước này khi cài qua Sideloadly.)*

## E3. Bật quyền chặn cuộc gọi

**Cài đặt → Cuộc gọi → Chặn cuộc gọi** → chọn **"Chặn Đầu Số"** → bật công tắc.

*(Hoặc: **Cài đặt → Ứng dụng → Chặn Đầu Số → Chặn cuộc gọi**.)*

## E4. Đồng bộ danh sách chặn

Mở app → nhấn icon **↻ (đồng bộ)** góc trên bên phải → đợi thông báo **"Đã cập nhật danh sách chặn"**.

---

## ✅ Xác nhận đã hoàn tất

Gọi thử từ một số thuộc đầu số bạn đã chặn (ví dụ `028710xxxx`) → cuộc gọi sẽ **bị chặn ngay, không chuông**.

Mẹo kiểm tra nhanh: trong app có ô **"Kiểm tra số"** — nhập số cần kiểm tra, app báo số đó có bị chặn hay không.

---

# PHẦN F — Tuỳ chỉnh danh sách đầu số chặn

## F1. Chặn thêm đầu số ngay trong app

Mở app → **+** (nút tròn xanh góc trên bên phải) → nhập đầu số → lưu → nhấn **↻** để đồng bộ.

**Cú pháp được hỗ trợ:**

| Bạn nhập | Kết quả |
|---|---|
| `028710**` | Chặn mọi số máy bàn VN bắt đầu bằng `028710` (100.000 số) |
| `024710**` | Tương tự cho đầu số Hà Nội |
| `098765**` | Chặn mọi số di động VN bắt đầu `098765` (10.000 số) |
| `0901234567` | Chặn **đúng 1 số** này |
| `+8428710**` | Chặn theo mã quốc tế |
| `0287*1099` | ❌ Không hợp lệ — `*` chỉ được đặt ở **cuối** |

> ⚠️ **Giới hạn của iOS CallKit**: mỗi quy tắc tối đa **1.000.000 số**, tổng tối đa **2.000.000 số**. Đầu số quá rộng (ví dụ `028*`) sẽ bị app từ chối kèm thông báo giải thích.

## F2. Đổi danh sách tích hợp sẵn (không mở app)

Trên GitHub → tab **Actions** → workflow **Build iPhone IPA** → nút **Run workflow** → nhập danh sách cách nhau bằng dấu phẩy:

```
028710**, 024710**, 098765**
```

→ **Run workflow** → đợi build xong → tải `.ipa` mới → cài đè lên iPhone.

---

# PHẦN G — Khắc phục sự cố

| Triệu chứng | Nguyên nhân & cách sửa |
|---|---|
| **Sideloadly không thấy iPhone** | Đổi cáp USB (thử cáp khác). Mở/đóng iTunes. Cài lại **Apple Mobile Device Support** từ iTunes. |
| **Sideloadly báo lỗi đăng nhập Apple ID** | Sai mật khẩu, hoặc bảo mật 2FA. Tạo **App-specific password** tại <https://appleid.apple.com> rồi dùng mật khẩu đó. |
| **App cài xong không mở được** | Chưa **Tin cậy** ứng dụng (E1). Làm lại bước này. |
| **App mở nhưng không chặn cuộc gọi** | Chưa bật **Chặn cuộc gọi** trong Cài đặt (E3), hoặc chưa nhấn **↻** đồng bộ (E4). |
| **Vòng tròn đỏ khi mở app** | Bình thường — dùng **Apple ID miễn phí**, app không tự lấy quyền App Groups. Chỉ cần bật quyền ở Cài đặt. |
| **GitHub workflow báo lỗi** | Mở log, tìm dòng đỏ. Nếu lỗi ngẫn nhiên → click **Re-run all jobs**. |
| **Mất app sau 7 ngày** | Đây là giới hạn của **Apple ID miễn phí**: Sideloadly chỉ ký được 7 ngày. Cần cài lại (hoặc dùng **AltStore** để tự gia hạn mỗi 7 ngày). |
| **Muốn dùng lâu dài, không phải cài lại hàng tuần** | Cần tài khoản **Apple Developer $99/năm** → dùng bản `CallPrefixBlocker-WithAppGroups.ipa`, ký được 1 năm. |

---

# PHẦN H — Nâng cấp lên App Store (nếu muốn phát hành thật)

1. Trả $99/năm cho **Apple Developer Program** (<https://developer.apple.com/programs/>).
2. Tạo App ID + cấu hình App Groups (`group.com.vn.callprefixblocker`).
3. Tạo **Provisioning Profile** có quyền `CallKit`.
4. Dùng **Xcode** (trên Mac hoặc macOS CI) để archive & upload lên App Store Connect.
5. App sẽ sống vĩnh viễn trên App Store, không cần cài lại.

> Với nhu cầu cá nhân (chặn vài đầu số), con đường **Sideloadly + gia hạn 7 ngày** là đủ và hoàn toàn miễn phí.

---

## 📞 Tóm tắt nhanh

```
Tạo tài khoản GitHub  →  Tạo repo trống  →  Tạo Personal Access Token
        ↓
Chạy push-to-github.bat  →  nhập username + token
        ↓
GitHub Actions build .ipa  →  tải CallPrefixBlocker-IPA.zip
        ↓
Cài iTunes + iCloud + Sideloadly  →  kéo .ipa vào Sideloadly  →  Start
        ↓
Cài đặt: Tin cậy app  →  Bật Chặn cuộc gọi  →  Mở app nhấn ↻
        ↓
   🎉 Xong — chặn cuộc gọi hoạt động
```
