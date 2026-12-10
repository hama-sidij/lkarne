import SwiftUI

/// Onglets de l'app.
enum Onglet: String {
    case accueil, clients, activite, reglages
}

/// Barre d'onglets principale : Accueil, Clients, Activité et Réglages.
struct ContentView: View {
    /// Onglet affiché (gardé quand la langue change et que l'interface se reconstruit).
    @SceneStorage("onglet") private var onglet: Onglet = .accueil
    @AppStorage(Carnet.cleStockage) private var carnet: Carnet = .clients

    var body: some View {
        TabView(selection: $onglet) {
            Tab("Accueil", systemImage: "house.fill", value: .accueil) {
                AccueilView(
                    ouvrirReglages: { onglet = .reglages },
                    ouvrirFournisseurs: {
                        carnet = .fournisseurs
                        onglet = .clients
                    }
                )
            }
            Tab("Clients", systemImage: "person.2.fill", value: .clients) {
                ClientsListView()
            }
            Tab("Activité", systemImage: "clock.arrow.circlepath", value: .activite) {
                ActiviteView()
            }
            Tab("Réglages", systemImage: "gearshape.fill", value: .reglages) {
                ReglagesView()
            }
        }
        .tint(.lkVert)
    }
}

#Preview {
    ContentView()
        .modelContainer(DonneesExemple.conteneur())
}
