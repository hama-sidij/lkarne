import SwiftUI

/// Vue racine : bienvenue, création du compte, puis l'app — verrouillée par le code secret.
struct RacineView: View {
    @AppStorage(Langue.cleStockage) private var langue: Langue = .systeme
    @AppStorage(Boutique.cleBienvenue) private var bienvenueVue = false
    @AppStorage(Securite.cleCompteVu) private var compteVu = false
    @Environment(\.scenePhase) private var phase

    /// Gardé hors de la partie reconstruite au changement de langue :
    /// changer de langue ne reverrouille pas l'app.
    @State private var verrouille = Securite.aUnCode
    /// Sauvegarde .lkarne ouverte depuis une autre app (traitée une fois l'app déverrouillée).
    @State private var fichierRecu: URL?

    var body: some View {
        contenu
            // Textes, dates et montants dans la langue choisie, de droite à gauche en arabe
            .environment(\.locale, langue.locale)
            .environment(\.layoutDirection, langue.sensEcriture)
            // Reconstruit l'interface quand la langue change
            .id(langue.code)
            .overlay {
                if verrouille && bienvenueVue && compteVu {
                    VerrouillageView {
                        withAnimation(.smooth) { verrouille = false }
                    }
                    .environment(\.locale, langue.locale)
                    .environment(\.layoutDirection, langue.sensEcriture)
                    .transition(.opacity)
                }
            }
            // Sélecteur d'apps, Centre de contrôle… : on cache les soldes
            .overlay {
                if phase != .active && !verrouille && bienvenueVue && compteVu && Securite.aUnCode {
                    EcranMasque()
                }
            }
            .onOpenURL { url in
                fichierRecu = url
            }
            .onChange(of: phase) {
                // L'app repasse au premier plan : on redemande le code
                if phase == .background && Securite.aUnCode {
                    verrouille = true
                }
            }
    }

    /// Logo seul, affiché quand l'app n'est pas au premier plan.
    private struct EcranMasque: View {
        var body: some View {
            Image("Logo")
                .resizable()
                .frame(width: 88, height: 88)
                .clipShape(.rect(cornerRadius: 22))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemGroupedBackground))
                .ignoresSafeArea()
        }
    }

    @ViewBuilder
    private var contenu: some View {
        if !bienvenueVue {
            BienvenueView()
        } else if !compteVu {
            CreationCompteView {
                withAnimation(.smooth) { compteVu = true }
            }
        } else {
            // Rien n'est proposé tant que le code n'a pas été tapé
            ContentView(fichierRecu: Binding(
                get: { verrouille ? nil : fichierRecu },
                set: { fichierRecu = $0 }
            ))
        }
    }
}
