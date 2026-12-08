import XCTest

final class BlockRuleTests: XCTestCase {

    func testVietnamLandlinePrefix028710Wildcard() throws {
        let result = BlockRuleParser.parse(rawInput: "028710**", countryCode: "84", lengthMode: .auto)
        let resolved = try result.get()

        XCTAssertEqual(resolved.kind, .prefix)
        XCTAssertEqual(resolved.e164Prefix, "8428710")
        XCTAssertEqual(resolved.ranges.count, 1)
        XCTAssertEqual(resolved.ranges[0].start, 842871000000)
        XCTAssertEqual(resolved.ranges[0].end, 842871099999)
        XCTAssertEqual(resolved.totalNumbers, 100_000)
    }

    func testMatchingPhoneNumbersFor028710Prefix() {
        let rule = BlockRule(rawInput: "028710**", note: "Spam HCMC")

        XCTAssertNotNil(BlockRuleParser.matchingRule(forPhoneNumber: "02871099888", in: [rule]))
        XCTAssertNotNil(BlockRuleParser.matchingRule(forPhoneNumber: "+84 28 7100 0001", in: [rule]))
        XCTAssertNotNil(BlockRuleParser.matchingRule(forPhoneNumber: "028-7106-8123", in: [rule]))
        XCTAssertNil(BlockRuleParser.matchingRule(forPhoneNumber: "02871100001", in: [rule]))
        XCTAssertNil(BlockRuleParser.matchingRule(forPhoneNumber: "0901234567", in: [rule]))
    }

    func testVietnamMobilePrefixAndExactNumber() throws {
        let prefixResolved = try BlockRuleParser.parse(rawInput: "098765**", countryCode: "84", lengthMode: .auto).get()
        XCTAssertEqual(prefixResolved.kind, .prefix)
        XCTAssertEqual(prefixResolved.ranges, [PhoneNumberRange(start: 84987650000, end: 84987659999)])
        XCTAssertEqual(prefixResolved.totalNumbers, 10_000)

        let exactResolved = try BlockRuleParser.parse(rawInput: "0901234567", countryCode: "84", lengthMode: .auto).get()
        XCTAssertEqual(exactResolved.kind, .exactNumber)
        XCTAssertEqual(exactResolved.ranges, [PhoneNumberRange(start: 84901234567, end: 84901234567)])
        XCTAssertEqual(exactResolved.totalNumbers, 1)
    }

    func testMergingOverlappingAndAdjacentRanges() {
        let r1 = PhoneNumberRange(start: 842871000000, end: 842871099999)
        let r2 = PhoneNumberRange(start: 842871099888, end: 842871099888) // nằm trong r1
        let r3 = PhoneNumberRange(start: 842871100000, end: 842871199999) // nối tiếp r1

        let merged = PhoneNumberRange.merged([r3, r2, r1])
        XCTAssertEqual(merged.count, 1)
        XCTAssertEqual(merged[0], PhoneNumberRange(start: 842871000000, end: 842871199999))
    }

    func testRejectsTooShortPrefixAndMidWildcard() {
        let tooShort = BlockRuleParser.parse(rawInput: "028*", countryCode: "84", lengthMode: .auto)
        if case .failure = tooShort {
            // Đạt yêu cầu: không cho phép đầu số quá rộng gây quá tải CallKit
        } else {
            XCTFail("Expected failure for overly broad prefix 028*")
        }

        let midWildcard = BlockRuleParser.parse(rawInput: "028*1099", countryCode: "84", lengthMode: .auto)
        XCTAssertEqual(midWildcard, .failure(.wildcardNotAtEnd))
    }

    func testBoth10And11DigitMode() throws {
        let resolved = try BlockRuleParser.parse(rawInput: "028710**", countryCode: "84", lengthMode: .domestic10And11).get()
        XCTAssertEqual(resolved.ranges.count, 2)
        XCTAssertEqual(resolved.totalNumbers, 110_000)
    }
}
