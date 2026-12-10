import SwiftUI

/// Écran d'accueil du premier lancement : langue, nom de la boutique, ce que fait l'app.
struct BienvenueView: View {
    @AppStorage(Langue.cleStockage) private var langue: Langue = .systeme
    @AppStorage(Boutique.cleNom) private var nomBoutique = ""
    @AppStorage(Boutique.cleBienvenue) private var bienvenueVue = false
    @FocusState private var champActif: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                VStack(spacing: 14) {
                    Image("Logo")
                        .resizable()
                        .frame(width: 104, height: 104)
                        .clipShape(.rect(cornerRadius: 24))
                        .shadow(color: Color.lkVertFonce.opacity(0.35), radius: 16, y: 8)
                    Text("Bienvenue sur L'karne")
                        .font(.largeTitle.weight(.bold))
                        .multilineTextAlignment(.center)
                    Text("Le carnet de crédit de votre boutique, toujours dans votre poche.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 24)

                // Choix de la langue, visible tout de suite
                Picker("Langue", selection: $langue) {
                    Text(verbatim: Langue.fr.nom).tag(Langue.fr)
                    Text(verbatim: Langue.ar.nom).tag(Langue.ar)
                }
                .pickerStyle(.segmented)
                .onChange(of: langue) {
                    langue.appliquerAuSysteme()
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Nom de votre boutique")
                        .font(.subheadline.weight(.semibold))
                    TextField("Ex. : Boutique Salem", text: $nomBoutique)
                        .textInputAutocapitalization(.words)
                        .multilineTextAlignment(.leading)
                        .focused($champActif)
                        .submitLabel(.done)
                        .padding(14)
                        .background(Color.fondCarte, in: .rect(cornerRadius: 14))
                    Text("Facultatif : il apparaîtra sur les relevés envoyés aux clients.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                VStack(alignment: .leading, spacing: 20) {
                    Atout(icone: "book.closed.fill", couleur: .lkVert,
                          titre: "Notez chaque crédit",
                          texte: "Dettes et paiements en deux touches, le solde se calcule tout seul.")
                    Atout(icone: "message.fill", couleur: .green,
                          titre: "Relancez sur WhatsApp",
                          texte: "Envoyez un rappel ou le relevé PDF au client.")
                    Atout(icone: "icloud.fill", couleur: .blue,
                          titre: "Ne perdez rien",
                          texte: "Sauvegardez le carnet dans iCloud Drive et restaurez-le sur un autre téléphone.")
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.fondCarte, in: .rect(cornerRadius: 22))

            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .bottom) {
            Button {
                withAnimation(.smooth) { bienvenueVue = true }
            } label: {
                Text("Commencer")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(.lkVert)
            .buttonBorderShape(.roundedRectangle(radius: 18))
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color(.systemGroupedBackground))
        }
    }
}

/// Une ligne « ce que fait l'app ».
private struct Atout: View {
    let icone: String
    let couleur: Color
    let titre: LocalizedStringKey
    let texte: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icone)
                .font(.title3)
                .foregroundStyle(couleur)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(titre)
                    .font(.headline)
                Text(texte)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

#Preview {
    BienvenueView()
}
