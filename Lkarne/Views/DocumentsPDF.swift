import SwiftUI

// MARK: - Fabrication des PDF

/// Transforme des pages SwiftUI en fichier PDF (format A4).
@MainActor
enum GenerateurPDF {
    static let taillePage = CGSize(width: 595, height: 842)

    static func creer(pages: [AnyView], nomFichier: String) throws -> URL {
        let url = try FichierExport.ecrire(Data(), nom: nomFichier)
        var boite = CGRect(origin: .zero, size: taillePage)
        guard let pdf = CGContext(url as CFURL, mediaBox: &boite, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        let langue = Langue.actuelle
        for page in pages {
            let rendu = ImageRenderer(
                content: page
                    .frame(width: taillePage.width, height: taillePage.height)
                    .background(.white)
                    .environment(\.colorScheme, .light)
                    .environment(\.locale, langue.locale)
                    .environment(\.layoutDirection, langue.sensEcriture)
            )
            rendu.render { _, dessiner in
                pdf.beginPDFPage(nil)
                dessiner(pdf)
                pdf.endPDFPage()
            }
        }
        pdf.closePDF()
        return url
    }

    /// Découpe les lignes en pages : moins de lignes sur la première (qui porte le résumé).
    static func decouper<T>(_ lignes: [T], premiere: Int, suivantes: Int) -> [[T]] {
        guard lignes.count > premiere else { return [lignes] }
        var pages = [Array(lignes.prefix(premiere))]
        var reste = Array(lignes.dropFirst(premiere))
        while !reste.isEmpty {
            pages.append(Array(reste.prefix(suivantes)))
            reste = Array(reste.dropFirst(suivantes))
        }
        return pages
    }

    /// Date courte : « 10/12/2026 ».
    static func dateCourte(_ date: Date) -> String {
        date.formatted(.dateTime.day(.twoDigits).month(.twoDigits).year().locale(.app))
    }
}

// MARK: - Relevé d'un client

extension GenerateurPDF {
    /// Relevé de compte d'un client : tous ses achats et paiements avec le solde ligne par ligne.
    static func releve(de client: Client) throws -> URL {
        // Du plus ancien au plus récent, avec le solde après chaque ligne
        var solde = 0.0
        let lignes: [LigneReleve] = client.mouvements.sorted { $0.date < $1.date }.map { m in
            solde += m.type == .dette ? m.montant : -m.montant
            return LigneReleve(date: m.date, detail: m.note.isEmpty ? m.type.libelle(fournisseur: client.estFournisseur) : m.note, type: m.type, montant: m.montant, solde: solde)
        }
        let decoupage = decouper(lignes, premiere: 15, suivantes: 22)
        let pages = decoupage.enumerated().map { index, lignesPage in
            AnyView(
                PagePDF(titre: String.local("Relevé de compte"), numero: index + 1, total: decoupage.count) {
                    if index == 0 {
                        ResumeReleve(client: client)
                    }
                    TableauPDF(
                        colonnes: [
                            .init(titre: String.local("Date"), largeur: 72),
                            .init(titre: String.local("Détail")),
                            .init(titre: TypeMouvement.dette.libelle(fournisseur: client.estFournisseur), largeur: 82, fin: true),
                            .init(titre: String.local("Paiement"), largeur: 82, fin: true),
                            .init(titre: String.local("Solde"), largeur: 90, fin: true),
                        ],
                        lignes: lignesPage.map { ligne in
                            [
                                .texte(dateCourte(ligne.date)),
                                .texte(ligne.detail),
                                ligne.type == .dette ? .montant(ligne.montant.mru, .dette) : .vide,
                                ligne.type == .paiement ? .montant(ligne.montant.mru, .paiement) : .vide,
                                .gras(ligne.solde.mru),
                            ]
                        },
                        messageVide: String.local("Aucune dette ni paiement pour l'instant.")
                    )
                }
            )
        }
        return try creer(pages: pages, nomFichier: FichierExport.nom(String.local("Releve") + "-" + client.nom, extension: "pdf"))
    }

