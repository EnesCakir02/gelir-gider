import CoreGraphics
import Foundation

/// Akbank ı İ ş Ş ğ Ğ harflerini ayrı bir yazı tipinden basar ve kodları metnin boyuna göre değişir;
/// bir kısmı sıradan harf koduyla aynıdır. O yazı tipinin her harfi bilinmeyen sayılır ve iki yoldan
/// bulunur: bilinen sözcükler ("Tutar?" ancak "Tutarı" olabilir) ve harfin şekli (çengel, yükseklik).
/// Kurallar araclar/PdfOkuyucu.cs ile aynıdır.
struct HarfCozucu {
    private static let tr = Locale(identifier: "tr_TR")
    private static let sozluk = Dictionary(
        grouping: Set(Sozcukler.hepsi.map { $0.lowercased(with: tr) }).map(Array.init), by: \.count
    )

    private struct Anahtar: Hashable {
        let yazi: Int
        let kod: UInt8
        init(_ h: Harf) { yazi = h.yazi; kod = h.kod }
    }

    private struct Oylar {
        var sozcuk: [Character: Int] = [:]
        var sekil: [Character: Int] = [:]

        var karar: Character? {
            guard let s = Self.kazanan(sozcuk) else { return Self.kazanan(sekil) }
            guard let b = Self.kazanan(sekil), b != s else { return s }
            return sozcuk[s]! >= 2 ? s : b
        }

        /// En çok oy alan, ancak oyların en az üçte ikisi onunsa.
        private static func kazanan(_ oylar: [Character: Int]) -> Character? {
            guard let e = oylar.max(by: { $0.value < $1.value }) else { return nil }
            return e.value * 3 >= oylar.values.reduce(0, +) * 2 ? e.key : nil
        }
    }

    private struct Boy { let kucuk: CGFloat; let buyuk: CGFloat }

    /// Harfleri yerinde çözer, harf olmayan çizgileri atar. Çözülemeyenler `¿` kalır.
    static func coz(_ harfler: inout [Harf]) {
        for grup in Dictionary(grouping: harfler, by: \.yazi).values
        where grup.filter(\.belirsiz).count * 5 >= grup.count {
            for h in grup where h.c != " " {
                h.c = Ebcdic.bilinmeyen
                h.belirsiz = true
            }
        }
        guard harfler.contains(where: \.belirsiz) else { return }

        var satirlar = Satir.kumele(harfler)
        let boylar = boylariOlc(harfler)
        var olcu: [ObjectIdentifier: Boy] = [:]
        var cizgiler = Set<ObjectIdentifier>()
        for satir in satirlar {
            let bilinen = satir.filter { !$0.belirsiz && boylar[boyAnahtari($0)] != nil }
            for h in satir where h.belirsiz && h.ust > h.alt {
                guard let komsu = bilinen.min(by: { abs($0.x - h.x) < abs($1.x - h.x) }),
                      let boy = boylar[boyAnahtari(komsu)], boy.kucuk > 0 else { continue }
                // O yazı tipinde harf olmayan ince çizgiler de var; onlar atılır.
                if h.ust - h.alt < 0.3 * boy.kucuk {
                    cizgiler.insert(ObjectIdentifier(h))
                } else {
                    olcu[ObjectIdentifier(h)] = boy
                }
            }
        }
        if !cizgiler.isEmpty {
            harfler.removeAll { cizgiler.contains(ObjectIdentifier($0)) }
            satirlar = satirlar.map { $0.filter { !cizgiler.contains(ObjectIdentifier($0)) } }
        }

        let sozcukler = satirlar.flatMap(bol).filter { $0.contains(where: \.belirsiz) }
        var oylar: [Anahtar: Oylar] = [:]
        for s in sozcukler { sekilOyu(s, olcu, &oylar) }
        let belirsizler = harfler.filter(\.belirsiz)
        // Her tur çözülen harfler sonraki turda bilinen sayılır; böylece iki bilinmeyenli sözcükler de çözülür.
        for _ in 0..<3 {
            for k in oylar.keys { oylar[k]?.sozcuk = [:] }
            for s in sozcukler { sozcukOyu(s, &oylar) }
            let kararlar = oylar.compactMapValues(\.karar)
            for h in belirsizler { h.c = kararlar[Anahtar(h)] ?? Ebcdic.bilinmeyen }
        }
    }

    /// Satırı sözcüklere böler: harf olmayan işaret ya da boşluk ayırır.
    private static func bol(_ satir: [Harf]) -> [[Harf]] {
        var sonuc: [[Harf]] = []
        var once: Harf?
        for h in satir {
            if h.belirsiz || h.c.isLetter {
                if let once, once.belirsiz || once.c.isLetter, h.x - once.son <= 1.5 {
                    sonuc[sonuc.count - 1].append(h)
                } else {
                    sonuc.append([h])
                }
            }
            once = h
        }
        return sonuc
    }

    /// true: büyük harfli sözcük, false: küçük, nil: belli değil. İlk harfe bakılmaz.
    private static func buyukMu(_ s: [Harf]) -> Bool? {
        let ic = s.dropFirst().filter { !$0.belirsiz }
        if ic.isEmpty { return nil }
        if ic.allSatisfy({ $0.c.isUppercase }) { return true }
        return ic.allSatisfy({ $0.c.isLowercase }) ? false : nil
    }

