import SwiftUI
import SwiftData

/// Onglet Clients : carnet des clients et carnet des fournisseurs, recherche, ajout et suppression.
struct ClientsListView: View {
    @Environment(\.modelContext) private var contexte
    @Query private var tous: [Client]
    /// Carnet affiché (partagé avec l'accueil, qui peut ouvrir les fournisseurs).
    @AppStorage(Carnet.cleStockage) private var carnet: Carnet = .clients

    @State private var recherche = ""
    @State private var afficherAjout = false
    @State private var aSupprimer: Client?

    private var fournisseurs: Bool { carnet == .fournisseurs }

    /// Clients ou fournisseurs selon le carnet affiché.
    private var clients: [Client] {
        tous.filter { $0.estFournisseur == fournisseurs }
    }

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
            liste
            .navigationTitle(fournisseurs ? "Fournisseurs" : "Clients")
            .navigationDestination(for: Client.self) { client in
                ClientDetailView(client: client)
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        afficherAjout = true
                    } label: {
                        Label(fournisseurs ? "Ajouter un fournisseur" : "Ajouter un client", systemImage: "plus")
                    }
                }
            }
            .confirmationDialog(
                Text("Supprimer \(aSupprimer?.nom ?? "") ?"),
                isPresented: Binding(get: { aSupprimer != nil }, set: { if !$0 { aSupprimer = nil } }),
                titleVisibility: .visible
            ) {
                Button("Supprimer définitivement", role: .destructive) {
                    if let aSupprimer { contexte.delete(aSupprimer) }
                    aSupprimer = nil
                }
            } message: {
                Text("Toutes ses dettes et tous ses paiements seront effacés. C'est irréversible.")
            }
            .sheet(isPresented: $afficherAjout) {
                AjoutClientView(fournisseur: fournisseurs)
            }
        }
    }

    private var liste: some View {
        List {
            if recherche.isEmpty {
                Section {
                    Picker("Carnet", selection: $carnet.animation(.snappy)) {
                        Text("Clients").tag(Carnet.clients)
                        Text("Fournisseurs").tag(Carnet.fournisseurs)
                    }
                    .pickerStyle(.segmented)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            if clients.isEmpty {
                Section {
                    ecranVide
                }
                .listRowBackground(Color.clear)
            } else if recherche.isEmpty {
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
        .listSectionSpacing(.compact)
        .searchable(text: $recherche, prompt: "Nom ou téléphone")
        .overlay {
            if !clients.isEmpty && clientsFiltres.isEmpty {
                ContentUnavailableView.search(text: recherche)
            }
        }
    }

    /// Bandeau : total dû (par les clients, ou aux fournisseurs).
    private var resume: some View {
        let debiteurs = clients.filter { $0.solde > 0 }
        let total = debiteurs.reduce(0) { $0 + $1.solde }
        let couleur = fournisseurs ? Color.orange : Color.dette
        let horsPlafond = clients.filter(\.depassePlafond).count
        return HStack(spacing: 12) {
            Image(systemName: fournisseurs ? "shippingbox.fill" : "person.crop.circle.badge.exclamationmark")
                .font(.title2)
                .foregroundStyle(couleur)
            VStack(alignment: .leading, spacing: 2) {
                if fournisseurs {
                    Text("Vous devez \(total.mru)")
                        .font(.subheadline.weight(.semibold))
                    Text("À \(debiteurs.count) fournisseurs sur \(clients.count)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    Text("\(debiteurs.count) sur \(clients.count) doivent de l'argent")
                        .font(.subheadline.weight(.semibold))
                    Text("Total : \(total.mru)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    if horsPlafond > 0 {
                        Label("\(horsPlafond) au-dessus du plafond", systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.orange)
                    }
                }
            }
            Spacer()
        }
        .padding(14)
        .background(couleur.opacity(0.08), in: .rect(cornerRadius: 16))
    }

    /// Message affiché tant que le carnet est vide.
    private var ecranVide: some View {
        ContentUnavailableView {
            if fournisseurs {
                Label("Aucun fournisseur", systemImage: "shippingbox.fill")
                    .foregroundStyle(Color.lkVert)
            } else {
                Label("Aucun client", systemImage: "book.closed.fill")
                    .foregroundStyle(Color.lkVert)
            }
        } description: {
            if fournisseurs {
                Text("Notez ici ce que vous achetez à crédit chez vos grossistes et ce que vous leur remboursez.")
            } else {
                Text("Ajoutez vos clients pour noter ce qu'ils achètent à crédit et ce qu'ils remboursent, comme dans votre cahier.")
            }
        } actions: {
            Button(fournisseurs ? "Ajouter un fournisseur" : "Ajouter un client") {
                afficherAjout = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
    }

    /// Demande confirmation avant d'effacer le client et tout son historique.
    private func supprimer(_ positions: IndexSet) {
        aSupprimer = positions.first.map { clientsFiltres[$0] }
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
