import SwiftUI
import SwiftData

/// Point d'entrée de L'karne, le carnet de crédit de la boutique.
@main
struct LkarneApp: App {
    /// Données stockées en local sur l'iPhone.
    let conteneur: ModelContainer
    /// Langue choisie dans l'app.
    @AppStorage(Langue.cleStockage) private var langue: Langue = .systeme
    /// L'écran de bienvenue a déjà été vu.
    @AppStorage(Boutique.cleBienvenue) private var bienvenueVue = false

    init() {
        do {
            conteneur = try ModelContainer(for: Client.self, Mouvement.self)
        } catch {
            fatalError("Impossible d'ouvrir les données : \(error)")
        }
        #if DEBUG
        // Lancement avec l'argument -exemples : remplit l'app si elle est vide (tests)
        if CommandLine.arguments.contains("-exemples") {
            let contexte = conteneur.mainContext
            if (try? contexte.fetchCount(FetchDescriptor<Client>())) == 0 {
                DonneesExemple.remplir(contexte)
            }
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if bienvenueVue {
                    ContentView()
                } else {
                    BienvenueView()
                }
            }
                // Textes, dates et montants dans la langue choisie, de droite à gauche en arabe
                .environment(\.locale, langue.locale)
                .environment(\.layoutDirection, langue.sensEcriture)
                // Reconstruit l'interface quand la langue change
                .id(langue.code)
        }
        .modelContainer(conteneur)
    }
}
