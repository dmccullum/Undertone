import AppKit
import XCTest
@testable import Undertone

final class DockMenuTests: XCTestCase {
    @MainActor func testDockMenuHasNoItemsUntilTheModelArrives() {
        XCTAssertNil(UndertoneAppDelegate.dockMenu(for: nil, target: UndertoneAppDelegate()))
    }

    @MainActor func testDockMenuListsNewGradientAndCopyImage() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let model = StudioModel(directory: directory)
        let menu = try XCTUnwrap(UndertoneAppDelegate.dockMenu(for: model, target: UndertoneAppDelegate()))
        XCTAssertEqual(menu.items.map(\.title), ["New Gradient", "Copy Image"])
        XCTAssertEqual(menu.items.map(\.isEnabled), [true, true])
    }

    @MainActor func testCopyImageIsEnabledOnlyWithAGradientAndNoRenderUnderway() {
        XCTAssertTrue(UndertoneAppDelegate.canCopyImage(hasGradient: true, isRendering: false))
        XCTAssertFalse(UndertoneAppDelegate.canCopyImage(hasGradient: false, isRendering: false))
        XCTAssertFalse(UndertoneAppDelegate.canCopyImage(hasGradient: true, isRendering: true))
    }
}
