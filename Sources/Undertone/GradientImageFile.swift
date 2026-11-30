import CoreTransferable
import Foundation
import UndertoneKit
import UniformTypeIdentifiers

/// The full-size PNG for the open gradient, as Share… hands it out: the same file `dragFile()` writes,
/// named like an export ("Dusk 2160x2880.png"). It is rendered only when a share destination asks
/// for it, and off the main thread, so choosing Share… never waits on the render.
nonisolated struct GradientImageFile: Transferable, Sendable {
    let recipe: GradientRecipe
    /// The file name, extension included.
    let name: String

    /// Writes the PNG to its own temporary folder, on a background thread.
    func write() async throws -> URL {
        let recipe = recipe, name = name
        return try await Task.detached(priority: .userInitiated) {
            try StudioModel.writeDragFile(recipe, name: name)
        }.value
    }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .png) { item in
            SentTransferredFile(try await item.write())
        }
    }
}
