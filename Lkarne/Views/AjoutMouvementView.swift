import SwiftUI
import SwiftData

/// Feuille d'ajout d'une dette ou d'un paiement pour un client.
struct AjoutMouvementView: View {
    @Environment(\.modelContext) private var contexte
    @Environment(\.dismiss) private var fermer

    let client: Client
    let type: TypeMouvement

    @State private var montantTexte = ""
    @State private var note = ""
    @State private var date = Date.now
    @FocusState private var montantActif: Bool

    /// Montant saisi (accepte la virgule et les espaces).
    private var montant: Double? {
        let nettoye = montantTexte
            .replacingOccurrences(of: ",", with: ".")
            .filter { !$0.isWhitespace }
        return Double(nettoye)
    }

    private var montantValide: Bool {
        (montant ?? 0) > 0
    }

    private var couleur: Color {
        type == .dette ? .red : .green
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(alignment: .firstTextBaseline) {
                        TextField("0", text: $montantTexte)
                            .keyboardType(.decimalPad)
                            .focused($montantActif)
                            .font(.system(size: 52, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(couleur)
                            .multilineTextAlignment(.trailing)
                            .minimumScaleFactor(0.5)
                        Text("MRU")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text(type == .dette ? "Montant pris à crédit" : "Montant remboursé")
                } footer: {
                    Text("Client : \(client.nom) · solde actuel \(client.solde.mru)")
                }

                Section("Note (facultatif)") {
                    TextField("Exemple : pain + lait", text: $note)
                }

                Section {
                    DatePicker("Date", selection: $date)
                }
            }
            .navigationTitle(type == .dette ? "Nouvelle dette" : "Nouveau paiement")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { fermer() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Valider", action: valider)
                        .disabled(!montantValide)
                }
            }
            .onAppear { montantActif = true }
        }
    }

    private func valider() {
        guard let montant, montant > 0 else { return }
        let mouvement = Mouvement(
            montant: montant,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            date: date,
            type: type
        )
        contexte.insert(mouvement)
        client.mouvements.append(mouvement)
        fermer()
    }
}

#Preview("Dette") {
    let conteneur = DonneesExemple.conteneur()
    AjoutMouvementView(client: DonneesExemple.premierClient(dans: conteneur), type: .dette)
        .modelContainer(conteneur)
}

#Preview("Paiement") {
    let conteneur = DonneesExemple.conteneur()
    AjoutMouvementView(client: DonneesExemple.premierClient(dans: conteneur), type: .paiement)
        .modelContainer(conteneur)
}
