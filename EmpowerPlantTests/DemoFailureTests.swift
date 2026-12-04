import XCTest

@testable import EmpowerPlant

/// The Other issues errors must never read like the flagship checkout error.
final class DemoFailureTests: XCTestCase {
    func testDescriptionsDoNotMentionCheckoutOrPayment() {
        for failure in DemoFailure.allCases {
            let description = failure.localizedDescription.lowercased()
            XCTAssertFalse(description.contains("checkout"), "\(failure) mentions checkout")
            XCTAssertFalse(description.contains("payment"), "\(failure) mentions payment")
        }
    }

    func testCodesSkipTheRetiredCheckoutAndPaymentCodes() {
        let codes = Set(DemoFailure.allCases.map { ($0 as NSError).code })
        XCTAssertTrue(codes.isDisjoint(with: [1, 2]), "Codes 1 and 2 group into the retired checkout and payment issues")
        XCTAssertEqual((DemoFailure.catalogRequestFailed as NSError).code, 0, "Code 0 keeps the existing catalog issue")
    }
}
