import Foundation
import UniformTypeIdentifiers

extension UTType {
    /// A recipe saved as a file: JSON with the extension `.undertone`. Declared in Info.plist by `scripts/build-app.sh`.
    nonisolated static let undertoneRecipe = UTType(exportedAs: RecipeFile.typeIdentifier, conformingTo: .json)
}

/// Recipe file names. Recipes are written as `Name.undertone`. Older versions wrote `Name.undertone.json`,
/// and people also keep recipes as plain `.json`; all three still open.
nonisolated enum RecipeFile {
    static let typeIdentifier = "com.danielmccullum.Undertone.recipe"
    static let fileExtension = "undertone"

    /// The name a recipe is exported under: "Dusk.undertone".
    static func fileName(forRecipeNamed name: String) -> String {
        StudioModel.fileSafe(name) + "." + fileExtension
    }

    /// Whether a file handed to the app (double-clicked, or dropped on the Dock icon) is a recipe:
    /// `.undertone`, or the older `.undertone.json`.
    static func isRecipeFile(_ url: URL) -> Bool {
        let name = url.lastPathComponent.lowercased()
        return name.hasSuffix("." + fileExtension) || name.hasSuffix("." + fileExtension + ".json")
    }

    /// The name without its extension: "Dusk.undertone", "Dusk.undertone.json" and "Dusk.json" are all "Dusk".
    static func baseName(ofFileNamed filename: String) -> String {
        var name = filename
        for suffix in [".json", "." + fileExtension] where name.lowercased().hasSuffix(suffix) { name = String(name.dropLast(suffix.count)) }
        return name
    }
}
