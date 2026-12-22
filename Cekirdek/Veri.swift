import Foundation

enum Tur: String, Codable {
    case gelir, gider
}

struct Kategori: Codable, Hashable, Identifiable {
    let id: String
    var ad: String
    let tur: Tur

    /// Nakit çekim ve banka ücreti ekstreden gelir, elle seçilmez.
    var elleSecilir: Bool { id != "nakit" && id != "banka" }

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
        Kategori(id: "nakit", ad: "Nakit", tur: .gider),
        Kategori(id: "banka", ad: "Banka ücretleri", tur: .gider),
        Kategori(id: "diger", ad: "Diğer", tur: .gider),
        Kategori(id: "maas", ad: "Maaş", tur: .gelir),
        Kategori(id: "ek-gelir", ad: "Ek gelir", tur: .gelir),
        Kategori(id: "diger-gelir", ad: "Diğer", tur: .gelir),
    ]
}

/// Elle yazılan bir gelir ya da gider. Tutar kuruştur ve hep artıdır.
struct Kayit: Codable, Equatable, Identifiable {
    var id = UUID()
    var tur: Tur
    var tutar: Int
    var kategori: String
    var tarih: Gun
    var not = ""
    /// Nakit ödendi; ekstredeki nakit çekimden düşülür.
    var nakit = false
}

struct Veri: Codable, Equatable {
    static let guncelSurum = 1

    var surum = Veri.guncelSurum
    var kategoriler = Kategori.baslangic
    var kayitlar: [Kayit] = []

    func kategori(_ id: String, _ tur: Tur) -> Kategori {
        kategoriler.first { $0.id == id } ?? Kategori(id: id, ad: "Kategorisiz", tur: tur)
    }
}
