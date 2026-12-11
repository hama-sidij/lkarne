import SwiftUI

// MARK: - Clavier du code secret

/// Quatre points et un pavé numérique, pour créer ou taper le code secret.
struct ClavierCode: View {
    let titre: Text
    var sousTitre: Text?
    @Binding var code: String
    /// Augmente à chaque erreur : fait trembler les points.
    var erreurs = 0
    /// Bouton Face ID en bas à gauche (nil = pas de bouton).
    var biometrie: (() -> Void)?
    /// Pavé grisé (trop d'essais ratés).
    var desactive = false
    let termine: (String) -> Void

    private let lignes = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]]

    var body: some View {
        VStack(spacing: 30) {
            VStack(spacing: 8) {
                titre
                    .font(.title2.weight(.bold))
                if let sousTitre {
                    sousTitre
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.center)

            HStack(spacing: 20) {
                ForEach(0..<4, id: \.self) { index in
                    Circle()
                        .fill(index < code.count ? Color.lkVert : Color.clear)
                        .overlay(Circle().stroke(Color.lkVert, lineWidth: 2))
                        .frame(width: 16, height: 16)
                }
            }
            .modifier(Secousse(animatableData: CGFloat(erreurs)))
            .sensoryFeedback(.error, trigger: erreurs)
            .accessibilityLabel(Text("\(code.count) chiffres sur 4"))

            Grid(horizontalSpacing: 24, verticalSpacing: 16) {
                ForEach(lignes, id: \.self) { ligne in
                    GridRow {
                        ForEach(ligne, id: \.self) { chiffre in
                            touche(chiffre)
                        }
                    }
                }
                GridRow {
                    if let biometrie {
                        Button(action: biometrie) {
                            Image(systemName: "faceid")
                                .font(.system(size: 30))
                                .foregroundStyle(Color.lkVert)
                                .frame(width: 78, height: 78)
                        }
                        .accessibilityLabel(Text(verbatim: Securite.nomBiometrie ?? "Face ID"))
                    } else {
                        Color.clear.frame(width: 78, height: 78)
                    }
                    touche("0")
                    Button {
                        if !code.isEmpty { code.removeLast() }
                    } label: {
                        Image(systemName: "delete.left")
                            .font(.system(size: 26))
                            .foregroundStyle(.primary)
                            .frame(width: 78, height: 78)
                    }
                    .accessibilityLabel(Text("Effacer"))
                }
            }
            // Pavé dans le même sens qu'un téléphone, même en arabe
            .environment(\.layoutDirection, .leftToRight)
            .disabled(desactive)
            .opacity(desactive ? 0.35 : 1)
            .animation(.smooth, value: desactive)
        }
    }

    private func touche(_ chiffre: String) -> some View {
        Button {
            guard code.count < 4 else { return }
            code.append(chiffre)
            if code.count == 4 { termine(code) }
        } label: {
            Text(verbatim: chiffre)
                .font(.system(size: 32, weight: .medium, design: .rounded))
                .foregroundStyle(.primary)
                .frame(width: 78, height: 78)
                .background(Color.fondCarte, in: .circle)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: code)
    }
}

/// Fait trembler une vue de gauche à droite.
private struct Secousse: GeometryEffect {
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 10 * sin(animatableData * .pi * 4), y: 0))
    }
}

// MARK: - Écran verrouillé

/// Écran affiché à l'ouverture quand un code secret est enregistré.
struct VerrouillageView: View {
    let deverrouiller: () -> Void

    @AppStorage(Securite.cleFaceID) private var faceID = true
    @AppStorage(Boutique.cleNom) private var nomBoutique = ""
    @State private var code = ""
    @State private var erreurs = 0
    /// Rafraîchi après chaque échec (lu dans les réglages du téléphone).
    @State private var bloqueJusqua = Securite.bloqueJusqua
    @State private var essaisRestants = Securite.essaisRestants

    private var biometrieDispo: Bool { faceID && Securite.nomBiometrie != nil }

    var body: some View {
        VStack(spacing: 28) {
            Spacer(minLength: 0)
            VStack(spacing: 10) {
                Image("Logo")
                    .resizable()
                    .frame(width: 72, height: 72)
                    .clipShape(.rect(cornerRadius: 18))
                Text(verbatim: Boutique.nomAffiche)
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            // Se redessine chaque seconde pour le compte à rebours
            TimelineView(.periodic(from: .now, by: 1)) { contexte in
                let restant = bloqueJusqua.map { $0.timeIntervalSince(contexte.date) } ?? 0
                ClavierCode(
                    titre: Text("Entrez votre code"),
                    sousTitre: sousTitre(restant: restant),
                    code: $code,
                    erreurs: erreurs,
                    biometrie: biometrieDispo ? { Task { await essayerBiometrie() } } : nil,
                    desactive: restant > 0,
                    termine: verifier
                )
            }
            Spacer(minLength: 0)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
        .task {
            if biometrieDispo { await essayerBiometrie() }
        }
    }

    private func essayerBiometrie() async {
        if await Securite.authentifierBiometrie() {
            Securite.reinitialiserEchecs()
            deverrouiller()
        }
    }

    /// Message sous le titre : attente en cours ou essais restants.
    private func sousTitre(restant: TimeInterval) -> Text? {
        if restant > 0 {
            let secondes = Int(restant.rounded(.up))
            let duree = String(format: "%d:%02d", secondes / 60, secondes % 60)
            return Text("Trop d'essais. Réessayez dans \(duree).")
                .foregroundStyle(Color.dette)
        }
        if erreurs > 0 {
            return Text("Code faux. Encore \(essaisRestants) essais avant une attente.")
                .foregroundStyle(Color.dette)
        }
        return nil
    }

    private func verifier(_ saisi: String) {
        if Securite.verifier(saisi) {
            Securite.reinitialiserEchecs()
            deverrouiller()
        } else {
            Securite.noterEchec()
            bloqueJusqua = Securite.bloqueJusqua
            essaisRestants = Securite.essaisRestants
            withAnimation(.linear(duration: 0.4)) { erreurs += 1 }
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                code = ""
            }
        }
    }
}

// MARK: - Création du compte

/// Création du compte : numéro de téléphone puis code secret (tapé deux fois).
struct CreationCompteView: View {
    enum Etape: Identifiable { case numero, code, confirmation; var id: Self { self } }

