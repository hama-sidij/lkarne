import Foundation
import SwiftData

/// Clients d'exemple en mémoire, utilisés uniquement par les aperçus #Preview.
@MainActor
enum DonneesExemple {
    /// Conteneur en mémoire rempli de quelques clients.
    static func conteneur() -> ModelContainer {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let conteneur: ModelContainer
        do {
            conteneur = try ModelContainer(for: Client.self, Mouvement.self, configurations: configuration)
        } catch {
            fatalError("Impossible de créer le conteneur d'exemple : \(error)")
        }
        remplir(conteneur.mainContext)
        return conteneur
    }

    /// Premier client d'exemple (pour l'aperçu de la fiche client).
    static func premierClient(dans conteneur: ModelContainer) -> Client {
        let descripteur = FetchDescriptor<Client>(sortBy: [SortDescriptor(\.nom)])
        guard let client = try? conteneur.mainContext.fetch(descripteur).first else {
            fatalError("Aucun client d'exemple")
        }
        return client
    }

    /// Ajoute les clients d'exemple dans un contexte.
    static func remplir(_ contexte: ModelContext) {
        let jour: TimeInterval = 86_400
        // Nom, téléphone, plafond, fournisseur, mouvements
        let exemples: [(String, String, Double, Bool, [(Double, String, TimeInterval, TypeMouvement)])] = [
            ("Ahmed Salem", "22 45 67 89", 2_500, false, [
                (1_200, "Riz 5 kg", 12, .dette),
                (450, "Pain + lait", 6, .dette),
                (1_000, "", 2, .paiement),
                (2_350, "Huile + sucre + thé", 1, .dette),
            ]),
            ("Fatimetou Mint Brahim", "36 12 34 56", 0, false, [
                (800, "Lait en poudre", 9, .dette),
                (300, "Savon", 3, .dette),
            ]),
            ("Cheikh Ould Mohamed", "", 0, false, [
                (5_000, "Sac de riz", 20, .dette),
                (5_000, "", 4, .paiement),
            ]),
            ("Mariem Sidi", "46 98 76 54", 3_000, false, [
                (1_500, "Gaz", 15, .dette),
                (650, "Thé + sucre", 5, .dette),
                (500, "", 1, .paiement),
            ]),
            ("Grossiste Ely", "44 55 66 77", 0, true, [
                (40_000, "Riz + sucre + huile", 10, .dette),
                (25_000, "", 3, .paiement),
            ]),
        ]

        for (nom, telephone, plafond, fournisseur, mouvements) in exemples {
            let client = Client(nom: nom, telephone: telephone, dateCreation: .now.addingTimeInterval(-30 * jour),
                                plafond: plafond, estFournisseur: fournisseur)
            contexte.insert(client)
            for (montant, note, ilYa, type) in mouvements {
                let mouvement = Mouvement(montant: montant, note: note, date: .now.addingTimeInterval(-ilYa * jour), type: type)
                client.mouvements.append(mouvement)
            }
        }
    }
}
