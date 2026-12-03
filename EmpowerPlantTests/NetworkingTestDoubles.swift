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

    func fetchProducts(completion: @escaping (Result<Data, APIServiceError>) -> Void) {
        completion(productsResult)
    }
}
