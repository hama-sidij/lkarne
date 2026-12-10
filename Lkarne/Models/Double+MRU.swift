import Foundation

extension Double {
    /// Montant formaté en ouguiyas, par exemple « 2 350 MRU ».
    var mru: String {
        let nombre = formatted(
            .number
                .precision(.fractionLength(0...2))
                .locale(Locale(identifier: "fr_FR"))
        )
        return "\(nombre)\u{00A0}MRU"
    }
}
