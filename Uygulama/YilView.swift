import SwiftUI

/// Yılın on iki ayı ve kategorilerin yıl toplamı.
struct YilView: View {
    enum Bolum { case aylar, kategoriler }

    @EnvironmentObject private var depo: Depo
    @Binding var yil: Int
    @Binding var bolum: Bolum
    let bugun: Gun
    let ayAc: (Ay) -> Void

    var body: some View {
        let ozet = YilOzeti(depo.veri, yil)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SonucBasligi(gelir: ozet.gelir, gider: ozet.gider, kuruslu: ozet.kurusVar, bos: ozet.dolu.isEmpty,
                             donem: "yıl", bosYazi: "Bu yıla ekstre yükleyince ya da elle yazınca aylar burada yan yana görünür.")
                if !ozet.dolu.isEmpty {
                    IkiliSecici(secenekler: [("Aylar", Bolum.aylar), ("Kategoriler", .kategoriler)], secili: bolum) { bolum = $0 }
                        .padding(.top, 14)
                    switch bolum {
                    case .aylar: aylar(ozet).padding(.top, 8)
                    case .kategoriler: kategoriler(ozet).padding(.top, 14)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            DonemCubugu(ad: String(yil), birim: "yıl", sonVar: yil < sonYil) { yil -= 1 } sonraki: { yil += 1 }
        }
        .foregroundStyle(Color.murekkep)
        .background(Color.zemin.ignoresSafeArea())
        .navigationTitle(String(yil))
        .toolbar(.hidden, for: .navigationBar)
    }

    private var sonYil: Int { max(bugun.yil, depo.veri.kayitlar.map(\.tarih.yil).max() ?? bugun.yil) }

    // MARK: Aylar

    private func aylar(_ ozet: YilOzeti) -> some View {
        let enBuyuk = max(1, ozet.aylar.map { max($0.ozet.gelir, $0.ozet.gider) }.max() ?? 1)
        let degerler = ozet.aylar.map { deger($0.ozet, yildaGelirVar: ozet.gelir > 0) }
        let adEni = CubukSatiri.genislik(Ay.adlar), degerEni = CubukSatiri.genislik(degerler)
        let eksikler = Kapsam.eksikler(depo.veri, ozet.dolu.map(\.ay))
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(ozet.aylar) { a in
                Button { ayAc(a.ay) } label: {
                    CubukSatiri(ad: Ay.adlar[a.ay.ay - 1], adEni: adEni, deger: degerler[a.ay.ay - 1], degerEni: degerEni,
                                parcalar: parcalar(a.ozet, enBuyuk), soluk: a.ozet.bos || (ozet.gelir > 0 && a.ozet.gelir == 0))
                        .frame(minHeight: 38)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(okunus(a))
                .accessibilityHint("Ayı açar")
            }
            VStack(alignment: .leading, spacing: 6) {
                Akis(bosluk: 16) {
                    renkAdi("Harcanan", Color.harcanan)
                    if ozet.aylar.contains(where: { $0.ozet.gelir > 0 && $0.ozet.kalan > 0 }) { renkAdi("Kalan", .safran) }
                    if ozet.aylar.contains(where: { $0.ozet.gelir > 0 && $0.ozet.kalan < 0 }) { renkAdi("Gelirden fazla", .kiremit) }
                }
                if ozet.gelir > 0, !ozet.gelirsizler.isEmpty {
                    Text("Geliri yazılmayan aylar: \(adlar(ozet.gelirsizler)). Yılın kalanı bu yüzden az görünüyor.")
                }
                if !eksikler.isEmpty { Text("Kart ekstresi ayın tamamını kapsamayan aylar: \(adlar(eksikler)).") }
            }
            .font(.footnote)
            .foregroundStyle(Color.soluk)
            .padding(.top, 8)
        }
    }

    /// Geliri yazılmış yılda ayın kalanı, yazılmamışsa harcaması.
    private func deger(_ o: AyOzeti, yildaGelirVar: Bool) -> String {
        if o.bos { return "" }
        if !yildaGelirVar { return Bicim.sayi(o.gider, kuruslu: false) }
        return o.gelir > 0 ? Bicim.sayi(o.kalan, kuruslu: false) : "gelir yok"
    }

    private func parcalar(_ o: AyOzeti, _ enBuyuk: Int) -> [CubukSatiri.Parca] {
        func parca(_ tutar: Int, _ renk: Color) -> CubukSatiri.Parca { .init(oran: Double(max(0, tutar)) / Double(enBuyuk), renk: renk) }
        guard o.gelir > 0 else { return [parca(o.gider, .harcanan)] }
        return [parca(min(o.gelir, o.gider), .harcanan), parca(abs(o.gelir - max(0, o.gider)), o.kalan < 0 ? .kiremit : .safran)]
    }

    private func okunus(_ a: YilOzeti.AySatiri) -> String {
        let o = a.ozet, ad = Ay.adlar[a.ay.ay - 1]
        if o.bos { return "\(ad), kayıt yok" }
        let gider = "gider \(Bicim.tl(o.gider, kuruslu: false))"
        return o.gelir > 0 ? "\(ad), gelir \(Bicim.tl(o.gelir, kuruslu: false)), \(gider), kalan \(Bicim.tl(o.kalan, kuruslu: false))" : "\(ad), \(gider), gelir yazılmadı"
    }

    private func adlar(_ aylar: [Ay]) -> String { aylar.map { Ay.adlar[$0.ay - 1] }.joined(separator: ", ") }

    private func renkAdi(_ ad: String, _ renk: Color) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 2).fill(renk).frame(width: 12, height: 12)
            Text(ad)
        }
        .accessibilityHidden(true)
    }

    // MARK: Kategoriler

    private func kategoriler(_ ozet: YilOzeti) -> some View {
        let enBuyuk = max(1, ozet.giderler.first?.tutar ?? 1)
        let degerler = ozet.giderler.map { Bicim.sayi($0.tutar, kuruslu: false) }
        let adEni = CubukSatiri.genislik(ozet.giderler.map(\.kategori.ad)), degerEni = CubukSatiri.genislik(degerler)
        return VStack(alignment: .leading, spacing: 0) {
            Text("Ayda ortalama \(Text(Bicim.tl(ozet.ortalamaGider, kuruslu: false)).bold()) harcadın.").font(.subheadline)
            if ozet.dolu.count < 12 {
                Text("Kaydı olan \(ozet.dolu.count) aya bölündü.").font(.footnote).foregroundStyle(Color.soluk).padding(.top, 2)
            }
            Color.clear.frame(height: 6)
            ForEach(Array(ozet.giderler.enumerated()), id: \.element.id) { sira, pay in
                NavigationLink(value: KayitListesi(donem: .yil(yil), secim: .kategori(pay.id))) {
                    CubukSatiri(ad: pay.kategori.ad, adEni: adEni, deger: degerler[sira], degerEni: degerEni,
                                parcalar: [.init(oran: Double(max(0, pay.tutar)) / Double(enBuyuk), renk: .harcanan)])
                        .frame(minHeight: 46)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(pay.kategori.ad), \(degerler[sira]) TL")
                .accessibilityHint("Kayıtları açar")
            }
        }
    }
}

