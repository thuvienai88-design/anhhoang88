import Foundation

/// Một khoảng số điện thoại liên tiếp ở định dạng E.164 không có dấu `+`
/// (ví dụ: 02871000000 -> 842871000000).
public struct PhoneNumberRange: Codable, Equatable, Hashable, Comparable {
    public let start: Int64
    public let end: Int64

    public init(start: Int64, end: Int64) {
        self.start = min(start, end)
        self.end = max(start, end)
    }

    public var count: Int64 {
        (end - start) + 1
    }

    public func contains(_ number: Int64) -> Bool {
        number >= start && number <= end
    }

    public static func < (lhs: PhoneNumberRange, rhs: PhoneNumberRange) -> Bool {
        if lhs.start != rhs.start {
            return lhs.start < rhs.start
        }
        return lhs.end < rhs.end
    }

    /// Sắp xếp tăng dần và gộp mọi khoảng trùng lặp hoặc liền kề.
    /// Đảm bảo dữ liệu nạp vào `CXCallDirectoryExtensionContext` luôn tăng dần nghiêm ngặt và không trùng số.
    public static func merged(_ ranges: [PhoneNumberRange]) -> [PhoneNumberRange] {
        guard !ranges.isEmpty else { return [] }
        let sorted = ranges.sorted()
        var result: [PhoneNumberRange] = [sorted[0]]

        for range in sorted.dropFirst() {
            guard let last = result.last else {
                result.append(range)
                continue
            }
            // Nếu chồng lấn hoặc nối tiếp trực tiếp (last.end + 1 >= range.start) thì gộp lại
            if range.start <= last.end || (last.end < Int64.max && range.start == last.end + 1) {
                let mergedEnd = max(last.end, range.end)
                result[result.count - 1] = PhoneNumberRange(start: last.start, end: mergedEnd)
            } else {
                result.append(range)
            }
        }
        return result
    }
}

/// Chế độ xác định độ dài số điện thoại khi mở rộng đầu số thành khoảng số cho iOS CallKit.
public enum DigitLengthMode: String, Codable, CaseIterable, Identifiable {
    /// Tự động nhận diện chuẩn Việt Nam:
    /// - Đầu `02x` (máy bàn): 11 chữ số (ví dụ `028710**` -> `02871000000`..`02871099999`)
    /// - Đầu `03/05/07/08/09` (di động): 10 chữ số
    /// - Số đầy đủ không có `*`: chặn đúng 1 số đó
    case auto = "auto"

    /// Chặn các số nội địa dài 10 chữ số (thường là di động VN).
    case domestic10 = "domestic10"

    /// Chặn các số nội địa dài 11 chữ số (thường là máy bàn VN như 028, 024...).
    case domestic11 = "domestic11"

    /// Chặn cả số dài 10 và 11 chữ số có cùng đầu số.
    case domestic10And11 = "domestic10And11"

    /// Chặn theo đúng số lượng dấu `*` đã nhập (ví dụ `0287109****` = 11 ký tự -> 10.000 số).
    case exactWildcardLength = "exactWildcardLength"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .auto:
            return "Tự động (Chuẩn VN)"
        case .domestic10:
            return "10 chữ số (Di động)"
        case .domestic11:
            return "11 chữ số (Máy bàn 02x)"
        case .domestic10And11:
            return "Cả 10 & 11 chữ số"
        case .exactWildcardLength:
            return "Đúng số ký tự * đã nhập"
        }
    }
}

/// Loại quy tắc sau khi phân tích cú pháp.
public enum BlockRuleKind: String, Codable, Equatable {
    case exactNumber
    case prefix
}

/// Một quy tắc chặn cuộc gọi do người dùng tạo (ví dụ: `028710**`, `0901234567`).
public struct BlockRule: Codable, Identifiable, Equatable {
    public let id: UUID
    public var rawInput: String
    public var note: String
    public var countryCode: String
    public var lengthMode: DigitLengthMode
    public var isEnabled: Bool
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        rawInput: String,
        note: String = "",
        countryCode: String = AppConfig.defaultCountryCode,
        lengthMode: DigitLengthMode = .auto,
        isEnabled: Bool = true,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.rawInput = rawInput
        self.note = note
        self.countryCode = countryCode
        self.lengthMode = lengthMode
        self.isEnabled = isEnabled
        self.createdAt = createdAt
    }

    /// Phân tích quy tắc thành các khoảng số E.164 sẵn sàng nạp cho CallKit.
    public func resolve() -> Result<ResolvedBlockRule, RuleValidationError> {
        BlockRuleParser.parse(
            rawInput: rawInput,
            countryCode: countryCode,
            lengthMode: lengthMode
        )
    }
}

