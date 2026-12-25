import Foundation

enum Tur: String, Codable {
    case gelir, gider
}

struct Kategori: Codable, Hashable, Identifiable {
    let id: String
    var ad: String
    let tur: Tur

    static let nakit = "nakit"
    static let banka = "banka"
    /// Seçilmeden kaydedilen ekstre işlemleri; toplama girer.
    static let belirsiz = "belirsiz"
    /// Kart borcu ödemesi gibi gider olmayan işlemler; toplama girmez.
    static let sayilmaz = "sayilmaz"
    static let diger = "diger"
    static let digerGelir = "diger-gelir"

    /// Diğerleri yalnızca ekstreden gelen kayıtta seçilir.
    var elleSecilir: Bool { ![Self.nakit, Self.banka, Self.belirsiz, Self.sayilmaz].contains(id) }

    /// Ekstreden gelen kayıtta seçilebilenler.
    var ekstredeSecilir: Bool { tur == .gider && id != Self.belirsiz }

    /// Uygulamanın kendi kullandığı kategoriler; listede görünmez.
    var degistirilir: Bool { ![Self.belirsiz, Self.sayilmaz].contains(id) }
    /// Hesap kurallarının dayandığı kategoriler silinmez, yalnızca adları değişir.
    var silinir: Bool { degistirilir && ![Self.nakit, Self.banka, Self.diger, Self.digerGelir].contains(id) }

    static let baslangic: [Kategori] = [
        Kategori(id: "market", ad: "Market", tur: .gider),
        Kategori(id: "yemek", ad: "Yemek", tur: .gider),
        Kategori(id: "ulasim", ad: "Ulaşım", tur: .gider),
        Kategori(id: "kira", ad: "Kira", tur: .gider),
        Kategori(id: "fatura", ad: "Faturalar", tur: .gider),
        Kategori(id: "abonelik", ad: "Abonelik", tur: .gider),
        Kategori(id: "alisveris", ad: "Alışveriş", tur: .gider),
        Kategori(id: "saglik", ad: "Sağlık", tur: .gider),
        Kategori(id: "egitim", ad: "Eğitim", tur: .gider),
        Kategori(id: "eglence", ad: "Eğlence", tur: .gider),
        Kategori(id: nakit, ad: "Nakit", tur: .gider),
        Kategori(id: banka, ad: "Banka ücretleri", tur: .gider),
        Kategori(id: diger, ad: "Diğer", tur: .gider),
        Kategori(id: belirsiz, ad: "Sınıflandırılmadı", tur: .gider),
        Kategori(id: sayilmaz, ad: "Gider sayılmaz", tur: .gider),
        Kategori(id: "maas", ad: "Maaş", tur: .gelir),
        Kategori(id: "ek-gelir", ad: "Ek gelir", tur: .gelir),
        Kategori(id: digerGelir, ad: "Diğer", tur: .gelir),
    ]
}

/// Bir gelir ya da gider. Tutar kuruştur ve artıdır; yalnızca ekstredeki iade ve kart ödemesi eksidir.
struct Kayit: Codable, Equatable, Identifiable {
    var id = UUID()
    var tur: Tur
    var tutar: Int
    var kategori: String
    /// Hangi aya yazıldığı. Taksitte kesim günüdür; alışverişin günü `kaynak`tadır.
    var tarih: Gun
    var not = ""
    /// Nakit ödendi; ekstredeki nakit çekimden düşülür.
    var nakit = false
    /// Elle yazılan kayıtta nil.
    var kaynak: Kaynak?
    /// Kaydı kendiliğinden ekleyen `Tekrar`.
    var tekrar: UUID?
}

/// Ekstreden gelen kaydın ekstredeki hâli.
struct Kaynak: Codable, Equatable {
    let ekstre: UUID
    let aciklama: String
    let isyeri: String
    let islemTarihi: Gun
    let taksit: Taksit?
    let kart: String?
    /// Kategorisi yalnızca bu kayıt için seçildi; işyerinin kategorisi değişince değişmez.
    var elleKategori: Bool
}

/// Kaydedilmiş bir ekstre. PDF'in kendisi saklanmaz.
struct Ekstre: Codable, Equatable, Identifiable {
    var id = UUID()
    let kart: String?
    let baslangic: Gun
    let kesim: Gun
    let donemBorcu: Int
    let fark: Int
    let tuttu: Bool
    let yuklendi: Gun
    /// Ekstredeki işlemle aynı olduğu için yerini ona bırakan elle yazılmış kayıtlar; ekstre silinirse geri gelir.
    var birlesen: [Kayit] = []
}

struct Veri: Equatable {
    static let guncelSurum = 3

