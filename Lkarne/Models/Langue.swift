import SwiftUI

/// Langue de l'interface, choisie dans l'app : celle du téléphone, le français ou l'arabe.
enum Langue: String, CaseIterable, Identifiable {
    case systeme
    case fr
    case ar

    var id: String { rawValue }

    /// Clé d'enregistrement du choix (UserDefaults / @AppStorage).
    static let cleStockage = "langue"

    /// Langue actuellement choisie.
    static var actuelle: Langue {
        Langue(rawValue: UserDefaults.standard.string(forKey: cleStockage) ?? "") ?? .systeme
    }

    /// Code effectif : « fr » ou « ar » (le français par défaut).
    var code: String {
        switch self {
        case .fr: "fr"
        case .ar: "ar"
        case .systeme: Bundle.main.preferredLocalizations.first == "ar" ? "ar" : "fr"
        }
    }

    /// Locale des textes, dates et montants (chiffres latins, comme sur les prix en boutique).
    var locale: Locale {
        code == "ar" ? Locale(identifier: "ar_MR@numbers=latn") : Locale(identifier: "fr_FR")
    }

    /// Sens d'écriture : de droite à gauche en arabe.
    var sensEcriture: LayoutDirection {
        code == "ar" ? .rightToLeft : .leftToRight
    }

    /// Nom affiché dans le menu, écrit dans sa propre langue.
    var nom: String {
        switch self {
        case .systeme: String.local("Langue du téléphone")
        case .fr: "Français"
        case .ar: "العربية"
        }
    }

    /// Applique aussi la langue aux textes du système (claviers, boutons iOS) au prochain lancement.
    func appliquerAuSysteme() {
        switch self {
        case .systeme: UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        case .fr, .ar: UserDefaults.standard.set([code], forKey: "AppleLanguages")
        }
    }
}

extension Locale {
    /// Locale de l'app, selon la langue choisie.
    static var app: Locale { Langue.actuelle.locale }
}

extension String {
    /// Texte traduit dans la langue de l'app (pour les textes hors des vues : messages, notes…).
    static func local(_ cle: String.LocalizationValue) -> String {
        var ressource = LocalizedStringResource(cle)
        ressource.locale = .app
        return String(localized: ressource)
    }
}

extension String {
    /// Remplace les chiffres arabes orientaux (٠١٢…) par des chiffres latins (012…)
    /// et la virgule décimale arabe (٫) par un point.
    var chiffresLatins: String {
        String(map { caractere -> Character in
            if caractere == "٫" { return "." }
            if caractere.isNumber, let valeur = caractere.wholeNumberValue, !caractere.isASCII {
                return Character(String(valeur))
            }
            return caractere
        })
    }
}
