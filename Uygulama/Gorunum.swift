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

/// Alttan açılan pencerelerde kayan içeriğin düğmeleri. iOS 18, kaydırmaya düğmenin üstünden başlanınca düğmeye de basıyor
/// ve yanlış kategori seçiliyordu; dokunma hareketi kaydırınca iptal olur.
struct KayanDugme: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.onTapGesture(perform: configuration.trigger)
    }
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

/// Üstte ayın ya da yılın adı ve geri, ileri düğmeleri.
struct DonemCubugu: View {
    let ad: String
    /// "ay" ya da "yıl"
    let birim: String
    /// Daha sonrası var mı.
    let sonVar: Bool
    let onceki: () -> Void
    let sonraki: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Text(ad)
                .font(.title3.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            dugme("Önceki \(birim)", "chevron.left", acik: true, onceki)
            dugme("Sonraki \(birim)", "chevron.right", acik: sonVar, sonraki)
        }
        .padding(.leading, 20)
        .padding(.trailing, 8)
        .background(Color.zemin)
    }

    private func dugme(_ ad: String, _ simge: String, acik: Bool, _ bas: @escaping () -> Void) -> some View {
        Button(action: bas) {
            Image(systemName: simge)
                .font(.system(size: 19, weight: .semibold))
                .frame(width: 44, height: 44)
                .foregroundStyle(acik ? Color.murekkep : Color(acik: 0xB3A6C0, koyu: 0x5C4A6E))
                .contentShape(Rectangle())
        }
        .disabled(!acik)
        .accessibilityLabel(ad)
    }
}

/// Ayın ya da yılın tek cümlelik sonucu.
struct SonucBasligi: View {
    let gelir: Int
    let gider: Int
    let kuruslu: Bool
    let bos: Bool
    /// "ay" ya da "yıl"
    let donem: String
    let bosYazi: String
    @ScaledMetric(relativeTo: .largeTitle) private var buyuk: CGFloat = 54
    @ScaledMetric(relativeTo: .title2) private var kucuk: CGFloat = 24

    private var kalan: Int { gelir - gider }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if bos {
                Text("Henüz kayıt yok").font(.genis(kucuk * 1.2))
            } else {
                (Text(parcalar.lira).font(.genis(buyuk)).tracking(-1.5) + Text(parcalar.son).font(.genis(kucuk, .bold)))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .foregroundStyle(gelir > 0 && kalan < 0 ? Color.kiremit : Color.murekkep)
            }
            Text(aciklama)
                .font(.subheadline)
                .foregroundStyle(Color.soluk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// Lira büyük, kuruş ve gerisi küçük yazılır.
    private var parcalar: (lira: String, son: String) {
        let p = Bicim.sayi(gelir > 0 ? kalan : gider, kuruslu: kuruslu).split(separator: ",")
        let sozcuk = gelir == 0 ? "harcandı" : kalan < 0 ? "" : "kaldı"
        return (String(p[0]), (p.count > 1 ? "," + p[1] : "") + " TL " + sozcuk)
    }

    private var aciklama: String {
        let gelirYazi = Bicim.tl(gelir, kuruslu: kuruslu), giderYazi = Bicim.tl(gider, kuruslu: kuruslu)
        if bos { return bosYazi }
        if gelir == 0 { return "Bu \(donem) için gelir yazılmadı." }
        if gider == 0 { return "Bu \(donem) için gider yazılmadı." }
        return kalan < 0 ? "\(gelirYazi) gelire karşılık \(giderYazi) harcandı." : "\(gelirYazi) gelirin \(giderYazi)'si harcandı."
    }
}

/// Yan yana iki seçenek; seçili olan dolu görünür.
struct IkiliSecici<Deger: Hashable>: View {
    let secenekler: [(ad: String, deger: Deger)]
    let secili: Deger
    let sec: (Deger) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(secenekler.indices, id: \.self) { i in
                let (ad, deger) = secenekler[i]
                Button {
                    if deger != secili { sec(deger) }
                } label: {
                    Text(ad)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(deger == secili ? Color.zemin : Color.murekkep)
                        .background { if deger == secili { Capsule().fill(Color.murekkep) } }
                        .contentShape(Capsule())
                }
                .buttonStyle(KayanDugme())
                .accessibilityAddTraits(deger == secili ? .isSelected : [])
            }
        }
        .background(Color(acik: 0xDCD3E5, koyu: 0x33244A), in: Capsule())
    }
}

extension View {
    /// Ayarlar'daki listelerin ortak görünümü.
    func listeGorunumu(_ baslik: String, buyuk: Bool = false) -> some View {
        scrollContentBackground(.hidden)
            .background(Color.zemin.ignoresSafeArea())
            .foregroundStyle(Color.murekkep)
            .navigationTitle(baslik)
            .navigationBarTitleDisplayMode(buyuk ? .large : .inline)
    }

    func yazilamadiUyarisi(_ goster: Binding<Bool>) -> some View {
        alert("Kaydedilemedi", isPresented: goster) {} message: {
            Text("Hiçbir şey değişmedi. Telefonda boş yer olduğuna bakıp yeniden dene.")
        }
    }
}
