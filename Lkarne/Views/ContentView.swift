import SwiftUI

/// Barre d'onglets principale : Accueil, Clients et Activité.
struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Accueil", systemImage: "house.fill") {
                AccueilView()
            }
            Tab("Clients", systemImage: "person.2.fill") {
                ClientsListView()
            }
            Tab("Activité", systemImage: "clock.arrow.circlepath") {
                ActiviteView()
            }
        }
        .tint(.lkVert)
    }
}

#Preview {
    ContentView()
        .modelContainer(DonneesExemple.conteneur())
}
