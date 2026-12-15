import XCTest

@testable import EmpowerPlant

final class APIServiceTests: XCTestCase {
    func testFetchProductsRequestsProductsWithShopHeaders() throws {
        let session = MockNetworkSession()
        session.data = Data("[]".utf8)
        session.response = HTTPURLResponse(
            url: APIService.productsURL,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )
        let service = APIService(networkService: NetworkService(session: session))
        let expectation = expectation(description: "request completes")

        service.fetchProducts { result in
            XCTAssertEqual(try? result.get(), Data("[]".utf8))
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 1)
        let request = try XCTUnwrap(session.lastRequest)
        XCTAssertEqual(request.url?.absoluteString, "https://flask.empower-plant.com/products")
        XCTAssertEqual(request.httpMethod, "GET")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertEqual(request.value(forHTTPHeaderField: "se"), ShopSession.se)
        XCTAssertEqual(request.value(forHTTPHeaderField: "customerType"), ShopSession.customerType)
        XCTAssertEqual(request.value(forHTTPHeaderField: "email"), ShopSession.email)
    }

    func testFetchProductsWrapsNetworkError() {
        let session = MockNetworkSession()
        session.response = HTTPURLResponse(
            url: APIService.productsURL,
            statusCode: 503,
            httpVersion: nil,
            headerFields: nil
        )
        let service = APIService(networkService: NetworkService(session: session))
        let expectation = expectation(description: "request completes")

        service.fetchProducts { result in
            guard case .failure(.network(.httpStatus(let statusCode))) = result else {
                return XCTFail("Expected a wrapped HTTP status error")
            }
            XCTAssertEqual(statusCode, 503)
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 1)
    }

    func testCheckoutPostsTheCartWithShopHeaders() throws {
        let session = MockNetworkSession()
        session.response = HTTPURLResponse(
            url: APIService.checkoutURL,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )
        let service = APIService(networkService: NetworkService(session: session))
        let expectation = expectation(description: "request completes")

        service.checkout(cart: ["validate_inventory": "true"]) { result in
            guard case .success = result else {
                return XCTFail("Expected the checkout to succeed")
            }
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 1)
        let request = try XCTUnwrap(session.lastRequest)
        XCTAssertEqual(request.url?.absoluteString, "https://flask.empower-plant.com/checkout")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertEqual(request.value(forHTTPHeaderField: "se"), ShopSession.se)
        let body = try XCTUnwrap(request.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: String])
        XCTAssertEqual(json, ["validate_inventory": "true"])
    }

    func testCheckoutWrapsHTTP500() {
        let session = MockNetworkSession()
        session.response = HTTPURLResponse(
            url: APIService.checkoutURL,
            statusCode: 500,
            httpVersion: nil,
            headerFields: nil
        )
        let service = APIService(networkService: NetworkService(session: session))
        let expectation = expectation(description: "request completes")

        service.checkout(cart: [:]) { result in
            guard case .failure(.network(.httpStatus(let statusCode))) = result else {
                return XCTFail("Expected a wrapped HTTP status error")
            }
            XCTAssertEqual(statusCode, 500)
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 1)
    }

    func testCheckoutRejectsACartThatIsNotJSON() {
        let session = MockNetworkSession()
        let service = APIService(networkService: NetworkService(session: session))
        let expectation = expectation(description: "request completes")

        service.checkout(cart: ["placedAt": Date()]) { result in
            guard case .failure(.requestEncoding) = result else {
                return XCTFail("Expected a request encoding error")
            }
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 1)
        XCTAssertNil(session.lastRequest)
    }
}
