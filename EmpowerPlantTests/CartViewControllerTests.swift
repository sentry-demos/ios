import SentrySwift
import XCTest

@testable import EmpowerPlant

final class CartViewControllerTests: XCTestCase {
    override func setUp() {
        super.setUp()
        // The 500 path captures the flagship error. A closed SDK keeps test runs out of Sentry.
        SentrySDK.close()
    }

    func testPurchaseSendsTheCartThroughTheCheckoutService() {
        let checkoutService = MockCheckoutService()
        let controller = CartViewController()
        controller.checkoutService = checkoutService

        controller.purchase()

        XCTAssertEqual(checkoutService.purchasedCarts.count, 1)
        XCTAssertEqual(checkoutService.purchasedCarts.first?["validate_inventory"] as? String, "true")
    }

    /// The TDA checkout test taps the feedback button that `onFailure` reveals.
    func testInventoryFailureCallsOnFailure() {
        let checkoutService = MockCheckoutService()
        checkoutService.result = .failure(.api(.network(.httpStatus(500))))
        let controller = CartViewController()
        controller.checkoutService = checkoutService
        let onFailure = expectation(description: "onFailure runs")

        controller.purchase { onFailure.fulfill() }

        wait(for: [onFailure], timeout: 2)
    }

    func testOtherFailuresDoNotCallOnFailure() {
        let checkoutService = MockCheckoutService()
        checkoutService.result = .failure(.api(.network(.httpStatus(404))))
        let controller = CartViewController()
        controller.checkoutService = checkoutService
        let onFailure = expectation(description: "onFailure does not run")
        onFailure.isInverted = true

        controller.purchase { onFailure.fulfill() }

        wait(for: [onFailure], timeout: 0.5)
    }
}
