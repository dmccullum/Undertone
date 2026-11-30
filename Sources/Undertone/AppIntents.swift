import AppIntents
import UniformTypeIdentifiers
import UndertoneKit

// Shortcuts actions. Both render with the same engine as Export Image and need no window.

/// The canvas sizes Export Image offers, as Shortcuts shows them.
enum CanvasSizeOption: String, AppEnum, CaseIterable {
    case instagram, uhd, desktop, square, story

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Size"
    static let caseDisplayRepresentations: [CanvasSizeOption: DisplayRepresentation] = [
        .instagram: "Instagram · 2160 × 2880",
        .uhd: "4K · 3840 × 2160",
        .desktop: "Desktop · 2560 × 1440",
        .square: "Square · 2048 × 2048",
        .story: "Story · 1440 × 2560"
    ]

    var size: (width: Int, height: Int) {
        switch self {
        case .instagram: CanvasPreset.instagram.size
        case .uhd: CanvasPreset.uhd.size
        case .desktop: CanvasPreset.desktop.size
        case .square: CanvasPreset.square.size
        case .story: CanvasPreset.story.size
        }
    }
}

enum GradientIntentError: Error, CustomLocalizedStringResourceConvertible {
    case failed(GradientIntentCore.Failure)

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .failed(.noColors): "Add at least one color, such as E78670."
        case .failed(.tooManyColors(let count)): "A gradient uses up to \(StudioModel.maximumStops) colors; this has \(count)."
        case .failed(.notAColor(let text)): "“\(text)” isn’t a six-digit hex color, such as E78670."
        case .failed(.unreadableRecipe): "That file isn’t an Undertone recipe."
        }
    }
}

struct MakeGradientImageIntent: AppIntent {
    static let title: LocalizedStringResource = "Make Gradient Image"
    static let description = IntentDescription(
        "Renders an Organic gradient with film grain from up to eight hex colors, as a PNG.",
        categoryName: "Images"
    )

    @Parameter(title: "Colors", description: "Hex colors, such as E78670 or #6445A8. Separate them with commas or put one on each line.")
    var colors: [String]

    @Parameter(title: "Size", default: .instagram)
    var size: CanvasSizeOption

    static var parameterSummary: some ParameterSummary {
        Summary("Make a gradient image from \(\.$colors) at \(\.$size)")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        do {
            let recipe = try GradientIntentCore.recipe(colors: colors, width: size.size.width, height: size.size.height)
            let data = try await GradientIntentCore.pngData(for: recipe)
            let name = GradientIntentCore.fileName(name: "Gradient", recipe: recipe)
            return .result(value: IntentFile(data: data, filename: name, type: .png))
        } catch let failure as GradientIntentCore.Failure {
            throw GradientIntentError.failed(failure)
        }
    }
}

struct RenderGradientFromRecipeIntent: AppIntent {
    static let title: LocalizedStringResource = "Render Gradient from Recipe"
    static let description = IntentDescription(
        "Renders an Undertone recipe file (.undertone, .undertone.json or .json) as a PNG at the recipe’s own size.",
        categoryName: "Images"
    )

    @Parameter(title: "Recipe", supportedContentTypes: [.json], inputConnectionBehavior: .connectToPreviousIntentResult)
    var recipeFile: IntentFile

    static var parameterSummary: some ParameterSummary {
        Summary("Render a gradient from \(\.$recipeFile)")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        do {
            let recipe = try GradientIntentCore.recipe(fromFileData: recipeFile.data)
            let data = try await GradientIntentCore.pngData(for: recipe)
            let base = GradientIntentCore.baseName(ofRecipeFileNamed: recipeFile.filename)
            return .result(value: IntentFile(data: data, filename: GradientIntentCore.fileName(name: base, recipe: recipe), type: .png))
        } catch let failure as GradientIntentCore.Failure {
            throw GradientIntentError.failed(failure)
        }
    }
}

/// Lists both actions in Spotlight and the Shortcuts app as soon as Undertone is installed.
struct UndertoneShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: MakeGradientImageIntent(),
            phrases: [
                "Make a gradient image with \(.applicationName)",
                "Make a gradient in \(.applicationName)"
            ],
            shortTitle: "Make Gradient Image",
            systemImageName: "circle.lefthalf.filled"
        )
        AppShortcut(
            intent: RenderGradientFromRecipeIntent(),
            phrases: [
                "Render a \(.applicationName) recipe",
                "Render a gradient from a recipe with \(.applicationName)"
            ],
            shortTitle: "Render Gradient from Recipe",
            systemImageName: "doc.richtext"
        )
    }
}