    @AppStorage(Securite.cleTelephone) private var telephone = ""
    @AppStorage(Boutique.cleTelephone) private var telephoneBoutique = ""

    @State private var etape: Etape
    @State private var numero = ""
    @State private var code = ""
    @State private var premierCode = ""
    @State private var erreurs = 0
    @State private var codesDifferents = false
    @FocusState private var numeroActif: Bool

    /// Texte du bouton pour sortir sans créer le compte (« Plus tard » ou « Annuler »).
    let libelleQuitter: LocalizedStringKey
    let termine: () -> Void

    init(etapeDepart: Etape = .numero, libelleQuitter: LocalizedStringKey = "Plus tard", termine: @escaping () -> Void) {
        _etape = State(initialValue: etapeDepart)
        self.libelleQuitter = libelleQuitter
        self.termine = termine
    }

    /// Chiffres du numéro tapé.
    private var chiffres: String {
        numero.chiffresLatins.filter(\.isNumber)
    }

    var body: some View {
        NavigationStack {
            Group {
                switch etape {
                case .numero: ecranNumero
                case .code, .confirmation: ecranCode
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(libelleQuitter, action: termine)
                }
            }
            .animation(.smooth, value: etape)
        }
        .onAppear {
            numero = telephone
            if etape == .numero { numeroActif = true }
        }
    }

    // MARK: Étape 1 : numéro

    private var ecranNumero: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(Color.lkVert.gradient)
                    Text("Votre compte")
                        .font(.largeTitle.weight(.bold))
                    Text("Votre numéro et un code secret protègent votre carnet : personne d'autre ne peut l'ouvrir.")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 20)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Votre numéro de téléphone")
                        .font(.subheadline.weight(.semibold))
                    HStack(spacing: 10) {
                        Text(verbatim: "🇲🇷 +222")
                            .font(.body.weight(.medium))
                            .padding(.trailing, 4)
                        Divider().frame(height: 22)
                        TextField("22 45 67 89", text: $numero)
                            .keyboardType(.phonePad)
                            .textContentType(.telephoneNumber)
                            .focused($numeroActif)
                    }
                    .padding(14)
                    .background(Color.fondCarte, in: .rect(cornerRadius: 14))
                    .environment(\.layoutDirection, .leftToRight)
                }

                Button {
                    etape = .code
                } label: {
                    Text("Continuer")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(.lkVert)
                .buttonBorderShape(.roundedRectangle(radius: 18))
                .disabled(chiffres.count < 8)
            }
            .padding(.horizontal, 24)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: Étapes 2 et 3 : code

    private var ecranCode: some View {
        VStack {
            Spacer(minLength: 0)
            if etape == .code {
                ClavierCode(
                    titre: Text("Créez votre code secret"),
                    sousTitre: codesDifferents
                        ? Text("Les deux codes ne sont pas pareils. Recommencez.").foregroundStyle(Color.dette)
                        : Text("4 chiffres, demandés à chaque ouverture de l'app."),
                    code: $code,
                    erreurs: erreurs
                ) { saisi in
                    premierCode = saisi
                    Task {
                        try? await Task.sleep(for: .milliseconds(200))
                        code = ""
                        etape = .confirmation
                    }
                }
                .transition(.push(from: .trailing))
            } else {
                ClavierCode(
                    titre: Text("Confirmez le code"),
                    sousTitre: Text("Tapez le même code une deuxième fois."),
                    code: $code,
                    erreurs: erreurs,
                    termine: confirmer
                )
                .transition(.push(from: .trailing))
            }
            Spacer(minLength: 0)
        }
        .padding()
    }

    private func confirmer(_ saisi: String) {
        guard saisi == premierCode else {
            withAnimation(.linear(duration: 0.4)) { erreurs += 1 }
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                code = ""
                codesDifferents = true
                etape = .code
            }
            return
        }
        let propre = numero.trimmingCharacters(in: .whitespaces)
        if !propre.isEmpty {
            telephone = propre
            // Le numéro de la boutique sur les PDF, s'il n'est pas déjà rempli
            if telephoneBoutique.isEmpty { telephoneBoutique = propre }
        }
        Securite.enregistrerCode(saisi)
        termine()
    }
}

#Preview("Création") {
    CreationCompteView {}
}

#Preview("Verrouillé") {
    VerrouillageView {}
}
