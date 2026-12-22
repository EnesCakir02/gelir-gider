import CoreGraphics
import Foundation

struct Gun: Hashable, Comparable, Codable {
    let yil: Int
    let ay: Int
    let gun: Int

    init(yil: Int, ay: Int, gun: Int) {
        self.yil = yil
        self.ay = ay
        self.gun = gun
    }

    /// "14/12/2026"
    init?(_ metin: String) {
        guard let p = metin.eslesme(#"^(\d{2})/(\d{2})/(\d{4})$"#) else { return nil }
        self.init(yil: Int(p[3])!, ay: Int(p[2])!, gun: Int(p[1])!)
        guard (1...12).contains(ay), (1...31).contains(gun) else { return nil }
    }

    static func < (a: Gun, b: Gun) -> Bool { (a.yil, a.ay, a.gun) < (b.yil, b.ay, b.gun) }
}

struct Taksit: Equatable {
    let sira: Int
    let adet: Int
    let toplam: Int
}

/// Ekstredeki bir işlem. Tutar kuruştur; harcama artı, ödeme ve iade eksidir.
struct Islem: Equatable {
    let tarih: Gun
    let aciklama: String
    let tutar: Int
    var taksit: Taksit?
    /// Kartın son dört hanesi; ilk kart başlığından önceki satırlarda nil.
    var kart: String?
    /// Ekstrede tarihi yazmıyor (faiz, ücret); hesap kesim gününe yazıldı.
    var tarihsiz = false
}

enum EkstreHatasi: Error, Equatable {
    case kartDegil(eksik: [String])
}

struct KartEkstresi {
    let kesim: Gun
    let donemBorcu: Int
    let genelToplam: Int
    let oncekiBakiye: Int
    let islemler: [Islem]
    /// Tabloda olup işleme çevrilemeyen satırlar.
    let okunamayan: [String]

    /// Okunan işlemlerle ekstredeki borcun farkı.
    var fark: Int { oncekiBakiye + islemler.reduce(0) { $0 + $1.tutar } - donemBorcu }
    var tutuyor: Bool { fark == 0 && genelToplam == donemBorcu && okunamayan.isEmpty }

    static func oku(_ veri: Data, sifre: String? = nil) throws -> KartEkstresi {
        var harfler = try PdfHarfleri.oku(veri, sifre: sifre)
        HarfCozucu.coz(&harfler)
        return try oku(Satir.olustur(harfler))
    }

    static func oku(_ satirlar: [Satir]) throws -> KartEkstresi {
        let borc = yaninda(satirlar, "Dönem Borcu") { Tutar($0)?.kurus }
        let kesim = yaninda(satirlar, "Hesap Kesim Tarihi") { Gun($0) }
        let tablo = tabloyuOku(satirlar)
        guard let borc, let kesim, let toplam = tablo.genelToplam else {
            throw EkstreHatasi.kartDegil(eksik: [
                borc == nil ? "Dönem Borcu" : nil,
                kesim == nil ? "Hesap Kesim Tarihi" : nil,
                !tablo.baslikVar ? "işlem tablosu" : tablo.genelToplam == nil ? "Genel Toplam" : nil,
            ].compactMap { $0 })
        }

        var onceki = 0, islemler: [Islem] = [], okunamayan: [String] = [], kart: String?
        for s in tablo.satirlar {
            if s.tutar == nil, let p = s.aciklama.eslesme(#"^(?:\*{4} ){3}(\d{4})\b"#) {
                kart = p[1]
            } else if let tutar = s.tutar, s.aciklama.hasPrefix("Önceki Dönem") {
                onceki += tutar
            } else if let tutar = s.tutar, !s.aciklama.isEmpty {
                var islem = Islem(tarih: s.tarih ?? kesim, aciklama: s.aciklama, tutar: tutar, kart: kart, tarihsiz: s.tarih == nil)
                if let p = s.aciklama.eslesme(#"^(.*?)\s*\(([\d,]+\.\d{2}) TL\)\s*(\d+)/(\d+)\.\s*taksit$"#), let t = Tutar(p[2]) {
                    islem = Islem(tarih: islem.tarih, aciklama: p[1], tutar: tutar,
                                  taksit: Taksit(sira: Int(p[3])!, adet: Int(p[4])!, toplam: t.kurus), kart: kart, tarihsiz: islem.tarihsiz)
                }
                islemler.append(islem)
            } else if s.tarih != nil || s.tutar != nil {
                okunamayan.append(s.aciklama.isEmpty ? "Açıklaması olmayan tutar" : s.aciklama)
            }
        }
        return KartEkstresi(kesim: kesim, donemBorcu: borc, genelToplam: toplam, oncekiBakiye: onceki, islemler: islemler, okunamayan: okunamayan)
    }

