import Foundation
import SwiftData

/// Un client de la boutique (ou un fournisseur), avec tout son historique de crédit.
@Model
final class Client {
    var nom: String
    var telephone: String
    var dateCreation: Date
    /// Plafond de crédit en MRU (0 = pas de limite).
    var plafond: Double = 0
    /// Fournisseur : le solde est ce que la boutique lui doit.
    var estFournisseur: Bool = false

    /// Dettes et paiements du client (supprimés avec lui).
    @Relationship(deleteRule: .cascade, inverse: \Mouvement.client)
    var mouvements: [Mouvement] = []

    init(nom: String, telephone: String = "", dateCreation: Date = .now, plafond: Double = 0, estFournisseur: Bool = false) {
        self.nom = nom
        self.telephone = telephone
        self.dateCreation = dateCreation
        self.plafond = plafond
        self.estFournisseur = estFournisseur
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

    /// Le client doit plus que son plafond de crédit.
    var depassePlafond: Bool {
        !estFournisseur && plafond > 0 && solde > plafond
    }
}

/// Les deux carnets de l'onglet Clients.
enum Carnet: String {
    case clients, fournisseurs

    static let cleStockage = "carnetAffiche"
}