    struct LigneReleve {
        let date: Date
        let detail: String
        let type: TypeMouvement
        let montant: Double
        let solde: Double
    }
}

/// Encadré du haut du relevé : le client et ses totaux.
private struct ResumeReleve: View {
    let client: Client

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: client.estFournisseur ? String.local("Fournisseur") : String.local("Client"))
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text(verbatim: client.nom)
                    .font(.system(size: 17, weight: .bold))
                if !client.telephone.isEmpty {
                    Text(verbatim: client.telephone)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            CaseTotal(
                titre: client.estFournisseur ? String.local("Total des achats") : String.local("Total des dettes"),
                valeur: client.totalDettes.mru,
                couleur: .dette
            )
            CaseTotal(titre: String.local("Total des paiements"), valeur: client.totalPaiements.mru, couleur: .paiement)
            CaseTotal(
                titre: client.solde > 0 ? String.local("Reste à payer") : String.local("Solde"),
                valeur: abs(client.solde).mru,
                couleur: client.couleurSolde,
                plein: true
            )
        }
        .padding(.bottom, 16)
    }
}

// MARK: - Rapport du carnet

extension GenerateurPDF {
    /// Rapport de toute la boutique : chaque client avec ses totaux et son solde.
    static func rapport(clients: [Client]) throws -> URL {
        let tries = clients.sorted {
            $0.solde != $1.solde ? $0.solde > $1.solde : $0.nom.localizedCaseInsensitiveCompare($1.nom) == .orderedAscending
        }
        let decoupage = decouper(tries, premiere: 16, suivantes: 22)
        let pages = decoupage.enumerated().map { index, clientsPage in
            AnyView(
                PagePDF(titre: String.local("Rapport du carnet"), numero: index + 1, total: decoupage.count) {
                    if index == 0 {
                        ResumeRapport(clients: clients)
                    }
                    TableauPDF(
                        colonnes: [
                            .init(titre: String.local("Client")),
                            .init(titre: String.local("Téléphone"), largeur: 86),
                            .init(titre: String.local("Dettes"), largeur: 82, fin: true),
                            .init(titre: String.local("Paiements"), largeur: 82, fin: true),
                            .init(titre: String.local("Solde"), largeur: 90, fin: true),
                        ],
                        lignes: clientsPage.map { client in
                            [
                                .gras(client.nom),
                                .texte(client.telephone),
                                .texte(client.totalDettes.mru),
                                .texte(client.totalPaiements.mru),
                                .montant(client.solde.mru, client.solde > 0 ? .dette : .paiement),
                            ]
                        },
                        messageVide: String.local("Aucun client")
                    )
                }
            )
        }
        return try creer(pages: pages, nomFichier: FichierExport.nom("Lkarne-" + String.local("rapport"), extension: "pdf"))
    }
}

/// Encadré du haut du rapport : les grands totaux.
private struct ResumeRapport: View {
    let clients: [Client]

    var body: some View {
        let du = clients.map(\.solde).filter { $0 > 0 }.reduce(0, +)
        let debiteurs = clients.filter { $0.solde > 0 }.count
        HStack(spacing: 12) {
            CaseTotal(titre: String.local("On vous doit"), valeur: du.mru, couleur: .dette, plein: true)
            CaseTotal(titre: String.local("Clients"), valeur: "\(clients.count)", couleur: .indigo)
            CaseTotal(titre: String.local("Clients qui doivent"), valeur: "\(debiteurs)", couleur: .orange)
            CaseTotal(
                titre: String.local("Total des paiements"),
                valeur: clients.map(\.totalPaiements).reduce(0, +).mru,
                couleur: .paiement
            )
        }
        .padding(.bottom, 16)
    }
}

// MARK: - Éléments communs des pages

