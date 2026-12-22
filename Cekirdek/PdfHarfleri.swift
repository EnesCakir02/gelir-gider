import CoreGraphics
import Foundation

/// Sayfadaki tek bir harf: ham kodu, yeri ve şeklinin taban çizgisine göre ölçüsü.
final class Harf {
    let sayfa: Int
    let kod: UInt8
    let x: CGFloat
    let y: CGFloat
    let son: CGFloat
    let yazi: Int
    let boy: CGFloat
    /// Şeklin alt ve üst sınırı ile eni. Şekil bulunamazsa hepsi 0.
    let alt: CGFloat
    let ust: CGFloat
    let genis: CGFloat
    var c: Character
    var belirsiz: Bool

    init(sayfa: Int, kod: UInt8, x: CGFloat, y: CGFloat, son: CGFloat, yazi: Int, boy: CGFloat, kutu: CGRect?) {
        self.sayfa = sayfa
        self.kod = kod
        self.x = x
        self.y = y
        self.son = son
        self.yazi = yazi
        self.boy = boy
        alt = (kutu?.minY ?? 0) * boy
        ust = (kutu?.maxY ?? 0) * boy
        genis = (kutu?.width ?? 0) * boy
        c = Ebcdic.tablo[Int(kod)]
        belirsiz = c == Ebcdic.bilinmeyen
    }
}

/// Akbank harfleri bankanın ana bilgisayar koduyla (EBCDIC 500) yazar ve PDF'e çözme tablosu koymaz.
enum Ebcdic {
    static let bilinmeyen: Character = "¿"
    static let tablo: [Character] = Array(#"¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿ ¿¿¿¿¿¿¿ç¿[.<(+!&¿¿¿¿¿¿¿¿¿]$*);^¿/¿¿¿¿¿¿Ç¿¿,%_>?¿¿¿¿¿¿¿¿¿`:#@¿="¿abcdefghi¿¿¿¿¿¿¿jklmnopqr¿¿¿¿¿¿¿~stuvwxyz¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿¿|¿¿¿¿{ABCDEFGHI¿¿ö¿¿¿}JKLMNOPQR¿¿ü¿¿¿\¿STUVWXYZ¿¿Ö¿¿¿0123456789¿¿Ü¿¿¿"#)
}

enum PdfHatasi: Error, Equatable {
    case acilmadi
    case sifreGerek
    case yaziYok
}

enum PdfHarfleri {
    static func oku(_ veri: Data, sifre: String? = nil) throws -> [Harf] {
        guard let kaynak = CGDataProvider(data: veri as CFData), let belge = CGPDFDocument(kaynak) else {
            throw PdfHatasi.acilmadi
        }
        if !belge.isUnlocked, !belge.unlockWithPassword(sifre ?? "") { throw PdfHatasi.sifreGerek }
        guard belge.numberOfPages > 0 else { throw PdfHatasi.acilmadi }
        let cizer = SayfaOkuyucu()
        for no in 1...belge.numberOfPages {
            if let sayfa = belge.page(at: no) { cizer.oku(sayfa, no: no) }
        }
        let harfler = ciftleriAt(cizer.harfler)
        guard harfler.contains(where: { $0.c != " " }) else { throw PdfHatasi.yaziYok }
        return harfler
    }

    /// Kalın görünsün diye üst üste basılan aynı harfin biri atılır.
    private static func ciftleriAt(_ harfler: [Harf]) -> [Harf] {
        var atilan = Set<ObjectIdentifier>()
        for grup in Dictionary(grouping: harfler, by: { $0.sayfa * 256 + Int($0.kod) }).values {
            let l = grup.sorted { $0.x < $1.x }
            for i in l.indices {
                for j in l[(i + 1)...].indices {
                    if l[j].x - l[i].x >= 0.8 { break }
                    if abs(l[j].y - l[i].y) < 0.8 { atilan.insert(ObjectIdentifier(l[j])) }
                }
            }
        }
        return harfler.filter { !atilan.contains(ObjectIdentifier($0)) }
    }
}

// MARK: - Sayfa içeriği

private final class YaziTipi {
    let no: Int
    /// İki baytlı kodlar bu düzende yok; öyle bir yazı tipi okunmaz.
    let ikiBaytli: Bool
    private let sozluk: CGPDFDictionaryRef
    private let ilk: Int
    private let enler: [CGFloat]
    private let olcekX: CGFloat
    private let olcekY: CGFloat
    private var adlar: [Int: UnsafePointer<CChar>] = [:]
    private var kutular: [UInt8: CGRect?] = [:]

