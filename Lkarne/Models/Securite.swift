import Foundation
import CryptoKit
import LocalAuthentication
import Security

/// Compte de l'utilisateur sur ce téléphone : numéro, code secret et Face ID.
/// Le code n'est jamais gardé en clair : seule son empreinte est rangée dans le trousseau d'Apple.
enum Securite {
    static let cleTelephone = "compteTelephone"
    static let cleCompteVu = "compteVu"
    static let cleFaceID = "faceIDActif"

    private static let service = "com.hamasidi.lkarne.code"
    private static let compte = "code"

    // MARK: - Code secret

    /// Un code de verrouillage est enregistré.
    static var aUnCode: Bool {
        lireEmpreinte() != nil
    }

    /// Enregistre (ou remplace) le code secret.
    static func enregistrerCode(_ code: String) {
        supprimerCode()
        let requete: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: compte,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            kSecValueData as String: Data(empreinte(code).utf8),
        ]
        SecItemAdd(requete as CFDictionary, nil)
    }

    /// Vérifie le code tapé.
    static func verifier(_ code: String) -> Bool {
        lireEmpreinte() == empreinte(code)
    }

    /// Enlève le code : l'app s'ouvre sans rien demander.
    static func supprimerCode() {
        let requete: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: compte,
        ]
        SecItemDelete(requete as CFDictionary)
    }

    private static func lireEmpreinte() -> String? {
        let requete: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: compte,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var resultat: AnyObject?
        guard SecItemCopyMatching(requete as CFDictionary, &resultat) == errSecSuccess,
              let donnees = resultat as? Data else { return nil }
        return String(decoding: donnees, as: UTF8.self)
    }

    private static func empreinte(_ code: String) -> String {
        SHA256.hash(data: Data(("lkarne:" + code).utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }

    // MARK: - Face ID / Touch ID

    /// Nom de la biométrie du téléphone (« Face ID », « Touch ID ») ou nil s'il n'y en a pas.
    static var nomBiometrie: String? {
        let contexte = LAContext()
        guard contexte.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else { return nil }
        switch contexte.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        default: return nil
        }
    }

    /// Demande Face ID ; renvoie vrai si c'est bien le propriétaire.
    static func authentifierBiometrie() async -> Bool {
        let contexte = LAContext()
        contexte.localizedCancelTitle = String.local("Taper le code")
        return (try? await contexte.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: String.local("Ouvrir votre carnet")
        )) ?? false
    }
}
