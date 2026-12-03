import Foundation

enum APIServiceError: Error, LocalizedError {
    case network(NetworkError)

    var errorDescription: String? {
        switch self {
        case .network(let error):
            return error.localizedDescription
        }
    }
}
