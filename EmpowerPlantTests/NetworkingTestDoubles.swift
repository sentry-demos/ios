import Foundation

@testable import EmpowerPlant

final class MockNetworkDataTask: NetworkDataTask {
    var onResume: (() -> Void)?

    func resume() {
        onResume?()
    }
}

final class MockNetworkSession: NetworkSession {
    var data: Data?
    var response: URLResponse?
    var error: Error?
    private(set) var lastRequest: URLRequest?

    func dataTask(
        with request: URLRequest,
        completionHandler: @escaping (Data?, URLResponse?, Error?) -> Void
    ) -> NetworkDataTask {
        lastRequest = request
        let task = MockNetworkDataTask()
        task.onResume = { completionHandler(self.data, self.response, self.error) }
        return task
    }
}

final class MockAPIService: APIServiceProtocol {
    var productsResult: Result<Data, APIServiceError> = .success(Data())
    var checkoutResult: Result<Void, APIServiceError> = .success(())
    private(set) var checkoutCarts: [[String: Any]] = []

    func fetchProducts(completion: @escaping (Result<Data, APIServiceError>) -> Void) {
        completion(productsResult)
    }

    func checkout(cart: [String: Any], completion: @escaping (Result<Void, APIServiceError>) -> Void) {
        checkoutCarts.append(cart)
        completion(checkoutResult)
    }
}

final class MockCheckoutService: CheckoutServicing {
    var result: Result<Void, CheckoutServiceError> = .success(())
    private(set) var purchasedCarts: [[String: Any]] = []

    /// Calls back on a background queue, like the real URLSession callback.
    func purchase(cart: [String: Any], completion: @escaping (Result<Void, CheckoutServiceError>) -> Void) {
        purchasedCarts.append(cart)
        let result = result
        DispatchQueue.global().async {
            completion(result)
        }
    }
}
