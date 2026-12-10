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

    /// Montants ajoutés d'une touche.
    private let montantsRapides: [Double] = [100, 200, 500, 1_000, 5_000]

    /// Suggestions de note selon le type de mouvement.
    private var suggestions: [String] {
        switch type {
        case .dette:
            [String.local("Pain"), String.local("Lait"), String.local("Riz"), String.local("Sucre"),
             String.local("Thé"), String.local("Huile"), String.local("Gaz"), String.local("Savon")]
        case .paiement:
            [String.local("Espèces"), String.local("Bankily"), String.local("Masrvi"), String.local("Sedad")]
        }
    }

    /// Montant saisi (accepte la virgule et les espaces).
    private var montant: Double? {
        let nettoye = montantTexte.chiffresLatins
            .replacingOccurrences(of: ",", with: ".")
            .filter { !$0.isWhitespace }
        return Double(nettoye)
    }

    private var montantValide: Bool {
        (montant ?? 0) > 0
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    zoneMontant
                    carteDetails
                }
                .padding()
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color(.systemGroupedBackground))
            .navigationTitle(type == .dette ? Text("Nouvelle dette") : Text("Nouveau paiement"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { fermer() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                boutonValider
            }
            .onAppear { montantActif = true }
        }
    }

    // MARK: - Montant

    private var zoneMontant: some View {
        VStack(spacing: 14) {
            Label(type == .dette ? "Pris à crédit par \(client.nom)" as LocalizedStringKey : "Remboursé par \(client.nom)", systemImage: type.icone)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(type.couleur)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(type.couleur.opacity(0.12), in: .capsule)
                .lineLimit(1)

            TextField("0", text: $montantTexte)
                .keyboardType(.decimalPad)
                .focused($montantActif)
                .font(.system(size: 64, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(type.couleur)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.4)
                .lineLimit(1)

            Text("Solde actuel : \(client.solde.mru)")
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)

            // Montants rapides : tiennent tous sur une ligne
            HStack(spacing: 6) {
                ForEach(montantsRapides, id: \.self) { valeur in
                    Button {
                        ajouter(valeur)
                    } label: {
                        Text(verbatim: "+\(valeur.nombreMRU)")
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(type.couleur)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(type.couleur.opacity(0.12), in: .capsule)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
        }
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
        .background(Color.fondCarte, in: .rect(cornerRadius: 24))
    }

    // MARK: - Note et date

    private var carteDetails: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Note (facultatif)", systemImage: "square.and.pencil")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            TextField("Exemple : pain + lait", text: $note)
                .font(.body)
                .padding(12)
                .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 12))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(suggestions, id: \.self) { suggestion in
                        BoutonPuce(titre: suggestion, couleur: .secondary) {
                            note = note.isEmpty ? suggestion : "\(note) + \(suggestion.lowercased(with: .app))"
                        }
                    }
                }
            }
            .scrollClipDisabled()

            Divider()

            DatePicker(selection: $date) {
                Label("Date", systemImage: "calendar")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .background(Color.fondCarte, in: .rect(cornerRadius: 24))
    }

    // MARK: - Validation

    private var boutonValider: some View {
        Button(action: valider) {
            Group {
                if montantValide, let montant {
                    Label("Valider \(montant.mru)", systemImage: "checkmark")
                } else {
                    Label("Valider", systemImage: "checkmark")
                }
            }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.roundedRectangle(radius: 18))
        .tint(type.couleur)
        .disabled(!montantValide)
        .padding(.horizontal)
        .padding(.top, 10)
        .padding(.bottom, 8)
        // Fond plein : le contenu ne transparaît pas sous le bouton
        .background(Color(.systemGroupedBackground))
    }

    /// Ajoute un montant rapide au montant déjà saisi.
    private func ajouter(_ valeur: Double) {
        let total = (montant ?? 0) + valeur
        montantTexte = total.rounded() == total ? String(Int(total)) : String(total)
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
