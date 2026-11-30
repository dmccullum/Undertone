import AppKit
import XCTest
@testable import Undertone
@testable import UndertoneKit

final class IntentTests: XCTestCase {
    func testColorsAcceptHashCommasAndLineBreaks() throws {
        XCTAssertEqual(try GradientIntentCore.colors(from: ["#e78670, 6445a8", "F2C66D\n012169"]), ["E78670", "6445A8", "F2C66D", "012169"])
    }

    func testBadColorsAreReportedByName() {
        XCTAssertThrowsError(try GradientIntentCore.colors(from: [])) { XCTAssertEqual($0 as? GradientIntentCore.Failure, .noColors) }
        XCTAssertThrowsError(try GradientIntentCore.colors(from: ["E78670", "teal"])) { XCTAssertEqual($0 as? GradientIntentCore.Failure, .notAColor("teal")) }
        XCTAssertThrowsError(try GradientIntentCore.colors(from: Array(repeating: "E78670", count: 9))) { XCTAssertEqual($0 as? GradientIntentCore.Failure, .tooManyColors(9)) }
    }

    func testRecipeFromColorsIsDeterministicAndSized() throws {
        let first = try GradientIntentCore.recipe(colors: ["E78670", "6445A8", "F2C66D"], width: 1440, height: 2560)
        let second = try GradientIntentCore.recipe(colors: ["E78670", "6445A8", "F2C66D"], width: 1440, height: 2560)
        // Stops get fresh ids each time; everything that draws is the same.
        XCTAssertEqual(first.stops.map { [$0.x, $0.y] }, second.stops.map { [$0.x, $0.y] })
        XCTAssertEqual(first.seed, second.seed)
        XCTAssertEqual(first.stops.map(\.hex), ["E78670", "6445A8", "F2C66D"])
        XCTAssertEqual([first.width, first.height], [1440, 2560])
        XCTAssertTrue(first.stops.allSatisfy { (0...1).contains($0.x) && (0...1).contains($0.y) })
        let single = try GradientIntentCore.recipe(colors: ["E78670"], width: 100, height: 100)
        XCTAssertEqual([single.stops[0].x, single.stops[0].y], [0.5, 0.5])
    }

    func testMakeGradientImageRendersAPNGAtTheChosenSize() async throws {
        let recipe = try GradientIntentCore.recipe(colors: ["E78670", "6445A8"], width: 160, height: 90)
        let data = try await GradientIntentCore.pngData(for: recipe)
        let decoded = try XCTUnwrap(NSBitmapImageRep(data: data))
        XCTAssertEqual([decoded.pixelsWide, decoded.pixelsHigh], [160, 90])
        XCTAssertEqual(Array(data.prefix(4)), [0x89, 0x50, 0x4E, 0x47])
        XCTAssertEqual(GradientIntentCore.fileName(name: "Gradient", recipe: recipe), "Gradient 160x90.png")
    }

    func testRecipeFileRendersAtItsOwnSizeAndTakesItsNameFromTheFile() async throws {
        var recipe = GradientRecipe()
        recipe.width = 120
        recipe.height = 80
        let file = try JSONEncoder().encode(recipe)
        let decoded = try GradientIntentCore.recipe(fromFileData: file)
        XCTAssertEqual(decoded, recipe)
        let data = try await GradientIntentCore.pngData(for: decoded)
        let image = try XCTUnwrap(NSBitmapImageRep(data: data))
        XCTAssertEqual([image.pixelsWide, image.pixelsHigh], [120, 80])
        for name in ["Dusk.undertone.json", "Dusk.json", "Dusk.undertone", "Dusk.UNDERTONE.JSON"] {
            XCTAssertEqual(GradientIntentCore.baseName(ofRecipeFileNamed: name), "Dusk", name)
        }
        XCTAssertEqual(GradientIntentCore.fileName(name: "Dusk", recipe: decoded), "Dusk 120x80.png")
    }

    func testNonRecipeFilesAreRejected() {
        XCTAssertThrowsError(try GradientIntentCore.recipe(fromFileData: Data("not json".utf8))) { XCTAssertEqual($0 as? GradientIntentCore.Failure, .unreadableRecipe) }
        XCTAssertThrowsError(try GradientIntentCore.recipe(fromFileData: Data(#"{"width": 99999}"#.utf8)))
    }

    func testEverySizeOptionMatchesACanvasPreset() {
        let options = CanvasSizeOption.allCases.map { [$0.size.width, $0.size.height] }
        XCTAssertEqual(options, CanvasPreset.allCases.map { [$0.size.width, $0.size.height] })
    }
}