    init(_ sozluk: CGPDFDictionaryRef, no: Int) {
        self.no = no
        self.sozluk = sozluk
        let tur = Pdf.ad(sozluk, "Subtype")
        ikiBaytli = tur == "Type0"
        ilk = Int(Pdf.sayi(sozluk, "FirstChar") ?? 0)
        enler = Pdf.sayilar(sozluk, "Widths")
        let matris = Pdf.sayilar(sozluk, "FontMatrix")
        olcekX = tur == "Type3" && matris.count == 6 ? matris[0] : 0.001
        olcekY = tur == "Type3" && matris.count == 6 ? matris[3] : 0.001

        var kodlama: CGPDFDictionaryRef?
        var farklar: CGPDFArrayRef?
        guard CGPDFDictionaryGetDictionary(sozluk, "Encoding", &kodlama), let kodlama,
              CGPDFDictionaryGetArray(kodlama, "Differences", &farklar), let farklar else { return }
        var kod = 0
        for i in 0..<CGPDFArrayGetCount(farklar) {
            var sayi: CGPDFReal = 0
            var ad: UnsafePointer<CChar>?
            if CGPDFArrayGetNumber(farklar, i, &sayi) {
                kod = Int(sayi)
            } else if CGPDFArrayGetName(farklar, i, &ad), let ad {
                adlar[kod] = ad
                kod += 1
            }
        }
    }

    func en(_ kod: UInt8) -> CGFloat {
        let i = Int(kod) - ilk
        return enler.indices.contains(i) ? enler[i] * olcekX : 0
    }

    /// Harfin çizimini kaplayan kutu, 1 punto yazı için.
    func kutu(_ kod: UInt8, icerik: CGPDFContentStreamRef) -> CGRect? {
        if let bilinen = kutular[kod] { return bilinen }
        var cizimler: CGPDFDictionaryRef?
        var akis: CGPDFStreamRef?
        var sonuc: CGRect?
        if let ad = adlar[Int(kod)], CGPDFDictionaryGetDictionary(sozluk, "CharProcs", &cizimler), let cizimler,
           CGPDFDictionaryGetStream(cizimler, ad, &akis), let akis {
            var kaynaklar: CGPDFDictionaryRef?
            CGPDFDictionaryGetDictionary(sozluk, "Resources", &kaynaklar)
            let olcum = CGPDFContentStreamCreateWithStream(akis, kaynaklar ?? sozluk, icerik)
            if let ham = KutuOlcer.olc(olcum) {
                sonuc = CGRect(
                    x: ham.minX * olcekX, y: min(ham.minY * olcekY, ham.maxY * olcekY),
                    width: ham.width * abs(olcekX), height: ham.height * abs(olcekY)
                )
            }
            CGPDFContentStreamRelease(olcum)
        }
        kutular[kod] = .some(sonuc)
        return sonuc
    }
}

private final class SayfaOkuyucu {
    private struct Durum {
        var m = CGAffineTransform.identity
        var yazi: YaziTipi?
        var boy: CGFloat = 0
        var harfArasi: CGFloat = 0
        var sozcukArasi: CGFloat = 0
        var yatay: CGFloat = 1
        var satirArasi: CGFloat = 0
        var yukari: CGFloat = 0
    }

    private(set) var harfler: [Harf] = []
    private var sayfa = 0
    private var d = Durum()
    private var yigin: [Durum] = []
    private var tm = CGAffineTransform.identity
    private var satirBasi = CGAffineTransform.identity
    private var tipler: [CGPDFDictionaryRef: YaziTipi] = [:]
    private var derinlik = 0

    func oku(_ sayfa: CGPDFPage, no: Int) {
        self.sayfa = no
        d = Durum()
        yigin = []
        let icerik = CGPDFContentStreamCreateWithPage(sayfa)
        tara(icerik)
        CGPDFContentStreamRelease(icerik)
    }

    private func tara(_ icerik: CGPDFContentStreamRef) {
        let tarayici = CGPDFScannerCreate(icerik, Self.komutlar, Unmanaged.passUnretained(self).toOpaque())
        CGPDFScannerScan(tarayici)
        CGPDFScannerRelease(tarayici)
    }

    private static func ben(_ bilgi: UnsafeMutableRawPointer?) -> SayfaOkuyucu {
        Unmanaged<SayfaOkuyucu>.fromOpaque(bilgi!).takeUnretainedValue()
    }

