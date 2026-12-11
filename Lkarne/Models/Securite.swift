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
    private static let cleEchecs = "codeEchecs"
    private static let cleBloqueJusqua = "codeBloqueJusqua"

    /// Essais permis avant la première attente.
    static let essaisLibres = 5
    /// Attentes successives (en secondes) après chaque nouvel échec.
    private static let attentes: [TimeInterval] = [30, 60, 5 * 60, 15 * 60, 60 * 60]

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
        reinitialiserEchecs()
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

    // MARK: - Essais ratés

    /// Nombre de codes faux tapés de suite.
    static var echecs: Int {
        UserDefaults.standard.integer(forKey: cleEchecs)
    }

    /// Essais restants avant une attente.
    static var essaisRestants: Int {
        max(essaisLibres - echecs, 0)
    }

    /// Le pavé est bloqué jusqu'à cette heure (nil = pas bloqué).
    static var bloqueJusqua: Date? {
        let fin = UserDefaults.standard.double(forKey: cleBloqueJusqua)
        return fin > Date.now.timeIntervalSince1970 ? Date(timeIntervalSince1970: fin) : nil
    }

    /// Note un code faux ; à partir du 5e, bloque le pavé de plus en plus longtemps.
    static func noterEchec() {
        let total = echecs + 1
        UserDefaults.standard.set(total, forKey: cleEchecs)
        guard total >= essaisLibres else { return }
        let attente = attentes[min(total - essaisLibres, attentes.count - 1)]
        UserDefaults.standard.set(Date.now.timeIntervalSince1970 + attente, forKey: cleBloqueJusqua)
    }

    /// Le bon code (ou Face ID) remet le compteur à zéro.
    static func reinitialiserEchecs() {
        UserDefaults.standard.removeObject(forKey: cleEchecs)
        UserDefaults.standard.removeObject(forKey: cleBloqueJusqua)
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
