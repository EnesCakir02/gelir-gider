import SwiftUI

@main
struct GelirGiderApp: App {
    var body: some Scene {
        WindowGroup {
            DenemeView()
                .environment(\.locale, Bicim.tr)
                .tint(Color.murekkep)
        }
    }
}

extension Color {
    static let zemin = Color(acik: 0xECE8F1, koyu: 0x1C1226)
    static let yuzey = Color(acik: 0xFAF8FC, koyu: 0x2A1D37)
    static let murekkep = Color(acik: 0x2C1A3B, koyu: 0xF1ECF6)
    static let soluk = Color(acik: 0x65557A, koyu: 0xB9A9CB)
    static let safran = Color(acik: 0xF4A81D, koyu: 0xF4A81D)
    static let kiremit = Color(acik: 0xB3311B, koyu: 0xFF9A82)

    init(acik: UInt32, koyu: UInt32) {
        self.init(uiColor: UIColor { ozellik in
            let renk = ozellik.userInterfaceStyle == .dark ? koyu : acik
            return UIColor(
                red: CGFloat(renk >> 16 & 0xFF) / 255, green: CGFloat(renk >> 8 & 0xFF) / 255,
                blue: CGFloat(renk & 0xFF) / 255, alpha: 1
            )
        })
    }
}

enum Bicim {
    static let tr = Locale(identifier: "tr_TR")

    private static let para: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = tr
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f
    }()

    /// Kuruşu "1.234,56 TL" diye yazar.
    static func tl(_ kurus: Int) -> String {
        let sayi = para.string(from: NSDecimalNumber(value: abs(kurus)).multiplying(byPowerOf10: -2)) ?? ""
        return (kurus < 0 ? "−" : "") + sayi + " TL"
    }

    static func gun(_ g: Gun) -> String {
        let aylar = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
        return "\(g.gun) \(aylar[g.ay - 1]) \(g.yil)"
    }
}
