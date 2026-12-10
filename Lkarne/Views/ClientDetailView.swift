import SwiftUI

/// Fiche d'un client (provisoire).
struct ClientDetailView: View {
    let client: Client

    var body: some View {
        Text(client.solde.mru)
            .navigationTitle(client.nom)
    }
}
