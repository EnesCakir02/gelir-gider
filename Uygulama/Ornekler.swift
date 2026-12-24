#if DEBUG
import Foundation

/// Ekran görüntüleri için uydurma veri: -ornek dolu | asim | gelirsiz | kurus | bos | bozuk | ekstreli | tutmadi | benzer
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
            if ad == "ekstreli" || ad == "tutmadi" { EkstreTaslagi(ekstre(eksik: ad == "tutmadi" ? 24_550 : 0), veri).uygula(&veri, bugun: .bugun) }
            try? dosya.yaz(veri)
        }
        return Depo(klasor: klasor)
    }

    /// Bu ayın 14'ünde kesilmiş uydurma ekstre.
    private static func ekstre(eksik: Int) -> KartEkstresi {
        let ay = Gun.bugun.ayi, kesim = Gun(yil: ay.yil, ay: ay.ay, gun: 14)
        func islem(_ ad: String, _ kurus: Int, _ gun: Int, _ taksit: Taksit? = nil) -> Islem {
            Islem(tarih: Gun(yil: ay.yil, ay: ay.ay, gun: gun), aciklama: ad, tutar: kurus, taksit: taksit, kart: "3456")
        }
        let islemler = [
            islem("İNTERNET Şb-Ödemeniz için Teşekkürler", -400_000, 2),
            islem("YILDIZ ELEKTRONİK", 85_000, 1, Taksit(sira: 4, adet: 6, toplam: 510_000)),
            islem("KAĞITHANE ŞARKÜTERİ", 245_050, 3), islem("GÜMÜŞ PETROL ANKARA TR", 150_000, 4), islem("KÖŞE KAHVE", 12_000, 6),
            islem("KÖŞE KAHVE", 14_500, 9), islem("ÇAĞRI GİYİM", -39_990, 10), islem("DİJİTAL/abone.com.tr", 9_999, 11), islem("IŞIK ECZANESİ", 31_025, 12),
        ]
        let borc = 400_000 + islemler.reduce(0) { $0 + $1.tutar } + eksik
        return KartEkstresi(kart: "3456", baslangic: kesim.birAyOnceninErtesi, kesim: kesim, donemBorcu: borc, genelToplam: borc,
                            oncekiBakiye: 400_000, islemler: islemler, okunamayan: [])
    }

    private static func kayitlar(_ ad: String) -> [Kayit] {
        if ad == "benzer" {
            // Testler/uydurma/kart.pdf'teki kahveyle aynı tutar.
            return [Kayit(tur: .gider, tutar: 12_000, kategori: "eglence", tarih: Gun(yil: 2026, ay: 11, gun: 21), not: "Ayşe ile", nakit: true)]
        }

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
