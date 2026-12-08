import Foundation

/// Cấu hình dùng chung giữa App chính và Call Directory Extension.
public enum AppConfig {
    /// App Group ID để chia sẻ danh sách số chặn giữa App chính và Extension (dành cho tài khoản Apple Developer).
    public static let appGroupIdentifier = "group.com.vn.callprefixblocker"

    /// Danh sách đầu số chặn tích hợp sẵn trong app.
    /// Khi cài bằng Apple ID miễn phí (không có App Groups) qua Sideloadly/AltStore,
    /// Extension sẽ tự động chặn toàn bộ các đầu số trong danh sách này.
    /// (GitHub Actions có thể tự động cập nhật mảng này trước khi build file .ipa.)
    public static let builtInDefaultPatterns: [String] = [
        "028710**"
    ]

    /// Quy tắc mặc định sinh từ `builtInDefaultPatterns`.
    public static var builtInRules: [BlockRule] {
        builtInDefaultPatterns.map { pattern in
            BlockRule(
                rawInput: pattern,
                note: "Đầu số chặn tích hợp sẵn",
                countryCode: defaultCountryCode,
                lengthMode: .auto,
                isEnabled: true
            )
        }
    }

    /// Tự động lấy chính xác Bundle Identifier của `CallBlockerExtension.appex` đã nhúng trong App.
    /// Cách này đảm bảo luôn khớp 100% kể cả khi Sideloadly, AltStore hoặc Xcode đổi Bundle ID lúc ký ứng dụng.
    public static var extensionBundleIdentifier: String {
        if let plugInsURL = Bundle.main.builtInPlugInsURL {
            let appexInfoURL = plugInsURL
                .appendingPathComponent("CallBlockerExtension.appex")
                .appendingPathComponent("Info.plist")
            if let dict = NSDictionary(contentsOf: appexInfoURL),
               let id = dict["CFBundleIdentifier"] as? String,
               !id.isEmpty {
                return id
            }
        }
        if let mainBundleID = Bundle.main.bundleIdentifier, !mainBundleID.isEmpty {
            if mainBundleID.hasSuffix(".CallBlockerExtension") {
                return mainBundleID
            }
            return "\(mainBundleID).CallBlockerExtension"
        }
        return "com.vn.callprefixblocker.CallBlockerExtension"
    }

    /// Mã quốc gia mặc định (84 = Việt Nam).
    public static let defaultCountryCode = "84"

    /// Giới hạn số lượng số điện thoại tối đa cho mỗi quy tắc (tránh vượt quá giới hạn RAM/timeout của iOS CallKit).
    public static let maxNumbersPerRule: Int64 = 1_000_000

    /// Giới hạn tổng số lượng số điện thoại tối đa trên toàn bộ quy tắc đang bật.
    public static let maxTotalBlockedNumbers: Int64 = 2_000_000

    /// Tên file JSON lưu quy tắc trong thư mục App Group.
    public static let rulesFileName = "block_rules.json"
}