    private static let komutlar: CGPDFOperatorTableRef = {
        let t = CGPDFOperatorTableCreate()!
        CGPDFOperatorTableSetCallback(t, "q") { _, b in let s = ben(b); s.yigin.append(s.d) }
        CGPDFOperatorTableSetCallback(t, "Q") { _, b in let s = ben(b); if let d = s.yigin.popLast() { s.d = d } }
        CGPDFOperatorTableSetCallback(t, "cm") { t, b in
            if let m = Pdf.matris(t) { let s = ben(b); s.d.m = m.concatenating(s.d.m) }
        }
        CGPDFOperatorTableSetCallback(t, "BT") { _, b in let s = ben(b); s.tm = .identity; s.satirBasi = .identity }
        CGPDFOperatorTableSetCallback(t, "Tf") { t, b in ben(b).yaziSec(t) }
        CGPDFOperatorTableSetCallback(t, "Tm") { t, b in
            if let m = Pdf.matris(t) { let s = ben(b); s.tm = m; s.satirBasi = m }
        }
        CGPDFOperatorTableSetCallback(t, "Td") { t, b in if let n = Pdf.cek(t, 2) { ben(b).kay(n[0], n[1]) } }
        CGPDFOperatorTableSetCallback(t, "TD") { t, b in
            if let n = Pdf.cek(t, 2) { let s = ben(b); s.d.satirArasi = -n[1]; s.kay(n[0], n[1]) }
        }
        CGPDFOperatorTableSetCallback(t, "T*") { _, b in let s = ben(b); s.kay(0, -s.d.satirArasi) }
        CGPDFOperatorTableSetCallback(t, "Tc") { t, b in if let n = Pdf.cek(t, 1) { ben(b).d.harfArasi = n[0] } }
        CGPDFOperatorTableSetCallback(t, "Tw") { t, b in if let n = Pdf.cek(t, 1) { ben(b).d.sozcukArasi = n[0] } }
        CGPDFOperatorTableSetCallback(t, "Tz") { t, b in if let n = Pdf.cek(t, 1) { ben(b).d.yatay = n[0] / 100 } }
        CGPDFOperatorTableSetCallback(t, "TL") { t, b in if let n = Pdf.cek(t, 1) { ben(b).d.satirArasi = n[0] } }
        CGPDFOperatorTableSetCallback(t, "Ts") { t, b in if let n = Pdf.cek(t, 1) { ben(b).d.yukari = n[0] } }
        CGPDFOperatorTableSetCallback(t, "Tj") { t, b in ben(b).yaz(t) }
        CGPDFOperatorTableSetCallback(t, "'") { t, b in let s = ben(b); s.kay(0, -s.d.satirArasi); s.yaz(t) }
        CGPDFOperatorTableSetCallback(t, "\"") { t, b in
            let s = ben(b)
            var metin: CGPDFStringRef?
            guard CGPDFScannerPopString(t, &metin), let n = Pdf.cek(t, 2) else { return }
            s.d.sozcukArasi = n[0]
            s.d.harfArasi = n[1]
            s.kay(0, -s.d.satirArasi)
            if let metin { s.yaz(metin, Pdf.icerik(t)) }
        }
        CGPDFOperatorTableSetCallback(t, "TJ") { t, b in ben(b).dizi(t) }
        CGPDFOperatorTableSetCallback(t, "Do") { t, b in ben(b).form(t) }
        return t
    }()

    private func kay(_ x: CGFloat, _ y: CGFloat) {
        satirBasi = CGAffineTransform(translationX: x, y: y).concatenating(satirBasi)
        tm = satirBasi
    }

    private func yaziSec(_ t: CGPDFScannerRef) {
        var ad: UnsafePointer<CChar>?
        guard let boy = Pdf.cek(t, 1)?.first, CGPDFScannerPopName(t, &ad), let ad else { return }
        d.boy = boy
        d.yazi = nil
        var sozluk: CGPDFDictionaryRef?
        guard let nesne = CGPDFContentStreamGetResource(Pdf.icerik(t), "Font", ad),
              CGPDFObjectGetValue(nesne, .dictionary, &sozluk), let sozluk else { return }
        if tipler[sozluk] == nil { tipler[sozluk] = YaziTipi(sozluk, no: tipler.count + 1) }
        d.yazi = tipler[sozluk]
    }

