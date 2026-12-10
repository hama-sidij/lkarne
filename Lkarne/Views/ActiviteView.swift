import SwiftUI
import SwiftData

/// Onglet Activité : toutes les dettes et tous les paiements des clients, jour par jour.
/// (L'historique d'un fournisseur se trouve sur sa fiche.)
struct ActiviteView: View {
    @Query(sort: \Mouvement.date, order: .reverse) private var tousMouvements: [Mouvement]
    @State private var filtre: Filtre = .tout

    private var mouvements: [Mouvement] {
        tousMouvements.filter { $0.client?.estFournisseur != true }
    }

    enum Filtre: String, CaseIterable, Identifiable {
        case tout = "Tout"
        case dettes = "Dettes"
        case paiements = "Paiements"
        var id: String { rawValue }

        /// Libellé traduit du filtre.
        var titre: LocalizedStringKey {
            switch self {
            case .tout: "Tout"
            case .dettes: "Dettes"
            case .paiements: "Paiements"
            }
        }
    }

    private var mouvementsFiltres: [Mouvement] {
        switch filtre {
        case .tout: mouvements
        case .dettes: mouvements.filter { $0.type == .dette }
        case .paiements: mouvements.filter { $0.type == .paiement }
        }
    }

    /// Mouvements regroupés par jour, du plus récent au plus ancien.
    private var jours: [(jour: Date, mouvements: [Mouvement])] {
        let calendrier = Calendar.current
        let groupes = Dictionary(grouping: mouvementsFiltres) { calendrier.startOfDay(for: $0.date) }
        return groupes
            .map { (jour: $0.key, mouvements: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.jour > $1.jour }
    }

    var body: some View {
        NavigationStack {
            Group {
                if mouvements.isEmpty {
                    ContentUnavailableView {
                        Label("Aucune activité", systemImage: "clock.fill")
                            .foregroundStyle(Color.lkVert)
                    } description: {
                        Text("Chaque dette et chaque paiement noté dans une fiche client apparaîtra ici.")
                    }
                } else {
                    liste
                }
            }
            .navigationTitle("Activité")
            .navigationDestination(for: Client.self) { client in
                ClientDetailView(client: client)
            }
        }
    }

    private var liste: some View {
        List {
            Section {
                Picker("Filtre", selection: $filtre) {
                    ForEach(Filtre.allCases) { filtre in
                        Text(filtre.titre).tag(filtre)
                    }
                }
                .pickerStyle(.segmented)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())

            ForEach(jours, id: \.jour) { groupe in
                Section {
                    ForEach(groupe.mouvements) { mouvement in
                        if let client = mouvement.client {
                            NavigationLink(value: client) {
                                LigneMouvement(mouvement: mouvement, afficherClient: true, heureSeule: true)
                            }
                        } else {
                            LigneMouvement(mouvement: mouvement, afficherClient: true, heureSeule: true)
                        }
                    }
                } header: {
                    EnTeteJour(jour: groupe.jour, mouvements: groupe.mouvements)
                }
            }
        }
        .listSectionSpacing(.compact)
        .overlay {
            if mouvementsFiltres.isEmpty {
                if filtre == .dettes {
                    ContentUnavailableView("Aucune dette", systemImage: "line.3.horizontal.decrease.circle")
                } else {
                    ContentUnavailableView("Aucun paiement", systemImage: "line.3.horizontal.decrease.circle")
                }
            }
        }
    }
}

/// En-tête d'un jour : date et totaux du jour.
private struct EnTeteJour: View {
    let jour: Date
    let mouvements: [Mouvement]

    private func total(_ type: TypeMouvement) -> Double {
        mouvements.filter { $0.type == type }.reduce(0) { $0 + $1.montant }
    }

    var body: some View {
        HStack {
            Text(jour.libelleJour)
            Spacer()
            let dettes = total(.dette), paiements = total(.paiement)
            if dettes > 0 {
                Label(dettes.mru, systemImage: "cart.fill").foregroundStyle(Color.dette)
            }
            if paiements > 0 {
                Label(paiements.mru, systemImage: "banknote.fill").foregroundStyle(Color.paiement)
            }
        }
        .font(.footnote.weight(.semibold).monospacedDigit())
    }
}

#Preview {
    ActiviteView()
        .modelContainer(DonneesExemple.conteneur())
}
