import SwiftUI
import SwiftData

/// Onglet Accueil : chiffres clés, plus gros débiteurs et activité récente.
struct AccueilView: View {
    @Query private var clients: [Client]
    @Query(sort: \Mouvement.date, order: .reverse) private var mouvements: [Mouvement]
    @AppStorage(Langue.cleStockage) private var langue: Langue = .systeme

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

                    sectionDebiteurs
                    sectionActivite
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("L'karne")
            .navigationDestination(for: Client.self) { client in
                ClientDetailView(client: client)
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    menuLangue
                }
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

    /// Menu pour choisir la langue de l'app.
    private var menuLangue: some View {
        Menu {
            Picker("Langue", selection: $langue) {
                ForEach(Langue.allCases) { choix in
                    Text(verbatim: choix.nom).tag(choix)
                }
            }
        } label: {
            Label("Langue", systemImage: "globe")
        }
        .onChange(of: langue) {
            langue.appliquerAuSysteme()
        }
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

#Preview {
    AccueilView()
        .modelContainer(DonneesExemple.conteneur())
}
