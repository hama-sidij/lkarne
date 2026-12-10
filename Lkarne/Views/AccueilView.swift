import SwiftUI
import SwiftData

/// Onglet Accueil : chiffres clés, plus gros débiteurs et activité récente.
struct AccueilView: View {
    @Query private var tous: [Client]
    @Query(sort: \Mouvement.date, order: .reverse) private var tousMouvements: [Mouvement]
    @AppStorage(Boutique.cleNom) private var nomBoutique = ""
    @AppStorage(Boutique.cleDerniereSauvegarde) private var derniereSauvegarde: Double = 0
    /// Ouvre l'onglet Réglages (rappel de sauvegarde).
    var ouvrirReglages: () -> Void = {}
    /// Ouvre le carnet des fournisseurs.
    var ouvrirFournisseurs: () -> Void = {}

    /// Choix du client en cours (dette ou paiement).
    @State private var choix: TypeMouvement?
    /// Client choisi : ouvre la saisie du montant.
    @State private var saisie: SaisieRapide?
    @State private var saisieEnAttente: SaisieRapide?

    /// Les clients seulement (les fournisseurs ont leur propre carnet).
    private var clients: [Client] {
        tous.filter { !$0.estFournisseur }
    }

    /// Dettes et paiements des clients seulement.
    private var mouvements: [Mouvement] {
        tousMouvements.filter { $0.client?.estFournisseur != true }
    }

    /// Ce que la boutique doit à ses fournisseurs.
    private var duAuxFournisseurs: Double {
        tous.filter(\.estFournisseur).map(\.solde).filter { $0 > 0 }.reduce(0, +)
    }

    private var nombreHorsPlafond: Int {
        clients.filter(\.depassePlafond).count
    }

    /// Rappel affiché s'il y a des données et pas de sauvegarde depuis une semaine.
    private var sauvegardeEnRetard: Bool {
        guard !mouvements.isEmpty else { return false }
        return Date.now.timeIntervalSince1970 - derniereSauvegarde > 7 * 24 * 3600
    }

    /// Total de ce que les clients doivent (soldes positifs uniquement).
    private var totalDu: Double {
        clients.map(\.solde).filter { $0 > 0 }.reduce(0, +)
    }

    /// Paiements reçus depuis le début du mois.
    private var recupereCeMois: Double {
        let calendrier = Calendar.current
        return mouvements
            .filter { $0.type == .paiement && calendrier.isDate($0.date, equalTo: .now, toGranularity: .month) }
            .reduce(0) { $0 + $1.montant }
    }

    private var nombreDebiteurs: Int {
        clients.filter { $0.solde > 0 }.count
    }

