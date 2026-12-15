import XCTest

@testable import EmpowerPlant

final class ListAppViewControllerTests: XCTestCase {

    func testPermissionsReadsOffTheMainThread() {
        let controller = ListAppViewController()
        let finished = expectation(description: "permissions read finished")
        var ranOnMainThread = true
        controller.permissions {
            ranOnMainThread = Thread.isMainThread
            finished.fulfill()
        }
        wait(for: [finished], timeout: 10)
        XCTAssertFalse(ranOnMainThread)
    }
}
