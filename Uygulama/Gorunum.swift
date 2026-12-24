import SwiftUI

extension Color {
    static let zemin = Color(acik: 0xECE8F1, koyu: 0x1C1226)
    static let yuzey = Color(acik: 0xFAF8FC, koyu: 0x2A1D37)
    static let murekkep = Color(acik: 0x2C1A3B, koyu: 0xF1ECF6)
    static let soluk = Color(acik: 0x65557A, koyu: 0xB9A9CB)
    static let cizgi = Color(acik: 0xD3CADD, koyu: 0x46345A)
    static let safran = Color(acik: 0xF4A81D, koyu: 0xF4A81D)
    static let kiremit = Color(acik: 0xB3311B, koyu: 0xFF9A82)

    init(acik: UInt32, koyu: UInt32) {
        self.init(uiColor: UIColor(acik: acik, koyu: koyu))
    }
}

extension UIColor {
    convenience init(acik: UInt32, koyu: UInt32) {
        self.init { ozellik in
            let renk = ozellik.userInterfaceStyle == .dark ? koyu : acik
            return UIColor(
                red: CGFloat(renk >> 16 & 0xFF) / 255, green: CGFloat(renk >> 8 & 0xFF) / 255,
                blue: CGFloat(renk & 0xFF) / 255, alpha: 1
            )
        }
    }
}

extension Font {
    /// Büyük rakamlar ve başlıklar: geniş ve kalın.
    static func genis(_ boy: CGFloat, _ kalinlik: Font.Weight = .heavy) -> Font {
        .system(size: boy, weight: kalinlik).width(.expanded)
    }
}

enum Bicim {
    static let tr = Locale(identifier: "tr_TR")

    private static func bicimleyici(_ hane: Int) -> NumberFormatter {
        let f = NumberFormatter()
        f.locale = tr
        f.numberStyle = .decimal
        f.minimumFractionDigits = hane
        f.maximumFractionDigits = hane
        return f
    }
    private static let kuruslu = bicimleyici(2)
    private static let kurussuz = bicimleyici(0)

    /// Kuruşu "1.234,56" ya da kuruşsuz "1.234" diye yazar.
    static func sayi(_ kurus: Int, kuruslu goster: Bool = true) -> String {
        let deger = NSDecimalNumber(value: abs(kurus)).multiplying(byPowerOf10: -2)
        return (kurus < 0 ? "−" : "") + ((goster ? kuruslu : kurussuz).string(from: deger) ?? "")
    }

    static func tl(_ kurus: Int, kuruslu goster: Bool = true) -> String { sayi(kurus, kuruslu: goster) + " TL" }

    static func gun(_ g: Gun) -> String { "\(g.gun) \(ay(g.ayi))" }
    /// "14 Aralık"
    static func kisaGun(_ g: Gun) -> String { "\(g.gun) \(Ay.adlar[g.ay - 1])" }
    /// "14 Aralık'a"
    static func guneKadar(_ g: Gun) -> String { kisaGun(g) + ([9, 10].contains(g.ay) ? "'e" : "'a") }
    /// "15 Kasım'dan"
    static func gundenSonra(_ g: Gun) -> String {
        kisaGun(g) + "'" + ["tan", "tan", "tan", "dan", "tan", "dan", "dan", "tan", "den", "den", "dan", "tan"][g.ay - 1]
    }
    /// "4/6 taksit, 18 Eylül 2026 alışverişi" ya da "3 Aralık 2026"
    static func islemGunu(_ g: Gun, _ taksit: Taksit?) -> String {
        taksit.map { "\($0.sira)/\($0.adet) taksit, \(gun(g)) alışverişi" } ?? gun(g)
    }
    static func ay(_ a: Ay) -> String { "\(Ay.adlar[a.ay - 1]) \(a.yil)" }
}

struct AnaDugme: ButtonStyle {
    var cerceveli = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.bold))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(cerceveli ? Color.murekkep : Color.zemin)
            .background {
                if cerceveli {
                    Capsule().strokeBorder(Color.murekkep, lineWidth: 2)
                } else {
                    Capsule().fill(Color.murekkep)
                }
            }
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Solda yazı, sağda hizalı tutar; yalnızca çok büyük yazıda tutar alta iner.
struct TutarSatiri<Sol: View>: View {
    @Environment(\.dynamicTypeSize) private var yaziBoyu
    let tutar: String
    @ViewBuilder let sol: Sol

    var body: some View {
        let duzen = yaziBoyu.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
        duzen {
            sol.frame(maxWidth: .infinity, alignment: .leading)
            Text(tutar).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6).layoutPriority(1)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Bir şey açılamadığında ya da başlamadan önce: ne olduğu ve ne yapılacağı.
struct Bilgi: View {
    let baslik: String
    let yazi: String
    let dugme: String
    let bas: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(baslik).font(.largeTitle.weight(.heavy))
                Text(yazi).foregroundStyle(Color.soluk)
                Button(dugme, action: bas).buttonStyle(AnaDugme()).padding(.top, 8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
        .foregroundStyle(Color.murekkep)
        .background(Color.zemin.ignoresSafeArea())
    }
}
