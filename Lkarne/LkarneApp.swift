import SwiftUI

/// Point d'entrée de L'karne, le carnet de crédit de la boutique.
@main
struct LkarneApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                // Dates et nombres toujours en français
                .environment(\.locale, Locale(identifier: "fr_FR"))
        }
    }
}