/// Kết quả phân tích hợp lệ của một quy tắc chặn.
public struct ResolvedBlockRule: Equatable {
    public let normalizedDisplayPattern: String
    public let kind: BlockRuleKind
    public let e164Prefix: String
    public let ranges: [PhoneNumberRange]
    public let descriptionText: String

    public var totalNumbers: Int64 {
        ranges.reduce(0) { $0 + $1.count }
    }
}

/// Lỗi khi người dùng nhập mẫu số không hợp lệ hoặc quá rộng cho iOS CallKit.
public enum RuleValidationError: LocalizedError, Equatable {
    case emptyInput
    case invalidCharacters
    case wildcardNotAtEnd
    case prefixTooShort(minDigits: Int)
    case numberTooLong
    case tooManyNumbers(count: Int64, limit: Int64)
    case invalidCountryCode

    public var errorDescription: String? {
        switch self {
        case .emptyInput:
            return "Vui lòng nhập số điện thoại hoặc đầu số cần chặn (ví dụ: 028710**)."
        case .invalidCharacters:
            return "Chỉ chấp nhận chữ số 0-9, dấu + ở đầu và ký tự * ở cuối (ví dụ: 028710**)."
        case .wildcardNotAtEnd:
            return "Ký tự * chỉ hỗ trợ đặt ở cuối đầu số (ví dụ: 028710** hoặc 028710*)."
        case .prefixTooShort(let minDigits):
            return "Đầu số quá ngắn. Hãy nhập ít nhất \(minDigits) chữ số để tránh vượt giới hạn của iOS."
        case .numberTooLong:
            return "Số điện thoại vượt quá độ dài tối đa chuẩn quốc tế E.164 (15 chữ số)."
        case .tooManyNumbers(let count, let limit):
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            formatter.locale = Locale(identifier: "vi_VN")
            let countStr = formatter.string(from: NSNumber(value: count)) ?? "\(count)"
            let limitStr = formatter.string(from: NSNumber(value: limit)) ?? "\(limit)"
            return "Đầu số này mở rộng thành \(countStr) số, vượt giới hạn \(limitStr) số/quy tắc của iOS CallKit. Hãy nhập thêm chữ số đầu (ví dụ thay vì 0287* hãy nhập 028710**)."
        case .invalidCountryCode:
            return "Mã quốc gia không hợp lệ (ví dụ Việt Nam là 84)."
        }
    }
}

/// Bộ phân tích số điện thoại & đầu số Việt Nam / quốc tế sang khoảng số E.164 cho CallKit.
public enum BlockRuleParser {

    /// Chuẩn hóa một số điện thoại cụ thể người dùng nhập vào ô "Kiểm tra số" thành số Int64 E.164.
    public static func normalizeSinglePhoneNumber(
        _ input: String,
        countryCode: String = AppConfig.defaultCountryCode
    ) -> Int64? {
        let cleaned = stripFormatting(input)
        guard !cleaned.isEmpty else { return nil }

        let cc = countryCode.filter(\.isNumber)
        guard !cc.isEmpty else { return nil }

        let e164Digits: String
        if cleaned.hasPrefix("+") {
            e164Digits = String(cleaned.dropFirst())
        } else if cleaned.hasPrefix("00") {
            e164Digits = String(cleaned.dropFirst(2))
        } else if cleaned.hasPrefix("0") {
            e164Digits = cc + String(cleaned.dropFirst())
        } else {
            // Nếu đã bắt đầu bằng mã quốc gia (ví dụ 842871099888) giữ nguyên, ngược lại thêm mã quốc gia
            if cleaned.hasPrefix(cc) && cleaned.count >= cc.count + 8 {
                e164Digits = cleaned
            } else {
                e164Digits = cc + cleaned
            }
        }

        guard e164Digits.allSatisfy(\.isNumber),
              e164Digits.count >= 5,
              e164Digits.count <= 15 else {
            return nil
        }
        return Int64(e164Digits)
    }

