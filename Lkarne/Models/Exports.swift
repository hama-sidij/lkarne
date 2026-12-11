import Foundation

/// Fichiers créés pour être partagés (dossier temporaire, vidé à chaque export).
enum FichierExport {
    /// Écrit les données dans un fichier temporaire et renvoie son adresse.
    /// `nouveauLot` vide d'abord les anciens exports ; faux pour ajouter un fichier au même envoi.
    static func ecrire(_ donnees: Data, nom: String, nouveauLot: Bool = true) throws -> URL {
        let dossier = FileManager.default.temporaryDirectory.appending(path: "Exports", directoryHint: .isDirectory)
        if nouveauLot { try? FileManager.default.removeItem(at: dossier) }
        try FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
        let url = dossier.appending(path: nom)
        try donnees.write(to: url, options: .atomic)
        return url
    }

    /// Nom de fichier daté : « Lkarne-sauvegarde-2026-12-10.json ».
    static func nom(_ base: String, extension ext: String) -> String {
        let date = Date.now.formatted(.iso8601.year().month().day())
        let propre = base
            .components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>"))
            .joined()
            .replacingOccurrences(of: " ", with: "-")
        return "\(propre)-\(date).\(ext)"
    }
}

/// Export de toutes les dettes et de tous les paiements en tableau (s'ouvre dans Excel ou Numbers).
enum ExportCSV {
    static func mouvements(de clients: [Client]) -> Data {
        // Point-virgule : séparateur attendu par Excel en français
        let entete = [
            String.local("Date"), String.local("Heure"), String.local("Carnet"), String.local("Nom"), String.local("Téléphone"),
            String.local("Type"), String.local("Montant (MRU)"), String.local("Note"),
        ]
        var lignes = [entete.map(champ).joined(separator: ";")]

        let tous = clients.flatMap { client in client.mouvements.map { (client, $0) } }
            .sorted { $0.1.date > $1.1.date }
        for (client, mouvement) in tous {
            let valeurs = [
                mouvement.date.formatted(.iso8601.year().month().day()),
                mouvement.date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(Locale(identifier: "fr_FR"))),
                client.estFournisseur ? String.local("Fournisseur") : String.local("Client"),
                client.nom,
                client.telephone,
                mouvement.type.libelle(fournisseur: client.estFournisseur),
                montant(mouvement.type == .dette ? mouvement.montant : -mouvement.montant),
                mouvement.note,
            ]
            lignes.append(valeurs.map(champ).joined(separator: ";"))
        }
        // BOM UTF-8 : Excel affiche correctement les accents et l'arabe
        return Data(("\u{FEFF}" + lignes.joined(separator: "\r\n")).utf8)
    }

    /// Nombre sans séparateur de milliers, virgule décimale (Excel français).
    private static func montant(_ valeur: Double) -> String {
        valeur.formatted(.number.grouping(.never).precision(.fractionLength(0...2)).locale(Locale(identifier: "fr_FR")))
    }

    /// Met le champ entre guillemets si besoin.
    private static func champ(_ texte: String) -> String {
        guard texte.contains(where: { ";\"\n\r".contains($0) }) else { return texte }
        return "\"" + texte.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
