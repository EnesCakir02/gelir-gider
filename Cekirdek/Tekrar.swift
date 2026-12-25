import Foundation

/// Her ay aynı gün kendiliğinden eklenen gelir ya da gider: elden ödenen kira gibi, ekstrede görünmeyenler.
struct Tekrar: Codable, Equatable, Identifiable {
    var id = UUID()
    var tur: Tur
    var tutar: Int
    var kategori: String
    var not = ""
    var nakit = false
    /// Ayın günü. O gün olmayan ayda kayıt ayın son gününe yazılır.
    var gun: Int
    /// Sıradaki kaydın ayı. Eklenen kaydı kullanıcı silse de geri dönülmez.
    var sirada: Ay
    /// Son kaydın ayı; nil ise bitmez.
    var bitis: Ay?
    /// Kaydı eklenmiş son ay.
    var eklenen: Ay?

    var siradakiGun: Gun { sirada.gun(gun) }
    var bitti: Bool { bitis.map { $0 < sirada } ?? false }

    /// Bugüne kadar eklenmesi gereken kayıtların günleri, eskiden yeniye.
    func gunuGelenler(_ bugun: Gun) -> [Gun] {
        var gunler: [Gun] = []
        var ay = sirada
        while ay.gun(gun) <= bugun, bitis.map({ ay <= $0 }) ?? true {
            gunler.append(ay.gun(gun))
            ay = ay.sonraki
        }
        return gunler
    }

    /// Sıradaki kaydı başka güne alır. Gün aynıysa hiçbir şey değişmez; ayın 31'i şubatta 28'e inmiş olabilir.
    mutating func gunuDegistir(_ yeni: Gun) {
        guard yeni != siradakiGun else { return }
        gun = yeni.gun
        sirada = yeni.ayi
    }
}

extension Veri {
    /// Günü gelen tekrarlayan kayıtları ekler; uygulama aylarca açılmadıysa aradaki ayları da.
    mutating func tekrarlariEkle(_ bugun: Gun) {
        for i in tekrarlar.indices {
            let t = tekrarlar[i]
            let gunler = t.gunuGelenler(bugun)
            guard let son = gunler.last else { continue }
            kayitlar += gunler.map { Kayit(tur: t.tur, tutar: t.tutar, kategori: t.kategori, tarih: $0, not: t.not, nakit: t.nakit, tekrar: t.id) }
            tekrarlar[i].eklenen = son.ayi
            tekrarlar[i].sirada = son.ayi.sonraki
        }
    }
}

extension Tekrar {
    /// "Her ayın 31'inde, kısa aylarda son gün"
    var gunYazisi: String {
        let ek: String
        switch (gun % 10, gun) {
        case (_, 10), (_, 30), (9, _): ek = "unda"
        case (_, 20), (2, _), (7, _): ek = "sinde"
        case (6, _): ek = "sında"
        case (3, _), (4, _): ek = "ünde"
        default: ek = "inde"
        }
        return "Her ayın \(gun)'\(ek)" + (gun > 28 ? ", kısa aylarda son gün" : "")
    }
}
