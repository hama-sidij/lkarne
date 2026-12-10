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
        let chiffres = texte.chiffresLatins.filter(\.isNumber)
        return tries.filter { client in
            client.nom.localizedStandardContains(texte)
                || (!chiffres.isEmpty && client.telephone.chiffresLatins.filter(\.isNumber).contains(chiffres))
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
            if recherche.isEmpty {
                Section {
                    resume
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            }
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

    /// Bandeau : nombre de clients qui doivent et total dû.
    private var resume: some View {
        let debiteurs = clients.filter { $0.solde > 0 }
        let total = debiteurs.reduce(0) { $0 + $1.solde }
        return HStack(spacing: 12) {
            Image(systemName: "person.crop.circle.badge.exclamationmark")
                .font(.title2)
                .foregroundStyle(Color.dette)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(debiteurs.count) sur \(clients.count) doivent de l'argent")
                    .font(.subheadline.weight(.semibold))
                Text("Total : \(total.mru)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(Color.dette.opacity(0.08), in: .rect(cornerRadius: 16))
    }

    /// Écran affiché tant qu'aucun client n'a été ajouté.
    private var ecranVide: some View {
        ContentUnavailableView {
            Label("Aucun client", systemImage: "book.closed.fill")
                .foregroundStyle(Color.lkVert)
        } description: {
            Text("Ajoutez vos clients pour noter ce qu'ils achètent à crédit et ce qu'ils remboursent, comme dans votre cahier.")
        } actions: {
            Button("Ajouter un client") {
                afficherAjout = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
    }

    private func supprimer(_ positions: IndexSet) {
        let aSupprimer = positions.map { clientsFiltres[$0] }
        for client in aSupprimer {
            contexte.delete(client)
        }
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
