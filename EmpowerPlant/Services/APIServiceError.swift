import Foundation

enum APIServiceError: Error, LocalizedError {
    case requestEncoding
    case network(NetworkError)

    var errorDescription: String? {
        switch self {
        case .requestEncoding:
            return "Unable to encode the request body"
        case .network(let error):
            return error.localizedDescription
        }
    }

    /// The status code when Flask answered with a non-2xx response, otherwise nil.
    var httpStatusCode: Int? {
        if case .network(.httpStatus(let statusCode)) = self {
            return statusCode
        }
        return nil
    }
}
