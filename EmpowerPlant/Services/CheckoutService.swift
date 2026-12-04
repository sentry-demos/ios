import Foundation

protocol CheckoutServicing {
    func purchase(cart: [String: Any], completion: @escaping (Result<Void, CheckoutServiceError>) -> Void)
}

/// Places the order: `APIService` posts the cart to Flask's `/checkout`.
/// Completions are passed straight up, without switching threads, so an error captured by
/// the caller keeps every service frame in its stack trace.
final class CheckoutService: CheckoutServicing {
    private let apiService: APIServiceProtocol

    init(apiService: APIServiceProtocol) {
        self.apiService = apiService
    }

    func purchase(cart: [String: Any], completion: @escaping (Result<Void, CheckoutServiceError>) -> Void) {
        apiService.checkout(cart: cart) { result in
            completion(result.mapError(CheckoutServiceError.api))
        }
    }
}
