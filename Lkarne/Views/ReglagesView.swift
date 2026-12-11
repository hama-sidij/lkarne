import SwiftUI
import SwiftData
import UniformTypeIdentifiers

/// Onglet Réglages : compte, boutique, sauvegarde, exports et langue.
struct ReglagesView: View {
    /// Fichier .lkarne ouvert depuis WhatsApp, Fichiers… (proposé à la restauration).
    var fichierRecu: Binding<URL?> = .constant(nil)

    @Environment(\.modelContext) private var contexte
    @Query private var clients: [Client]
    @Query private var mouvements: [Mouvement]

    @AppStorage(Boutique.cleNom) private var nomBoutique = ""
    @AppStorage(Boutique.cleTelephone) private var telephoneBoutique = ""
    @AppStorage(Boutique.cleDerniereSauvegarde) private var derniereSauvegarde: Double = 0
    @AppStorage(Langue.cleStockage) private var langue: Langue = .systeme

    // Compte et code secret
    @AppStorage(Securite.cleTelephone) private var telephoneCompte = ""
    @AppStorage(Securite.cleFaceID) private var faceID = true
    @State private var codeActif = Securite.aUnCode
    @State private var creationCompte: CreationCompteView.Etape?

    // Restauration
    @State private var choixFichierOuvert = false
    @State private var sauvegardeARestaurer: Sauvegarde?
    // Messages
    @State private var message: Message?

