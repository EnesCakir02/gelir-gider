import Foundation

/// Okunan ekstrenin kaydedilmeden önceki hâli: neyin nereye yazılacağı ve kullanıcının seçimleri.
struct EkstreTaslagi {
    struct Kalem: Identifiable, Equatable {
        let id: Int
        let islem: Islem
        let isyeri: String
        /// Uygulamanın bulduğu kategori.
        let oneri: String?
        /// Tutarı aynı, tarihi yakın, elle yazılmış kayıt.
        let benzer: Kayit?
        /// Kullanıcının "aynı mı?" cevabı.
        var ayni: Bool?
    }

    struct Grup: Identifiable, Equatable {
        let isyeri: String
        let kalemler: [Kalem]
        var id: String { isyeri }
        var ad: String { kalemler[0].islem.aciklama }
        var tutar: Int { kalemler.reduce(0) { $0 + $1.islem.tutar } }
    }

    struct Pay: Identifiable, Equatable {
        let kategori: String
        let adet: Int
        let tutar: Int
        var id: String { kategori }
    }

    let ekstre: KartEkstresi
    private(set) var kalemler: [Kalem]
    /// Daha önce kaydedildiği için atlanan işlemler.
    let zatenKayitli: Int
    /// İşyeri → bu ekranda seçilen kategori. Kaydedince hatırlanır.
    private(set) var secimler: [String: String] = [:]

    init(_ ekstre: KartEkstresi, _ veri: Veri) {
        self.ekstre = ekstre
        // Kayıtta kaç tane varsa o kadarı atlanır; aynı gün aynı yerden iki eşit harcama ikisi de kalır.
        var kayitli = Dictionary(veri.kayitlar.compactMap(Imza.init).map { ($0, 1) }, uniquingKeysWith: +)
        var elle = veri.kayitlar.filter { $0.kaynak == nil && $0.tur == .gider }
        var kalemler: [Kalem] = []
        // Kullanıcının sildiği kategori önerilmez, o işyeri sorulur.
        let kategoriler = Set(veri.kategoriler.map(\.id))
        for islem in ekstre.islemler {
            let imza = Imza(islem)
            if let n = kayitli[imza], n > 0 {
                kayitli[imza] = n - 1
                continue
            }
            let yakin = elle.indices
                .filter { elle[$0].tutar == islem.tutar && abs(elle[$0].tarih.gunFarki(islem.tarih)) <= 3 }
                .min { abs(elle[$0].tarih.gunFarki(islem.tarih)) < abs(elle[$1].tarih.gunFarki(islem.tarih)) }
            let bulunan = Siniflandirici.kategori(islem, ogrenilen: veri.ogrenilen) ?? (islem.tarihsiz && islem.tutar > 0 ? Kategori.banka : nil)
            kalemler.append(Kalem(
                id: kalemler.count, islem: islem, isyeri: Isyeri.anahtar(islem.aciklama),
                oneri: bulunan.flatMap { kategoriler.contains($0) ? $0 : nil },
                benzer: yakin.map { elle.remove(at: $0) }
            ))
        }
        self.kalemler = kalemler
        zatenKayitli = ekstre.islemler.count - kalemler.count
    }

    // MARK: Seçimler

    /// nil seçimi geri alır.
    mutating func sec(_ isyeri: String, _ kategori: String?) { secimler[isyeri] = kategori }

    mutating func cevapla(_ id: Int, ayni: Bool?) { kalemler[id].ayni = ayni }

    func kategori(_ k: Kalem) -> String? {
        if k.ayni == true, let benzer = k.benzer { return benzer.kategori }
        return secimler[k.isyeri] ?? k.oneri
    }

    /// Taksitler ilk alışveriş tarihiyle değil, bulundukları ekstrenin kesim günüyle yazılır.
    func tarih(_ k: Kalem) -> Gun { k.islem.taksit == nil ? k.islem.tarih : ekstre.kesim }

    // MARK: Ekranda gösterilenler

    /// Uygulamanın tanımadığı işyerleri; kullanıcı seçince de yerinde kalır.
    var sorulanlar: [Grup] { gruplar(kalemler.filter { $0.oneri == nil && $0.ayni != true }) }
    var secilmeyen: Int { kalemler.filter { kategori($0) == nil }.count }
    var benzerler: [Kalem] { kalemler.filter { $0.benzer != nil } }
    var cevapsiz: Int { kalemler.filter { $0.benzer != nil && $0.ayni == nil }.count }

