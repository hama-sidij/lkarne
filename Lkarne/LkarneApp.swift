import SwiftUI
import SwiftData

/// Point d'entrée de L'karne, le carnet de crédit de la boutique.
@main
struct LkarneApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                // Dates et nombres toujours en français
                .environment(\.locale, Locale(identifier: "fr_FR"))
        }
        // Données stockées en local sur l'iPhone
        .modelContainer(for: [Client.self, Mouvement.self])
    }
}