    var body: some View {
        NavigationStack {
            List {
                enTete
                sectionCompte
                sectionBoutique
                sectionSauvegarde
                sectionExports
                sectionLangue
                sectionAPropos
            }
            .navigationTitle("Réglages")
            .sheet(item: $creationCompte, onDismiss: { codeActif = Securite.aUnCode }) { etape in
                CreationCompteView(etapeDepart: etape, libelleQuitter: "Annuler") {
                    creationCompte = nil
                }
            }
            // Choisir un fichier de sauvegarde à restaurer
            .fileImporter(isPresented: $choixFichierOuvert, allowedContentTypes: [.carnetLkarne, .json]) { resultat in
                ouvrir(resultat)
            }
            .onChange(of: fichierRecu.wrappedValue, initial: true) {
                guard let url = fichierRecu.wrappedValue else { return }
                fichierRecu.wrappedValue = nil
                ouvrirFichier(url)
            }
            .alert(
                "Remplacer le carnet ?",
                isPresented: Binding(get: { sauvegardeARestaurer != nil }, set: { if !$0 { sauvegardeARestaurer = nil } }),
                presenting: sauvegardeARestaurer
            ) { sauvegarde in
                Button("Remplacer", role: .destructive) {
                    restaurer(sauvegarde)
                }
                Button("Annuler", role: .cancel) {}
            } message: { sauvegarde in
                Text("Sauvegarde du \(GenerateurPDF.dateCourte(sauvegarde.dateExport)) : \(sauvegarde.clients.count) clients et \(sauvegarde.nombreMouvements) opérations. Tout ce qui est noté aujourd'hui dans le carnet sera remplacé.")
            }
            .alert(
                message?.titre ?? "",
                isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } }),
                presenting: message
            ) { _ in
                Button("OK") {}
            } message: { message in
                Text(verbatim: message.texte)
            }
        }
    }

    // MARK: - Sections

    private var enTete: some View {
        Section {
            HStack(spacing: 14) {
                Image("Logo")
                    .resizable()
                    .frame(width: 60, height: 60)
                    .clipShape(.rect(cornerRadius: 14))
                    .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
                VStack(alignment: .leading, spacing: 3) {
                    Group {
                        if nomBoutique.trimmingCharacters(in: .whitespaces).isEmpty {
                            Text("Ma boutique")
                        } else {
                            Text(verbatim: nomBoutique)
                        }
                    }
                    .font(.title3.weight(.bold))
                    Text("\(clients.count) clients · \(mouvements.count) opérations")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 6)
        }
    }

    private var sectionCompte: some View {
        Section {
            if telephoneCompte.isEmpty {
                Button {
                    creationCompte = .numero
                } label: {
                    LigneAction(titre: "Créer mon compte", detail: "Votre numéro et un code secret", icone: "person.crop.circle.badge.plus", couleur: .indigo)
                }
            } else {
                LabeledContent {
                    Text(verbatim: "+222 " + telephoneCompte)
                        .environment(\.layoutDirection, .leftToRight)
                } label: {
                    Label { Text("Mon numéro") } icon: { IconeReglage(nom: "person.crop.circle.fill", couleur: .indigo) }
                }
            }

            Toggle(isOn: Binding(
                get: { codeActif },
                set: { actif in
                    if actif {
                        creationCompte = telephoneCompte.isEmpty ? .numero : .code
                    } else {
                        Securite.supprimerCode()
                        codeActif = false
                    }
                }
            )) {
                Label { Text("Code à l'ouverture") } icon: { IconeReglage(nom: "lock.fill", couleur: .gray) }
            }

            if codeActif {
                if let biometrie = Securite.nomBiometrie {
                    Toggle(isOn: $faceID) {
                        Label { Text(verbatim: biometrie) } icon: { IconeReglage(nom: "faceid", couleur: .green) }
                    }
                }
                Button {
                    creationCompte = .code
                } label: {
                    LigneAction(titre: "Changer le code", icone: "key.fill", couleur: .orange)
                }
            }
        } header: {
            Text("Compte et sécurité")
        } footer: {
            Text("Si vous oubliez le code, il faudra réinstaller l'app et restaurer une sauvegarde : envoyez-vous des copies.")
        }
    }

    private var sectionBoutique: some View {
        Section {
            LabeledContent {
                TextField("Ex. : Boutique Salem", text: $nomBoutique)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.words)
            } label: {
                Label { Text("Nom") } icon: { IconeReglage(nom: "storefront.fill", couleur: .lkVert) }
            }
            LabeledContent {
                TextField("Facultatif", text: $telephoneBoutique)
                    .multilineTextAlignment(.trailing)
                    .keyboardType(.phonePad)
            } label: {
                Label { Text("Téléphone") } icon: { IconeReglage(nom: "phone.fill", couleur: .green) }
            }
        } header: {
            Text("Boutique")
        } footer: {
            Text("Apparaissent en haut des relevés et des rapports PDF.")
        }
    }

    private var sectionSauvegarde: some View {
        Section {
            etatSauvegarde

            Button {
                envoyerSauvegarde()
            } label: {
                LigneAction(titre: "Envoyer une copie", detail: "WhatsApp, e-mail…", icone: "paperplane.fill", couleur: .blue)
            }

            Button {
                choixFichierOuvert = true
            } label: {
                LigneAction(titre: "Restaurer une sauvegarde", icone: "arrow.counterclockwise", couleur: .orange)
            }
        } header: {
            Text("Sauvegarde")
        } footer: {
            Text("Deux fichiers partent : un PDF à lire et le fichier L'karne qui garde tout. Sur un nouveau téléphone, touchez ce fichier et ouvrez-le avec L'karne.")
        }
    }

    /// Date de la dernière sauvegarde, en orange si elle date de plus d'une semaine.
    private var etatSauvegarde: some View {
        let date = derniereSauvegarde > 0 ? Date(timeIntervalSince1970: derniereSauvegarde) : nil
        let aJour = date.map { Date.now.timeIntervalSince($0) < 7 * 24 * 3600 } ?? false
        return HStack(spacing: 14) {
            Image(systemName: aJour ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                .font(.title2)
                .foregroundStyle(aJour ? Color.paiement : Color.orange)
                .frame(width: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(aJour ? "Carnet sauvegardé" : "Pensez à sauvegarder")
                    .font(.subheadline.weight(.semibold))
                Group {
                    if let date {
                        Text("Dernière sauvegarde : \(date.formatted(.relative(presentation: .named).locale(.app)))")
                    } else {
                        Text("Aucune sauvegarde pour l'instant")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private var sectionExports: some View {
        Section {
            Button {
                exporter { try FichierExport.ecrire(ExportCSV.mouvements(de: clients), nom: FichierExport.nom("Lkarne-" + String.local("operations"), extension: "csv")) }
            } label: {
                LigneAction(titre: "Tableau Excel", detail: "Toutes les dettes et tous les paiements", icone: "tablecells.fill", couleur: .green)
            }
            Button {
                exporter { try GenerateurPDF.rapport(clients: clients.filter { !$0.estFournisseur }) }
            } label: {
                LigneAction(titre: "Rapport PDF", detail: "Chaque client et son solde", icone: "doc.richtext.fill", couleur: .red)
            }
        } header: {
            Text("Exporter")
        }
    }

    private var sectionLangue: some View {
        Section {
            Picker(selection: $langue) {
                ForEach(Langue.allCases) { choix in
                    Text(verbatim: choix.nom).tag(choix)
                }
            } label: {
                Label { Text("Langue") } icon: { IconeReglage(nom: "globe", couleur: .indigo) }
            }
            .onChange(of: langue) {
                langue.appliquerAuSysteme()
            }
        }
    }

    private var sectionAPropos: some View {
        Section {
            LabeledContent {
                Text(verbatim: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
            } label: {
                Label { Text("Version") } icon: { IconeReglage(nom: "info", couleur: .gray) }
            }
        } footer: {
            Text("Vos données restent sur votre téléphone.")
        }
    }

    // MARK: - Actions

    private func donneesSauvegarde() throws -> Data {
        try Sauvegarde(clients: clients, boutique: nomBoutique).encoder()
    }

    private func envoyerSauvegarde() {
        do {
            // Un PDF lisible par tous, puis le fichier qui permet de tout restaurer
            let pdf = try GenerateurPDF.rapport(clients: clients.filter { !$0.estFournisseur })
            let copie = try FichierExport.ecrire(
                donneesSauvegarde(),
                nom: FichierExport.nom("Lkarne-" + String.local("sauvegarde"), extension: "lkarne"),
                nouveauLot: false
            )
            partager(pdf, copie) { envoye in
                if envoye { sauvegardeReussie() }
            }
        } catch {
            message = Message(titre: String.local("Sauvegarde impossible"), texte: error.localizedDescription)
        }
    }

    private func exporter(_ creer: () throws -> URL) {
        do {
            partager(try creer())
        } catch {
            message = Message(titre: String.local("Export impossible"), texte: error.localizedDescription)
        }
    }

    private func sauvegardeReussie() {
        Boutique.noterSauvegarde()
        message = Message(titre: String.local("Carnet sauvegardé"), texte: String.local("Gardez ce fichier : il permet de tout retrouver sur un autre téléphone."))
    }

    private func ouvrir(_ resultat: Result<URL, Error>) {
        do {
            ouvrirFichier(try resultat.get())
        } catch {
            message = Message(titre: String.local("Restauration impossible"), texte: error.localizedDescription)
        }
    }

    /// Lit un fichier de sauvegarde et demande confirmation avant de remplacer le carnet.
    private func ouvrirFichier(_ url: URL) {
        do {
            let acces = url.startAccessingSecurityScopedResource()
            defer { if acces { url.stopAccessingSecurityScopedResource() } }
            sauvegardeARestaurer = try Sauvegarde.lire(Data(contentsOf: url))
        } catch {
            message = Message(titre: String.local("Restauration impossible"), texte: error.localizedDescription)
        }
    }

    private func restaurer(_ sauvegarde: Sauvegarde) {
        do {
            try sauvegarde.restaurer(dans: contexte)
            if nomBoutique.isEmpty { nomBoutique = sauvegarde.boutique }
            message = Message(titre: String.local("Carnet restauré"), texte: String.local("\(sauvegarde.clients.count) clients ont été récupérés."))
        } catch {
            message = Message(titre: String.local("Restauration impossible"), texte: error.localizedDescription)
        }
    }
}

/// Message d'information ou d'erreur.
private struct Message {
    let titre: String
    let texte: String
}

/// Petite icône blanche sur carré coloré, comme dans les Réglages d'iOS.
struct IconeReglage: View {
    let nom: String
    let couleur: Color

    var body: some View {
        Image(systemName: nom)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 29, height: 29)
            .background(couleur.gradient, in: .rect(cornerRadius: 7))
    }
}

/// Ligne-bouton avec icône, titre et explication.
private struct LigneAction: View {
    let titre: LocalizedStringKey
    var detail: LocalizedStringKey?
    let icone: String
    let couleur: Color

    var body: some View {
        HStack(spacing: 14) {
            IconeReglage(nom: icone, couleur: couleur)
            VStack(alignment: .leading, spacing: 1) {
                Text(titre)
                    .foregroundStyle(Color.primary)
                if let detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                }
            }
            Spacer()
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .contentShape(.rect)
    }
}

#Preview {
    ReglagesView()
        .modelContainer(DonneesExemple.conteneur())
}
