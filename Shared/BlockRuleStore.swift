import Foundation
import CallKit

/// Quản lý lưu trữ danh sách quy tắc chặn dùng chung qua App Group
/// giữa App chính và `CallBlockerExtension`.
public final class BlockRuleStore {
    public static let shared = BlockRuleStore()

    private let appGroupIdentifier: String
    private let fileManager: FileManager

    public init(
        appGroupIdentifier: String = AppConfig.appGroupIdentifier,
        fileManager: FileManager = .default
    ) {
        self.appGroupIdentifier = appGroupIdentifier
        self.fileManager = fileManager
    }

    /// URL tới file JSON lưu quy tắc trong App Group container.
    /// Nếu không có App Group (ví dụ cài bằng Apple ID miễn phí), fallback về Documents.
    private var storageFileURL: URL {
        if let containerURL = fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) {
            return containerURL.appendingPathComponent(AppConfig.rulesFileName)
        }
        let fallbackDir = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return fallbackDir.appendingPathComponent(AppConfig.rulesFileName)
    }

    /// Kiểm tra xem App Group container có sẵn sàng hay không.
    public var isAppGroupAvailable: Bool {
        fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) != nil
    }

    /// Đọc danh sách quy tắc đã lưu. Nếu chưa có file, trả về danh sách tích hợp sẵn (ví dụ `028710**`).
    public func loadRules() -> [BlockRule] {
        // Nếu không có App Group (bản Apple ID miễn phí), luôn hiển thị khớp với danh sách tích hợp sẵn trong Extension
        guard isAppGroupAvailable else {
            return AppConfig.builtInRules
        }
        let url = storageFileURL
        guard fileManager.fileExists(atPath: url.path) else {
            return AppConfig.builtInRules
        }
        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode([BlockRule].self, from: data)
        } catch {
            return AppConfig.builtInRules
        }
    }

    /// Lưu danh sách quy tắc xuống App Group container theo cách atomic.
    public func saveRules(_ rules: [BlockRule]) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(rules)
        try data.write(to: storageFileURL, options: [.atomic])
    }

    /// Tổng hợp toàn bộ các quy tắc đang bật thành danh sách khoảng số E.164
    /// đã sắp xếp tăng dần và gộp trùng lặp, sẵn sàng cho `CXCallDirectoryProvider`.
    public func loadMergedActiveRanges() -> [PhoneNumberRange] {
        let rules = loadRules()
        return Self.mergedActiveRanges(from: rules)
    }

    /// Tính toán các khoảng số E.164 đã gộp từ danh sách quy tắc bất kỳ.
    public static func mergedActiveRanges(from rules: [BlockRule]) -> [PhoneNumberRange] {
        var allRanges: [PhoneNumberRange] = []
        for rule in rules where rule.isEnabled {
            if case .success(let resolved) = rule.resolve() {
                allRanges.append(contentsOf: resolved.ranges)
            }
        }
        return PhoneNumberRange.merged(allRanges)
    }

    /// Tổng số lượng số điện thoại sẽ bị chặn trên toàn bộ quy tắc đang bật (sau khi gộp trùng).
    public static func totalActiveBlockedNumbers(from rules: [BlockRule]) -> Int64 {
        mergedActiveRanges(from: rules).reduce(0) { $0 + $1.count }
    }

    /// Yêu cầu iOS nạp lại dữ liệu cho Call Directory Extension.
    public func reloadCallDirectoryExtension() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            CXCallDirectoryManager.sharedInstance.reloadExtension(
                withIdentifier: AppConfig.extensionBundleIdentifier
            ) { error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: ())
                }
            }
        }
    }

    /// Kiểm tra trạng thái người dùng đã bật quyền chặn cuộc gọi trong Cài đặt iPhone hay chưa.
    public func getExtensionEnabledStatus() async -> CXCallDirectoryManager.EnabledStatus {
        await withCheckedContinuation { continuation in
            CXCallDirectoryManager.sharedInstance.getEnabledStatusForExtension(
                withIdentifier: AppConfig.extensionBundleIdentifier
            ) { status, _ in
                continuation.resume(returning: status)
            }
        }
    }
}
