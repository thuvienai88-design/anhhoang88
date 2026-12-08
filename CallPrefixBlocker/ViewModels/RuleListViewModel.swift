import Foundation
import CallKit
import SwiftUI

enum PhoneTestResult: Equatable {
    case empty
    case invalid
    case blocked(rule: BlockRule, e164: Int64)
    case allowed(e164: Int64)
}

@MainActor
final class RuleListViewModel: ObservableObject {
    @Published var rules: [BlockRule] = []
    @Published var extensionStatus: CXCallDirectoryManager.EnabledStatus = .unknown
    @Published var isSyncing: Bool = false
    @Published var statusBannerMessage: String?
    @Published var errorMessage: String?
    @Published var testPhoneInput: String = ""

    private let store: BlockRuleStore

    init(store: BlockRuleStore = .shared) {
        self.store = store
        self.rules = store.loadRules()
    }

    /// Tổng số điện thoại đang được chặn (đã gộp trùng).
    var totalActiveBlockedNumbers: Int64 {
        BlockRuleStore.totalActiveBlockedNumbers(from: rules)
    }

    var activeRuleCount: Int {
        rules.filter(\.isEnabled).count
    }

    var isAppGroupConfigured: Bool {
        store.isAppGroupAvailable
    }

    /// Kết quả kiểm tra thử số điện thoại người dùng nhập.
    var testResult: PhoneTestResult {
        let trimmed = testPhoneInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .empty }
        guard let normalized = BlockRuleParser.normalizeSinglePhoneNumber(trimmed) else {
            return .invalid
        }
        if let matched = BlockRuleParser.matchingRule(forPhoneNumber: trimmed, in: rules) {
            return .blocked(rule: matched, e164: normalized)
        }
        return .allowed(e164: normalized)
    }

    /// Kiểm tra trạng thái bật Extension trong Cài đặt iPhone.
    func refreshExtensionStatus() async {
        extensionStatus = await store.getExtensionEnabledStatus()
    }

    /// Thêm một quy tắc chặn mới và đồng bộ ngay sang iOS CallKit.
    @discardableResult
    func addRule(_ rule: BlockRule) async -> Bool {
        errorMessage = nil

        switch rule.resolve() {
        case .failure(let error):
            errorMessage = error.localizedDescription
            return false
        case .success:
            break
        }

        let candidateRules = [rule] + rules
        let candidateTotal = BlockRuleStore.totalActiveBlockedNumbers(from: candidateRules)
        if candidateTotal > AppConfig.maxTotalBlockedNumbers {
            errorMessage = "Tổng số lượng số chặn (\(Self.formatNumber(candidateTotal))) vượt giới hạn \(Self.formatNumber(AppConfig.maxTotalBlockedNumbers)) số của ứng dụng. Hãy tắt hoặc xóa bớt quy tắc cũ."
            return false
        }

        rules = candidateRules
        await persistAndSync(successMessage: "Đã thêm và cập nhật danh sách chặn.")
        return true
    }

    /// Bật/tắt một quy tắc chặn.
    func toggleRule(_ rule: BlockRule) async {
        guard let index = rules.firstIndex(where: { $0.id == rule.id }) else { return }
        errorMessage = nil

        var updated = rules
        updated[index].isEnabled.toggle()

        if updated[index].isEnabled {
            let candidateTotal = BlockRuleStore.totalActiveBlockedNumbers(from: updated)
            if candidateTotal > AppConfig.maxTotalBlockedNumbers {
                errorMessage = "Không thể bật thêm vì tổng số chặn vượt quá \(Self.formatNumber(AppConfig.maxTotalBlockedNumbers)) số."
                return
            }
        }

        rules = updated
        let msg = updated[index].isEnabled ? "Đã bật quy tắc và cập nhật iOS." : "Đã tạm tắt quy tắc và cập nhật iOS."
        await persistAndSync(successMessage: msg)
    }

    /// Xóa các quy tắc theo chỉ số.
    func deleteRules(at offsets: IndexSet) async {
        errorMessage = nil
        rules.remove(atOffsets: offsets)
        await persistAndSync(successMessage: "Đã xóa quy tắc và cập nhật danh sách chặn.")
    }

    /// Đồng bộ thủ công danh sách chặn sang iOS CallKit.
    func syncWithCallKit() async {
        await persistAndSync(successMessage: "Đã đồng bộ thành công \(Self.formatNumber(totalActiveBlockedNumbers)) số vào iPhone.")
    }

    private func persistAndSync(successMessage: String) async {
        do {
            try store.saveRules(rules)
        } catch {
            errorMessage = "Không thể lưu danh sách chặn: \(error.localizedDescription)"
            return
        }

        isSyncing = true
        defer { isSyncing = false }

        extensionStatus = await store.getExtensionEnabledStatus()

        if extensionStatus == .disabled {
            statusBannerMessage = "Đã lưu quy tắc. Hãy bật ứng dụng trong Cài đặt → Điện thoại → Chặn cuộc gọi & ID để kích hoạt chặn."
            return
        }

        do {
            try await store.reloadCallDirectoryExtension()
            statusBannerMessage = successMessage
            errorMessage = nil
        } catch {
            let nsError = error as NSError
            if nsError.domain == CXErrorDomainCallDirectoryManager {
                errorMessage = Self.describeCallKitError(code: nsError.code)
            } else {
                errorMessage = "Lỗi đồng bộ CallKit: \(error.localizedDescription)"
            }
        }
    }

    static func formatNumber(_ value: Int64) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "vi_VN")
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func formatVietnameseDisplay(e164: Int64, countryCode: String = AppConfig.defaultCountryCode) -> String {
        let str = String(e164)
        if countryCode == "84", str.hasPrefix("84") {
            return "0" + String(str.dropFirst(2))
        }
        return "+" + str
    }

    private static func describeCallKitError(code: Int) -> String {
        switch CXErrorCodeCallDirectoryManagerError.Code(rawValue: code) {
        case .noExtensionFound:
            return "Không tìm thấy CallBlockerExtension. Hãy kiểm tra Bundle ID của Extension trong AppConfig.swift."
        case .loadingInterrupted:
            return "Quá trình nạp danh sách bị gián đoạn (có thể do quá nhiều số). Hãy thử lại hoặc giảm số lượng đầu số."
        case .entriesOutOfOrder:
            return "Lỗi thứ tự danh sách số điện thoại khi nạp vào iOS."
        case .duplicateEntries:
            return "Phát hiện số trùng lặp khi nạp vào iOS."
        case .maximumEntriesExceeded:
            return "Danh sách vượt quá giới hạn bộ nhớ của iOS CallKit. Hãy xóa bớt đầu số quá rộng."
        case .extensionDisabled:
            return "Tiện ích chặn cuộc gọi đang tắt trong Cài đặt iPhone. Hãy bật tại Cài đặt → Điện thoại → Chặn cuộc gọi & ID."
        case .currentlyLoading:
            return "iOS đang xử lý lần đồng bộ trước. Vui lòng đợi vài giây rồi thử lại."
        case .unexpectedIncrementalRemoval:
            return "Lỗi đồng bộ gia tăng với iOS. Hãy thử bấm nút đồng bộ lại."
        default:
            return "Không thể đồng bộ CallKit (mã lỗi \(code)). Lưu ý: CallKit chỉ hoạt động trên iPhone thật, không hỗ trợ đầy đủ trên Simulator."
        }
    }
}
