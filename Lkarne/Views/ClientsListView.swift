import SwiftUI
import SwiftData

/// Onglet Clients : liste triée par nom, recherche, ajout et suppression.
struct ClientsListView: View {
    @Environment(\.modelContext) private var contexte
    @Query private var clients: [Client]

    @State private var recherche = ""
    @State private var afficherAjout = false

    /// Clients triés par nom puis filtrés par la recherche (nom ou téléphone).
    private var clientsFiltres: [Client] {
        let tries = clients.sorted { $0.nom.localizedStandardCompare($1.nom) == .orderedAscending }
        let texte = recherche.trimmingCharacters(in: .whitespaces)
        guard !texte.isEmpty else { return tries }
        let chiffres = texte.filter(\.isNumber)
        return tries.filter { client in
            client.nom.localizedStandardContains(texte)
                || (!chiffres.isEmpty && client.telephone.filter(\.isNumber).contains(chiffres))
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if clients.isEmpty {
                    ecranVide
                } else {
                    liste
                }
            }
            .navigationTitle("Clients")
            .navigationDestination(for: Client.self) { client in
                ClientDetailView(client: client)
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        afficherAjout = true
                    } label: {
                        Label("Ajouter un client", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $afficherAjout) {
                AjoutClientView()
            }
        }
    }

    private var liste: some View {
        List {
            ForEach(clientsFiltres) { client in
                NavigationLink(value: client) {
                    LigneClient(client: client)
                }
            }
            .onDelete(perform: supprimer)
        }
        .searchable(text: $recherche, prompt: "Nom ou téléphone")
        .overlay {
            if clientsFiltres.isEmpty {
                ContentUnavailableView.search(text: recherche)
            }
        }
    }

    /// Écran affiché tant qu'aucun client n'a été ajouté.
    private var ecranVide: some View {
        ContentUnavailableView {
            Label("Aucun client", systemImage: "book.closed")
        } description: {
            Text("Ajoutez vos clients pour noter ce qu'ils achètent à crédit et ce qu'ils remboursent, comme dans votre cahier.")
        } actions: {
            Button("Ajouter un client") {
                afficherAjout = true
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func supprimer(_ positions: IndexSet) {
        let aSupprimer = positions.map { clientsFiltres[$0] }
        for client in aSupprimer {
            contexte.delete(client)
        }
    }
}

/// Une ligne de la liste : nom, téléphone et solde coloré.
struct LigneClient: View {
    let client: Client

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(client.nom)
                    .font(.headline)
                if !client.telephone.isEmpty {
                    Text(client.telephone)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(client.solde.mru)
                .font(.callout.weight(.semibold).monospacedDigit())
                // Rouge si le client doit, vert sinon
                .foregroundStyle(client.solde > 0 ? .red : .green)
        }
        .padding(.vertical, 2)
    }
}

#Preview("Avec clients") {
    ClientsListView()
        .modelContainer(DonneesExemple.conteneur())
}

#Preview("Vide") {
    ClientsListView()
        .modelContainer(for: [Client.self, Mouvement.self], inMemory: true)
}