    private func yaz(_ t: CGPDFScannerRef) {
        var metin: CGPDFStringRef?
        if CGPDFScannerPopString(t, &metin), let metin { yaz(metin, Pdf.icerik(t)) }
    }

    private func dizi(_ t: CGPDFScannerRef) {
        var dizi: CGPDFArrayRef?
        guard CGPDFScannerPopArray(t, &dizi), let dizi else { return }
        for i in 0..<CGPDFArrayGetCount(dizi) {
            var metin: CGPDFStringRef?
            var sayi: CGPDFReal = 0
            if CGPDFArrayGetString(dizi, i, &metin), let metin {
                yaz(metin, Pdf.icerik(t))
            } else if CGPDFArrayGetNumber(dizi, i, &sayi) {
                tm = CGAffineTransform(translationX: -sayi / 1000 * d.boy * d.yatay, y: 0).concatenating(tm)
            }
        }
    }

    private func yaz(_ metin: CGPDFStringRef, _ icerik: CGPDFContentStreamRef) {
        guard let yazi = d.yazi, !yazi.ikiBaytli, let baytlar = CGPDFStringGetBytePtr(metin) else { return }
        for i in 0..<CGPDFStringGetLength(metin) {
            let kod = baytlar[i]
            let ilerle = (yazi.en(kod) * d.boy + d.harfArasi + (kod == 32 ? d.sozcukArasi : 0)) * d.yatay
            let bas = CGAffineTransform(translationX: 0, y: d.yukari).concatenating(tm).concatenating(d.m)
            tm = CGAffineTransform(translationX: ilerle, y: 0).concatenating(tm)
            let son = tm.concatenating(d.m)
            if abs(bas.b) > abs(bas.a) { continue } // dönük yazı
            let olcek = d.boy * sqrt(abs(bas.a * bas.d - bas.b * bas.c))
            harfler.append(Harf(
                sayfa: sayfa, kod: kod, x: bas.tx, y: bas.ty, son: son.tx,
                yazi: yazi.no, boy: olcek, kutu: yazi.kutu(kod, icerik: icerik)
            ))
        }
    }

    private func form(_ t: CGPDFScannerRef) {
        var ad: UnsafePointer<CChar>?
        var akis: CGPDFStreamRef?
        let ust = Pdf.icerik(t)
        guard derinlik < 8, CGPDFScannerPopName(t, &ad), let ad,
              let nesne = CGPDFContentStreamGetResource(ust, "XObject", ad),
              CGPDFObjectGetValue(nesne, .stream, &akis), let akis,
              let sozluk = CGPDFStreamGetDictionary(akis), Pdf.ad(sozluk, "Subtype") == "Form" else { return }
        let onceki = (d, yigin, tm, satirBasi)
        let m = Pdf.sayilar(sozluk, "Matrix")
        if m.count == 6 {
            d.m = CGAffineTransform(a: m[0], b: m[1], c: m[2], d: m[3], tx: m[4], ty: m[5]).concatenating(d.m)
        }
        var kaynaklar: CGPDFDictionaryRef?
        CGPDFDictionaryGetDictionary(sozluk, "Resources", &kaynaklar)
        let icerik = CGPDFContentStreamCreateWithStream(akis, kaynaklar ?? sozluk, ust)
        derinlik += 1
        tara(icerik)
        derinlik -= 1
        CGPDFContentStreamRelease(icerik)
        (d, yigin, tm, satirBasi) = onceki
    }
}

/// Bir harf çiziminin kapladığı alanı ölçer.
private final class KutuOlcer {
    private var m = CGAffineTransform.identity
    private var yigin: [CGAffineTransform] = []
    private var kutu = CGRect.null
    private var bildirilen: CGRect?

    static func olc(_ icerik: CGPDFContentStreamRef) -> CGRect? {
        let olcer = KutuOlcer()
        let tarayici = CGPDFScannerCreate(icerik, komutlar, Unmanaged.passUnretained(olcer).toOpaque())
        CGPDFScannerScan(tarayici)
        CGPDFScannerRelease(tarayici)
        if !olcer.kutu.isNull { return olcer.kutu }
        if let b = olcer.bildirilen, b.height > 0 { return b }
        return nil
    }

    private static func ben(_ bilgi: UnsafeMutableRawPointer?) -> KutuOlcer {
        Unmanaged<KutuOlcer>.fromOpaque(bilgi!).takeUnretainedValue()
    }

