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

    /// Diğerleri yalnızca ekstreden gelen kayıtta seçilir.
    var elleSecilir: Bool { ![Self.nakit, Self.banka, Self.belirsiz, Self.sayilmaz].contains(id) }

    /// Ekstreden gelen kayıtta seçilebilenler.
    var ekstredeSecilir: Bool { tur == .gider && id != Self.belirsiz }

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
        Kategori(id: "diger", ad: "Diğer", tur: .gider),
        Kategori(id: belirsiz, ad: "Sınıflandırılmadı", tur: .gider),
        Kategori(id: sayilmaz, ad: "Gider sayılmaz", tur: .gider),
        Kategori(id: "maas", ad: "Maaş", tur: .gelir),
        Kategori(id: "ek-gelir", ad: "Ek gelir", tur: .gelir),
        Kategori(id: "diger-gelir", ad: "Diğer", tur: .gelir),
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
    static let guncelSurum = 2

    var surum = Veri.guncelSurum
    var kategoriler = Kategori.baslangic
    var kayitlar: [Kayit] = []
    var ekstreler: [Ekstre] = []
    /// İşyeri anahtarı → kullanıcının seçtiği kategori.
    var ogrenilen: [String: String] = [:]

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
}

extension Veri: Codable {
    private enum Alan: String, CodingKey { case surum, kategoriler, kayitlar, ekstreler, ogrenilen }

    init(from decoder: Decoder) throws {
        let kap = try decoder.container(keyedBy: Alan.self)
        kategoriler = try kap.decode([Kategori].self, forKey: .kategoriler)
        kayitlar = try kap.decode([Kayit].self, forKey: .kayitlar)
        if try kap.decode(Int.self, forKey: .surum) >= 2 {
            ekstreler = try kap.decode([Ekstre].self, forKey: .ekstreler)
            ogrenilen = try kap.decode([String: String].self, forKey: .ogrenilen)
        }
        kategoriler += Kategori.baslangic.filter { [Kategori.belirsiz, Kategori.sayilmaz].contains($0.id) && !kategoriler.map(\.id).contains($0.id) }
    }

    func encode(to encoder: Encoder) throws {
        var kap = encoder.container(keyedBy: Alan.self)
        try kap.encode(surum, forKey: .surum)
        try kap.encode(kategoriler, forKey: .kategoriler)
        try kap.encode(kayitlar, forKey: .kayitlar)
        try kap.encode(ekstreler, forKey: .ekstreler)
        try kap.encode(ogrenilen, forKey: .ogrenilen)
    }
}