/// Page A4 : bandeau vert de la boutique, contenu, pied de page.
private struct PagePDF<Contenu: View>: View {
    let titre: String
    let numero: Int
    let total: Int
    @ViewBuilder let contenu: Contenu

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            bandeau
                .padding(.bottom, 18)
            contenu
            Spacer(minLength: 0)
            Divider()
            HStack {
                Text(verbatim: String.local("Créé avec L'karne · le carnet de crédit de la boutique"))
                Spacer()
                Text(verbatim: String.local("Page \(numero) sur \(total)"))
            }
            .font(.system(size: 8))
            .foregroundStyle(.secondary)
            .padding(.top, 8)
        }
        .padding(36)
    }

    private var bandeau: some View {
        HStack(alignment: .center, spacing: 12) {
            Image("Logo")
                .resizable()
                .frame(width: 44, height: 44)
                .clipShape(.rect(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Boutique.nomAffiche)
                    .font(.system(size: 18, weight: .bold))
                if !Boutique.telephone.isEmpty {
                    Text(verbatim: Boutique.telephone)
                        .font(.system(size: 10))
                        .opacity(0.85)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(verbatim: titre)
                    .font(.system(size: 15, weight: .semibold))
                Text(verbatim: String.local("Édité le \(GenerateurPDF.dateCourte(.now))"))
                    .font(.system(size: 9))
                    .opacity(0.85)
            }
        }
        .foregroundStyle(.white)
        .padding(16)
        .background(
            LinearGradient(colors: [.lkVert, .lkVertFonce], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: .rect(cornerRadius: 14)
        )
    }
}

/// Petite case avec un total.
private struct CaseTotal: View {
    let titre: String
    let valeur: String
    let couleur: Color
    var plein = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: titre)
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(plein ? .white.opacity(0.9) : .secondary)
                .lineLimit(1)
            Text(verbatim: valeur)
                .font(.system(size: 13, weight: .bold).monospacedDigit())
                .foregroundStyle(plein ? .white : couleur)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(10)
        .frame(width: 114, alignment: .leading)
        .background(plein ? AnyShapeStyle(couleur) : AnyShapeStyle(couleur.opacity(0.08)), in: .rect(cornerRadius: 10))
    }
}

/// Tableau à colonnes fixes, lignes alternées.
private struct TableauPDF: View {
    struct Colonne {
        let titre: String
        var largeur: CGFloat?
        var fin = false
    }

    enum Cellule {
        case texte(String)
        case gras(String)
        case montant(String, Color)
        case vide
    }

    let colonnes: [Colonne]
    let lignes: [[Cellule]]
    let messageVide: String

    var body: some View {
        VStack(spacing: 0) {
            ligne(colonnes.map { .texte($0.titre) }, entete: true)
                .background(Color(white: 0.93), in: .rect(cornerRadius: 6))
            if lignes.isEmpty {
                Text(verbatim: messageVide)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 20)
            }
            ForEach(lignes.indices, id: \.self) { index in
                ligne(lignes[index], entete: false)
                    .background(index.isMultiple(of: 2) ? Color.clear : Color(white: 0.975))
                Rectangle()
                    .fill(Color(white: 0.9))
                    .frame(height: 0.5)
            }
        }
    }

    private func ligne(_ cellules: [Cellule], entete: Bool) -> some View {
        HStack(spacing: 8) {
            ForEach(colonnes.indices, id: \.self) { index in
                let colonne = colonnes[index]
                vue(cellules[index], entete: entete)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: colonne.largeur == nil ? .infinity : nil, alignment: colonne.fin ? .trailing : .leading)
                    .frame(width: colonne.largeur, alignment: colonne.fin ? .trailing : .leading)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: entete ? 24 : 26)
    }

    @ViewBuilder
    private func vue(_ cellule: Cellule, entete: Bool) -> some View {
        switch cellule {
        case .texte(let texte):
            Text(verbatim: texte)
                .font(.system(size: entete ? 8.5 : 9.5, weight: entete ? .semibold : .regular).monospacedDigit())
                .foregroundStyle(entete ? .secondary : .primary)
        case .gras(let texte):
            Text(verbatim: texte)
                .font(.system(size: 9.5, weight: .semibold).monospacedDigit())
        case .montant(let texte, let couleur):
            Text(verbatim: texte)
                .font(.system(size: 9.5, weight: .semibold).monospacedDigit())
                .foregroundStyle(couleur)
        case .vide:
            Text(verbatim: "")
        }
    }
}
