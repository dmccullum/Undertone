import XCTest
import UniformTypeIdentifiers
@testable import Undertone
@testable import UndertoneKit

final class RecipeFileTests: XCTestCase {
    func testRecipesAreWrittenAsUndertoneFiles() {
        XCTAssertEqual(RecipeFile.fileName(forRecipeNamed: "Dusk"), "Dusk.undertone")
        XCTAssertEqual(RecipeFile.fileName(forRecipeNamed: "a/b: c"), "a-b- c.undertone")
        XCTAssertEqual(UTType.undertoneRecipe.identifier, "com.danielmccullum.Undertone.recipe")
    }

    func testBothExtensionsCountAsRecipesForOpenEvents() {
        for name in ["Dusk.undertone", "Dusk.UNDERTONE", "Dusk.undertone.json"] {
            XCTAssertTrue(RecipeFile.isRecipeFile(URL(fileURLWithPath: "/tmp/\(name)")), name)
        }
        for name in ["Dusk.json", "Dusk.undertone-colors.json", "Dusk.png"] {
            XCTAssertFalse(RecipeFile.isRecipeFile(URL(fileURLWithPath: "/tmp/\(name)")), name)
        }
    }

    func testNamesLoseEveryRecipeExtension() {
        for name in ["Dusk.undertone", "Dusk.undertone.json", "Dusk.json", "Dusk.UNDERTONE"] {
            XCTAssertEqual(RecipeFile.baseName(ofFileNamed: name), "Dusk", name)
        }
        XCTAssertEqual(RecipeFile.baseName(ofFileNamed: "My Recipe 2.undertone"), "My Recipe 2")
    }

    /// New `.undertone` files and the `.undertone.json` and `.json` files people already have all import.
    @MainActor func testImportReadsOldAndNewExtensions() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let model = StudioModel(directory: directory.appendingPathComponent("library", isDirectory: true))

        var recipe = GradientRecipe()
        recipe.width = 640
        recipe.height = 480
        let data = try JSONEncoder().encode(recipe)
        for name in ["Dusk.undertone", "Harbor.undertone.json", "Plain.json"] {
            let url = directory.appendingPathComponent(name)
            try data.write(to: url)
            model.importRecipe(from: url)
            XCTAssertNil(model.errorMessage, name)
            XCTAssertEqual(model.currentGradient?.name, RecipeFile.baseName(ofFileNamed: name), name)
            XCTAssertEqual([model.recipe.width, model.recipe.height], [640, 480], name)
        }
        XCTAssertTrue(["Dusk", "Harbor", "Plain"].allSatisfy { name in model.gradients.contains { $0.name == name } })
    }

    func testRecipeFileWithOutOfRangeValuesIsStillRejected() throws {
        XCTAssertThrowsError(try StudioModel.validatedRecipe(from: Data(#"{"width": 0}"#.utf8)))
    }
}
