import SwiftUI
import SwiftData

/// Feuille d'ajout d'un client : nom obligatoire, téléphone facultatif.
struct AjoutClientView: View {
    @Environment(\.modelContext) private var contexte
    @Environment(\.dismiss) private var fermer

    @State private var nom = ""
    @State private var telephone = ""
    @FocusState private var nomActif: Bool

    private var nomPropre: String {
        nom.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                // Aperçu de l'avatar du client
                Section {
                    Avatar(nom: nomPropre, taille: 64)
                        .frame(maxWidth: .infinity)
                        .animation(.snappy, value: nomPropre)
                }
                .listRowBackground(Color.clear)

                Section {
                    TextField("Nom du client", text: $nom)
                        .textContentType(.name)
                        .textInputAutocapitalization(.words)
                        .focused($nomActif)
                    TextField("Téléphone (facultatif)", text: $telephone)
                        .textContentType(.telephoneNumber)
                        .keyboardType(.phonePad)
                }
            }
            .navigationTitle("Nouveau client")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { fermer() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ajouter", action: ajouter)
                        .disabled(nomPropre.isEmpty)
                }
            }
            .onAppear { nomActif = true }
        }
        .presentationDetents([.medium])
    }

    private func ajouter() {
        let client = Client(
            nom: nomPropre,
            telephone: telephone.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        contexte.insert(client)
        fermer()
    }
}

#Preview {
    AjoutClientView()
        .modelContainer(for: [Client.self, Mouvement.self], inMemory: true)
}
