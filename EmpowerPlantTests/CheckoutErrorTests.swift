import XCTest

@testable import EmpowerPlant

/// Sentry builds the flagship issue title from the domain, debug description and code.
final class CheckoutErrorTests: XCTestCase {
    func testCheckoutErrorBridgesToThe500NSError() {
        let error = CheckoutError.internalServerError as NSError
        XCTAssertEqual(error.domain, "CheckoutError")
        XCTAssertEqual(error.code, 500)
        XCTAssertEqual(error.userInfo[NSDebugDescriptionErrorKey] as? String, "500 - Internal Server Error")
        XCTAssertEqual(error.localizedDescription, "500 - Internal Server Error")
    }
}
