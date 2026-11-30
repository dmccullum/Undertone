import Foundation
import UndertoneKit

/// What the Shortcuts actions do, apart from the App Intents plumbing: colors or a recipe file in,
/// PNG data and a file name out. Both actions render through `RenderEngine.render`, so a shortcut's
/// image matches the app's export.
nonisolated enum GradientIntentCore {
    enum Failure: Error, Equatable {
        case noColors
        case tooManyColors(Int)
        case notAColor(String)
        case unreadableRecipe
    }

    /// Splits each entry on commas and whitespace, so "#E78670, #6445A8" and two separate entries
    /// give the same colors. Returns uppercased six-digit hex without "#".
    static func colors(from entries: [String]) throws -> [String] {
        let tokens = entries.flatMap { $0.split(whereSeparator: { $0 == "," || $0.isWhitespace }).map(String.init) }
        guard !tokens.isEmpty else { throw Failure.noColors }
        guard tokens.count <= StudioModel.maximumStops else { throw Failure.tooManyColors(tokens.count) }
        return try tokens.map { token in
            guard let hex = Hex.normalized(token) else { throw Failure.notAColor(token) }
            return hex
        }
    }

    /// An Organic gradient from these colors, with points on an even ring around the center (one
    /// color sits at the center) so the same colors and size always make the same image.
    static func recipe(colors entries: [String], width: Int, height: Int) throws -> GradientRecipe {
        let hexes = try colors(from: entries)
        var recipe = GradientRecipe()
        recipe.stops = hexes.enumerated().map { index, hex in
            guard hexes.count > 1 else { return ColorStop(hex: hex, x: 0.5, y: 0.5) }
            let angle = Double(index) / Double(hexes.count) * 2 * .pi
            return ColorStop(hex: hex, x: 0.5 + cos(angle) * 0.35, y: 0.5 + sin(angle) * 0.35)
        }
        recipe.width = width
        recipe.height = height
        return recipe
    }

    /// The recipe in a recipe file's bytes, checked the way Import Recipe checks it.
    static func recipe(fromFileData data: Data) throws -> GradientRecipe {
        do { return try StudioModel.validatedRecipe(from: data) } catch { throw Failure.unreadableRecipe }
    }

    /// The recipe's file name without its extension: "Dusk.undertone.json" and "Dusk.json" are "Dusk".
    static func baseName(ofRecipeFileNamed filename: String) -> String {
        var name = filename
        for suffix in [".json", ".undertone"] where name.lowercased().hasSuffix(suffix) { name = String(name.dropLast(suffix.count)) }
        return name
    }

    /// Renders the recipe at its own size, off the caller's thread.
    @concurrent static func pngData(for recipe: GradientRecipe) async throws -> Data {
        try StudioModel.encoded(RenderEngine.render(recipe, width: recipe.width, height: recipe.height))
    }

    static func fileName(name: String, recipe: GradientRecipe) -> String {
        StudioModel.exportFileName(name: name.isEmpty ? "Undertone" : name, width: recipe.width, height: recipe.height, extension: "png")
    }
}
