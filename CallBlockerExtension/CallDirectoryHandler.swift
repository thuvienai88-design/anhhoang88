import Foundation
import CallKit

/// Extension chạy ngầm do iOS CallKit gọi khi cần cập nhật danh sách chặn cuộc gọi.
/// Thiết kế tối ưu RAM O(số quy tắc): chỉ lưu các khoảng `[start...end]` và stream từng số `Int64`
/// theo thứ tự tăng dần nghiêm ngặt vào `CXCallDirectoryExtensionContext`.
final class CallDirectoryHandler: CXCallDirectoryProvider {

    override func beginRequest(with context: CXCallDirectoryExtensionContext) {
        context.delegate = self

        // Nếu iOS yêu cầu cập nhật gia tăng (incremental), xóa sạch danh sách chặn cũ
        // rồi nạp lại toàn bộ danh sách hiện tại để đảm bảo đồng bộ 100% với app chính.
        if context.isIncremental {
            context.removeAllBlockingEntries()
        }

        addAllBlockingPhoneNumbers(to: context)
        context.completeRequest()
    }

    private func addAllBlockingPhoneNumbers(to context: CXCallDirectoryExtensionContext) {
        let mergedRanges = BlockRuleStore.shared.loadMergedActiveRanges()
        guard !mergedRanges.isEmpty else { return }

        var lastAdded: CXCallDirectoryPhoneNumber = -1
        var addedCount: Int64 = 0
        let hardLimit = AppConfig.maxTotalBlockedNumbers

        for range in mergedRanges {
            autoreleasepool {
                var current = range.start
                let end = range.end
                while current <= end {
                    if addedCount >= hardLimit {
                        return
                    }
                    // CallKit yêu cầu các số phải tăng dần nghiêm ngặt (không trùng, không giảm)
                    if current > lastAdded {
                        context.addBlockingEntry(withNextSequentialPhoneNumber: current)
                        lastAdded = current
                        addedCount += 1
                    }
                    if current == Int64.max {
                        break
                    }
                    current += 1
                }
            }
            if addedCount >= hardLimit {
                break
            }
        }
    }
}

extension CallDirectoryHandler: CXCallDirectoryExtensionContextDelegate {
    func requestFailed(for extensionContext: CXCallDirectoryExtensionContext, withError error: Error) {
        // Lỗi sẽ được trả về callback của `CXCallDirectoryManager.sharedInstance.reloadExtension` ở App chính.
        NSLog("[CallBlockerExtension] requestFailed: %@", error.localizedDescription)
    }
}
