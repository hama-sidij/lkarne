import SwiftUI
import SwiftData

/// Fiche d'un client : solde, boutons Dette / Paiement et historique.
struct ClientDetailView: View {
    @Environment(\.modelContext) private var contexte
    let client: Client

    /// Type de mouvement en cours d'ajout (ouvre la feuille).
    @State private var typeAjout: TypeMouvement?

    /// Historique du plus récent au plus ancien.
    private var historique: [Mouvement] {
        client.mouvements.sorted { $0.date > $1.date }
    }

    var body: some View {
        List {
            Section {
                enTete
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())

            Section("Historique") {
                if historique.isEmpty {
                    Text("Aucune dette ni paiement pour l'instant.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(historique) { mouvement in
                        LigneMouvement(mouvement: mouvement)
                    }
                    .onDelete(perform: supprimer)
                }
            }
        }
        .navigationTitle(client.nom)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Rappel visible seulement si le client doit de l'argent
            if client.solde > 0 {
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(
                        item: messageRappel,
                        preview: SharePreview("Rappel pour \(client.nom)")
                    ) {
                        Label("Envoyer un rappel", systemImage: "bell.badge")
                    }
                }
            }
        }
        .sheet(item: $typeAjout) { type in
            AjoutMouvementView(client: client, type: type)
        }
    }

    /// Message envoyé par WhatsApp, SMS… via la feuille de partage.
    private var messageRappel: String {
        "Salam \(client.nom), votre solde à la boutique est de \(client.solde.mru). Merci !"
    }

    /// Grand solde et les deux gros boutons d'action.
    private var enTete: some View {
        VStack(spacing: 16) {
            VStack(spacing: 4) {
                Text(libelleSolde)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(abs(client.solde).mru)
                    .font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(client.solde > 0 ? .red : .green)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                if !client.telephone.isEmpty {
                    Label(client.telephone, systemImage: "phone")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 12) {
                BoutonAction(titre: "+ Dette", couleur: .red) {
                    typeAjout = .dette
                }
                BoutonAction(titre: "− Paiement", couleur: .green) {
                    typeAjout = .paiement
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    private var libelleSolde: String {
        if client.solde > 0 { return "Doit à la boutique" }
        if client.solde < 0 { return "Payé d'avance" }
        return "Ne doit rien"
    }

    private func supprimer(_ positions: IndexSet) {
        let aSupprimer = positions.map { historique[$0] }
        for mouvement in aSupprimer {
            client.mouvements.removeAll { $0 == mouvement }
            contexte.delete(mouvement)
        }
    }
}

/// Gros bouton coloré de la fiche client.
private struct BoutonAction: View {
    let titre: String
    let couleur: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(titre)
                .font(.title3.weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
        }
        .buttonStyle(.borderedProminent)
        .tint(couleur)
        .buttonBorderShape(.roundedRectangle(radius: 14))
    }
}

/// Une ligne de l'historique : icône, note, date et montant.
struct LigneMouvement: View {
    let mouvement: Mouvement

    private var estDette: Bool { mouvement.type == .dette }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: estDette ? "cart.fill" : "banknote.fill")
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(estDette ? Color.red : Color.green, in: .circle)

            VStack(alignment: .leading, spacing: 2) {
                Text(mouvement.note.isEmpty ? (estDette ? "Dette" : "Paiement") : mouvement.note)
                    .font(.body)
                    .lineLimit(2)
                // Format lié à la langue de l'app (24 h, en français)
                Text(mouvement.date, format: .dateTime.day().month(.abbreviated).year().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text((estDette ? "+" : "−") + mouvement.montant.mru)
                .font(.callout.weight(.semibold).monospacedDigit())
                .foregroundStyle(estDette ? .red : .green)
        }
    }
}

#Preview {
    let conteneur = DonneesExemple.conteneur()
    NavigationStack {
        ClientDetailView(client: DonneesExemple.premierClient(dans: conteneur))
    }
    .modelContainer(conteneur)
}
