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
    @State private var alertePlafond = false
    @FocusState private var montantActif: Bool

    private var fournisseur: Bool { client.estFournisseur }

    /// Solde du client si la dette est validée.
    private var nouveauSolde: Double {
        client.solde + (montant ?? 0)
    }

    /// Cette dette fait passer le client au-dessus de son plafond.
    private var depassePlafond: Bool {
        type == .dette && !fournisseur && client.plafond > 0 && nouveauSolde > client.plafond
    }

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
        montantTexte.montantSaisi
    }

    /// Montant enregistré : un paiement ne dépasse jamais ce que le client doit
    /// (le surplus est de la monnaie, rendue à la main).
    private var montantRetenu: Double? {
        guard let montant else { return nil }
        return type == .paiement ? min(montant, max(client.solde, 0)) : montant
    }

    /// Monnaie à rendre quand le client donne plus que ce qu'il doit.
    private var monnaie: Double {
        guard type == .paiement, let montant else { return 0 }
        return max(montant - max(client.solde, 0), 0)
    }

    private var montantValide: Bool {
        (montantRetenu ?? 0) > 0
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
            .navigationTitle(titre)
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
            .alert("Plafond dépassé", isPresented: $alertePlafond) {
                Button("Valider quand même", role: .destructive, action: enregistrer)
                Button("Annuler", role: .cancel) {}
            } message: {
                Text("Avec cette dette, \(client.nom) devra \(nouveauSolde.mru), plus que son plafond de \(client.plafond.mru).")
            }
            .sensoryFeedback(.warning, trigger: alertePlafond) { _, ouverte in ouverte }
        }
    }

    private var titre: Text {
        switch type {
        case .dette: fournisseur ? Text("Nouvel achat") : Text("Nouvelle dette")
        case .paiement: Text("Nouveau paiement")
        }
    }

    private var etiquette: LocalizedStringKey {
        switch (type, fournisseur) {
        case (.dette, false): "Pris à crédit par \(client.nom)"
        case (.paiement, false): "Remboursé par \(client.nom)"
        case (.dette, true): "Acheté à crédit chez \(client.nom)"
        case (.paiement, true): "Payé à \(client.nom)"
        }
    }

    // MARK: - Montant

    private var zoneMontant: some View {
        VStack(spacing: 14) {
            Label(etiquette, systemImage: type.icone)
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

            if depassePlafond {
                Label("Dépasse le plafond de \(client.plafond.mru)", systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.orange.opacity(0.12), in: .capsule)
                    .transition(.scale.combined(with: .opacity))
            }

            if monnaie > 0 {
                Label("Monnaie à rendre : \(monnaie.mru)", systemImage: "arrow.uturn.backward.circle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.blue)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.blue.opacity(0.12), in: .capsule)
                    .transition(.scale.combined(with: .opacity))
            }

            // Paiement de tout le solde en une touche
            if type == .paiement && client.solde > 0 {
                Button {
                    montantTexte = client.solde.rounded() == client.solde ? String(Int(client.solde)) : String(client.solde)
                } label: {
                    Label("Tout payé : \(client.solde.mru)", systemImage: "checkmark.seal.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(Color.paiement.gradient, in: .capsule)
                }
                .buttonStyle(.plain)
            }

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
        .animation(.snappy, value: depassePlafond)
        .animation(.snappy, value: monnaie > 0)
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
                if montantValide, let montantRetenu {
                    Label("Valider \(montantRetenu.mru)", systemImage: "checkmark")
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

    /// Demande confirmation si le plafond est dépassé.
    private func valider() {
        if depassePlafond {
            alertePlafond = true
        } else {
            enregistrer()
        }
    }

    private func enregistrer() {
        guard let montant = montantRetenu, montant > 0 else { return }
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
