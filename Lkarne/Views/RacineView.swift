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
            .onChange(of: phase) {
                // L'app repasse au premier plan : on redemande le code
                if phase == .background && Securite.aUnCode {
                    verrouille = true
                }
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
            ContentView()
        }
    }
}
