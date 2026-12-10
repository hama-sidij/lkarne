import SwiftUI
import SwiftData

/// Onglet Accueil : chiffres clés de la boutique et plus gros débiteurs.
struct AccueilView: View {
    @Query private var clients: [Client]
    @Query private var mouvements: [Mouvement]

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

    /// Les 5 clients qui doivent le plus.
    private var plusGrosDebiteurs: [Client] {
        Array(
            clients
                .filter { $0.solde > 0 }
                .sorted { $0.solde > $1.solde }
                .prefix(5)
        )
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 12) {
                        CarteStat(
                            titre: "On vous doit",
                            valeur: totalDu.mru,
                            icone: "arrow.up.forward.circle.fill",
                            couleur: .red,
                            grande: true
                        )
                        HStack(spacing: 12) {
                            CarteStat(
                                titre: "Récupéré ce mois-ci",
                                valeur: recupereCeMois.mru,
                                icone: "arrow.down.backward.circle.fill",
                                couleur: .green
                            )
                            CarteStat(
                                titre: "Clients",
                                valeur: "\(clients.count)",
                                icone: "person.2.fill",
                                couleur: .accentColor
                            )
                        }
                        // Les deux petites cartes gardent la même hauteur
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

                Section("Plus gros débiteurs") {
                    if plusGrosDebiteurs.isEmpty {
                        Text("Personne ne vous doit d'argent pour l'instant.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(plusGrosDebiteurs) { client in
                            NavigationLink(value: client) {
                                LigneClient(client: client)
                            }
                        }
                    }
                }
            }
            .navigationTitle("L'karne")
            .navigationDestination(for: Client.self) { client in
                ClientDetailView(client: client)
            }
        }
    }
}

/// Carte de chiffre clé affichée sur l'accueil.
private struct CarteStat: View {
    let titre: String
    let valeur: String
    let icone: String
    let couleur: Color
    var grande = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(titre, systemImage: icone)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(couleur)
            Text(valeur)
                .font(.system(size: grande ? 36 : 22, weight: .bold, design: .rounded).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
    }
}

#Preview {
    AccueilView()
        .modelContainer(DonneesExemple.conteneur())
}