    private static func sozcukOyu(_ s: [Harf], _ oylar: inout [Anahtar: Oylar]) {
        guard let buyuk = buyukMu(s), s.filter({ !$0.belirsiz }).count >= 2 else { return }
        let uyan = (sozluk[s.count] ?? []).compactMap { esle(s, $0, buyuk) }
        guard let ilk = uyan.first else { return }
        for i in s.indices where s[i].belirsiz {
            if let c = ilk[i], uyan.allSatisfy({ $0[i] == c }) {
                oylar[Anahtar(s[i]), default: Oylar()].sozcuk[c, default: 0] += 1
            }
        }
    }

    /// Sözcük uyarsa bilinmeyen yerlerin harfleri; büyük/küçük kararsızsa o yer nil. Uymazsa sonuç nil.
    private static func esle(_ s: [Harf], _ w: [Character], _ buyuk: Bool) -> [Character?]? {
        var o = [Character?](repeating: nil, count: s.count)
        for i in w.indices {
            guard s[i].belirsiz else {
                if kucult(s[i].c) != w[i] { return nil }
                continue
            }
            let b = buyuk || i == 0
            // I ve i sıradan kodla yazılır; bilinmeyen yalnızca İ ve ı olabilir.
            switch w[i] {
            case "i" where b: o[i] = "İ"
            case "ı" where !b: o[i] = "ı"
            case "ş": o[i] = buyuk ? "Ş" : i == 0 ? nil : "ş"
            case "ğ": o[i] = b ? "Ğ" : "ğ"
            default: return nil
            }
            // Önceki turda bulunan harfle çelişen sözcük sayılmaz.
            if s[i].c != Ebcdic.bilinmeyen, let c = o[i], c != s[i].c { return nil }
        }
        return o
    }

    private static func kucult(_ c: Character) -> Character {
        switch c {
        case "I": return "ı"
        case "İ": return "i"
        default: return Character(c.lowercased())
        }
    }

    private static func boyAnahtari(_ h: Harf) -> String { "\(h.yazi):\(Int((h.boy * 10).rounded()))" }

    /// Yazı tipi başına küçük (x) ve büyük (H) harf boyu.
    private static func boylariOlc(_ harfler: [Harf]) -> [String: Boy] {
        Dictionary(grouping: harfler.filter { !$0.belirsiz && $0.ust > 0 }, by: boyAnahtari).mapValues { grup in
            func orta(_ secilen: String) -> CGFloat {
                let u = grup.filter { secilen.contains($0.c) }.map(\.ust).sorted()
                return u.isEmpty ? 0 : u[u.count / 2]
            }
            let k = orta("acemnorsuvxz"), b = orta("ABDEFHIKLMNPRTUVYZ")
            return Boy(kucuk: k > 0 ? k : b * 0.73, buyuk: b > 0 ? b : k / 0.73)
        }
    }

    private static func sekilOyu(_ s: [Harf], _ olcu: [ObjectIdentifier: Boy], _ oylar: inout [Anahtar: Oylar]) {
        let buyuk = buyukMu(s)
        for (i, h) in s.enumerated() {
            guard let boy = olcu[ObjectIdentifier(h)] else { continue }
            let cengel = h.alt < -0.15 * boy.kucuk
            let c: Character?
            if h.ust < (boy.kucuk + boy.buyuk) / 2 {
                c = cengel ? "ş" : "ı"
            } else if cengel {
                c = i == 0 || buyuk == true ? "Ş" : buyuk == false ? "ğ" : nil
            } else {
                c = h.ust < boy.buyuk * 1.08 ? nil : h.genis < 0.6 * boy.buyuk ? "İ" : "Ğ"
            }
            if let c { oylar[Anahtar(h), default: Oylar()].sekil[c, default: 0] += 1 }
        }
    }
}

/// Satırın, aralarında belirgin boşluk olan parçalarından biri.
struct Parca {
    let x1: CGFloat
    let x2: CGFloat
    let metin: String
    var orta: CGFloat { (x1 + x2) / 2 }
}

struct Satir {
    let sayfa: Int
    let y: CGFloat
    let parcalar: [Parca]

    /// Harfleri yüksekliğine göre satırlara ayırır; satır içinde soldan sağa dizer.
    static func kumele(_ harfler: [Harf], tolerans: CGFloat = 1.5) -> [[Harf]] {
        var kume: [[Harf]] = []
        for h in harfler.sorted(by: { ($0.sayfa, -$0.y) < ($1.sayfa, -$1.y) }) {
            if let ilk = kume.last?.first, ilk.sayfa == h.sayfa, ilk.y - h.y <= tolerans {
                kume[kume.count - 1].append(h)
            } else {
                kume.append([h])
            }
        }
        return kume.map { $0.sorted { $0.x < $1.x } }
    }

    static func olustur(_ harfler: [Harf], aralik: CGFloat = 6) -> [Satir] {
        kumele(harfler).compactMap { satir in
            var parcalar: [Parca] = []
            var metin = "", bas: CGFloat = 0, son: CGFloat = 0
            func bitir() {
                let t = metin.split(separator: " ").joined(separator: " ")
                if !t.isEmpty { parcalar.append(Parca(x1: bas, x2: son, metin: t)) }
                metin = ""
            }
            for h in satir {
                if h.c == " " {
                    if !metin.isEmpty { metin.append(" ") }
                    continue
                }
                if !metin.isEmpty, h.x - son > aralik { bitir() }
                if metin.isEmpty { bas = h.x }
                metin.append(h.c)
                son = h.son
            }
            bitir()
            return parcalar.isEmpty ? nil : Satir(sayfa: satir[0].sayfa, y: satir[0].y, parcalar: parcalar)
        }
    }
}
