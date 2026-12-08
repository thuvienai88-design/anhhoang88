import SwiftUI

struct AddRuleView: View {
    @EnvironmentObject private var viewModel: RuleListViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var rawInput: String = ""
    @State private var note: String = ""
    @State private var countryCode: String = AppConfig.defaultCountryCode
    @State private var lengthMode: DigitLengthMode = .auto
    @State private var isSaving: Bool = false

    private let quickSamples: [(label: String, pattern: String, note: String)] = [
        ("028710**", "028710**", "Spam đầu số 028710"),
        ("024710**", "024710**", "Spam đầu số 024710"),
        ("028999**", "028999**", "Spam đầu số 028999"),
        ("024888**", "024888**", "Spam đầu số 024888")
    ]

    private var previewResult: Result<ResolvedBlockRule, RuleValidationError> {
        BlockRuleParser.parse(
            rawInput: rawInput,
            countryCode: countryCode,
            lengthMode: lengthMode
        )
    }

    private var canSave: Bool {
        if case .success = previewResult {
            return !isSaving
        }
        return false
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nhập đầu số hoặc số (vd: 028710**)", text: $rawInput)
                        .font(.title3.monospaced())
                        .keyboardType(.numbersAndPunctuation)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)

                    TextField("Ghi chú (không bắt buộc, vd: Quảng cáo)", text: $note)
                } header: {
                    Text("Số hoặc đầu số cần chặn")
                } footer: {
                    Text("Ví dụ: nhập \"028710**\" hoặc \"028710\" để chặn mọi cuộc gọi có đầu số 028710; hoặc nhập đủ số như \"0901234567\" để chặn đúng 1 số.")
                }

                Section("Gợi ý đầu số hay làm phiền") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(quickSamples, id: \.pattern) { sample in
                                Button {
                                    rawInput = sample.pattern
                                    if note.isEmpty {
                                        note = sample.note
                                    }
                                } label: {
                                    Text(sample.label)
                                        .font(.footnote.monospaced().weight(.medium))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color.accentColor.opacity(0.12))
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("Tùy chọn nâng cao") {
                    Picker("Độ dài số áp dụng", selection: $lengthMode) {
                        ForEach(DigitLengthMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }

                    HStack {
                        Text("Mã quốc gia")
                        Spacer()
                        Text("+")
                            .foregroundStyle(.secondary)
                        TextField("84", text: $countryCode)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 60)
                    }
                }

                Section("Xem trước phạm vi chặn") {
                    previewSectionContent
                }
            }
            .navigationTitle("Thêm quy tắc chặn")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        Task { await saveRule() }
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
        }
    }

    @ViewBuilder
    private var previewSectionContent: some View {
        if rawInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Label("Nhập một đầu số ở trên để xem trước các số sẽ bị chặn.", systemImage: "info.circle")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        } else {
            switch previewResult {
            case .success(let resolved):
                VStack(alignment: .leading, spacing: 8) {
                    Label(resolved.descriptionText, systemImage: "checkmark.shield.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.green)

                    ForEach(resolved.ranges, id: \.self) { range in
                        let localStart = RuleListViewModel.formatVietnameseDisplay(e164: range.start, countryCode: countryCode)
                        let localEnd = RuleListViewModel.formatVietnameseDisplay(e164: range.end, countryCode: countryCode)
                        VStack(alignment: .leading, spacing: 2) {
                            if range.start == range.end {
                                Text("Số chặn: \(localStart)")
                                    .font(.footnote.monospaced())
                                Text("Chuẩn E.164: +\(range.start)")
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("Từ: \(localStart) → \(localEnd)")
                                    .font(.footnote.monospaced())
                                Text("Chuẩn E.164: +\(range.start) → +\(range.end)")
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    let projectedTotal = viewModel.totalActiveBlockedNumbers + resolved.totalNumbers
                    if projectedTotal > AppConfig.maxTotalBlockedNumbers {
                        Label(
                            "Cảnh báo: Tổng số chặn sau khi thêm (\(RuleListViewModel.formatNumber(projectedTotal))) vượt quá giới hạn \(RuleListViewModel.formatNumber(AppConfig.maxTotalBlockedNumbers)) số.",
                            systemImage: "exclamationmark.triangle.fill"
                        )
                        .font(.caption)
                        .foregroundStyle(.red)
                    }
                }
                .padding(.vertical, 2)

            case .failure(let error):
                Label(error.localizedDescription, systemImage: "xmark.octagon.fill")
                    .font(.subheadline)
                    .foregroundStyle(.red)
            }
        }
    }

    private func saveRule() async {
        isSaving = true
        defer { isSaving = false }

        let rule = BlockRule(
            rawInput: rawInput.trimmingCharacters(in: .whitespacesAndNewlines),
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            countryCode: countryCode.filter(\.isNumber).isEmpty ? AppConfig.defaultCountryCode : countryCode.filter(\.isNumber),
            lengthMode: lengthMode,
            isEnabled: true
        )

        let success = await viewModel.addRule(rule)
        if success {
            dismiss()
        }
    }
}
