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
