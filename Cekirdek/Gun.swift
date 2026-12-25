import Foundation

struct Ay: Hashable, Comparable {
    static let adlar = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]

    let yil: Int
    let ay: Int

    var onceki: Ay { ay == 1 ? Ay(yil: yil - 1, ay: 12) : Ay(yil: yil, ay: ay - 1) }
    var sonraki: Ay { ay == 12 ? Ay(yil: yil + 1, ay: 1) : Ay(yil: yil, ay: ay + 1) }

    var gunSayisi: Int {
        switch ay {
        case 2: return yil % 4 == 0 && (yil % 100 != 0 || yil % 400 == 0) ? 29 : 28
        case 4, 6, 9, 11: return 30
        default: return 31
        }
    }

    /// Ayın bu günü; ay daha kısaysa son günü.
    func gun(_ n: Int) -> Gun { Gun(yil: yil, ay: ay, gun: min(n, gunSayisi)) }

    static func < (a: Ay, b: Ay) -> Bool { (a.yil, a.ay) < (b.yil, b.ay) }
}

/// Kayıt dosyasında "2026-12" diye durur.
extension Ay: Codable {
    init(from decoder: Decoder) throws {
        let metin = try decoder.singleValueContainer().decode(String.self)
        guard let p = metin.eslesme(#"^(\d{4})-(\d{2})$"#), (1...12).contains(Int(p[2])!) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "geçersiz ay"))
        }
        self.init(yil: Int(p[1])!, ay: Int(p[2])!)
    }

    func encode(to encoder: Encoder) throws {
        var kap = encoder.singleValueContainer()
        try kap.encode(String(format: "%04d-%02d", yil, ay))
    }
}

/// Saat dilimi olmayan takvim günü; telefon başka ülkedeyken gün kaymaz.
struct Gun: Hashable, Comparable {
    let yil: Int
    let ay: Int
    let gun: Int

    init(yil: Int, ay: Int, gun: Int) {
        self.yil = yil
        self.ay = ay
        self.gun = gun
    }

    /// Ekstredeki yazım: "14/12/2026"
    init?(_ metin: String) {
        guard let p = metin.eslesme(#"^(\d{2})/(\d{2})/(\d{4})$"#) else { return nil }
        self.init(denetli: Int(p[3])!, Int(p[2])!, Int(p[1])!)
    }

    private init?(denetli yil: Int, _ ay: Int, _ gun: Int) {
        guard (1...12).contains(ay), (1...Ay(yil: yil, ay: ay).gunSayisi).contains(gun) else { return nil }
        self.init(yil: yil, ay: ay, gun: gun)
    }

    var ayi: Ay { Ay(yil: yil, ay: ay) }

    static func < (a: Gun, b: Gun) -> Bool { (a.yil, a.ay, a.gun) < (b.yil, b.ay, b.gun) }
}

/// Kayıt dosyasında "2026-12-23" diye durur.
extension Gun: Codable {
    init(from decoder: Decoder) throws {
        let metin = try decoder.singleValueContainer().decode(String.self)
        guard let p = metin.eslesme(#"^(\d{4})-(\d{2})-(\d{2})$"#),
              let gun = Gun(denetli: Int(p[1])!, Int(p[2])!, Int(p[3])!) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "geçersiz gün"))
        }
        self = gun
    }

    func encode(to encoder: Encoder) throws {
        var kap = encoder.singleValueContainer()
        try kap.encode(String(format: "%04d-%02d-%02d", yil, ay, gun))
    }
}

extension Gun {
    /// Telefonun takvimi başka olsa da miladi.
    static var takvim: Calendar { Calendar(identifier: .gregorian) }
    static var bugun: Gun { Gun(Date()) }

    init(_ tarih: Date) {
        let p = Gun.takvim.dateComponents([.year, .month, .day], from: tarih)
        self.init(yil: p.year!, ay: p.month!, gun: p.day!)
    }

    /// Öğle vakti; yaz saati geçişinde gün değişmez.
    var tarih: Date { Gun.takvim.date(from: DateComponents(year: yil, month: ay, day: gun, hour: 12))! }

    /// Bu gün eksi öteki gün.
    func gunFarki(_ oteki: Gun) -> Int { Gun.takvim.dateComponents([.day], from: oteki.tarih, to: tarih).day! }

    /// Kesim günü bilinen bir ekstre döneminin ilk günü: 14 Aralık → 15 Kasım.
    var birAyOnceninErtesi: Gun {
        let onceki = ayi.onceki
        return gun < onceki.gunSayisi ? Gun(yil: onceki.yil, ay: onceki.ay, gun: gun + 1) : Gun(yil: yil, ay: ay, gun: 1)
    }
}

extension String {
    /// Kalıp uyarsa [tamamı, 1. ayraç, 2. ayraç...]; boş kalan ayraç "" olur.
    func eslesme(_ kalip: String) -> [String]? {
        guard let ifade = try? NSRegularExpression(pattern: kalip),
              let m = ifade.firstMatch(in: self, range: NSRange(startIndex..., in: self)) else { return nil }
        return (0..<m.numberOfRanges).map { i in
            Range(m.range(at: i), in: self).map { String(self[$0]) } ?? ""
        }
    }
}
