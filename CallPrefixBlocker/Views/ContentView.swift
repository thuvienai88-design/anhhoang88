import SwiftUI
import CallKit

struct ContentView: View {
    @EnvironmentObject private var viewModel: RuleListViewModel
    @Environment(\.scenePhase) private var scenePhase

    @State private var isShowingAddSheet = false
    @State private var isShowingGuideSheet = false

    var body: some View {
        NavigationStack {
            List {
                statusSection
                quickTestSection
                rulesSection
            }
            .navigationTitle("Chặn Đầu Số")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        isShowingGuideSheet = true
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                    .accessibilityLabel("Hướng dẫn bật chặn cuộc gọi")
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        Task { await viewModel.syncWithCallKit() }
                    } label: {
                        if viewModel.isSyncing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(viewModel.isSyncing)
                    .accessibilityLabel("Đồng bộ danh sách chặn")

                    Button {
                        isShowingAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                    .accessibilityLabel("Thêm đầu số cần chặn")
                }
            }
            .sheet(isPresented: $isShowingAddSheet) {
                AddRuleView()
                    .environmentObject(viewModel)
            }
            .sheet(isPresented: $isShowingGuideSheet) {
                SetupGuideView()
            }
            .task {
                await viewModel.refreshExtensionStatus()
            }
            .onChange(of: scenePhase) { newPhase in
                if newPhase == .active {
                    Task {
                        await viewModel.refreshExtensionStatus()
                    }
                }
            }
        }
    }

    // MARK: - Sections

    private var statusSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: statusIconName)
                        .font(.system(size: 30))
                        .foregroundStyle(statusColor)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(statusTitle)
                            .font(.headline)
                        Text(statusSubtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }

                if viewModel.extensionStatus != .enabled {
                    HStack(spacing: 10) {
                        Button {
                            isShowingGuideSheet = true
                        } label: {
                            Label("Hướng dẫn bật", systemImage: "gearshape.fill")
                                .font(.subheadline.weight(.semibold))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)

                        Button("Kiểm tra lại") {
                            Task { await viewModel.refreshExtensionStatus() }
                        }
                        .font(.subheadline)
                        .buttonStyle(.bordered)
                    }
                }

                if !viewModel.isAppGroupConfigured {
                    Label(
                        "Chế độ Apple ID miễn phí (không có App Groups): iPhone đang chặn theo danh sách đầu số tích hợp sẵn bên dưới. Để thêm/xóa đầu số mới, hãy chạy lại GitHub Actions với danh sách mới hoặc ký bằng tài khoản Apple Developer.",
                        systemImage: "info.circle.fill"
                    )
                    .font(.caption)
                    .foregroundStyle(.blue)
                }

                if let banner = viewModel.statusBannerMessage {
                    Label(banner, systemImage: "checkmark.circle.fill")
                        .font(.footnote)
                        .foregroundStyle(.green)
                }

                if let error = viewModel.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var quickTestSection: some View {
        Section {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Thử số điện thoại (vd: 02871099888)", text: $viewModel.testPhoneInput)
                    .keyboardType(.numbersAndPunctuation)
                    .autocorrectionDisabled()
                if !viewModel.testPhoneInput.isEmpty {
                    Button {
                        viewModel.testPhoneInput = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            switch viewModel.testResult {
            case .empty:
                EmptyView()
            case .invalid:
                Label("Số điện thoại không hợp lệ.", systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(.orange)
            case .blocked(let rule, let e164):
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "hand.raised.fill")
                        .foregroundStyle(.red)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Sẽ BỊ CHẶN bởi quy tắc \"\(rule.rawInput)\"")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.red)
                        Text("Định dạng chuẩn iOS: +\(e164)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            case .allowed(let e164):
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "phone.fill")
                        .foregroundStyle(.green)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Không bị chặn — cuộc gọi sẽ đổ chuông bình thường")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.green)
                        Text("Định dạng chuẩn iOS: +\(e164)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        } header: {
            Text("Kiểm tra nhanh")
        }
    }

    private var rulesSection: some View {
        Section {
            if viewModel.rules.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "phone.down.circle")
                        .font(.system(size: 42))
                        .foregroundStyle(.secondary)

                    Text("Chưa có quy tắc chặn nào")
                        .font(.headline)

                    Text("Bạn có thể chặn cả dải đầu số như \"028710**\" hoặc chặn từng số cụ thể.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 10) {
                        Button {
                            Task {
                                let sample = BlockRule(
                                    rawInput: "028710**",
                                    note: "Chặn đầu số 028710",
                                    countryCode: AppConfig.defaultCountryCode,
                                    lengthMode: .auto
                                )
                                await viewModel.addRule(sample)
                            }
                        } label: {
                            Label("Thử chặn 028710**", systemImage: "bolt.shield.fill")
                        }
                        .buttonStyle(.borderedProminent)

                        Button("Thêm số khác") {
                            isShowingAddSheet = true
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            } else {
                ForEach(viewModel.rules) { rule in
                    RuleRowView(rule: rule) {
                        Task { await viewModel.toggleRule(rule) }
                    }
                }
                .onDelete { offsets in
                    Task { await viewModel.deleteRules(at: offsets) }
                }
            }
        } header: {
            HStack {
                Text("Danh sách chặn (\(viewModel.activeRuleCount)/\(viewModel.rules.count))")
                Spacer()
                if !viewModel.rules.isEmpty {
                    Text("\(RuleListViewModel.formatNumber(viewModel.totalActiveBlockedNumbers)) số")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } footer: {
            Text("Giới hạn an toàn của iOS CallKit: tối đa \(RuleListViewModel.formatNumber(AppConfig.maxTotalBlockedNumbers)) số đang hoạt động. Vuốt sang trái trên một dòng để xóa.")
        }
    }

    // MARK: - Status Helpers

    private var statusIconName: String {
        switch viewModel.extensionStatus {
        case .enabled:
            return "checkmark.shield.fill"
        case .disabled:
            return "exclamationmark.shield.fill"
        case .unknown:
            return "shield.lefthalf.filled"
        @unknown default:
            return "shield"
        }
    }

    private var statusColor: Color {
        switch viewModel.extensionStatus {
        case .enabled:
            return .green
        case .disabled:
            return .orange
        case .unknown:
            return .blue
        @unknown default:
            return .secondary
        }
    }

    private var statusTitle: String {
        switch viewModel.extensionStatus {
        case .enabled:
            return "Chặn cuộc gọi đang bật"
        case .disabled:
            return "Chưa bật trong Cài đặt iPhone"
        case .unknown:
            return "Chưa xác định trạng thái CallKit"
        @unknown default:
            return "Trạng thái không xác định"
        }
    }

    private var statusSubtitle: String {
        let countText = RuleListViewModel.formatNumber(viewModel.totalActiveBlockedNumbers)
        switch viewModel.extensionStatus {
        case .enabled:
            return "Đang bảo vệ bạn khỏi \(countText) số điện thoại."
        case .disabled:
            return "Bật quyền trong Cài đặt → Điện thoại → Chặn cuộc gọi & ID."
        case .unknown:
            return "Cần chạy trên iPhone thật để kích hoạt CallKit (\(countText) số đã cấu hình)."
        @unknown default:
            return ""
        }
    }
}

// MARK: - Rule Row

private struct RuleRowView: View {
    let rule: BlockRule
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(rule.rawInput)
                        .font(.headline.monospaced())
                        .foregroundStyle(rule.isEnabled ? .primary : .secondary)

                    if case .success(let resolved) = rule.resolve() {
                        Text(resolved.kind == .prefix ? "ĐẦU SỐ" : "SỐ CỤ THỂ")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(resolved.kind == .prefix ? Color.red.opacity(0.14) : Color.blue.opacity(0.14))
                            .foregroundStyle(resolved.kind == .prefix ? .red : .blue)
                            .clipShape(Capsule())
                    }
                }

                if !rule.note.isEmpty {
                    Text(rule.note)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                }

                switch rule.resolve() {
                case .success(let resolved):
                    Text(resolved.descriptionText)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let first = resolved.ranges.first, let last = resolved.ranges.last {
                        let startStr = RuleListViewModel.formatVietnameseDisplay(e164: first.start, countryCode: rule.countryCode)
                        let endStr = RuleListViewModel.formatVietnameseDisplay(e164: last.end, countryCode: rule.countryCode)
                        if first.start != last.end {
                            Text("Dải chặn: \(startStr) → \(endStr)")
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                case .failure(let err):
                    Text(err.localizedDescription)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { rule.isEnabled },
                set: { _ in onToggle() }
            ))
            .labelsHidden()
        }
        .padding(.vertical, 4)
        .opacity(rule.isEnabled ? 1.0 : 0.6)
    }
}
