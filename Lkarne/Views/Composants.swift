import SwiftUI

// MARK: - Palette

extension Color {
    /// Vert de L'karne (couleur principale).
    static let lkVert = Color("AccentColor")
    /// Vert foncé pour les dégradés.
    static let lkVertFonce = Color(red: 0.02, green: 0.28, blue: 0.20)
    /// Or de la pièce du logo.
    static let lkOr = Color(red: 0.97, green: 0.74, blue: 0.16)
    /// Rouge des dettes.
    static let dette = Color(red: 0.88, green: 0.26, blue: 0.27)
    /// Vert des paiements.
    static let paiement = Color(red: 0.13, green: 0.62, blue: 0.40)
    /// Fond des cartes.
    static let fondCarte = Color(.secondarySystemGroupedBackground)
}

extension TypeMouvement {
    var couleur: Color { self == .dette ? .dette : .paiement }
    var icone: String { self == .dette ? "cart.fill" : "banknote.fill" }
    /// Nom traduit : « Dette » / « Paiement ».
    var libelle: String {
        switch self {
        case .dette: String.local("Dette")
        case .paiement: String.local("Paiement")
        }
    }

    /// Nom pour un fournisseur : « Achat » / « Paiement ».
    func libelle(fournisseur: Bool) -> String {
        fournisseur && self == .dette ? String.local("Achat") : libelle
    }
}

extension Client {
    /// Couleur du solde : rouge s'il doit, vert sinon.
    var couleurSolde: Color { solde > 0 ? .dette : .paiement }

    /// Numéro au format international pour WhatsApp (222 = Mauritanie).
    var numeroInternational: String? {
        let chiffres = telephone.chiffresLatins.filter(\.isNumber)
        guard !chiffres.isEmpty else { return nil }
        return chiffres.count == 8 ? "222" + chiffres : chiffres
    }
}

// MARK: - Avatar

/// Pastille ronde avec les initiales du client.
struct Avatar: View {
    let nom: String
    var taille: CGFloat = 42

    private static let palette: [Color] = [.teal, .indigo, .orange, .pink, .purple, .blue, .brown, .mint, .cyan]

    private var initiales: String {
        let lettres = nom.split(separator: " ").prefix(2).compactMap(\.first)
        let texte = String(lettres).uppercased()
        return texte.isEmpty ? "?" : texte
    }

    private var couleur: Color {
        let somme = nom.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return Self.palette[somme % Self.palette.count]
    }

    var body: some View {
        Text(initiales)
            .font(.system(size: taille * 0.38, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: taille, height: taille)
            .background(couleur.gradient, in: .circle)
            .accessibilityHidden(true)
    }
}

// MARK: - Éléments de liste

/// Solde dans une pastille colorée.
struct PastilleSolde: View {
    let solde: Double

    private var couleur: Color { solde > 0 ? .dette : .paiement }

    var body: some View {
        Text(solde.mru)
            .font(.subheadline.weight(.semibold).monospacedDigit())
            .foregroundStyle(couleur)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(couleur.opacity(0.12), in: .capsule)
            .lineLimit(1)
    }
}

/// Ligne client : avatar, nom, téléphone et solde.
struct LigneClient: View {
    let client: Client
    var chevron = false

    var body: some View {
        HStack(spacing: 12) {
            Avatar(nom: client.nom)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(client.nom)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if client.depassePlafond {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                            .accessibilityLabel(Text("Plafond dépassé"))
                    }
                }
                Group {
                    if client.telephone.isEmpty {
                        Text("Pas de téléphone")
                    } else {
                        Text(verbatim: client.telephone)
                    }
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            PastilleSolde(solde: client.solde)
            if chevron {
                // « forward » : pointe vers la gauche en arabe
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 2)
    }
}

/// Ligne de l'historique : icône, note, date (ou client) et montant.
struct LigneMouvement: View {
    let mouvement: Mouvement
    /// Affiche le nom du client (onglet Activité, accueil).
    var afficherClient = false
    /// N'affiche que l'heure (quand le jour est déjà dans l'en-tête).
    var heureSeule = false
    /// Pour une dette : ce qui reste à payer (nil = ne pas l'indiquer).
    var reste: Double?