    /// Phân tích chuỗi đầu vào (ví dụ `"028710**"`, `"028710"`, `"0901234567"`, `"+8428710*"`) thành `ResolvedBlockRule`.
    public static func parse(
        rawInput: String,
        countryCode: String = AppConfig.defaultCountryCode,
        lengthMode: DigitLengthMode = .auto
    ) -> Result<ResolvedBlockRule, RuleValidationError> {
        let cc = countryCode.filter(\.isNumber)
        guard !cc.isEmpty, cc.count <= 3 else {
            return .failure(.invalidCountryCode)
        }

        let cleaned = stripFormatting(rawInput)
        guard !cleaned.isEmpty else {
            return .failure(.emptyInput)
        }

        // Kiểm tra ký tự hợp lệ: optional '+' ở đầu, sau đó chỉ 0-9 và */x/X ở cuối
        var working = cleaned
        let isInternationalExplicit: Bool
        if working.hasPrefix("+") {
            isInternationalExplicit = true
            working.removeFirst()
        } else if working.hasPrefix("00") {
            isInternationalExplicit = true
            working.removeFirst(2)
        } else {
            isInternationalExplicit = false
        }

        guard !working.isEmpty else {
            return .failure(.emptyInput)
        }

        // Chuẩn hóa x/X thành *
        let normalizedStars = working.replacingOccurrences(of: "x", with: "*")
            .replacingOccurrences(of: "X", with: "*")

        // Mọi ký tự phải là số hoặc '*'
        guard normalizedStars.allSatisfy({ $0.isNumber || $0 == "*" }) else {
            return .failure(.invalidCharacters)
        }

        // Tách phần chữ số đầu và phần '*' ở cuối
        let digitPrefix = String(normalizedStars.prefix(while: { $0.isNumber }))
        let remainder = String(normalizedStars.dropFirst(digitPrefix.count))

        // Đảm bảo không có số nào xuất hiện sau '*'
        guard remainder.allSatisfy({ $0 == "*" }) else {
            return .failure(.wildcardNotAtEnd)
        }

        let wildcardCount = remainder.count
        guard !digitPrefix.isEmpty else {
            return .failure(.prefixTooShort(minDigits: 4))
        }

        // Chuyển tiền tố sang định dạng E.164 (chưa có phần đuôi)
        let e164Prefix: String
        let domesticPrefix: String? // Dùng để nhận diện chuẩn VN (có số 0 đầu)
        let hadLeadingZero: Bool

        if isInternationalExplicit {
            e164Prefix = digitPrefix
            if digitPrefix.hasPrefix(cc) {
                domesticPrefix = "0" + String(digitPrefix.dropFirst(cc.count))
            } else {
                domesticPrefix = nil
            }
            hadLeadingZero = false
        } else if digitPrefix.hasPrefix("0") {
            hadLeadingZero = true
            domesticPrefix = digitPrefix
            e164Prefix = cc + String(digitPrefix.dropFirst())
        } else if digitPrefix.hasPrefix(cc) && digitPrefix.count >= cc.count + 4 {
            // Người dùng nhập kiểu 8428710**
            hadLeadingZero = false
            e164Prefix = digitPrefix
            domesticPrefix = "0" + String(digitPrefix.dropFirst(cc.count))
        } else {
            // Hotline như 1800xxxx, 1900xxxx hoặc số thiếu số 0
            hadLeadingZero = false
            domesticPrefix = digitPrefix
            e164Prefix = cc + digitPrefix
        }

        // Xác định danh sách độ dài E.164 mục tiêu cần tạo khoảng số
        let targetE164Lengths: [Int]
        let isExactNumber: Bool

        switch lengthMode {
        case .exactWildcardLength:
            if wildcardCount == 0 {
                targetE164Lengths = [e164Prefix.count]
                isExactNumber = true
            } else {
                targetE164Lengths = [e164Prefix.count + wildcardCount]
                isExactNumber = false
            }

        case .domestic10:
            // Nội địa 10 chữ số (có số 0 đầu) => E.164 dài cc.count + 9 (VN: 11 chữ số)
            let target = cc.count + 9
            if e164Prefix.count >= target && wildcardCount == 0 {
                targetE164Lengths = [e164Prefix.count]
                isExactNumber = true
            } else {
                targetE164Lengths = [max(target, e164Prefix.count)]
                isExactNumber = (e164Prefix.count == target && wildcardCount == 0)
            }

        case .domestic11:
            // Nội địa 11 chữ số (máy bàn VN 02x) => E.164 dài cc.count + 10 (VN: 12 chữ số)
            let target = cc.count + 10
            if e164Prefix.count >= target && wildcardCount == 0 {
                targetE164Lengths = [e164Prefix.count]
                isExactNumber = true
            } else {
                targetE164Lengths = [max(target, e164Prefix.count)]
                isExactNumber = (e164Prefix.count == target && wildcardCount == 0)
            }

        case .domestic10And11:
            let len10 = cc.count + 9
            let len11 = cc.count + 10
            var lengths: [Int] = []
            if e164Prefix.count <= len10 { lengths.append(len10) }
            if e164Prefix.count <= len11 { lengths.append(len11) }
            if lengths.isEmpty { lengths = [e164Prefix.count] }
            targetE164Lengths = lengths
            isExactNumber = false

        case .auto:
            let autoResult = resolveAutoLengths(
                e164Prefix: e164Prefix,
                domesticPrefix: domesticPrefix,
                countryCode: cc,
                wildcardCount: wildcardCount,
                hadLeadingZero: hadLeadingZero
            )
            targetE164Lengths = autoResult.lengths
            isExactNumber = autoResult.isExact
        }

        // Kiểm tra độ dài hợp lệ của E.164
        for targetLen in targetE164Lengths {
            if targetLen > 15 {
                return .failure(.numberTooLong)
            }
            if targetLen < e164Prefix.count {
                return .failure(.numberTooLong)
            }
        }

        // Xây dựng các khoảng số [start...end] và kiểm tra giới hạn số lượng
        var ranges: [PhoneNumberRange] = []
        var runningTotal: Int64 = 0

        for targetLen in targetE164Lengths {
            let missingDigits = targetLen - e164Prefix.count
            if missingDigits > 7 {
                // 10^8 = 100.000.000 số -> chắc chắn vượt giới hạn
                let minRequired = max(4, (domesticPrefix?.hasPrefix("0") == true ? targetLen - cc.count + 1 : targetLen) - 6)
                return .failure(.prefixTooShort(minDigits: minRequired))
            }

            let startString = e164Prefix + String(repeating: "0", count: missingDigits)
            let endString = e164Prefix + String(repeating: "9", count: missingDigits)

            guard let startNum = Int64(startString), let endNum = Int64(endString) else {
                return .failure(.numberTooLong)
            }

            let range = PhoneNumberRange(start: startNum, end: endNum)
            runningTotal += range.count
            if runningTotal > AppConfig.maxNumbersPerRule {
                return .failure(.tooManyNumbers(count: runningTotal, limit: AppConfig.maxNumbersPerRule))
            }
            ranges.append(range)
        }

        let merged = PhoneNumberRange.merged(ranges)
        let total = merged.reduce(0) { $0 + $1.count }
        if total > AppConfig.maxNumbersPerRule {
            return .failure(.tooManyNumbers(count: total, limit: AppConfig.maxNumbersPerRule))
        }

        let displayPattern: String
        if isExactNumber {
            displayPattern = domesticPrefix ?? ("+" + e164Prefix)
        } else {
            let base = domesticPrefix ?? ("+" + e164Prefix)
            displayPattern = base + "*"
        }

        let desc = buildDescription(
            isExact: isExactNumber,
            domesticPrefix: domesticPrefix,
            countryCode: cc,
            targetE164Lengths: targetE164Lengths,
            total: total
        )

        return .success(
            ResolvedBlockRule(
                normalizedDisplayPattern: displayPattern,
                kind: isExactNumber ? .exactNumber : .prefix,
                e164Prefix: e164Prefix,
                ranges: merged,
                descriptionText: desc
            )
        )
    }

