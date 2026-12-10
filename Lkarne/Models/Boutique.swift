import Foundation

/// Réglages de la boutique, enregistrés sur le téléphone.
enum Boutique {
    static let cleNom = "nomBoutique"
    static let cleTelephone = "telephoneBoutique"
    /// Date de la dernière sauvegarde (secondes depuis 1970, 0 = jamais).
    static let cleDerniereSauvegarde = "derniereSauvegarde"
    /// L'écran de bienvenue a déjà été vu.
    static let cleBienvenue = "bienvenueVue"

    static var nom: String {
        (UserDefaults.standard.string(forKey: cleNom) ?? "").trimmingCharacters(in: .whitespaces)
    }

    static var telephone: String {
        (UserDefaults.standard.string(forKey: cleTelephone) ?? "").trimmingCharacters(in: .whitespaces)
    }

    /// Nom affiché sur les documents : celui de la boutique, sinon L'karne.
    static var nomAffiche: String { nom.isEmpty ? "L'karne" : nom }

    /// Note qu'une sauvegarde vient d'être faite.
    static func noterSauvegarde() {
        UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: cleDerniereSauvegarde)
    }
}
