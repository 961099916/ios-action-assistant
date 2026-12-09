import XCTest
@testable import ActionAssistant

@MainActor
final class ShortcutsBridgeTests: XCTestCase {
    func testMakeRunURLEncodesNameAndInput() throws {
        let url = try ShortcutsBridge.makeRunURL(name: "恢复夜", input: "睡少了", xSuccess: nil)
        XCTAssertEqual(url.scheme, "shortcuts")
        XCTAssertEqual(url.host, "run-shortcut")
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        XCTAssertEqual(items.first(where: { $0.name == "name" })?.value, "恢复夜")
        XCTAssertEqual(items.first(where: { $0.name == "input" })?.value, "睡少了")
    }

    func testMakeRunURLWithXCallback() throws {
        let url = try ShortcutsBridge.makeRunURL(
            name: "恢复夜",
            input: nil,
            xSuccess: DeepLink.callbackAfterShortcut
        )
        XCTAssertEqual(url.host, "x-callback-url")
        XCTAssertEqual(url.path, "/run-shortcut")
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        XCTAssertEqual(items.first(where: { $0.name == "x-success" })?.value, DeepLink.callbackAfterShortcut)
    }

    func testEmptyNameThrows() {
        XCTAssertThrowsError(try ShortcutsBridge.makeRunURL(name: "  ", xSuccess: nil)) { error in
            XCTAssertEqual(error as? ShortcutsBridge.LaunchError, .emptyName)
        }
    }

    func testResolvedShortcutNamePrefersActionThenDefault() {
        let actions = [
            ActionSpec(kind: "confirmInApp", confirmTitle: "OK"),
            ActionSpec(kind: "runShortcut", shortcutName: "动作名"),
        ]
        XCTAssertEqual(
            ShortcutsBridge.resolvedShortcutName(actions: actions, defaultName: "默认名"),
            "动作名"
        )
        XCTAssertEqual(
            ShortcutsBridge.resolvedShortcutName(actions: [], defaultName: "默认名"),
            "默认名"
        )
        XCTAssertNil(
            ShortcutsBridge.resolvedShortcutName(actions: [], defaultName: "  ")
        )
    }
}
