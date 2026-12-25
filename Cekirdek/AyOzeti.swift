import CoreGraphics
import Foundation

/// Bir ayın geliri, gideri ve kategorilere dağılımı. Tutarlar kuruştur.
struct AyOzeti: Equatable {
    struct Pay: Equatable, Identifiable {
        let kategori: Kategori
        let tutar: Int
        var id: String { kategori.id }

        /// Büyükten küçüğe, eşitse ada göre.
        static func sira(_ a: Pay, _ b: Pay) -> Bool { (b.tutar, a.kategori.ad) < (a.tutar, b.kategori.ad) }
    }

    let gelir: Int
    /// Büyükten küçüğe. İadesi harcamasından çok olan kategori eksi çıkar.
    let giderler: [Pay]
    /// Kart ödemesi gibi toplama girmeyen kayıtların sayısı.
    let sayilmayan: Int
    /// Elle yazıldığı için nakit çekimden düşülen harcama.
    let dusulenNakit: Int

    var gider: Int { giderler.reduce(0) { $0 + $1.tutar } }
    var kalan: Int { gelir - gider }
    var bos: Bool { gelir == 0 && giderler.isEmpty }
    /// Bir tutarda kuruş varsa ekrandaki hepsi kuruşlu yazılır, alt alta hizalı durur.
    var kurusVar: Bool { gelir % 100 != 0 || giderler.contains { $0.tutar % 100 != 0 } }

    init(_ veri: Veri, _ ay: Ay) {
        let kayitlar = veri.kayitlar.filter { $0.tarih.ayi == ay }
        gelir = kayitlar.filter { $0.tur == .gelir }.reduce(0) { $0 + $1.tutar }
        let giderKayitlari = kayitlar.filter { $0.tur == .gider && $0.kategori != Kategori.sayilmaz }
        sayilmayan = kayitlar.filter { $0.tur == .gider }.count - giderKayitlari.count
        // Nakit çekim giderdir; elle yazılan nakit harcama iki kez sayılmasın diye ondan düşülür.
        let cekilen = giderKayitlari.filter { $0.kategori == Kategori.nakit }.reduce(0) { $0 + $1.tutar }
        let dusulen = min(max(0, cekilen), giderKayitlari.filter { $0.nakit && $0.kaynak == nil }.reduce(0) { $0 + $1.tutar })
        dusulenNakit = dusulen
        giderler = Dictionary(grouping: giderKayitlari, by: \.kategori)
            .map { id, kayitlar in
                let tutar = kayitlar.reduce(0) { $0 + $1.tutar }
                return Pay(kategori: veri.kategori(id, .gider), tutar: id == Kategori.nakit ? tutar - dusulen : tutar)
            }
            .sorted(by: Pay.sira)
    }
}

/// Ayın geliri bir şerittir: harcamalar ondan kesilir, kalan sonda durur.
struct Dilim: Equatable {
    enum Cesit: Equatable {
        /// 0 en büyük; `enCok - 1` "Diğerleri" ile ortak.
        case harcama(sira: Int)
        case kalan
        /// Gelirden fazla harcanan kısım.
        case asim
    }

    static let enCok = 5

    let ad: String
    let tutar: Int
    let cesit: Cesit

    static func olustur(_ ozet: AyOzeti) -> [Dilim] {
        var paylar = ozet.giderler.filter { $0.tutar > 0 }.map { (ad: $0.kategori.ad, tutar: $0.tutar) }
        // İade eksi dilim olarak çizilemez; harcanabilecek yeri büyütür.
        let harcama = paylar.reduce(0) { $0 + $1.tutar }
        if paylar.count > enCok {
            let digerleri = paylar[(enCok - 1)...].reduce(0) { $0 + $1.tutar }
            paylar = paylar.prefix(enCok - 1) + [(ad: "Diğerleri", tutar: digerleri)]
        }
        // Gelir yazılmadıysa aşım da yoktur; harcamalar bütün şeridi doldurur.
        var yer = ozet.gelir > 0 ? ozet.gelir + harcama - ozet.gider : harcama
        var sonuc: [Dilim] = []
        for (sira, pay) in paylar.enumerated() where yer > 0 {
            sonuc.append(Dilim(ad: pay.ad, tutar: min(pay.tutar, yer), cesit: .harcama(sira: sira)))
            yer -= min(pay.tutar, yer)
        }
        if ozet.gelir > 0, ozet.kalan != 0 {
            sonuc.append(ozet.kalan > 0
                ? Dilim(ad: "Kalan", tutar: ozet.kalan, cesit: .kalan)
                : Dilim(ad: "Aşım", tutar: -ozet.kalan, cesit: .asim))
        }
        return sonuc
    }

    /// Dilimlerin genişliği. Çok küçük dilim de görünsün diye payı en geniş olandan alınır.
    static func genislikler(_ dilimler: [Dilim], toplam: CGFloat, bosluk: CGFloat = 2, enAz: CGFloat = 4) -> [CGFloat] {
        let yer = toplam - bosluk * CGFloat(dilimler.count - 1)
        let butun = dilimler.reduce(0) { $0 + $1.tutar }
        guard butun > 0, yer > enAz * CGFloat(dilimler.count) else { return dilimler.map { _ in 0 } }
        var sonuc = dilimler.map { max(enAz, yer * CGFloat($0.tutar) / CGFloat(butun)) }
        let genis = sonuc.indices.max { sonuc[$0] < sonuc[$1] }!
        sonuc[genis] -= sonuc.reduce(0, +) - yer
        return sonuc
    }
}
