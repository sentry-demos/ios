import XCTest

@testable import EmpowerPlant

/// The error descriptions are what the catalog's error log and Sentry issue show.
final class ServiceErrorTests: XCTestCase {
    func testNetworkErrorDescriptions() {
        XCTAssertEqual(
            NetworkError.httpStatus(503).errorDescription,
            "Network request failed with HTTP status 503"
        )
        XCTAssertEqual(
            NetworkError.invalidResponse.errorDescription,
            "Network request returned an invalid response"
        )
        let transport = URLError(.notConnectedToInternet)
        XCTAssertEqual(
            NetworkError.transport(transport).errorDescription,
            "Network request failed: \(transport.localizedDescription)"
        )
    }

    func testAPIServiceErrorPassesNetworkDescriptionThrough() {
        XCTAssertEqual(
            APIServiceError.network(.httpStatus(404)).errorDescription,
            "Network request failed with HTTP status 404"
        )
        XCTAssertEqual(APIServiceError.requestEncoding.errorDescription, "Unable to encode the request body")
    }

    func testOnlyAnHTTPStatusFailureHasAStatusCode() {
        XCTAssertEqual(CheckoutServiceError.api(.network(.httpStatus(500))).httpStatusCode, 500)
        XCTAssertNil(CheckoutServiceError.api(.network(.invalidResponse)).httpStatusCode)
        XCTAssertNil(CheckoutServiceError.api(.requestEncoding).httpStatusCode)
        XCTAssertEqual(ProductsServiceError.api(.network(.httpStatus(404))).httpStatusCode, 404)
        let decoding = SerializationError.decoding(
            DecodingError.dataCorrupted(DecodingError.Context(codingPath: [], debugDescription: "Not JSON"))
        )
        XCTAssertNil(ProductsServiceError.decoding(decoding).httpStatusCode)
    }

    func testCheckoutServiceErrorPassesAPIDescriptionThrough() {
        XCTAssertEqual(
            CheckoutServiceError.api(.network(.httpStatus(500))).errorDescription,
            "Network request failed with HTTP status 500"
        )
    }

    /// Sentry builds the flagship title from the domain, debug description and code.
    func testCheckoutErrorBridgesToThe500NSError() {
        let error = CheckoutError.internalServerError as NSError
        XCTAssertEqual(error.domain, "CheckoutError")
        XCTAssertEqual(error.code, 500)
        XCTAssertEqual(error.userInfo[NSDebugDescriptionErrorKey] as? String, "500 - Internal Server Error")
        XCTAssertEqual(error.localizedDescription, "500 - Internal Server Error")
    }

    func testSerializationErrorDescription() {
        let underlying = DecodingError.dataCorrupted(
            DecodingError.Context(codingPath: [], debugDescription: "Not JSON")
        )
        XCTAssertEqual(
            SerializationError.decoding(underlying).errorDescription,
            "Unable to decode response: \(underlying.localizedDescription)"
        )
    }

    func testProductsServiceErrorPassesUnderlyingDescriptionThrough() {
        XCTAssertEqual(
            ProductsServiceError.api(.network(.httpStatus(500))).errorDescription,
            "Network request failed with HTTP status 500"
        )
        let decoding = SerializationError.decoding(
            DecodingError.dataCorrupted(DecodingError.Context(codingPath: [], debugDescription: "Not JSON"))
        )
        XCTAssertEqual(
            ProductsServiceError.decoding(decoding).errorDescription,
            decoding.errorDescription
        )
    }
}
