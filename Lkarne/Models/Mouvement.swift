import Foundation
import SwiftData

/// Nature d'un mouvement : le client prend à crédit ou rembourse.
enum TypeMouvement: String, Codable, CaseIterable, Identifiable {
    case dette
    case paiement

    var id: String { rawValue }
}

/// Une ligne du carnet : une dette ou un paiement d'un client.
@Model
final class Mouvement {
    var montant: Double
    var note: String
    var date: Date
    var type: TypeMouvement
    var client: Client?

    init(montant: Double, note: String = "", date: Date = .now, type: TypeMouvement, client: Client? = nil) {
        self.montant = montant
        self.note = note
        self.date = date
        self.type = type
        self.client = client
    }
}