    /// Les 5 clients qui doivent le plus.
    private var plusGrosDebiteurs: [Client] {
        Array(clients.filter { $0.solde > 0 }.sorted { $0.solde > $1.solde }.prefix(5))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    carteTotal

                    HStack(spacing: 12) {
                        BoutonRapide(titre: "Nouvelle dette", sousTitre: "Un client prend à crédit", icone: "cart.fill", couleur: .dette) {
                            choix = .dette
                        }
                        BoutonRapide(titre: "Paiement reçu", sousTitre: "Un client rembourse", icone: "banknote.fill", couleur: .paiement) {
                            choix = .paiement
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)

                    if sauvegardeEnRetard {
                        rappelSauvegarde
                    }

                    HStack(spacing: 12) {
                        TuileStat(
                            titre: "Récupéré ce mois-ci",
                            valeur: recupereCeMois.mru,
                            icone: "arrow.down.left",
                            couleur: .paiement
                        )
                        TuileStat(
                            titre: "Clients",
                            valeur: "\(clients.count)",
                            icone: "person.2.fill",
                            couleur: .indigo
                        )
                    }
                    // Les deux tuiles gardent la même hauteur
                    .fixedSize(horizontal: false, vertical: true)

                    if nombreHorsPlafond > 0 || duAuxFournisseurs > 0 {
                        VStack(spacing: 0) {
                            if nombreHorsPlafond > 0 {
                                LigneAlerte(
                                    icone: "gauge.with.needle.fill",
                                    couleur: .dette,
                                    titre: "Au-dessus du plafond : \(nombreHorsPlafond)",
                                    detail: "Ne leur donnez plus de crédit avant un paiement."
                                )
                            }
                            if nombreHorsPlafond > 0 && duAuxFournisseurs > 0 {
                                Divider().padding(.leading, 72)
                            }
                            if duAuxFournisseurs > 0 {
                                Button(action: ouvrirFournisseurs) {
                                    LigneAlerte(
                                        icone: "shippingbox.fill",
                                        couleur: .orange,
                                        titre: "Vous devez \(duAuxFournisseurs.mru)",
                                        detail: "À vos fournisseurs",
                                        chevron: true
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .background(Color.fondCarte, in: .rect(cornerRadius: 20))
                    }

                    sectionDebiteurs
                    sectionActivite
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(Text(verbatim: nomBoutique.trimmingCharacters(in: .whitespaces).isEmpty ? "L'karne" : nomBoutique))
            .navigationDestination(for: Client.self) { client in
                ClientDetailView(client: client)
            }
            .sheet(item: $choix, onDismiss: {
                // Le client est choisi : on enchaîne sur le montant
                saisie = saisieEnAttente
                saisieEnAttente = nil
            }) { type in
                ChoixClientView(type: type) { client in
                    saisieEnAttente = SaisieRapide(client: client, type: type)
                }
            }
            .sheet(item: $saisie) { saisie in
                AjoutMouvementView(client: saisie.client, type: saisie.type)
            }
        }
    }

    /// Grande carte verte : ce qu'on vous doit au total.
    private var carteTotal: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("On vous doit", systemImage: "book.closed.fill")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.caption.weight(.medium))
            }
            .foregroundStyle(.white.opacity(0.85))

            Text(totalDu.mru)
                .font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText())

            Group {
                if nombreDebiteurs == 0 {
                    Label("Aucun client ne vous doit d'argent", systemImage: "checkmark.seal.fill")
                } else {
                    Label("\(nombreDebiteurs) clients à relancer", systemImage: "bell.fill")
                }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color.lkVertFonce)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Color.lkOr, in: .capsule)
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                LinearGradient(colors: [.lkVert, .lkVertFonce], startPoint: .topLeading, endPoint: .bottomTrailing)
                // Pièce décorative en filigrane
                Circle()
                    .fill(Color.white.opacity(0.07))
                    .frame(width: 220, height: 220)
                    .offset(x: 150, y: -70)
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 18)
                    .frame(width: 160, height: 160)
                    .offset(x: 170, y: 80)
            }
        }
        .clipShape(.rect(cornerRadius: 26))
        .shadow(color: Color.lkVertFonce.opacity(0.3), radius: 16, y: 8)
        .padding(.top, 4)
    }

    /// Carte orange : pensez à sauvegarder le carnet.
    private var rappelSauvegarde: some View {
        Button(action: ouvrirReglages) {
            HStack(spacing: 14) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.orange.gradient, in: .rect(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sauvegardez votre carnet")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Envoyez-vous une copie, au cas où le téléphone casse.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(Color.fondCarte, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }

    private var sectionDebiteurs: some View {
        VStack(alignment: .leading, spacing: 10) {
            TitreSection(titre: "Plus gros débiteurs", detail: plusGrosDebiteurs.isEmpty ? nil : "Top \(plusGrosDebiteurs.count)")
            if plusGrosDebiteurs.isEmpty {
                CarteVide(icone: "face.smiling", texte: "Personne ne vous doit d'argent pour l'instant.")
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(plusGrosDebiteurs.enumerated()), id: \.element.id) { index, client in
                        NavigationLink(value: client) {
                            LigneClient(client: client, chevron: true)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        if index < plusGrosDebiteurs.count - 1 {
                            Divider().padding(.leading, 70)
                        }
                    }
                }
                .background(Color.fondCarte, in: .rect(cornerRadius: 20))
            }
        }
    }

    private var sectionActivite: some View {
        VStack(alignment: .leading, spacing: 10) {
            TitreSection(titre: "Activité récente")
            if mouvements.isEmpty {
                CarteVide(icone: "clock", texte: "Les dettes et paiements apparaîtront ici.")
            } else {
                let recents = Array(mouvements.prefix(5))
                VStack(spacing: 0) {
                    ForEach(Array(recents.enumerated()), id: \.element.id) { index, mouvement in
                        Group {
                            if let client = mouvement.client {
                                NavigationLink(value: client) {
                                    LigneMouvement(mouvement: mouvement, afficherClient: true)
                                        .contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                            } else {
                                LigneMouvement(mouvement: mouvement, afficherClient: true)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        if index < recents.count - 1 {
                            Divider().padding(.leading, 68)
                        }
                    }
                }
                .background(Color.fondCarte, in: .rect(cornerRadius: 20))
            }
        }
    }
}

/// Gros bouton de l'accueil : nouvelle dette ou paiement reçu.
private struct BoutonRapide: View {
    let titre: LocalizedStringKey
    let sousTitre: LocalizedStringKey
    let icone: String
    let couleur: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icone)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(couleur)
                    .frame(width: 38, height: 38)
                    .background(.white, in: .rect(cornerRadius: 11))
                VStack(alignment: .leading, spacing: 2) {
                    Text(titre)
                        .font(.headline)
                    Text(sousTitre)
                        .font(.caption)
                        .opacity(0.85)
                }
                .foregroundStyle(.white)
                .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(16)
            .background(couleur.gradient, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }
}

/// Ligne d'alerte de l'accueil (plafonds dépassés, fournisseurs à payer).
private struct LigneAlerte: View {
    let icone: String
    let couleur: Color
    let titre: LocalizedStringKey
    let detail: LocalizedStringKey
    var chevron = false

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icone)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(couleur.gradient, in: .rect(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(titre)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            if chevron {
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .contentShape(.rect)
    }
}

#Preview {
    AccueilView()
        .modelContainer(DonneesExemple.conteneur())
}
