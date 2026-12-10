import SwiftUI
import UniformTypeIdentifiers

/// Ouvre la feuille de partage d'iOS (WhatsApp, Fichiers, Mail…) pour un fichier.
@MainActor
func partager(_ url: URL, termine: ((Bool) -> Void)? = nil) {
    guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
          var haut = scene.keyWindow?.rootViewController else { return }
    while let presente = haut.presentedViewController {
        haut = presente
    }
    let feuille = UIActivityViewController(activityItems: [url], applicationActivities: nil)
    feuille.popoverPresentationController?.sourceView = haut.view
    // Prévient quand le fichier a vraiment été envoyé ou enregistré
    feuille.completionWithItemsHandler = { _, envoye, _, _ in termine?(envoye) }
    haut.present(feuille, animated: true)
}

/// Fichier prêt à être enregistré avec le sélecteur de fichiers (iCloud Drive…).
struct DocumentExport: FileDocument {
    static let readableContentTypes: [UTType] = [.json]

    var donnees: Data

    init(donnees: Data) {
        self.donnees = donnees
    }

    init(configuration: ReadConfiguration) throws {
        donnees = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: donnees)
    }
}
