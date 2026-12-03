import Foundation

protocol APIServiceProtocol {
    func fetchProducts(completion: @escaping (Result<Data, APIServiceError>) -> Void)
}

/// Builds the Flask requests and hands them to `NetworkService`.
final class APIService: APIServiceProtocol {
    static let productsURL = URL(string: "https://flask.empower-plant.com/products")!

    private let networkService: NetworkService

    init(networkService: NetworkService) {
        self.networkService = networkService
    }

    func fetchProducts(completion: @escaping (Result<Data, APIServiceError>) -> Void) {
        var request = URLRequest(url: Self.productsURL)
        request.httpMethod = "GET"
        ShopSession.applyRequestHeaders(to: &request)

        networkService.perform(request: request) { result in
            completion(result.mapError(APIServiceError.network))
        }
    }
}