    // MARK: - Tablo

    private struct TabloSatiri {
        let sayfa: Int
        let y: CGFloat
        var tarih: Gun?
        var aciklama: String
        var tutar: Int?
    }

    private static func tabloyuOku(_ satirlar: [Satir]) -> (baslikVar: Bool, genelToplam: Int?, satirlar: [TabloSatiri]) {
        var sutun: ClosedRange<CGFloat>?
        var sonuc: [TabloSatiri] = []
        for s in satirlar {
            if let kalan = s.parcalar.first(where: { $0.metin.hasPrefix("Kalan Borç") }),
               let borc = s.parcalar.last(where: { $0.metin.hasPrefix("Borç Tutar") && $0.x1 < kalan.x1 }) {
                sutun = borc.x1...kalan.x1
                continue
            }
            guard let sutun else { continue }
            let tutarYeri = s.parcalar.firstIndex { sutun.contains($0.orta) && Tutar($0.metin) != nil }
            let tutar = tutarYeri.flatMap { Tutar(s.parcalar[$0].metin)?.kurus }
            if s.parcalar[0].metin.hasPrefix("Genel Toplam") { return (true, tutar, birlestir(sonuc)) }

            var yazilar = s.parcalar.enumerated().filter { $0.offset != tutarYeri && $0.element.x1 < sutun.lowerBound }.map(\.element.metin)
            var tarih: Gun?
            if let p = yazilar.first?.eslesme(#"^(\d{2}/\d{2}/\d{4})(?:\s+(.*))?$"#), let g = Gun(p[1]) {
                tarih = g
                yazilar[0] = p[2]
            }
            let aciklama = yazilar.filter { !$0.isEmpty }.joined(separator: " ")
            if tarih != nil || tutar != nil || !aciklama.isEmpty {
                sonuc.append(TabloSatiri(sayfa: s.sayfa, y: s.y, tarih: tarih, aciklama: aciklama, tutar: tutar))
            }
        }
        return (sutun != nil, nil, birlestir(sonuc))
    }

    /// Bazı tutarlar açıklamasından bir iki punto aşağıda durur ve ayrı satır gibi okunur; yerine takılır.
    private static func birlestir(_ satirlar: [TabloSatiri]) -> [TabloSatiri] {
        var sonuc = satirlar.filter { !($0.aciklama.isEmpty && $0.tarih == nil) }
        for t in satirlar where t.aciklama.isEmpty && t.tarih == nil {
            let yakin = sonuc.indices
                .filter { sonuc[$0].tutar == nil && sonuc[$0].sayfa == t.sayfa && abs(sonuc[$0].y - t.y) <= 4 }
                .min { abs(sonuc[$0].y - t.y) < abs(sonuc[$1].y - t.y) }
            if let yakin { sonuc[yakin].tutar = t.tutar } else { sonuc.append(t) }
        }
        return sonuc
    }

    /// Başlığın sağındaki ilk uygun değer ("Dönem Borcu | 2,880.94 TL").
    private static func yaninda<T>(_ satirlar: [Satir], _ baslik: String, _ cevir: (String) -> T?) -> T? {
        for s in satirlar {
            guard let b = s.parcalar.first(where: { $0.metin == baslik }) else { continue }
            let adaylar = satirlar.filter { $0.sayfa == s.sayfa && abs($0.y - s.y) < 4 }.flatMap(\.parcalar)
            if let deger = adaylar.filter({ $0.x1 > b.x2 }).sorted(by: { $0.x1 < $1.x1 }).lazy.compactMap({ cevir($0.metin) }).first {
                return deger
            }
        }
        return nil
    }
}

/// "1,234.56 TL" ya da "399.90(-)"
private struct Tutar {
    let kurus: Int

    init?(_ metin: String) {
        guard let p = metin.eslesme(#"^(\d{1,3}(?:,\d{3})*\.\d{2})\s*(\(-\)|-)?(?:\s*TL)?$"#),
              let k = Int(p[1].filter(\.isNumber)) else { return nil }
        kurus = p[2].isEmpty ? k : -k
    }
}

private extension String {
    /// Kalıp uyarsa [tamamı, 1. ayraç, 2. ayraç...]; boş kalan ayraç "" olur.
    func eslesme(_ kalip: String) -> [String]? {
        guard let ifade = try? NSRegularExpression(pattern: kalip),
              let m = ifade.firstMatch(in: self, range: NSRange(startIndex..., in: self)) else { return nil }
        return (0..<m.numberOfRanges).map { i in
            Range(m.range(at: i), in: self).map { String(self[$0]) } ?? ""
        }
    }
}
