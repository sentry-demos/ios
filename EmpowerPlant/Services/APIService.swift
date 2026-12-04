import Foundation

protocol APIServiceProtocol {
    func fetchProducts(completion: @escaping (Result<Data, APIServiceError>) -> Void)
    func checkout(cart: [String: Any], completion: @escaping (Result<Void, APIServiceError>) -> Void)
}

/// Builds the Flask requests and hands them to `NetworkService`.
final class APIService: APIServiceProtocol {
    static let productsURL = URL(string: "https://flask.empower-plant.com/products")!
    static let checkoutURL = URL(string: "https://flask.empower-plant.com/checkout")!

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

    func checkout(cart: [String: Any], completion: @escaping (Result<Void, APIServiceError>) -> Void) {
        guard JSONSerialization.isValidJSONObject(cart),
            let body = try? JSONSerialization.data(withJSONObject: cart)
        else {
            completion(.failure(.requestEncoding))
            return
        }

        var request = URLRequest(url: Self.checkoutURL)
        request.httpMethod = "POST"
        request.httpBody = body
        ShopSession.applyRequestHeaders(to: &request)

        networkService.perform(request: request) { result in
            completion(result.map { _ in () }.mapError(APIServiceError.network))
        }
    }
}
