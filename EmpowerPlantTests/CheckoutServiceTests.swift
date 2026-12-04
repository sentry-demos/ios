import XCTest

@testable import EmpowerPlant

final class CheckoutServiceTests: XCTestCase {
    func testPurchaseSendsTheCartToTheAPI() {
        let apiService = MockAPIService()
        let service = CheckoutService(apiService: apiService)
        let expectation = expectation(description: "purchase completes")

        service.purchase(cart: ["validate_inventory": "true"]) { result in
            guard case .success = result else {
                return XCTFail("Expected the purchase to succeed")
            }
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 1)
        XCTAssertEqual(apiService.checkoutCarts.count, 1)
        XCTAssertEqual(apiService.checkoutCarts.first?["validate_inventory"] as? String, "true")
    }

    func testPurchaseWrapsTheFlaskInventoryFailure() {
        let apiService = MockAPIService()
        apiService.checkoutResult = .failure(.network(.httpStatus(500)))
        let service = CheckoutService(apiService: apiService)
        let expectation = expectation(description: "purchase completes")

        service.purchase(cart: [:]) { result in
            guard case .failure(.api(.network(.httpStatus(let statusCode)))) = result else {
                return XCTFail("Expected the HTTP 500 to be wrapped by CheckoutService")
            }
            XCTAssertEqual(statusCode, 500)
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 1)
    }
}
