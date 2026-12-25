import SwiftUI

/// Okunan ekstrenin kaydedilmeden önce gözden geçirildiği ekran. Kaydet'e basılmadan hiçbir şey yazılmaz.
struct KontrolView: View {
    @EnvironmentObject private var depo: Depo
    @State private var taslak: EkstreTaslagi
    /// Bütün kategorileri açık duran işyerleri.
    @State private var acikIsyerleri: Set<String> = []
    @State private var acikKategori: String?
    /// Yeni açılan parça; Kaydet çubuğunun arkasında kalmasın diye görünür yere kaydırılır.
    @State private var gorunsun: String?
    @State private var kaydetSor = false
    @State private var yazilamadi = false
    /// Kaydedilen ekstrenin ayı; kaydedecek bir şey yoksa nil.
    private let bitti: (Ay?) -> Void

    init(taslak: EkstreTaslagi, bitti: @escaping (Ay?) -> Void) {
        _taslak = State(initialValue: taslak)
        self.bitti = bitti
    }

    private var ekstre: KartEkstresi { taslak.ekstre }

    var body: some View {
        ScrollViewReader { kaydirici in
            icerik.onChange(of: gorunsun) { yer in
                guard let yer else { return }
                gorunsun = nil
                // Açılan kısım yerleştikten sonra, görünmesine yetecek kadar.
                DispatchQueue.main.async { withAnimation { kaydirici.scrollTo(yer) } }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { altCubuk }
        .confirmationDialog(soru.baslik, isPresented: $kaydetSor, titleVisibility: .visible) {
            Button("Yine de kaydet", action: kaydet)
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text(soru.yazi)
        }
    }

    // MARK: Parçalar

    private var icerik: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("\(Ay.adlar[ekstre.kesim.ay - 1]) kart ekstresi")
                    .font(.title2.weight(.heavy).width(.expanded))
                    .accessibilityAddTraits(.isHeader)
                Text("\(Bicim.kisaGun(ekstre.baslangic)) ile \(Bicim.kisaGun(ekstre.kesim)) arası, \(ekstre.islemler.count) işlem")
                    .font(.subheadline)
                    .foregroundStyle(Color.soluk)
                toplamKutusu.padding(.top, 12)
                if taslak.zatenKayitli > 0 {
                    Text(taslak.kalemler.isEmpty
                        ? "Bu ekstredeki işlemlerin hepsi zaten kayıtlı. Yeniden eklenecek bir şey yok."
                        : "\(taslak.zatenKayitli) işlem zaten kayıtlı, yeniden eklenmeyecek.")
                        .font(.subheadline)
                        .padding(.top, 12)
                }
                if !taslak.benzerler.isEmpty {
                    baslik("Elle yazdığınla aynı mı?")
                    ForEach(taslak.benzerler) { benzerSatiri($0) }
                }
                if !taslak.sorulanlar.isEmpty {
                    baslik(taslak.secilmeyen > 0 ? "\(taslak.secilmeyen) işlemi sen seç" : "Seçilecek işlem kalmadı")
                    ForEach(taslak.sorulanlar) { isyeriSatiri($0, sorulan: true) }
                }
                if !taslak.siniflananlar.isEmpty {
                    baslik("\(taslak.siniflananlar.reduce(0) { $0 + $1.adet }) işlem sınıflandı")
                    ForEach(taslak.siniflananlar) { kategoriSatiri($0) }
                }
                if taslak.aylar.count > 1 {
                    Text("Yazılacağı ay: " + taslak.aylar.map { "\(Bicim.ay($0.ay)) \($0.adet) işlem" }.joined(separator: ", ") + ".")
                        .font(.footnote)
                        .foregroundStyle(Color.soluk)
                        .padding(.top, 16)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }

    private func baslik(_ yazi: String) -> some View {
        Text(yazi).font(.headline).padding(.top, 22).padding(.bottom, 6).accessibilityAddTraits(.isHeader)
    }

    private var toplamKutusu: some View {
        HStack(alignment: ekstre.tutuyor ? .center : .top, spacing: 12) {
            Image(systemName: ekstre.tutuyor ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.title2)
                .symbolRenderingMode(ekstre.tutuyor ? .palette : .monochrome)
                .foregroundStyle(ekstre.tutuyor ? Color.safran : Color.kiremit, Color(acik: 0x2C1A3B, koyu: 0x1C1226))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(ekstre.tutuyor ? "Toplam ekstreyle tutuyor" : "Toplam tutmuyor").fontWeight(.bold)
                if !ekstre.tutuyor { Text(fark) }
                Text("Dönem borcu \(Bicim.tl(ekstre.donemBorcu))")
                ForEach(Array(ekstre.okunamayan.enumerated()), id: \.offset) { Text("Okunamadı: \($0.element)") }
            }
            .font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(acik: 0xDCD3E5, koyu: 0x33244A), in: RoundedRectangle(cornerRadius: 6))
        .accessibilityElement(children: .combine)
    }

    private var fark: String {
        if ekstre.fark != 0 { return "Okunan işlemlerle dönem borcu arasında \(Bicim.tl(abs(ekstre.fark))) fark var." }
        if ekstre.genelToplam != ekstre.donemBorcu { return "Ekstredeki Genel Toplam, Dönem Borcu'ndan farklı." }
        return "Bazı satırlar okunamadı."
    }

    private func benzerSatiri(_ k: EkstreTaslagi.Kalem) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            islemBasligi(k.islem.aciklama, k.islem.tutar, "Ekstrede \(Bicim.kisaGun(k.islem.tarih)). " + (k.benzer.map(elleYazilan) ?? ""))
            if let ayni = k.ayni {
                sonuc(Text(!ayni ? "İki ayrı harcama sayılacak" : k.benzer?.not.isEmpty == false ? "Tek kayıt olacak, notun kalacak" : "Tek kayıt olacak")) {
                    taslak.cevapla(k.id, ayni: nil)
                }
            } else {
                HStack(spacing: 8) {
                    HapDugme(yazi: "Aynısı") { taslak.cevapla(k.id, ayni: true) }
                    HapDugme(yazi: "Ayrı harcama") { taslak.cevapla(k.id, ayni: false) }
                }
            }
        }
        .padding(.bottom, 10)
    }

    private func elleYazilan(_ k: Kayit) -> String {
        "Sen \(Bicim.kisaGun(k.tarih)) için yazmışsın: " + [depo.veri.kategori(k.kategori, .gider).ad, k.not].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    private func isyeriSatiri(_ grup: EkstreTaslagi.Grup, sorulan: Bool) -> some View {
        let secim = taslak.kategori(grup.kalemler[0])
        let acik = acikIsyerleri.contains(grup.isyeri)
        return VStack(alignment: .leading, spacing: 4) {
            islemBasligi(grup.ad, grup.tutar, ayrinti(grup))
            if let secim, !acik {
                sonuc(Text(depo.veri.kategori(secim, .gider).ad).fontWeight(.bold)
                    + Text(taslak.secimler[grup.isyeri] == nil ? "" : " olarak hatırlanacak")) {
                    if sorulan { taslak.sec(grup.isyeri, nil) } else { tumunuAc(grup.isyeri) }
                }
            } else {
                KategoriSecici(
                    kategoriler: depo.veri.kategoriler.filter { acik ? $0.ekstredeSecilir : Self.sikSecilen.contains($0.id) },
                    secili: secim, baska: acik ? nil : { tumunuAc(grup.isyeri) }
                ) { kategori in
                    acikIsyerleri.remove(grup.isyeri)
                    taslak.sec(grup.isyeri, kategori)
                }
            }
        }
        .padding(.bottom, 10)
        .id("isyeri " + grup.isyeri)
    }

    private func tumunuAc(_ isyeri: String) {
        acikIsyerleri.insert(isyeri)
        gorunsun = "isyeri " + isyeri
    }

    /// Tanınmayan işyeri çoğu zaman bunlardan biridir; ötekiler "Başka"nın altında.
    private static let sikSecilen: Set = ["market", "yemek", "alisveris"]

    private func ayrinti(_ grup: EkstreTaslagi.Grup) -> String {
        guard grup.kalemler.count == 1 else { return "\(grup.kalemler.count) işlem" }
        let i = grup.kalemler[0].islem
        return i.tarihsiz ? "Tarihi yazmıyor" : Bicim.islemGunu(i.tarih, i.taksit)
    }

    private func islemBasligi(_ ad: String, _ tutar: Int, _ ayrinti: String) -> some View {
        TutarSatiri(tutar: Bicim.tl(tutar)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(ad).fontWeight(.medium)
                Text(ayrinti).font(.footnote).foregroundStyle(Color.soluk)
            }
        }
    }

    private func sonuc(_ yazi: Text, degistir: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            yazi.font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
            MetinDugme(yazi: "Değiştir", bas: degistir)
        }
    }

    private func kategoriSatiri(_ pay: EkstreTaslagi.Pay) -> some View {
        let acik = acikKategori == pay.kategori
        let isyerleri = taslak.isyerleri(pay.kategori)
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                acikKategori = acik ? nil : pay.kategori
                if !acik { gorunsun = "kategori " + pay.kategori }
            } label: {
                HStack(spacing: 10) {
                    TutarSatiri(tutar: Bicim.sayi(pay.tutar)) {
                        Text(depo.veri.kategori(pay.kategori, .gider).ad).fontWeight(.medium)
                            + Text("  \(pay.adet) işlem").font(.subheadline).foregroundColor(.soluk)
                    }
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.soluk)
                        .rotationEffect(.degrees(acik ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(KayanDugme())
            .accessibilityHint(acik ? "İşyerlerini gizler" : "İşyerlerini gösterir")
            if acik {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(isyerleri) { isyeriSatiri($0, sorulan: false) }
                    let ayni = pay.adet - isyerleri.reduce(0) { $0 + $1.kalemler.count }
                    if ayni > 0 {
                        Text("\(ayni) işlem, elle yazdığın kaydın kategorisini aldı.").font(.footnote).foregroundStyle(Color.soluk).padding(.bottom, 10)
                    }
                }
                .padding(.leading, 14)
                .overlay(alignment: .leading) { Color.cizgi.frame(width: 2) }
                .padding(.vertical, 6)
            }
        }
        .id("kategori " + pay.kategori)
    }

    private var altCubuk: some View {
        VStack(alignment: .leading, spacing: 10) {
            if yazilamadi {
                Label("Kaydedilemedi, hiçbir şey değişmedi. Telefonda boş yer olduğuna bakıp yeniden dene.", systemImage: "exclamationmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.kiremit)
            } else if taslak.secilmeyen > 0 {
                Text("Seçmediklerin toplama girer, Sınıflandırılmadı altında durur.")
                    .font(.footnote)
                    .foregroundStyle(Color.soluk)
            }
            if taslak.kalemler.isEmpty {
                Button("Kapat") { bitti(nil) }.buttonStyle(AnaDugme())
            } else {
                Button("\(taslak.kalemler.count) işlemi kaydet") {
                    if ekstre.tutuyor && taslak.cevapsiz == 0 { kaydet() } else { kaydetSor = true }
                }
                .buttonStyle(AnaDugme())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.zemin)
    }

    // MARK: Kaydetme

    private var soru: (baslik: String, yazi: String) {
        let ayni = "\(taslak.cevapsiz) harcamayı elle de yazmış olabilirsin. Cevaplamazsan ikisi de sayılır."
        guard !ekstre.tutuyor else { return ("Aynı harcama olabilir", ayni) }
        return ("Toplam tutmuyor", "\(fark) Kaydedersen bu ekstre \"toplam tutmadı\" diye işaretli kalır." + (taslak.cevapsiz > 0 ? " " + ayni : ""))
    }

    private func kaydet() {
        if depo.degistir({ taslak.uygula(&$0, bugun: .bugun) }) { bitti(ekstre.kesim.ayi) } else { yazilamadi = true }
    }
}
