import SwiftUI

/// Barre d'onglets principale : Accueil et Clients.
struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Accueil", systemImage: "house.fill") {
                Text("Accueil")
            }
            Tab("Clients", systemImage: "person.2.fill") {
                ClientsListView()
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(DonneesExemple.conteneur())
}
