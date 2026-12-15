import Foundation

/// Handled failures for the Other issues Error button.
/// One case per failure, captured as a Swift error. The new cases name app areas no other
/// demo flow uses, so they are never mistaken for the checkout, catalog or plant care stories.
enum DemoFailure: Int, CaseIterable, Error, LocalizedError {
    // The raw value is the NSError code Sentry groups on. Codes 1 and 2 belonged to retired
    // checkout and payment failures, so new cases take fresh codes and get their own issues.
    case catalogRequestFailed = 0
    case settingsSyncFailed = 3
    case notificationRegistrationFailed = 4

    var errorDescription: String? {
        switch self {
        case .catalogRequestFailed:
            return "Catalog request failed: the product service returned no prices"
        case .settingsSyncFailed:
            return "Settings sync failed: saved preferences could not be uploaded"
        case .notificationRegistrationFailed:
            return "Notification registration failed: the device token was rejected"
        }
    }

    static func random() -> DemoFailure {
        allCases.randomElement()!
    }
}
