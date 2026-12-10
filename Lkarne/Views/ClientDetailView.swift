import SwiftUI
import SwiftData

/// Fiche d'un client : solde, boutons Dette / Paiement, contact et historique par jour.
struct ClientDetailView: View {
    @Environment(\.modelContext) private var contexte
    @Environment(\.openURL) private var ouvrirURL
    @Environment(\.dismiss) private var retour
    let client: Client

    /// Type de mouvement en cours d'ajout (ouvre la feuille).
    @State private var typeAjout: TypeMouvement?
    @State private var modificationOuverte = false
    /// Opérations à effacer après confirmation.
    @State private var aEffacer: [Mouvement] = []

    private var fournisseur: Bool { client.estFournisseur }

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
                    CarteVide(icone: "text.book.closed", texte: fournisseur ? "Aucun achat ni paiement pour l'instant. Utilisez les boutons ci-dessus." : "Aucune dette ni paiement pour l'instant. Utilisez les boutons ci-dessus.")
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } else {
                let restes = client.resteParDette
                ForEach(jours, id: \.jour) { groupe in
                    Section {
                        ForEach(groupe.mouvements) { mouvement in
                            LigneMouvement(mouvement: mouvement, heureSeule: true, reste: restes[mouvement.persistentModelID])
                        }
                        .onDelete { positions in
                            aEffacer = positions.map { groupe.mouvements[$0] }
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
            ToolbarItem(placement: .primaryAction) {
                Button("Modifier") {
                    modificationOuverte = true
                }
            }
        }
        .sheet(item: $typeAjout) { type in
            AjoutMouvementView(client: client, type: type)
        }
        .confirmationDialog(
            Text("Effacer cette opération ?"),
            isPresented: Binding(get: { !aEffacer.isEmpty }, set: { if !$0 { aEffacer = [] } }),
            titleVisibility: .visible
        ) {
            Button("Effacer", role: .destructive) {
                supprimer(aEffacer)
                aEffacer = []
            }
        } message: {
            Text("Le solde sera recalculé. À utiliser seulement en cas d'erreur.")
        }
        .sheet(isPresented: $modificationOuverte) {
            AjoutClientView(client: client, supprimer: {
                // Ferme la feuille et la fiche, puis efface le client
                modificationOuverte = false
                retour()
                let aEffacer = client
                Task {
                    try? await Task.sleep(for: .milliseconds(500))
                    contexte.delete(aEffacer)
                }
            })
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

            if !fournisseur && client.plafond > 0 {
                cartePlafond
            }

            HStack(spacing: 12) {
                BoutonAction(
                    titre: fournisseur ? "Achat" : "Dette",
                    sousTitre: fournisseur ? "Je prends à crédit" : "Il prend à crédit",
                    icone: "cart.fill",
                    couleur: .dette
                ) {
                    typeAjout = .dette
                }
                // Rien à payer tant qu'il ne doit rien
                BoutonAction(
                    titre: "Paiement",
                    sousTitre: fournisseur ? "Je rembourse" : "Il rembourse",
                    icone: "banknote.fill",
                    couleur: .paiement
                ) {
                    typeAjout = .paiement
                }
                .disabled(client.solde <= 0)
            }

            // Raccourcis façon fiche Contacts : grisés quand ils ne servent pas
            HStack(spacing: 10) {
                let appel = client.telephone.isEmpty ? nil : URL(string: "tel:\(client.telephone.chiffresLatins.filter(\.isNumber))")
                BoutonRaccourci(titre: "Appeler", icone: "phone.fill", actif: appel != nil) {
                    if let appel { ouvrirURL(appel) }
                }
                BoutonRaccourci(titre: "WhatsApp", icone: "message.fill", actif: lienWhatsApp != nil && (fournisseur || client.solde > 0)) {
                    if let lienWhatsApp { ouvrirURL(lienWhatsApp) }
                }
                BoutonRaccourci(titre: "Relevé", icone: "doc.text.fill", actif: !client.mouvements.isEmpty, action: envoyerReleve)
                if !fournisseur {
                    ShareLink(item: messageRappel, preview: SharePreview(Text("Rappel pour \(client.nom)"))) {
                        ContenuRaccourci(titre: "Rappel", icone: "bell.fill", actif: client.solde > 0)
                    }
                    .buttonStyle(.plain)
                    .disabled(client.solde <= 0)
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
                if fournisseur {
                    Text("Acheté : \(client.totalDettes.mru)")
                } else {
                    Text("Pris : \(client.totalDettes.mru)")
                }
                Text("Payé : \(client.totalPaiements.mru)")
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

    /// Jauge du plafond de crédit : vert, orange à 80 %, rouge au-delà.
    private var cartePlafond: some View {
        let ratio = client.solde / client.plafond
        let couleur: Color = ratio > 1 ? .dette : (ratio >= 0.8 ? .orange : .paiement)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Plafond : \(client.plafond.mru)", systemImage: "gauge.with.needle")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(verbatim: "\(Int((max(ratio, 0) * 100).rounded())) %")
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(couleur)
            }
            ProgressView(value: min(max(ratio, 0), 1))
                .tint(couleur)
            Group {
                if ratio > 1 {
                    Text("Dépasse le plafond de \((client.solde - client.plafond).mru)")
                } else {
                    Text("Peut encore prendre \((client.plafond - max(client.solde, 0)).mru)")
                }
            }
            .font(.footnote.weight(.medium))
            .foregroundStyle(ratio > 1 ? Color.dette : Color.secondary)
        }
        .padding(16)
        .background(Color.fondCarte, in: .rect(cornerRadius: 20))
        .onTapGesture { modificationOuverte = true }
    }

    private var libelleSolde: LocalizedStringKey {
        if fournisseur {
            if client.solde > 0 { return "Vous lui devez" }
            if client.solde < 0 { return "Avance payée" }
            return "Vous ne lui devez rien"
        }
        if client.solde > 0 { return "Doit à la boutique" }
        if client.solde < 0 { return "Payé d'avance" }
        return client.mouvements.isEmpty ? "Ne doit rien" : "Tout est payé"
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
        // Pour un fournisseur : simple ouverture de la conversation
        if !fournisseur {
            composants?.queryItems = [URLQueryItem(name: "text", value: messageRappel)]
        }
        return composants?.url
    }

    /// Crée le relevé PDF du client et ouvre le partage (WhatsApp…).
    private func envoyerReleve() {
        if let url = try? GenerateurPDF.releve(de: client) {
            partager(url)
        }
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
    let sousTitre: LocalizedStringKey
    let icone: String
    let couleur: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Label(titre, systemImage: icone)
                    .font(.headline)
                Text(sousTitre)
                    .font(.caption.weight(.medium))
                    .opacity(0.85)
            }
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.borderedProminent)
        .tint(couleur)
        .buttonBorderShape(.roundedRectangle(radius: 16))
    }
}

/// Raccourci carré (appeler, WhatsApp, relevé, rappel).
private struct BoutonRaccourci: View {
    let titre: LocalizedStringKey
    let icone: String
    let actif: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ContenuRaccourci(titre: titre, icone: icone, actif: actif)
        }
        .buttonStyle(.plain)
        .disabled(!actif)
    }
}

/// Icône et titre d'un raccourci.
private struct ContenuRaccourci: View {
    let titre: LocalizedStringKey
    let icone: String
    let actif: Bool

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: icone)
                .font(.system(size: 18, weight: .semibold))
                .frame(height: 22)
            Text(titre)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(actif ? Color.lkVert : Color.secondary.opacity(0.5))
        .frame(maxWidth: .infinity)
        .padding(.vertical, 11)
        .background(Color.fondCarte, in: .rect(cornerRadius: 16))
        .contentShape(.rect)
    }
}

#Preview {
    let conteneur = DonneesExemple.conteneur()
    NavigationStack {
        ClientDetailView(client: DonneesExemple.premierClient(dans: conteneur))
    }
    .modelContainer(conteneur)
}