private extension Color {
    static let harcanan = Dilim.Cesit.harcama(sira: 1).renk
}

/// Solda ad, ortada çubuk, sağda tutar. Alt alta satırlar aynı sütun genişliklerini kullanır, çubukları karşılaştırılabilir.
struct CubukSatiri: View {
    struct Parca {
        /// En uzun çubuğa göre, 0 ile 1 arası.
        let oran: Double
        let renk: Color
    }

    @Environment(\.dynamicTypeSize) private var yaziBoyu
    let ad: String
    let adEni: CGFloat
    let deger: String
    let degerEni: CGFloat
    let parcalar: [Parca]
    var soluk = false

    var body: some View {
        Group {
            if yaziBoyu.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    TutarSatiri(tutar: deger) { Text(ad).fontWeight(.medium) }
                    cubuk
                }
                .padding(.vertical, 6)
            } else {
                HStack(spacing: 10) {
                    Text(ad).fontWeight(.medium).frame(width: adEni, alignment: .leading)
                    cubuk
                    Text(deger).fontWeight(soluk ? .regular : .bold).frame(width: degerEni, alignment: .trailing)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            }
        }
        .font(.subheadline)
        .monospacedDigit()
        .foregroundStyle(soluk ? Color.soluk : Color.murekkep)
        .contentShape(Rectangle())
    }

    /// En uzun yazının sığdığı sütun; çubuğa yer kalsın diye sınırlıdır, sığmayan ad küçülür.
    static func genislik(_ yazilar: [String]) -> CGFloat {
        let font = UIFont.monospacedDigitSystemFont(ofSize: UIFont.preferredFont(forTextStyle: .subheadline).pointSize, weight: .bold)
        return min(124, yazilar.map { ceil(($0 as NSString).size(withAttributes: [.font: font]).width) }.max() ?? 0)
    }

    private var cubuk: some View {
        GeometryReader { yer in
            HStack(spacing: 2) {
                ForEach(parcalar.indices, id: \.self) { i in
                    if parcalar[i].oran > 0 {
                        RoundedRectangle(cornerRadius: 2).fill(parcalar[i].renk).frame(width: max(2, (yer.size.width - 2) * parcalar[i].oran))
                    }
                }
            }
        }
        .frame(height: 20)
        .accessibilityHidden(true)
    }
}
