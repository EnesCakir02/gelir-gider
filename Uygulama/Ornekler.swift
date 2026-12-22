#if DEBUG
import Foundation

/// Ekran görüntüleri için uydurma veri: -ornek dolu | asim | gelirsiz | kurus | bos | bozuk
enum Ornek {
    static func depo(_ ad: String) -> Depo {
        let klasor = FileManager.default.temporaryDirectory.appendingPathComponent("ornek-\(UUID().uuidString)")
        let dosya = VeriDosyasi(klasor: klasor)
        if ad == "bozuk" {
            try? FileManager.default.createDirectory(at: klasor, withIntermediateDirectories: true)
            try? Data("{".utf8).write(to: dosya.adres)
        } else if ad != "bos" {
            var veri = Veri()
            veri.kayitlar = kayitlar(ad)
            try? dosya.yaz(veri)
        }
        return Depo(klasor: klasor)
    }

    private static func kayitlar(_ ad: String) -> [Kayit] {
        let bugun = Gun.bugun
        func kayit(_ tur: Tur, _ kategori: String, _ lira: Double, _ gun: Int, _ not: String = "", nakit: Bool = false) -> Kayit {
            Kayit(tur: tur, tutar: Int((lira * 100).rounded()), kategori: kategori,
                  tarih: Gun(yil: bugun.yil, ay: bugun.ay, gun: min(gun, bugun.gun)), not: not, nakit: nakit)
        }
        let maas = kayit(.gelir, "maas", 42_000, 1)
        let giderler = [
            kayit(.gider, "kira", 15_000, 1), kayit(.gider, "market", 2_400, 6, "Haftalık alışveriş"),
            kayit(.gider, "market", 850, 12, "Pazar", nakit: true), kayit(.gider, "market", 3_950, 19),
            kayit(.gider, "fatura", 3_100, 10, "Elektrik ve doğal gaz"), kayit(.gider, "ulasim", 1_900, 14),
            kayit(.gider, "yemek", 1_200, 16, nakit: true),
        ]
        switch ad {
        case "asim":
            return [maas] + giderler + [
                kayit(.gider, "alisveris", 18_400, 20, "Telefon"), kayit(.gider, "saglik", 1_600, 21), kayit(.gider, "egitim", 900, 22),
            ]
        case "gelirsiz":
            return giderler
        case "kurus":
            return [kayit(.gelir, "maas", 142_000.75, 1)] + giderler + [kayit(.gider, "abonelik", 229.99, 3)]
        default:
            return [maas, kayit(.gelir, "ek-gelir", 3_000, 8, "Eski bisiklet")] + giderler
        }
    }
}
#endif
