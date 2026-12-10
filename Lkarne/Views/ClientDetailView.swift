import SwiftUI
import SwiftData

/// Fiche d'un client : solde, boutons Dette / Paiement, contact et historique par jour.
struct ClientDetailView: View {
    @Environment(\.modelContext) private var contexte
    let client: Client

    /// Type de mouvement en cours d'ajout (ouvre la feuille).
    @State private var typeAjout: TypeMouvement?

    /// Historique regroupé par jour, du plus récent au plus ancien.
    private var jours: [(jour: Date, mouvements: [Mouvement])] {
        let calendrier = Calendar.current
        let groupes = Dictionary(grouping: client.mouvements) { calendrier.startOfDay(for: $0.date) }
        return groupes
            .map { (jour: $0.key, mouvements: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.jour > $1.jour }
    }

    var body: some View {
        List {
            Section {
                enTete
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())

            if client.mouvements.isEmpty {
                Section {
                    CarteVide(icone: "text.book.closed", texte: "Aucune dette ni paiement pour l'instant. Utilisez les boutons ci-dessus.")
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } else {
                ForEach(jours, id: \.jour) { groupe in
                    Section {
                        ForEach(groupe.mouvements) { mouvement in
                            LigneMouvement(mouvement: mouvement, heureSeule: true)
                        }
                        .onDelete { positions in
                            supprimer(positions.map { groupe.mouvements[$0] })
                        }
                    } header: {
                        Text(groupe.jour.libelleJour)
                    }
                }
            }
        }
        .listSectionSpacing(.compact)
        .navigationTitle(Text(verbatim: client.nom))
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
        // Petite vibration quand un mouvement est ajouté
        .sensoryFeedback(trigger: client.mouvements.count) { ancien, nouveau in
            nouveau > ancien ? .success : nil
        }
    }

    // MARK: - En-tête

    private var enTete: some View {
        VStack(spacing: 18) {
            VStack(spacing: 8) {
                Avatar(nom: client.nom, taille: 76)
                    .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
                Text(verbatim: client.nom)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                if !client.telephone.isEmpty {
                    Text(verbatim: client.telephone)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            carteSolde

            HStack(spacing: 12) {
                BoutonAction(titre: "Dette", icone: "plus", couleur: .dette) {
                    typeAjout = .dette
                }
                BoutonAction(titre: "Paiement", icone: "minus", couleur: .paiement) {
                    typeAjout = .paiement
                }
            }

            if !client.telephone.isEmpty {
                HStack(spacing: 12) {
                    if let appel = URL(string: "tel:\(client.telephone.chiffresLatins.filter(\.isNumber))") {
                        BoutonContact(titre: "Appeler", icone: "phone.fill", destination: appel)
                    }
                    if client.solde > 0, let whatsapp = lienWhatsApp {
                        BoutonContact(titre: "WhatsApp", icone: "message.fill", destination: whatsapp)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    /// Grande carte colorée avec le solde.
    private var carteSolde: some View {
        VStack(spacing: 6) {
            Text(libelleSolde)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.9))
            Text(abs(client.solde).mru)
                .font(.system(size: 42, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText())
            HStack(spacing: 16) {
                Label(client.totalDettes.mru, systemImage: "arrow.up.right")
                Label(client.totalPaiements.mru, systemImage: "arrow.down.left")
            }
            .font(.caption.weight(.medium).monospacedDigit())
            .foregroundStyle(.white.opacity(0.85))
        }
        .padding(.vertical, 20)
        .padding(.horizontal)
        .frame(maxWidth: .infinity)
        .background(client.couleurSolde.gradient, in: .rect(cornerRadius: 24))
        .animation(.snappy, value: client.solde)
    }

    private var libelleSolde: LocalizedStringKey {
        if client.solde > 0 { return "Doit à la boutique" }
        if client.solde < 0 { return "Payé d'avance" }
        return "Ne doit rien"
    }

    // MARK: - Rappel

    /// Message envoyé par WhatsApp, SMS… via la feuille de partage.
    private var messageRappel: String {
        String.local("Salam \(client.nom), votre solde à la boutique est de \(client.solde.mru). Merci !")
    }

    /// Ouvre directement la conversation WhatsApp du client avec le rappel.
    private var lienWhatsApp: URL? {
        guard let numero = client.numeroInternational else { return nil }
        var composants = URLComponents(string: "https://wa.me/\(numero)")
        composants?.queryItems = [URLQueryItem(name: "text", value: messageRappel)]
        return composants?.url
    }

    private func supprimer(_ aSupprimer: [Mouvement]) {
        for mouvement in aSupprimer {
            client.mouvements.removeAll { $0 == mouvement }
            contexte.delete(mouvement)
        }
    }
}

/// Gros bouton coloré de la fiche client.
private struct BoutonAction: View {
    let titre: LocalizedStringKey
    let icone: String
    let couleur: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(titre, systemImage: icone)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .buttonStyle(.borderedProminent)
        .tint(couleur)
        .buttonBorderShape(.roundedRectangle(radius: 16))
    }
}

/// Bouton secondaire pour appeler ou écrire au client.
private struct BoutonContact: View {
    let titre: LocalizedStringKey
    let icone: String
    let destination: URL

    var body: some View {
        Link(destination: destination) {
            Label(titre, systemImage: icone)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.bordered)
        .tint(.lkVert)
        .buttonBorderShape(.roundedRectangle(radius: 14))
    }
}

#Preview {
    let conteneur = DonneesExemple.conteneur()
    NavigationStack {
        ClientDetailView(client: DonneesExemple.premierClient(dans: conteneur))
    }
    .modelContainer(conteneur)
}
