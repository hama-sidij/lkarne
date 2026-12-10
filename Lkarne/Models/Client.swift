import Foundation
import SwiftData

/// Un client de la boutique, avec tout son historique de crédit.
@Model
final class Client {
    var nom: String
    var telephone: String
    var dateCreation: Date

    /// Dettes et paiements du client (supprimés avec lui).
    @Relationship(deleteRule: .cascade, inverse: \Mouvement.client)
    var mouvements: [Mouvement] = []

    init(nom: String, telephone: String = "", dateCreation: Date = .now) {
        self.nom = nom
        self.telephone = telephone
        self.dateCreation = dateCreation
    }

    /// Total de ce que le client a pris à crédit.
    var totalDettes: Double {
        mouvements.filter { $0.type == .dette }.reduce(0) { $0 + $1.montant }
    }

    /// Total de ce que le client a remboursé.
    var totalPaiements: Double {
        mouvements.filter { $0.type == .paiement }.reduce(0) { $0 + $1.montant }
    }

    /// Ce que le client doit encore (négatif s'il a payé d'avance).
    var solde: Double {
        totalDettes - totalPaiements
    }
}