    /// Kiểm tra nhanh một số điện thoại có bị chặn bởi danh sách quy tắc hay không.
    public static func matchingRule(
        forPhoneNumber input: String,
        in rules: [BlockRule],
        countryCode: String = AppConfig.defaultCountryCode
    ) -> BlockRule? {
        guard let normalized = normalizeSinglePhoneNumber(input, countryCode: countryCode) else {
            return nil
        }
        for rule in rules where rule.isEnabled {
            if case .success(let resolved) = rule.resolve() {
                if resolved.ranges.contains(where: { $0.contains(normalized) }) {
                    return rule
                }
            }
        }
        return nil
    }

    // MARK: - Private Helpers

    private static func stripFormatting(_ input: String) -> String {
        let allowedSeparators: Set<Character> = [" ", "-", ".", "(", ")", "\u{00A0}"]
        return String(input.trimmingCharacters(in: .whitespacesAndNewlines).filter { !allowedSeparators.contains($0) })
    }

    private static func resolveAutoLengths(
        e164Prefix: String,
        domesticPrefix: String?,
        countryCode: String,
        wildcardCount: Int,
        hadLeadingZero: Bool
    ) -> (lengths: [Int], isExact: Bool) {
        // Trường hợp Việt Nam (+84)
        if countryCode == "84", let dom = domesticPrefix {
            // Máy bàn Việt Nam: đầu 02x luôn dài 11 chữ số (E.164: 84 + 10 chữ số = 12 chữ số)
            if dom.hasPrefix("02") {
                if wildcardCount == 0 && dom.count == 11 {
                    return ([12], true)
                }
                // Nếu người dùng nhập 028710** hoặc 028710 -> chặn toàn bộ máy bàn 11 chữ số bắt đầu bằng 028710
                if dom.count <= 11 {
                    return ([12], false)
                }
                return ([e164Prefix.count + wildcardCount], wildcardCount == 0)
            }

            // Di động Việt Nam: đầu 03, 05, 07, 08, 09 dài 10 chữ số (E.164: 84 + 9 chữ số = 11 chữ số)
            let mobilePrefixes = ["03", "05", "07", "08", "09"]
            if mobilePrefixes.contains(where: { dom.hasPrefix($0) }) {
                if wildcardCount == 0 && dom.count == 10 {
                    return ([11], true)
                }
                if dom.count <= 10 {
                    return ([11], false)
                }
                return ([e164Prefix.count + wildcardCount], wildcardCount == 0)
            }

            // Tổng đài 1800 / 1900 (thường 8 hoặc 10 chữ số)
            if dom.hasPrefix("1800") || dom.hasPrefix("1900") {
                if wildcardCount == 0 && (dom.count == 8 || dom.count == 10) {
                    return ([e164Prefix.count], true)
                }
                let target8 = countryCode.count + 8
                let target10 = countryCode.count + 10
                var targets: [Int] = []
                if e164Prefix.count <= target8 { targets.append(target8) }
                if e164Prefix.count <= target10 { targets.append(target10) }
                return (targets.isEmpty ? [e164Prefix.count] : targets, false)
            }
        }

        // Các trường hợp khác / số quốc tế
        if wildcardCount == 0 {
            // Nếu đủ dài (>= 9 chữ số E.164) coi như số cụ thể, ngược lại mở rộng thành độ dài 11 (chuẩn 10 số nội địa)
            if e164Prefix.count >= 9 {
                return ([e164Prefix.count], true)
            }
            let fallbackLen = hadLeadingZero ? (countryCode.count + 9) : max(e164Prefix.count + 4, 11)
            return ([min(fallbackLen, 15)], false)
        } else {
            return ([e164Prefix.count + wildcardCount], false)
        }
    }

    private static func buildDescription(
        isExact: Bool,
        domesticPrefix: String?,
        countryCode: String,
        targetE164Lengths: [Int],
        total: Int64
    ) -> String {
        if isExact {
            return "Chặn đúng 1 số điện thoại cụ thể"
        }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "vi_VN")
        let totalStr = formatter.string(from: NSNumber(value: total)) ?? "\(total)"

        if countryCode == "84" {
            let domesticLengths = targetE164Lengths.map { $0 - countryCode.count + 1 }
            if domesticLengths == [11] && (domesticPrefix?.hasPrefix("02") == true) {
                return "Đầu số máy bàn 11 chữ số • \(totalStr) số"
            } else if domesticLengths == [10] {
                return "Đầu số 10 chữ số • \(totalStr) số"
            } else if domesticLengths == [11] {
                return "Đầu số 11 chữ số • \(totalStr) số"
            } else if domesticLengths == [10, 11] {
                return "Đầu số 10 & 11 chữ số • \(totalStr) số"
            }
        }
        return "Chặn theo đầu số • \(totalStr) số"
    }
}
