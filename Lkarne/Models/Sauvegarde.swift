import Foundation
import SwiftData
import UniformTypeIdentifiers

extension UTType {
    /// Fichier de sauvegarde « .lkarne » (du JSON, mais présenté comme un carnet à ouvrir dans l'app).
    static let carnetLkarne = UTType(exportedAs: "com.hamasidi.lkarne.carnet", conformingTo: .data)
}

/// Copie complète du carnet au format JSON.
/// Format simple et documenté (README) pour être relu par une future version Android.
struct Sauvegarde: Codable {
    static let formatAttendu = "lkarne-sauvegarde"

    var format = Sauvegarde.formatAttendu
    var version = 1
    var dateExport: Date
    var boutique: String
    var clients: [ClientSauvegarde]

    struct ClientSauvegarde: Codable {
        var id: UUID
        var nom: String
        var telephone: String
        var dateCreation: Date
        /// Plafond de crédit en MRU (absent ou 0 = pas de limite).
        var plafond: Double?
        /// Vrai pour un fournisseur (absent = client).
        var fournisseur: Bool?
        var mouvements: [MouvementSauvegarde]
    }

    struct MouvementSauvegarde: Codable {
        var id: UUID
        /// « dette » ou « paiement »
        var type: TypeMouvement
        var montant: Double
        var note: String
        var date: Date
    }

    var nombreMouvements: Int {
        clients.reduce(0) { $0 + $1.mouvements.count }
    }
}

/// Erreurs de lecture d'une sauvegarde.
enum ErreurSauvegarde: LocalizedError {
    case formatInconnu

    var errorDescription: String? {
        String.local("Ce fichier n'est pas une sauvegarde L'karne.")
    }
}

extension Sauvegarde {
    /// Photographie du carnet actuel.
    init(clients: [Client], boutique: String) {
        self.dateExport = .now
        self.boutique = boutique
        self.clients = clients
            .sorted { $0.nom.localizedCaseInsensitiveCompare($1.nom) == .orderedAscending }
            .map { client in
                ClientSauvegarde(
                    id: UUID(),
                    nom: client.nom,
                    telephone: client.telephone,
                    dateCreation: client.dateCreation,
                    plafond: client.plafond,
                    fournisseur: client.estFournisseur,
                    mouvements: client.mouvements
                        .sorted { $0.date < $1.date }
                        .map { MouvementSauvegarde(id: UUID(), type: $0.type, montant: $0.montant, note: $0.note, date: $0.date) }
                )
            }
    }

    /// JSON lisible, dates au format ISO 8601.
    func encoder() throws -> Data {
        let encodeur = JSONEncoder()
        encodeur.dateEncodingStrategy = .iso8601
        encodeur.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encodeur.encode(self)
    }

    /// Lit un fichier de sauvegarde et vérifie qu'il vient bien de L'karne.
    static func lire(_ donnees: Data) throws -> Sauvegarde {
        let decodeur = JSONDecoder()
        decodeur.dateDecodingStrategy = .iso8601
        guard let sauvegarde = try? decodeur.decode(Sauvegarde.self, from: donnees),
              sauvegarde.format == formatAttendu else {
            throw ErreurSauvegarde.formatInconnu
        }
        return sauvegarde
    }

    /// Remplace tout le carnet par le contenu de la sauvegarde.
    @MainActor
    func restaurer(dans contexte: ModelContext) throws {
        // Supprime les clients actuels (leurs mouvements partent avec eux)
        for client in try contexte.fetch(FetchDescriptor<Client>()) {
            contexte.delete(client)
        }
        for mouvement in try contexte.fetch(FetchDescriptor<Mouvement>()) {
            contexte.delete(mouvement)
        }
        for copie in clients {
            let client = Client(
                nom: copie.nom,
                telephone: copie.telephone,
                dateCreation: copie.dateCreation,
                plafond: copie.plafond ?? 0,
                estFournisseur: copie.fournisseur ?? false
            )
            contexte.insert(client)
            for m in copie.mouvements {
                let mouvement = Mouvement(montant: m.montant, note: m.note, date: m.date, type: m.type)
                contexte.insert(mouvement)
                client.mouvements.append(mouvement)
            }
        }
        try contexte.save()
    }
}
