import CoreData
import SentrySwift
import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {

        // the Sentry default is to enable swizzling. we'll use that as our default as well. we check for the launch arg to disable swizzling; if it's provided, then we'll disable swizzling. if it's absent, then swizzling will be enabled.
        let enableSwizzling = !ProcessInfo.processInfo.arguments.contains("--disable-swizzling")

        SentrySDK.start { options in
            options.dsn = "https://9b0dbdfd24daad3f475baa5f5adf1302@sandbox-mirror.tools.sentry.gg/4508968167538688"

            // Local runs set SENTRY_ENVIRONMENT so issues are easy to filter in Sentry.
            if let sentryEnvironment = ProcessInfo.processInfo.environment["SENTRY_ENVIRONMENT"],
                !sentryEnvironment.isEmpty
            {
                options.environment = sentryEnvironment
            }

            // set the SDK debug mode according to defaults and overrides.
            #if DEBUG
                // in debug builds, we default to enabling debug mode. the launch arg --no-debug-mode-in-debug-build is a way to override that and turn it off, like if you don't want to see the logs in the xcode console.
                options.debug = !ProcessInfo.processInfo.arguments.contains("--no-debug-mode-in-debug-build")
            #else
                // in release builds, we default to disabling debug mode. the launch arg --debug-mode-in-release-build is a way to override that and turn it on.
                options.debug = ProcessInfo.processInfo.arguments.contains("--debug-mode-in-release-build")
            #endif

            options.tracesSampleRate = 1.0
            options.configureProfiling = {
                $0.sessionSampleRate = 1
                $0.lifecycle = .trace
            }
            options.attachScreenshot = true
            options.attachViewHierarchy = true
            options.enableSwizzling = enableSwizzling
            // These swizzle features default on, except FileManager tracing.
            options.enableNetworkTracking = true
            options.enableNetworkBreadcrumbs = true
            // Checkout captures its own PurchaseError. The automatic HTTP Client Error
            // issue duplicated it with no app frames.
            options.enableCaptureFailedRequests = false
            options.enableUIViewControllerTracing = true
            options.enableUserInteractionTracing = true
            options.enableFileIOTracing = true
            options.enableFileManagerSwizzling = true
            options.enableCoreDataTracing = true
            options.enableAutoPerformanceTracing = true
            options.enableTimeToFullDisplayTracing = true
            // App Start is sent on its own transaction, and the first ui.load
            // (EmpowerPlantViewController) reuses its trace ID, so GET /products
            // and its Flask spans share the trace. Attached app start was lost
            // whenever another screen's ui.load finished before the plant list's.
            // Cocoa 9.26 moved this off options.experimental.
            options.enableStandaloneAppStartTracing = true

            // Sentry's app-hang watcher is off. MetricKit is the hang reporter
            // (MXHangDiagnostic, MXCPUExceptionDiagnostic, MXDiskWriteExceptionDiagnostic).
            options.enableAppHangTracking = false
            options.enableMetricKit = true
            options.experimental.metrickit.enabledMetricReports = .all
            // Crash is left out so MetricKit doesn't duplicate Sentry's own crash issues.
            options.experimental.metrickit.enabledDiagnosticReports = [.hang, .cpuException, .diskWriteException, .appLaunch]
            options.experimental.metrickit.hangReportingMode = .flamegraphAttachment

            // Enable Distributed Tracing
            options.tracePropagationTargets = [
                "https://flask.empower-plant.com",
                "localhost",
            ]
            options.enablePropagateTraceparent = true

            // Connect WKWebView traces: the SDK writes the current trace as `sentry-trace` /
            // `baggage` <meta> tags, and the Empower web store's pageload continues it.
            // Applies to every WKWebView, so only list hosts we trust. Requires swizzling.
            options.webViewTracing = SentryWebViewTracingOptions(allowedHosts: [WebStoreViewController.host])

            // Enable Mobile Session Replay
            options.sessionReplay.onErrorSampleRate = 1.0
            options.sessionReplay.sessionSampleRate = 1.0
            options.sessionReplay.networkDetailAllowUrls = [
                "https://flask.empower-plant.com",
                "https://storage.googleapis.com",
                "localhost",
            ]
            options.sessionReplay.networkCaptureBodies = true

            // Installs the user-feedback integration. Checkout failure reveals a
            // button that presents the form with SentrySDK.feedback.show(), with
            // the message prefilled.
            options.configureUserFeedback = { config in
                config.onSubmitSuccess = { _ in
                    SentrySDK.logger.info(
                        "User feedback submitted",
                        attributes: [
                            "screen": "checkout"
                        ])
                }
                config.onSubmitError = { error in
                    SentrySDK.logger.error(
                        "User feedback submit failed",
                        attributes: [
                            "screen": "checkout",
                            "errorType": String(describing: type(of: error)),
                            "error": error.localizedDescription,
                        ])
                }
            }

            // Enable Logs
            options.enableLogs = true

            // Strip user IP address from ecommerce/payment errors to avoid exposing PII.
            // Also apply custom fingerprinting per SE identifier and version to isolate issues
            // per engineer/deployment, mirroring the Android demo app's grouping behavior.
            let se = ProcessInfo.processInfo.environment["USER"] ?? "tda-or-not-set"
            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown"
            options.beforeSend = { event in
                if event.exceptions?.first?.type == "EmpowerPlant.EcommerceError" {
                    if event.user == nil { event.user = User() }
                    event.user?.ipAddress = nil
                }
                if se == "tda" {
                    event.fingerprint = ["{{ default }}", se, version]
                } else if !se.isEmpty {
                    event.fingerprint = ["{{ default }}", se]
                }
                return event
            }
        }

        // Must run before this method returns, or App Start ends at didFinishLaunching.
        // The plant list ends it from viewDidAppear, like Android's first frame.
        SentrySDK.extendAppStart()
        let initSpan = SentrySDK.getExtendedAppStartSpan()?.startChild(
            operation: "app.init", description: "Post-init setup")

        // Checkout always posts validate_inventory.
        SentrySDK.addFeatureFlag(name: "inventory-check", result: true)
        // Product detail includes Water and Repot.
        SentrySDK.addFeatureFlag(name: "plant-care", result: true)
        // Session Replay and screenshots unmask the cart, nav buttons, and total.
        SentrySDK.addFeatureFlag(name: "replay-unmask", result: true)

        EmpowerPlantTheme.applyNavBarAppearance()

        SentrySDK.configureScope { scope in
            scope.setTag(
                value: ["corporate", "enterprise", "self-serve"].randomElement() ?? "unknown", key: "customer.type")
            scope.setTag(value: ShopSession.se, key: "se")
            scope.setTag(value: "\(enableSwizzling)", key: "enableSwizzling")
            scope.setTag(value: ShopSession.customerType, key: "customerType")
            let user = User()
            user.email = ShopSession.email
            scope.setUser(user)
        }

        let logger = SentrySDK.logger
        logger.info(
            "Sentry SDK initialized",
            attributes: [
                "enableSwizzling": enableSwizzling,
                "customerType": ShopSession.customerType,
                "email": ShopSession.email,
            ])

        if ProcessInfo.processInfo.arguments.contains("--wipe-db") {
            logger.warn("Database wipe requested via launch argument")
            wipeDB()
        }

        initSpan?.finish()
        return true
    }

    // MARK: UISceneSession Lifecycle

    func application(
        _ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this method to select a configuration to create the new scene with.
        SentrySDK.logger.debug(
            "Scene session connecting",
            attributes: [
                "sessionRole": connectingSceneSession.role.rawValue
            ])
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
        SentrySDK.logger.debug(
            "Scene sessions discarded",
            attributes: [
                "sessionCount": sceneSessions.count
            ])
    }

    lazy var persistentContainer: NSPersistentContainer = {
        /*
         The persistent container for the application. This implementation
         creates and returns a container, having loaded the store for the
         application to it. This property is optional since there are legitimate
         error conditions that could cause the creation of the store to fail.
         */
        let container = NSPersistentContainer(name: "Model")
        container.loadPersistentStores(completionHandler: { (storeDescription, error) in
            let logger = SentrySDK.logger
            if let error = error as NSError? {
                // Replace this implementation with code to handle the error appropriately.
                // fatalError() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.

                /*
                 Typical reasons for an error here include:
                 * The parent directory does not exist, cannot be created, or disallows writing.
                 * The persistent store is not accessible, due to permissions or data protection when the device is locked.
                 * The device is out of space.
                 * The store could not be migrated to the current model version.
                 Check the error message to determine what the actual problem was.
                 */

                logger.fatal(
                    "Core Data persistent store failed to load",
                    attributes: [
                        "error": error.localizedDescription,
                        "errorCode": error.code,
                        "storeDescription": storeDescription.description,
                    ])
                fatalError("Unresolved error \(error), \(error.userInfo)")
            } else {
                logger.info(
                    "Core Data persistent store loaded successfully",
                    attributes: [
                        "storeDescription": storeDescription.description
                    ])
            }
        })
        return container
    }()
}
