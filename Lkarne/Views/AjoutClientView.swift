import SwiftUI
import SwiftData

/// Feuille d'ajout ou de modification d'un client ou d'un fournisseur.
struct AjoutClientView: View {
    @Environment(\.modelContext) private var contexte
    @Environment(\.dismiss) private var fermer

    /// Client à modifier (nil = nouveau).
    private let client: Client?
    private let fournisseur: Bool

    @State private var nom: String
    @State private var telephone: String
    @State private var plafondTexte: String
    @State private var confirmationSuppression = false
    @FocusState private var nomActif: Bool

    /// Appelé avec le nouveau client juste après sa création.
    private let cree: ((Client) -> Void)?
    /// Supprime le client modifié (bouton rouge en bas ; nil = pas de bouton).
    private let supprimer: (() -> Void)?

    init(client: Client? = nil, fournisseur: Bool = false, cree: ((Client) -> Void)? = nil, supprimer: (() -> Void)? = nil) {
        self.client = client
        self.cree = cree
        self.supprimer = supprimer
        self.fournisseur = client?.estFournisseur ?? fournisseur
        _nom = State(initialValue: client?.nom ?? "")
        _telephone = State(initialValue: client?.telephone ?? "")
        let plafond = client?.plafond ?? 0
        _plafondTexte = State(initialValue: plafond > 0 ? String(Int(plafond)) : "")
    }

    private var nomPropre: String {
        nom.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Plafond saisi (0 si vide).
    private var plafond: Double {
        max(plafondTexte.montantSaisi ?? 0, 0)
    }

    private var titre: LocalizedStringKey {
        if client != nil { return "Modifier" }
        return fournisseur ? "Nouveau fournisseur" : "Nouveau client"
    }

    var body: some View {
        NavigationStack {
            Form {
                // Aperçu de l'avatar
                Section {
                    Avatar(nom: nomPropre, taille: 64)
                        .frame(maxWidth: .infinity)
                        .animation(.snappy, value: nomPropre)
                }
                .listRowBackground(Color.clear)

                Section {
                    TextField(fournisseur ? "Nom du fournisseur" : "Nom du client", text: $nom)
                        .textContentType(.name)
                        .textInputAutocapitalization(.words)
                        .focused($nomActif)
                    TextField("Téléphone (facultatif)", text: $telephone)
                        .textContentType(.telephoneNumber)
                        .keyboardType(.phonePad)
                }

                if !fournisseur {
                    Section {
                        HStack {
                            Label("Plafond de crédit", systemImage: "gauge.with.needle")
                                .lineLimit(1)
                                .layoutPriority(1)
                            Spacer()
                            TextField("Aucun", text: $plafondTexte)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: 90)
                            if plafond > 0 {
                                Text("MRU")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } footer: {
                        Text("Le maximum que ce client peut devoir. L'app vous prévient avant de le dépasser. Laissez vide pour ne pas limiter.")
                    }
                }

                if let client, supprimer != nil {
                    Section {
                        Button(role: .destructive) {
                            confirmationSuppression = true
                        } label: {
                            Label(client.estFournisseur ? "Supprimer ce fournisseur" : "Supprimer ce client", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle(titre)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { fermer() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(client == nil ? "Ajouter" : "Enregistrer", action: enregistrer)
                        .disabled(nomPropre.isEmpty)
                }
            }
            .onAppear {
                if client == nil { nomActif = true }
            }
            .confirmationDialog(
                Text("Supprimer \(nomPropre) ?"),
                isPresented: $confirmationSuppression,
                titleVisibility: .visible
            ) {
                Button("Supprimer définitivement", role: .destructive) {
                    supprimer?()
                }
            } message: {
                Text("Toutes ses dettes et tous ses paiements seront effacés. C'est irréversible.")
            }
        }
        .presentationDetents(fournisseur ? [.medium] : [.large])
    }

    private func enregistrer() {
        let numero = telephone.trimmingCharacters(in: .whitespacesAndNewlines)
        if let client {
            client.nom = nomPropre
            client.telephone = numero
            client.plafond = fournisseur ? 0 : plafond
        } else {
            let nouveau = Client(nom: nomPropre, telephone: numero, plafond: fournisseur ? 0 : plafond, estFournisseur: fournisseur)
            contexte.insert(nouveau)
            cree?(nouveau)
        }
        fermer()
    }
}

#Preview("Client") {
    AjoutClientView()
        .modelContainer(for: [Client.self, Mouvement.self], inMemory: true)
}

#Preview("Fournisseur") {
    AjoutClientView(fournisseur: true)
        .modelContainer(for: [Client.self, Mouvement.self], inMemory: true)
}
