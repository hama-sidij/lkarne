import SwiftUI

/// Ouvre la feuille de partage d'iOS (WhatsApp, Fichiers, Mail…) pour un ou plusieurs fichiers.
@MainActor
func partager(_ urls: URL..., termine: ((Bool) -> Void)? = nil) {
    guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
          var haut = scene.keyWindow?.rootViewController else { return }
    while let presente = haut.presentedViewController {
        haut = presente
    }
    let feuille = UIActivityViewController(activityItems: urls, applicationActivities: nil)
    feuille.popoverPresentationController?.sourceView = haut.view
    // Prévient quand le fichier a vraiment été envoyé ou enregistré
    feuille.completionWithItemsHandler = { _, envoye, _, _ in termine?(envoye) }
    haut.present(feuille, animated: true)
}
