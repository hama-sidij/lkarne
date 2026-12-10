import SwiftUI
import SwiftData

/// Une saisie en cours depuis l'accueil : quel client, dette ou paiement.
struct SaisieRapide: Identifiable {
    let client: Client
    let type: TypeMouvement
    var id: PersistentIdentifier { client.persistentModelID }
}

/// Choix du client pour noter une dette ou un paiement sans passer par sa fiche.
struct ChoixClientView: View {
    @Environment(\.dismiss) private var fermer
    @Query private var tous: [Client]

    let type: TypeMouvement
    let choisir: (Client) -> Void

    @State private var recherche = ""
    @State private var ajoutOuvert = false
    @State private var clientCree: Client?

    /// Clients seulement ; pour un paiement, ceux qui doivent quelque chose.
    private var clients: [Client] {
        let texte = recherche.trimmingCharacters(in: .whitespaces)
        return tous
            .filter { !$0.estFournisseur && (type == .dette || $0.solde > 0) }
            .filter { texte.isEmpty || $0.nom.localizedStandardContains(texte) || $0.telephone.contains(texte) }
            .sorted { $0.nom.localizedStandardCompare($1.nom) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            List {
                if type == .dette && recherche.isEmpty {
                    Button {
                        ajoutOuvert = true
                    } label: {
                        Label("Nouveau client", systemImage: "person.crop.circle.badge.plus")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.lkVert)
                    }
                }
                ForEach(clients) { client in
                    Button {
                        choisir(client)
                        fermer()
                    } label: {
                        LigneClient(client: client)
                    }
                    .buttonStyle(.plain)
                }
            }
            .searchable(text: $recherche, placement: .navigationBarDrawer(displayMode: .always), prompt: "Nom ou téléphone")
            .overlay {
                if clients.isEmpty {
                    if !recherche.isEmpty {
                        ContentUnavailableView.search(text: recherche)
                    } else if type == .paiement {
                        ContentUnavailableView("Personne ne vous doit d'argent", systemImage: "checkmark.seal.fill")
                    }
                }
            }
            .navigationTitle(type == .dette ? "Qui prend à crédit ?" : "Qui rembourse ?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { fermer() }
                }
            }
            .sheet(isPresented: $ajoutOuvert, onDismiss: {
                // Le client vient d'être créé : on passe directement à sa dette
                if let clientCree {
                    choisir(clientCree)
                    fermer()
                }
            }) {
                AjoutClientView(cree: { clientCree = $0 })
            }
        }
    }
}