    private func ekle(_ x: CGFloat, _ y: CGFloat) {
        let p = CGPoint(x: x, y: y).applying(m)
        kutu = kutu.union(CGRect(origin: p, size: .zero))
    }

    private func noktalar(_ t: CGPDFScannerRef, _ adet: Int) {
        guard let n = Pdf.cek(t, adet * 2) else { return }
        for i in 0..<adet { ekle(n[2 * i], n[2 * i + 1]) }
    }

    /// Resimler 1x1'lik kareye çizilir.
    private func resim() {
        ekle(0, 0); ekle(1, 0); ekle(0, 1); ekle(1, 1)
    }

    private static let komutlar: CGPDFOperatorTableRef = {
        let t = CGPDFOperatorTableCreate()!
        CGPDFOperatorTableSetCallback(t, "d1") { t, b in
            if let n = Pdf.cek(t, 6) {
                ben(b).bildirilen = CGRect(x: n[2], y: n[3], width: n[4] - n[2], height: n[5] - n[3])
            }
        }
        CGPDFOperatorTableSetCallback(t, "q") { _, b in let s = ben(b); s.yigin.append(s.m) }
        CGPDFOperatorTableSetCallback(t, "Q") { _, b in let s = ben(b); if let m = s.yigin.popLast() { s.m = m } }
        CGPDFOperatorTableSetCallback(t, "cm") { t, b in
            if let m = Pdf.matris(t) { let s = ben(b); s.m = m.concatenating(s.m) }
        }
        CGPDFOperatorTableSetCallback(t, "m") { t, b in ben(b).noktalar(t, 1) }
        CGPDFOperatorTableSetCallback(t, "l") { t, b in ben(b).noktalar(t, 1) }
        CGPDFOperatorTableSetCallback(t, "c") { t, b in ben(b).noktalar(t, 3) }
        CGPDFOperatorTableSetCallback(t, "v") { t, b in ben(b).noktalar(t, 2) }
        CGPDFOperatorTableSetCallback(t, "y") { t, b in ben(b).noktalar(t, 2) }
        CGPDFOperatorTableSetCallback(t, "re") { t, b in
            guard let n = Pdf.cek(t, 4) else { return }
            let s = ben(b)
            s.ekle(n[0], n[1])
            s.ekle(n[0] + n[2], n[1] + n[3])
        }
        CGPDFOperatorTableSetCallback(t, "Do") { _, b in ben(b).resim() }
        CGPDFOperatorTableSetCallback(t, "EI") { _, b in ben(b).resim() }
        return t
    }()
}

/// CGPDF'in C işlevlerini kısaltır.
private enum Pdf {
    static func icerik(_ t: CGPDFScannerRef) -> CGPDFContentStreamRef { CGPDFScannerGetContentStream(t) }

    static func cek(_ t: CGPDFScannerRef, _ adet: Int) -> [CGFloat]? {
        var sayilar: [CGFloat] = []
        for _ in 0..<adet {
            var s: CGPDFReal = 0
            guard CGPDFScannerPopNumber(t, &s) else { return nil }
            sayilar.append(s)
        }
        return sayilar.reversed()
    }

    static func matris(_ t: CGPDFScannerRef) -> CGAffineTransform? {
        cek(t, 6).map { CGAffineTransform(a: $0[0], b: $0[1], c: $0[2], d: $0[3], tx: $0[4], ty: $0[5]) }
    }

    static func ad(_ sozluk: CGPDFDictionaryRef, _ anahtar: String) -> String? {
        var ad: UnsafePointer<CChar>?
        guard CGPDFDictionaryGetName(sozluk, anahtar, &ad), let ad else { return nil }
        return String(cString: ad)
    }

    static func sayi(_ sozluk: CGPDFDictionaryRef, _ anahtar: String) -> CGFloat? {
        var s: CGPDFReal = 0
        return CGPDFDictionaryGetNumber(sozluk, anahtar, &s) ? s : nil
    }

    static func sayilar(_ sozluk: CGPDFDictionaryRef, _ anahtar: String) -> [CGFloat] {
        var dizi: CGPDFArrayRef?
        guard CGPDFDictionaryGetArray(sozluk, anahtar, &dizi), let dizi else { return [] }
        return (0..<CGPDFArrayGetCount(dizi)).map { i in
            var s: CGPDFReal = 0
            return CGPDFArrayGetNumber(dizi, i, &s) ? s : 0
        }
    }
}
