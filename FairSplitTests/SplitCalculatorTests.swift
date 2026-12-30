import XCTest
@testable import FairSplit

final class SplitCalculatorTests: XCTestCase {
    let a = UUID()
    let b = UUID()
    let c = UUID()
    let d = UUID()

    func testEqualSplitRemainderInvariant() {
        let split = SplitCalculator.equalSplit(totalCents: 1000, memberIds: [a, b, c])
        XCTAssertEqual(split.values.reduce(0, +), 1000)
        XCTAssertEqual(split[a], 334)
        XCTAssertEqual(split[b], 333)
        XCTAssertEqual(split[c], 333)
    }

    func testSharesSplitExactSum() {
        let split = SplitCalculator.sharesSplit(totalCents: 10000, shares: [a: 2, b: 1, c: 1])
        XCTAssertEqual(split.values.reduce(0, +), 10000)
        XCTAssertEqual(split[a], 5000)
        XCTAssertEqual(split[b], 2500)
        XCTAssertEqual(split[c], 2500)
    }

    func testItemizedReceiptMatchesScreen6Math() {
        let items = ReceiptOCRService.sampleREWEItems(kunj: a, lukas: b, anna: c, jonas: d)
        let split = SplitCalculator.itemizedSplit(items: items)
        XCTAssertEqual(split[a], 690) // €6.90
        XCTAssertEqual(split[b], 340) // €3.40
        XCTAssertEqual(split[c], 385) // €3.85
        XCTAssertEqual(split[d], 510) // €5.10
        XCTAssertEqual(split.values.reduce(0, +), 1925) // €19.25
    }

    func testSimplifyDebtsReducesTransfers() {
        let net: [UUID: Int64] = [a: 12840, b: -8240, c: -4600]
        let transfers = DebtSimplifier.simplify(netBalances: net)
        XCTAssertEqual(transfers.count, 2)
        XCTAssertEqual(transfers.reduce(0) { $0 + $1.amountCents }, 12840)
    }

    func testGiroCodePayloadStartsWithEPCHeader() {
        let payload = GiroCodeGenerator.payload(
            recipientName: "Jonas Becker",
            iban: "DE89 3704 0044 0532 0130 00",
            bic: "COBADEFFXXX",
            amountCents: 4200,
            reference: "FairSplit WG Berlin"
        )
        XCTAssertTrue(payload.hasPrefix("BCD\n002\n1\nSCT\n"))
        XCTAssertTrue(payload.contains("DE89370400440532013000"))
        XCTAssertTrue(payload.contains("EUR42.00"))
    }
}