    /// Kendiliğinden sınıflananlar, büyükten küçüğe; gider sayılmayanlar en sonda.
    var siniflananlar: [Pay] {
        Dictionary(grouping: kalemler.filter { $0.oneri != nil || $0.ayni == true }) { kategori($0)! }
            .map { Pay(kategori: $0, adet: $1.count, tutar: $1.reduce(0) { $0 + $1.islem.tutar }) }
            .sorted { a, b in
                let sonda = (a.kategori == Kategori.sayilmaz, b.kategori == Kategori.sayilmaz)
                return sonda.0 != sonda.1 ? sonda.1 : (b.tutar, a.kategori) < (a.tutar, b.kategori)
            }
    }

    /// Bir kategorideki kendiliğinden sınıflanan işyerleri. Elle yazılanla aynı olanlar o kaydın kategorisini aldığı için yoktur.
    func isyerleri(_ kategori: String) -> [Grup] {
        gruplar(kalemler.filter { $0.oneri != nil && $0.ayni != true && self.kategori($0) == kategori })
    }

    /// Hangi aya kaç işlem yazılacağı, eskiden yeniye.
    var aylar: [(ay: Ay, adet: Int)] {
        Dictionary(grouping: kalemler) { tarih($0).ayi }.map { (ay: $0, adet: $1.count) }.sorted { $0.ay < $1.ay }
    }

    private func gruplar(_ kalemler: [Kalem]) -> [Grup] {
        Dictionary(grouping: kalemler, by: \.isyeri).map { Grup(isyeri: $0, kalemler: $1) }.sorted { $0.kalemler[0].id < $1.kalemler[0].id }
    }

    // MARK: Kaydetme

    func uygula(_ veri: inout Veri, bugun: Gun) {
        guard !kalemler.isEmpty else { return }
        let kart = ekstre.kart ?? ekstre.islemler.lazy.compactMap(\.kart).first
        // Aynı ekstrenin yeni bulunan satırları eskisine eklenir; listede iki kez durmaz.
        let eski = veri.ekstreler.firstIndex { $0.kart == kart && $0.kesim == ekstre.kesim }.map { veri.ekstreler.remove(at: $0) }
        var yeni = Ekstre(
            id: eski?.id ?? UUID(), kart: kart, baslangic: ekstre.baslangic, kesim: ekstre.kesim, donemBorcu: ekstre.donemBorcu,
            fark: ekstre.fark, tuttu: ekstre.tutuyor, yuklendi: bugun, birlesen: eski?.birlesen ?? []
        )
        for (isyeri, kategori) in secimler { veri.isyeriniDegistir(isyeri, kategori) }
        for k in kalemler {
            // Elle yazılanın son hâli alınır.
            let ayni = k.ayni == true ? veri.kayitlar.first { $0.id == k.benzer?.id } : nil
            if let ayni {
                veri.kayitlar.removeAll { $0.id == ayni.id }
                yeni.birlesen.append(ayni)
            }
            veri.kayitlar.append(Kayit(
                tur: .gider, tutar: k.islem.tutar, kategori: ayni?.kategori ?? kategori(k) ?? Kategori.belirsiz, tarih: tarih(k), not: ayni?.not ?? "",
                kaynak: Kaynak(ekstre: yeni.id, aciklama: k.islem.aciklama, isyeri: k.isyeri, islemTarihi: k.islem.tarih,
                               taksit: k.islem.taksit, kart: k.islem.kart, elleKategori: ayni != nil)
            ))
        }
        veri.ekstreler.append(yeni)
    }
}

/// İki ekstrede aynı satırı tanımaya yeten bilgiler.
private struct Imza: Hashable {
    let tarih: Gun
    let aciklama: String
    let tutar: Int
    let kart: String?
    let taksitSirasi: Int?

    init(_ i: Islem) {
        tarih = i.tarih
        aciklama = Isyeri.sade(i.aciklama)
        tutar = i.tutar
        kart = i.kart
        taksitSirasi = i.taksit?.sira
    }

    init?(_ k: Kayit) {
        guard let kaynak = k.kaynak else { return nil }
        tarih = kaynak.islemTarihi
        aciklama = Isyeri.sade(kaynak.aciklama)
        tutar = k.tutar
        kart = kaynak.kart
        taksitSirasi = kaynak.taksit?.sira
    }
}
