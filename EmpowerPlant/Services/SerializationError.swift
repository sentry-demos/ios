import Foundation

enum SerializationError: Error, LocalizedError {
    case decoding(Error)

    var errorDescription: String? {
        switch self {
        case .decoding(let error):
            return "Unable to decode response: \(error.localizedDescription)"
        }
    }
}
