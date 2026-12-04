import Darwin
import SentrySwift
import UIKit

/// The flagship checkout error. Flask's `/checkout` answers 500 when inventory validation fails.
/// Sentry titles the issue from the domain, debug description and code,
/// "CheckoutError: 500 - Internal Server Error (Code: 500)", like the React demos' 500.
enum CheckoutError: Error, CustomNSError {
    case internalServerError

    static let errorDomain = "CheckoutError"

    var errorCode: Int { 500 }

    var errorUserInfo: [String: Any] {
        let message = "500 - Internal Server Error"
        return [NSDebugDescriptionErrorKey: message, NSLocalizedDescriptionKey: message]
    }
}

class CartViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {

    let tableView: UITableView = {
        let table = UITableView()
        table.register(CartItemCell.self, forCellReuseIdentifier: CartItemCell.reuseIdentifier)
        table.translatesAutoresizingMaskIntoConstraints = false
        return table
    }()

    private let totalFooter: UIView = {
        let v = UIView()
        v.backgroundColor = EmpowerPlantTheme.cardBackground
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    private var cartUpdates: Task<Void, Never>?

    private let totalLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 20, weight: .bold)
        l.textColor = EmpowerPlantTheme.textHeader
        l.textAlignment = .right
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
    }

    required init?(coder: NSCoder) {
        super.init(nibName: nil, bundle: nil)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Cart"

        // Table view
        self.view.addSubview(tableView)
        tableView.delegate = self
        tableView.dataSource = self

        // Total footer
        totalFooter.addSubview(totalLabel)
        self.view.addSubview(totalFooter)

        // Add a top border to the footer
        let separator = UIView()
        separator.backgroundColor = .separator
        separator.translatesAutoresizingMaskIntoConstraints = false
        totalFooter.addSubview(separator)

        NSLayoutConstraint.activate([
            tableView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: totalFooter.topAnchor),

            totalFooter.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            totalFooter.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            totalFooter.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            totalFooter.heightAnchor.constraint(equalToConstant: 60),

            totalLabel.trailingAnchor.constraint(equalTo: totalFooter.trailingAnchor, constant: -20),
            totalLabel.centerYAnchor.constraint(equalTo: totalFooter.centerYAnchor),

            separator.topAnchor.constraint(equalTo: totalFooter.topAnchor),
            separator.leadingAnchor.constraint(equalTo: totalFooter.leadingAnchor),
            separator.trailingAnchor.constraint(equalTo: totalFooter.trailingAnchor),
            separator.heightAnchor.constraint(equalToConstant: 0.5),
        ])

        totalLabel.text = "Total: $\(ShoppingCart.instance.total)"
        totalLabel.sentryReplayUnmask()

        configureNavigationItems()
        observeCartUpdates()
        SentrySDK.logger.debug(
            "Cart opened",
            attributes: [
                "screen": "cart",
                "itemCount": ShoppingCart.instance.items.count,
                "cartTotal": ShoppingCart.instance.total,
            ])
        checkRelease(screen: "cart")
        SentrySDK.reportFullyDisplayed()
    }

    private func configureNavigationItems() {
        let checkoutButton = UIButton(type: .system)
        checkoutButton.setTitle("  Checkout  ", for: .normal)
        if #unavailable(iOS 26.0) {
            checkoutButton.setTitleColor(.black, for: .normal)
            checkoutButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .bold)
            checkoutButton.backgroundColor = EmpowerPlantTheme.buttonBackground
            checkoutButton.layer.cornerRadius = 4
        }
        checkoutButton.addTarget(self, action: #selector(openCheckout), for: .touchUpInside)
        checkoutButton.accessibilityIdentifier = "Checkout"
        checkoutButton.sentryReplayUnmask()

        self.navigationItem.rightBarButtonItem = UIBarButtonItem(customView: checkoutButton)
    }

    @objc private func openCheckout() {
        ShopClick.play()
        SentrySDK.logger.info(
            "Checkout opened",
            attributes: [
                "screen": "cart",
                "itemCount": ShoppingCart.instance.items.count,
                "cartTotal": ShoppingCart.instance.total,
            ])
        navigationController?.pushViewController(CheckoutViewController(cart: self), animated: true)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshCart()
    }

    deinit {
        cartUpdates?.cancel()
    }

    private func observeCartUpdates() {
        let updates = ShoppingCart.updates
        cartUpdates = Task { @MainActor [weak self] in
            for await _ in updates {
                self?.refreshCart()
            }
        }
    }

    private func refreshCart() {
        totalLabel.text = "Total: $\(ShoppingCart.instance.total)"
        tableView.reloadData()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        unmaskNavigationButtons()
        totalLabel.sentryReplayUnmask()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        unmaskNavigationButtons()
        totalLabel.sentryReplayUnmask()
    }

    /// Checkout and the system back control. The navigation title stays masked.
    private func unmaskNavigationButtons() {
        let screenTitle = navigationItem.title ?? title
        if let navigationBar = navigationController?.navigationBar {
            unmaskBarControls(in: navigationBar, screenTitle: screenTitle)
        }
        let barItems = (navigationItem.leftBarButtonItems ?? []) + (navigationItem.rightBarButtonItems ?? [])
        for barItem in barItems {
            barItem.customView?.sentryReplayUnmask()
        }
    }

    private func unmaskBarControls(in view: UIView, screenTitle: String?) {
        if view is UIControl, !containsScreenTitle(view, screenTitle: screenTitle) {
            view.sentryReplayUnmask()
        }
        for subview in view.subviews {
            unmaskBarControls(in: subview, screenTitle: screenTitle)
        }
    }

    /// True for the navigation title control and any ancestor that contains it.
    private func containsScreenTitle(_ view: UIView, screenTitle: String?) -> Bool {
        let className = NSStringFromClass(type(of: view))
        if className.contains("TitleControl") || className.contains("NavigationBarTitle") {
            return true
        }
        guard let screenTitle, !screenTitle.isEmpty else { return false }
        if let label = view as? UILabel, label.text == screenTitle {
            return true
        }
        return view.subviews.contains { containsScreenTitle($0, screenTitle: screenTitle) }
    }

    @objc
    func purchase(onFailure: (@MainActor () -> Void)? = nil) {
        let itemCount = ShoppingCart.instance.items.count
        let total = ShoppingCart.instance.total
        let checkoutSpan = SentrySDK.startTransaction(name: "checkout", operation: "checkout", bindToScope: true)
        checkoutSpan.setData(value: "checkout", key: "shop.action")
        checkoutSpan.setData(value: itemCount, key: "cart.item_count")
        checkoutSpan.setData(value: total, key: "cart.total")
        checkoutSpan.setData(value: "https://flask.empower-plant.com/checkout", key: "endpoint")
        checkoutSpan.setTag(value: "checkout", key: "shop.action")
        let logger = SentrySDK.logger
        let cartItems = ShoppingCart.instance.items
        let plantTitles = cartItems.compactMap(\.title).joined(separator: ", ")
        let plantIds = cartItems.compactMap(\.productId).joined(separator: ", ")
        let crumb = Breadcrumb(level: .info, category: "shop.checkout")
        crumb.message = "Purchase started"
        crumb.setData(value: "cart", key: "screen")
        crumb.setData(value: ShoppingCart.instance.items.count, key: "cart_size")
        crumb.setData(value: ShoppingCart.instance.total, key: "cart_total")
        if !plantTitles.isEmpty {
            crumb.setData(value: plantTitles, key: "plant_title")
        }
        if !plantIds.isEmpty {
            crumb.setData(value: plantIds, key: "plant_id")
        }
        if cartItems.count == 1, let price = Int(cartItems[0].price ?? "") {
            crumb.setData(value: price, key: "plant_price")
        }
        SentrySDK.addBreadcrumb(crumb)
        logger.info(
            "Purchase initiated",
            attributes: [
                "cartTotal": ShoppingCart.instance.total,
                "itemCount": ShoppingCart.instance.items.count,
            ])
        recordCheckoutMetrics()
        processCart(on: checkoutSpan)

        let url = URL(string: "https://flask.empower-plant.com/checkout")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        ShopSession.applyRequestHeaders(to: &request)

        let bodyData = try? JSONSerialization.data(
            withJSONObject: setJson(),
            options: []
        )
        if bodyData == nil {
            SentrySDK.logger.warn(
                "Checkout request body could not be encoded",
                attributes: [
                    "endpoint": "https://flask.empower-plant.com/checkout"
                ])
        }
        request.httpBody = bodyData

        let task = URLSession.shared.dataTask(with: request) { _, response, error in
            var outcome: SentrySpanStatus = .ok
            defer {
                checkoutSpan.finish(status: outcome)
            }

            let logger = SentrySDK.logger
            // Add file I/O operation during checkout for Sentry File I/O Tracking demonstration
            self.performCheckoutFileIO()

            // This handler is responsible for Flagship Error
            if let httpResponse = response as? HTTPURLResponse {
                if (httpResponse.statusCode) == 500 {
                    outcome = .internalError
                    let delivery = checkoutSpan.startChild(operation: "delivery.workflow", description: "Start delivery")
                    delivery.setData(value: 500, key: "http.status_code")
                    delivery.setData(value: ShoppingCart.instance.total, key: "cart.total")
                    delivery.setData(value: ShoppingCart.instance.items.count, key: "cart.item_count")
                    delivery.setData(value: "insufficient_inventory", key: "failure")
                    delivery.finish(status: .internalError)
                    logger.error(
                        "Purchase failed with server error",
                        attributes: [
                            "statusCode": 500,
                            "errorType": "insufficient_inventory",
                            "cartTotal": ShoppingCart.instance.total,
                            "itemCount": ShoppingCart.instance.items.count,
                            "endpoint": "https://flask.empower-plant.com/checkout",
                        ])
                    SentrySDK.capture(error: CheckoutError.internalServerError) { scope in
                        scope.setTag(value: "checkout", key: "shop.action")
                        scope.setContext(
                            value: [
                                "cart_total": ShoppingCart.instance.total,
                                "item_count": ShoppingCart.instance.items.count,
                                "status_code": 500,
                                "endpoint": "https://flask.empower-plant.com/checkout",
                                "failure": "insufficient_inventory",
                            ],
                            key: "checkout"
                        )
                    }
                    Task { @MainActor in
                        ErrorToastManager.shared.showErrorToastWithFeedback(
                            message: "Purchase failed: Insufficient inventory available (HTTP 500)"
                        )
                    }
                    if let onFailure {
                        Task { @MainActor in
                            onFailure()
                        }
                    }
                } else if (httpResponse.statusCode) == 200 {
                    logger.info(
                        "Purchase completed successfully",
                        attributes: [
                            "statusCode": 200,
                            "cartTotal": ShoppingCart.instance.total,
                        ])
                } else {
                    outcome = .internalError
                    logger.warn(
                        "Purchase completed with unexpected status",
                        attributes: [
                            "statusCode": httpResponse.statusCode
                        ])
                }
            } else {
                SentrySDK.logger.error(
                    "Checkout request got no HTTP response",
                    attributes: [
                        "endpoint": "https://flask.empower-plant.com/checkout",
                        "error": error?.localizedDescription ?? "no response",
                    ])
            }
        }

        task.resume()
    }

    /// Slow cart work on the checkout trace. Stays under the 2s hang threshold.
    private func processCart(on checkoutSpan: Span) {
        let span = checkoutSpan.startChild(operation: "cart.process", description: "Process cart")
        let itemCount = ShoppingCart.instance.items.count
        let total = ShoppingCart.instance.total
        span.setData(value: itemCount, key: "cart.item_count")
        span.setData(value: total, key: "cart.total")
        span.setData(value: 500, key: "duration_ms")
        Thread.sleep(forTimeInterval: 0.5)
        SentrySDK.logger.info(
            "Cart processed for checkout",
            attributes: [
                "itemCount": itemCount,
                "cartTotal": total,
                "durationMs": 500,
            ])
        span.finish()
    }

    /// Application metrics. CPU, heap, frames, and energy stay on the profiler payload.
    private func recordCheckoutMetrics() {
        let itemCount = ShoppingCart.instance.items.count
        SentrySDK.metrics.count(
            "checkout.attempted",
            value: 1,
            options: SentryMetricOptions(attributes: ["item_count": itemCount])
        )
        SentrySDK.metrics.gauge(
            "checkout.cart_size",
            value: Double(itemCount)
        )
        if let footprint = Self.memoryFootprintBytes() {
            SentrySDK.metrics.gauge(
                "memory.usage",
                value: footprint,
                options: SentryMetricOptions(unit: .byte)
            )
        }
    }

    /// phys_footprint from task_info(TASK_VM_INFO), the same reading the profiler stores as heap.
    private static func memoryFootprintBytes() -> Double? {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.stride / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &info) { pointer -> kern_return_t in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { rebound in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), rebound, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        return Double(info.phys_footprint)
    }

    // Perform file I/O operations during checkout for Sentry File I/O Tracking demonstration
    private func performCheckoutFileIO() {
        // Create temporary file to demonstrate file I/O tracking
        let tempDir = FileManager.default.temporaryDirectory
        let checkoutLogFile = tempDir.appendingPathComponent("checkout_log_\(UUID().uuidString).txt")

        let checkoutData = """
            Checkout initiated at: \(Date())
            Cart total: \(ShoppingCart.instance.total)
            Items count: \(ShoppingCart.instance.items.count)
            User interaction: Purchase button tapped
            """.data(using: .utf8)!

        do {
            try checkoutData.write(to: checkoutLogFile)

            // Simulate reading the file back (common in checkout processes)
            let readData = try Data(contentsOf: checkoutLogFile)
            SentrySDK.logger.debug(
                "Checkout log file written and read",
                attributes: [
                    "bytes": readData.count
                ])

            // Clean up the temporary file
            try FileManager.default.removeItem(at: checkoutLogFile)
        } catch {
            SentrySDK.logger.error(
                "Checkout log file I/O failed",
                attributes: [
                    "error": error.localizedDescription
                ])
        }
    }

    func setJson() -> [String: Any] {
        [
            "form": ["email": "will@example.com"],
            "cart": [
                "total": ShoppingCart.instance.total,
                "quantities": [
                    "3": ShoppingCart.instance.quantities.plantMood,
                    "4": ShoppingCart.instance.quantities.botanaVoice,
                    "5": ShoppingCart.instance.quantities.plantStroller,
                    "6": ShoppingCart.instance.quantities.plantNodes,
                ],
                "items": [
                    ["id": "4", "title": "Plant Nodes"]
                ],
            ],
            "validate_inventory": "true",
        ]
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        cartLines().count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell =
            tableView.dequeueReusableCell(withIdentifier: CartItemCell.reuseIdentifier, for: indexPath) as! CartItemCell

        let item = cartLines()[indexPath.row]
        cell.configure(name: item.0, quantity: item.1)

        return cell
    }

    /// Plants the shopper added. Zero-quantity catalog rows stay off this list.
    private func cartLines() -> [(String, Int)] {
        [
            ("Plant Mood", ShoppingCart.instance.quantities.plantMood),
            ("Botana Voice", ShoppingCart.instance.quantities.botanaVoice),
            ("Plant Stroller", ShoppingCart.instance.quantities.plantStroller),
            ("Plant Nodes", ShoppingCart.instance.quantities.plantNodes),
        ].filter { $0.1 > 0 }
    }
}
