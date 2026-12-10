import Foundation

extension Double {
    /// Montant formaté en ouguiyas : « 2 350 MRU » en français, « 2 350 أوقية » en arabe.
    var mru: String {
        "\(nombreMRU)\u{00A0}\(String.local("MRU"))"
    }

    /// Nombre seul, groupé par espaces dans les deux langues
    /// (« 5.750 » se lirait 5,75 : on évite le point comme séparateur).
    var nombreMRU: String {
        formatted(
            .number
                .precision(.fractionLength(0...2))
                .locale(Locale(identifier: "fr_FR"))
        )
    }
}

extension String {
    /// Montant tapé par l'utilisateur (chiffres arabes, virgule et espaces acceptés).
    var montantSaisi: Double? {
        let nettoye = chiffresLatins
            .replacingOccurrences(of: ",", with: ".")
            .filter { !$0.isWhitespace }
        return Double(nettoye)
    }
}