    var surum = Veri.guncelSurum
    var kategoriler = Kategori.baslangic
    var kayitlar: [Kayit] = []
    var ekstreler: [Ekstre] = []
    /// İşyeri anahtarı → kullanıcının seçtiği kategori.
    var ogrenilen: [String: String] = [:]
    var tekrarlar: [Tekrar] = []

    func kategori(_ id: String, _ tur: Tur) -> Kategori {
        kategoriler.first { $0.id == id } ?? Kategori(id: id, ad: "Kategorisiz", tur: tur)
    }

    /// İşyerinin kategorisini öğrenir; tek tek seçilenler dışındaki eski kayıtlarını da değiştirir.
    mutating func isyeriniDegistir(_ isyeri: String, _ kategori: String) {
        ogrenilen[isyeri] = kategori
        for i in kayitlar.indices where kayitlar[i].kaynak?.isyeri == isyeri && kayitlar[i].kaynak?.elleKategori == false {
            kayitlar[i].kategori = kategori
        }
    }

    /// Ekstreyi bütün kayıtlarıyla siler, yerini aldığı elle yazılmış kayıtları geri getirir.
    mutating func ekstreSil(_ id: UUID) {
        guard let yer = ekstreler.firstIndex(where: { $0.id == id }) else { return }
        kayitlar.removeAll { $0.kaynak?.ekstre == id }
        kayitlar += ekstreler.remove(at: yer).birlesen
    }

    /// Aynı türde bu adda başka kategori var mı; büyük küçük harf ve Türkçe harf farkı sayılmaz.
    func kategoriAdiVar(_ ad: String, _ tur: Tur, haric: String? = nil) -> Bool {
        kategoriler.contains { $0.tur == tur && $0.id != haric && Isyeri.sade($0.ad) == Isyeri.sade(ad) }
    }

    /// Yeni kategori "Diğer"den önce durur.
    mutating func kategoriEkle(_ ad: String, _ tur: Tur) {
        let diger = kategoriler.firstIndex { $0.id == (tur == .gider ? Kategori.diger : Kategori.digerGelir) }
        kategoriler.insert(Kategori(id: UUID().uuidString, ad: ad, tur: tur), at: diger ?? kategoriler.endIndex)
    }

    /// Kategoriyi siler; kayıtları "Diğer"e geçer, ona bağlanan işyerleri unutulur.
    mutating func kategoriSil(_ id: String) {
        guard let yer = kategoriler.firstIndex(where: { $0.id == id }), kategoriler[yer].silinir else { return }
        let yeni = kategoriler.remove(at: yer).tur == .gider ? Kategori.diger : Kategori.digerGelir
        for i in kayitlar.indices where kayitlar[i].kategori == id { kayitlar[i].kategori = yeni }
        for i in tekrarlar.indices where tekrarlar[i].kategori == id { tekrarlar[i].kategori = yeni }
        for i in ekstreler.indices {
            for j in ekstreler[i].birlesen.indices where ekstreler[i].birlesen[j].kategori == id { ekstreler[i].birlesen[j].kategori = yeni }
        }
        ogrenilen = ogrenilen.filter { $0.value != id }
    }
}

extension Veri: Codable {
    private enum Alan: String, CodingKey { case surum, kategoriler, kayitlar, ekstreler, ogrenilen, tekrarlar }

    init(from decoder: Decoder) throws {
        let kap = try decoder.container(keyedBy: Alan.self)
        kategoriler = try kap.decode([Kategori].self, forKey: .kategoriler)
        kayitlar = try kap.decode([Kayit].self, forKey: .kayitlar)
        let eskiSurum = try kap.decode(Int.self, forKey: .surum)
        if eskiSurum >= 2 {
            ekstreler = try kap.decode([Ekstre].self, forKey: .ekstreler)
            ogrenilen = try kap.decode([String: String].self, forKey: .ogrenilen)
        }
        if eskiSurum >= 3 { tekrarlar = try kap.decode([Tekrar].self, forKey: .tekrarlar) }
        kategoriler += Kategori.baslangic.filter { [Kategori.belirsiz, Kategori.sayilmaz].contains($0.id) && !kategoriler.map(\.id).contains($0.id) }
    }

    func encode(to encoder: Encoder) throws {
        var kap = encoder.container(keyedBy: Alan.self)
        try kap.encode(surum, forKey: .surum)
        try kap.encode(kategoriler, forKey: .kategoriler)
        try kap.encode(kayitlar, forKey: .kayitlar)
        try kap.encode(ekstreler, forKey: .ekstreler)
        try kap.encode(ogrenilen, forKey: .ogrenilen)
        try kap.encode(tekrarlar, forKey: .tekrarlar)
    }
}