    /// Dette entièrement remboursée.
    private var payee: Bool { type == .dette && reste == 0 }

    private var type: TypeMouvement { mouvement.type }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: type.icone)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(type.couleur)
                .frame(width: 40, height: 40)
                .background(type.couleur.opacity(0.13), in: .rect(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 2) {
                Text(mouvement.note.isEmpty ? type.libelle : mouvement.note)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Group {
                    if afficherClient, let client = mouvement.client {
                        // Heure si c'est aujourd'hui, sinon la date
                        if heureSeule || Calendar.current.isDateInToday(mouvement.date) {
                            Text("\(client.nom) · \(mouvement.date, format: .dateTime.hour().minute())")
                        } else {
                            Text("\(client.nom) · \(mouvement.date, format: .dateTime.day().month(.abbreviated))")
                        }
                    } else {
                        // Format lié à la langue de l'app (24 h, en français)
                        if heureSeule {
                            Text(mouvement.date, format: .dateTime.hour().minute())
                        } else {
                            Text(mouvement.date, format: .dateTime.day().month(.abbreviated).hour().minute())
                        }
                    }
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 3) {
                // Pas de + ni de − : la couleur et l'icône disent si c'est une dette ou un paiement
                Text(mouvement.montant.mru)
                    .font(.callout.weight(.semibold).monospacedDigit())
                    .foregroundStyle(payee ? Color.secondary : type.couleur)
                    .strikethrough(payee)
                    .lineLimit(1)
                if type == .dette, let reste {
                    if reste == 0 {
                        HStack(spacing: 3) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Payé")
                        }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.paiement)
                    } else if reste < mouvement.montant {
                        Text("Reste \(reste.mru)")
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.orange)
                    }
                }
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Cartes

/// Titre de section avec un sous-titre facultatif.
struct TitreSection: View {
    let titre: LocalizedStringKey
    var detail: LocalizedStringKey?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(titre)
                .font(.title3.weight(.bold))
            Spacer()
            if let detail {
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 4)
    }
}

/// Petite carte de chiffre clé.
struct TuileStat: View {
    let titre: LocalizedStringKey
    let valeur: String
    let icone: String
    let couleur: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icone)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(couleur.gradient, in: .rect(cornerRadius: 10))
            Spacer(minLength: 0)
            Text(valeur)
                .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText())
            Text(titre)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.fondCarte, in: .rect(cornerRadius: 20))
    }
}

/// Message affiché dans une carte vide.
struct CarteVide: View {
    let icone: String
    let texte: LocalizedStringKey

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icone)
                .font(.title3)
                .foregroundStyle(.secondary)
            Text(texte)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .padding(18)
        .background(Color.fondCarte, in: .rect(cornerRadius: 20))
    }
}

/// Bouton « puce » (montants rapides, suggestions de note).
struct BoutonPuce: View {
    let titre: String
    var couleur: Color = .lkVert
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(titre)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(couleur)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(couleur.opacity(0.12), in: .capsule)
        }
        .buttonStyle(.plain)
    }
}

extension Date {
    /// « Aujourd'hui », « Hier » ou la date complète.
    var libelleJour: String {
        let calendrier = Calendar.current
        if calendrier.isDateInToday(self) { return String.local("Aujourd'hui") }
        if calendrier.isDateInYesterday(self) { return String.local("Hier") }
        let texte = formatted(.dateTime.weekday(.wide).day().month(.wide).locale(.app))
        // Majuscule uniquement au début : « Mardi 8 décembre »
        return texte.prefix(1).uppercased() + texte.dropFirst()
    }
}
